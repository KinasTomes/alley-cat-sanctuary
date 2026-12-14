--!strict

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local Sanctuary = require(script.Parent.Sanctuary)
local SaveBarrier = require(script.Parent.SaveBarrier)

local Trading = {}
local LOCK_SECONDS = 3
local EXPIRES_SECONDS = 90
local plazaCenter = CFrame.new(-95, 4, -116)
local tradeZone = 22

local function numericAttribute(name: string): number?
    local id = workspace:GetAttribute(name)
    return if type(id) == "number" and id > 0 and id % 1 == 0 then id else nil
end

function Trading.isDedicatedPlaza(): boolean
    return workspace:GetAttribute("DedicatedTradingPlaza") == true
        or (game.PlaceId > 0 and game.PlaceId == numericAttribute("TradingPlazaPlaceId"))
end

type Offer = { coins: number, uid: string? }
type Trade = {
    id: string, left: Player, right: Player, opened: boolean, expires: number, revision: number, readyAt: number,
    offers: { [Player]: Offer }, accepted: { [Player]: boolean }, confirmed: { [Player]: boolean }, working: boolean,
}

function Trading.start(
    remote: RemoteEvent, mock: boolean, storeName: string,
    getProfile: (Player) -> SaveBarrier.Profile?,
    setBusy: (Player, boolean) -> (),
    publish: (Player, string) -> ()
)
    local dedicated = Trading.isDedicatedPlaza()
    local plazaId = numericAttribute("TradingPlazaPlaceId")
    local mainId = numericAttribute("SanctuaryPlaceId")
    local journal = if mock then nil else DataStoreService:GetDataStore(storeName .. "_Trades")
    local decisions: { [string]: string } = {}
    local trades: { [Player]: Trade } = {}

    local plaza = Instance.new("Model")
    plaza.Name = "Trading Plaza"
    local floor = Instance.new("Part")
    floor.Name = "Market Courtyard"
    floor.Size, floor.CFrame, floor.Anchored = Vector3.new(58, 1, 55), plazaCenter * CFrame.new(0, -3.5, 0), true
    floor.Color, floor.Material = Color3.fromRGB(232, 195, 139), Enum.Material.Plastic
    floor.TopSurface = Enum.SurfaceType.Studs
    floor.Parent = plaza
    local entrance = Instance.new("SpawnLocation")
    entrance.Name, entrance.Enabled, entrance.Neutral = "Plaza Entrance", dedicated, true
    entrance.Anchored, entrance.CanCollide, entrance.Transparency, entrance.Duration = true, false, 1, 0
    entrance.Size, entrance.CFrame = Vector3.new(5, 0.1, 5), floor.CFrame * CFrame.new(0, 0.55, 0)
    entrance.Parent = plaza
    for _, x in { -15, 15 } do
        local stand = Instance.new("Part")
        stand.Name, stand.Anchored = "Trade Counter", true
        stand.Size, stand.CFrame = Vector3.new(10, 2.6, 3.5), floor.CFrame * CFrame.new(x, 1.8, -8)
        stand.Color, stand.Material = Color3.fromRGB(67, 166, 148), Enum.Material.Plastic
        stand.FrontSurface, stand.BackSurface = Enum.SurfaceType.Studs, Enum.SurfaceType.Studs
        stand.TopSurface = Enum.SurfaceType.Smooth
        stand.Parent = plaza
        local canopy = Instance.new("Part")
        canopy.Name, canopy.Anchored, canopy.CanCollide = "Canopy", true, false
        canopy.Size, canopy.CFrame = Vector3.new(11, 0.3, 5), stand.CFrame * CFrame.new(0, 3.7, 0)
        canopy.Color, canopy.Material = Color3.fromRGB(226, 109, 81), Enum.Material.Fabric
        canopy.Parent = plaza
        for _, offset in { -4.2, 4.2 } do
            local post = Instance.new("Part")
            post.Name, post.Anchored, post.CanCollide = "Canopy Post", true, false
            post.Size, post.CFrame = Vector3.new(0.22, 5.3, 0.22), stand.CFrame * CFrame.new(offset, 1.0, -1.3)
            post.Color, post.Material = Color3.fromRGB(108, 80, 70), Enum.Material.Wood
            post.Parent = plaza
        end
    end
    plaza.Parent = workspace
    local worldMap = workspace:FindFirstChild("Alley District")
    local gate = worldMap and worldMap:FindFirstChild("City Park Gate")
    local returnPoint = if gate and gate:IsA("BasePart") then gate.CFrame * CFrame.new(-8, 3, 5) else CFrame.new(6, 4, -27)

    local function tell(player: Player, kind: string, value: any)
        if player.Parent == Players then remote:FireClient(player, kind, value) end
    end

    local function near(player: Player): boolean
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local root = character and character:FindFirstChild("HumanoidRootPart")
        return humanoid ~= nil and humanoid.Health > 0 and root ~= nil and root:IsA("BasePart")
            and (root.Position - plazaCenter.Position).Magnitude <= tradeZone
    end

    local function decide(id: string, verdict: string, left: number?, right: number?): string?
        if not journal then
            decisions[id] = decisions[id] or verdict
            return decisions[id]
        end
        local ok, record = pcall(function()
            return journal:UpdateAsync(id, function(old)
                return old or { verdict = verdict, at = os.time(), left = left, right = right }
            end)
        end)
        if ok and type(record) == "table" and (record.verdict == "Commit" or record.verdict == "Abort") then
            return record.verdict
        end
        return nil
    end

    local function resolve(profile: SaveBarrier.Profile, id: string, verdict: string)
        local cat = Sanctuary.finishTrade(profile.Data, id, verdict == "Commit")
        if cat then Sanctuary.recordCat(profile.Data, cat) end
    end

    local function recover(profile: SaveBarrier.Profile): boolean
        local pending = profile.Data.meta.pendingTrade
        if not pending then return true end
        -- If the trade never durably committed, the first recovering profile can abort it atomically.
        local verdict = decide(pending.id, "Abort")
        if not verdict or not profile:IsActive() then return false end
        resolve(profile, pending.id, verdict)
        return true
    end

    local function close(trade: Trade, message: string)
        for _, player in { trade.left, trade.right } do
            trades[player] = nil
            tell(player, "TradeEnd", message)
        end
    end

    local function counterpart(trade: Trade, player: Player): Player
        return if trade.left == player then trade.right else trade.left
    end

    local function describe(player: Player, offer: Offer): string
        local profile = getProfile(player)
        local cat = profile and offer.uid and profile.Data.cats[offer.uid]
        local text = if cat then string.format("%s (%.1f kg)", Sanctuary.breedName(cat.breedId), cat.weight) else "No cat"
        return string.format("%s · %d coins (%d after tax)", text, offer.coins, offer.coins - Sanctuary.tradeTax(offer.coins))
    end

    local function show(trade: Trade)
        for _, player in { trade.left, trade.right } do
            local other = counterpart(trade, player)
            tell(player, "TradeState", {
                id = trade.id, revision = trade.revision, other = other.Name, readyAt = trade.readyAt,
                mine = describe(player, trade.offers[player]), theirs = describe(other, trade.offers[other]),
                reviewed = trade.accepted[player] == true, bothReviewed = trade.accepted[player] and trade.accepted[other],
                confirmed = trade.confirmed[player] == true, working = trade.working,
            })
        end
    end

    local function commit(trade: Trade)
        local left, right = trade.left, trade.right
        local a, b = getProfile(left), getProfile(right)
        if not a or not b then close(trade, "Trade closed."); return end
        local l, r = trade.offers[left], trade.offers[right]
        local lo, ro = Sanctuary.tradeOffer(a.Data, l.coins, l.uid), Sanctuary.tradeOffer(b.Data, r.coins, r.uid)
        if not lo or not ro or a.Data.meta.pendingTrade or b.Data.meta.pendingTrade then
            close(trade, "An offered cat or coin balance changed.")
            return
        end
        if lo.coins + ro.coins == 0 and not lo.cat and not ro.cat then
            close(trade, "Add a cat or Paw Coins to the trade.")
            return
        end
        local nA = Sanctuary.catCount(a.Data) - (if lo.cat then 1 else 0) + (if ro.cat then 1 else 0)
        local nB = Sanctuary.catCount(b.Data) - (if ro.cat then 1 else 0) + (if lo.cat then 1 else 0)
        if nA > Sanctuary.catLimit or nB > Sanctuary.catLimit then close(trade, "A roster has no space."); return end

        trade.working = true
        show(trade)
        setBusy(left, true)
        setBusy(right, true)
        Sanctuary.reserveTrade(a.Data, trade.id, lo, ro)
        Sanctuary.reserveTrade(b.Data, trade.id, ro, lo)
        local function prepared(data: Sanctuary.PlayerData): boolean
            local pending = data.meta.pendingTrade
            return pending ~= nil and pending.id == trade.id
        end
        local ready = SaveBarrier.wait(a, prepared) and SaveBarrier.wait(b, prepared)
            and a:IsActive() and b:IsActive() and left.Parent == Players and right.Parent == Players
        local verdict = decide(trade.id, if ready then "Commit" else "Abort", left.UserId, right.UserId)
        if not verdict then
            close(trade, "Trade will be checked when you rejoin.")
            for _, player in { left, right } do
                if player.Parent == Players then player:Kick("Trade is waiting for storage. Rejoin to recover it safely.") end
            end
            return
        end
        local message = if verdict == "Commit" then "Trade completed." else "Trade cancelled. Assets returned."
        close(trade, message)
        for _, side in { { player = left, profile = a }, { player = right, profile = b } } do
            if side.profile:IsActive() then resolve(side.profile, trade.id, verdict) end
            setBusy(side.player, false)
            publish(side.player, message)
        end
    end

    local function teleport(player: Player, placeId: number)
        task.spawn(function()
            local success = pcall(TeleportService.TeleportAsync, TeleportService, placeId, { player })
            if not success then tell(player, "TradeEnd", "Could not travel. Try again in a published playtest.") end
        end)
    end

    local function onAction(player: Player, action: string, id: unknown, payload: unknown): boolean
        if string.sub(action, 1, 5) ~= "Trade" then return false end
        if action == "TradeEnter" then
            if not dedicated and plazaId and not game:GetService("RunService"):IsStudio() then
                teleport(player, plazaId)
            elseif player.Character then
                player.Character:PivotTo(plazaCenter)
            end
            tell(player, "TradeEnd", "Trading Plaza · refresh to find players.")
            return true
        elseif action == "TradeExit" then
            local trade = trades[player]
            if trade and not trade.working then close(trade, "Trade cancelled.") end
            if dedicated and mainId then
                teleport(player, mainId)
            elseif dedicated then
                tell(player, "TradeEnd", "SanctuaryPlaceId is required to return.")
            elseif player.Character then
                player.Character:PivotTo(returnPoint)
            end
            return true
        end
        if not near(player) then
            tell(player, "TradeEnd", "Enter the Trading Plaza first.")
            return true
        end
        if action == "TradeList" then
            local list = {}
            for _, other in Players:GetPlayers() do
                if other ~= player and near(other) and getProfile(other) and not trades[other] then
                    table.insert(list, { id = other.UserId, name = other.Name })
                end
            end
            tell(player, "TradeList", list)
            return true
        end
        if action == "TradeInvite" and type(id) == "number" and id % 1 == 0 and not trades[player] then
            local other = Players:GetPlayerByUserId(id)
            if not other or other == player or trades[other] or not near(other) or not getProfile(other) then
                tell(player, "TradeEnd", "That player is unavailable.")
                return true
            end
            local uid = HttpService:GenerateGUID(false)
            local trade: Trade = {
                id = uid, left = player, right = other, opened = false, working = false,
                expires = os.time() + EXPIRES_SECONDS, readyAt = 0, revision = 0,
                offers = { [player] = { coins = 0 }, [other] = { coins = 0 } }, accepted = {}, confirmed = {},
            }
            trades[player], trades[other] = trade, trade
            tell(other, "TradeInvite", { id = uid, name = player.Name })
            tell(player, "TradeWaiting", uid)
            return true
        end

        local trade = trades[player]
        if not trade or id ~= trade.id or trade.working then return true end
        if not near(counterpart(trade, player)) then close(trade, "A player left the trade area."); return true end
        if action == "TradeCancel" then
            close(trade, "Trade cancelled.")
        elseif action == "TradeJoin" and trade.right == player and not trade.opened then
            trade.opened, trade.readyAt = true, workspace:GetServerTimeNow() + LOCK_SECONDS
            show(trade)
        elseif trade.opened and action == "TradeOffer" and type(payload) == "table" then
            local profile = getProfile(player)
            local proposed = payload :: { coins: unknown, cat: unknown }
            local offer = profile and Sanctuary.tradeOffer(profile.Data, proposed.coins, proposed.cat)
            if not offer then tell(player, "TradeNotice", "Offer an unlocked reserve cat or coins you own."); return true end
            trade.offers[player] = { coins = offer.coins, uid = if offer.cat then offer.cat.uid else nil }
            trade.revision += 1
            trade.readyAt = workspace:GetServerTimeNow() + LOCK_SECONDS
            trade.accepted, trade.confirmed = {}, {}
            show(trade)
        elseif trade.opened and (action == "TradeReview" or action == "TradeConfirm") and payload == trade.revision
            and workspace:GetServerTimeNow() >= trade.readyAt
        then
            if action == "TradeReview" then
                trade.accepted[player] = true
                show(trade)
            elseif trade.accepted[trade.left] and trade.accepted[trade.right] then
                trade.confirmed[player] = true
                if trade.confirmed[trade.left] and trade.confirmed[trade.right] then commit(trade) else show(trade) end
            end
        end
        return true
    end

    task.spawn(function()
        while plaza.Parent do
            task.wait(2)
            for player, trade in trades do
                if player == trade.left and not trade.working
                    and (os.time() >= trade.expires or not near(trade.left) or not near(trade.right))
                then
                    close(trade, "Trade expired or a player moved away.")
                end
            end
        end
    end)

    return {
        spawn = entrance,
        recover = recover,
        onAction = onAction,
        remove = function(player: Player)
            local trade = trades[player]
            if trade and not trade.working then close(trade, "A player left the trade.") end
        end,
    }
end

return Trading
