--!strict

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ProfileStore = require(script.Parent.Parent.ProfileStore)
local Sanctuary = require(script.Parent.Sanctuary)
local Release = require(script.Parent.ReleasePlan)
local Update = require(script.Parent.LiveUpdate)
local Alley = require(script.Parent.Alley)
local Park = require(script.Parent.Park)
local Hall = require(script.Parent.CupHall)
local Commerce = require(script.Parent.Commerce)
local SaveBarrier = require(script.Parent.SaveBarrier)
local Rankings = require(script.Parent.Rankings)
local Trading = require(script.Parent.Trading)
local Market = require(script.Parent.Market)
local WorldClock = require(ReplicatedStorage.Shared.WorldClock)
local remote = ReplicatedStorage:WaitForChild("SanctuaryRemote") :: RemoteEvent

-- Share the existing rarity table with the collection view once per server.
local templates = ReplicatedStorage:FindFirstChild("CatTemplates")
local coats = templates and templates:FindFirstChild("Coats")
if coats then
    for _, coat in coats:GetChildren() do
        coat:SetAttribute("IndexRarity", Sanctuary.breedRarity(coat.Name))
        coat:SetAttribute("IndexName", Sanctuary.breedName(coat.Name))
    end
end

local TICK_SECONDS = 5
local template = Sanctuary.newProfile()
local studio = RunService:IsStudio()
local useMock = studio and workspace:GetAttribute("UseStudioDataStore") ~= true
local storeName = if studio then "AlleyCatSanctuary_Studio_v1" else "AlleyCatSanctuary_v1"
local profiles = ProfileStore.New(storeName, template)
local store = if useMock then profiles.Mock else profiles
local random = Random.new()
local weatherRandom = Random.new()
local worldState = ReplicatedStorage:WaitForChild("WorldState")
local cycleStartedAt = os.time()
local weather: WorldClock.Weather = "Sunny"
local weatherEndsAt = cycleStartedAt + weatherRandom:NextInteger(600, 900)
local nextEventAt = cycleStartedAt + weatherRandom:NextInteger(1200, 1800)
local event, eventEndsAt = "", 0

local function rollContext(now: number): Sanctuary.RollContext
    return { weather = weather, night = WorldClock.phase(now - cycleStartedAt) == "Night", event = event }
end

worldState:SetAttribute("ActiveEvent", "")
worldState:SetAttribute("CycleStartedAt", cycleStartedAt)
worldState:SetAttribute("TimeOfDay", "Day")
worldState:SetAttribute("Weather", weather)
worldState:SetAttribute("WeatherEndsAt", weatherEndsAt)

type Session = {
    profile: typeof(assert(store:StartSessionAsync("", {}))),
    plot: Alley.Plot?,
    trading: boolean,
    ready: boolean?,
    incomeAt: number,
    offlineCoins: number,
    offlineSeconds: number,
    lastRequest: number,
    lastThrottleNotice: number,
    selectedBait: Sanctuary.Bait,
    playtest: { startedAt: number, marks: { [string]: boolean } }?,
}
local sessions: { [Player]: Session } = {}
local slots: { [number]: boolean } = {}

local function settleIncome(session: Session, now: number)
    if now > session.incomeAt then
        Sanctuary.advanceIncome(session.profile.Data, now - session.incomeAt, WorldClock.weatherMood(weather))
        session.incomeAt = now
        session.profile.Data.meta.settledAt = now
    end
end

local function updateWeather(now: number)
    while now >= weatherEndsAt do
        -- Close the previous weather interval before changing the Crew multiplier.
        for _, session in sessions do
            if session.profile:IsActive() then
                settleIncome(session, weatherEndsAt)
            end
        end
        weather = WorldClock.rollWeather(weatherRandom:NextInteger(1, 100))
        weatherEndsAt += weatherRandom:NextInteger(600, 900)
        worldState:SetAttribute("Weather", weather)
        worldState:SetAttribute("WeatherEndsAt", weatherEndsAt)
    end
end

local function settle(session: Session, now: number)
    updateWeather(now)
    settleIncome(session, now)
end

local function toast(player: Player, message: string)
    remote:FireClient(player, "Feedback", message)
end

local commerce = Commerce.start(function(player)
    local session = sessions[player]
    if session and not session.trading and not player:GetAttribute("UpdateMoving") and session.profile:IsActive() then return (session.profile :: any) :: SaveBarrier.Profile end
    return nil
end, toast, useMock)
local rankings = Rankings.start(useMock, storeName)

local function syncLures(session: Session)
    if session.plot then
        for slot,prompt in session.plot.lures do
            local lure = session.profile.Data.sanctuary.lureBowls[tostring(slot)]
            local bowl = prompt.Parent
            bowl:SetAttribute("LureDeadline",if lure then lure.readyAt else nil)
            bowl:SetAttribute("LureEnabled",slot <= Sanctuary.tier(session.profile.Data).bowls)
            bowl:SetAttribute("LureBreed",if lure and workspace:GetServerTimeNow() >= lure.readyAt then lure.result.breedId else nil)
            local ready = lure and workspace:GetServerTimeNow() >= lure.readyAt
            bowl:SetAttribute("LureScale",if ready then Sanctuary.catScale(lure.result.weight) else nil)
            bowl:SetAttribute("LureTrait",if ready then lure.result.trait else nil)
            bowl:SetAttribute("LureMutation",if ready then lure.result.mutation else nil)
            bowl:SetAttribute("LureWeight",if ready then lure.result.weight else nil)
            bowl:SetAttribute("LureRarity",if ready then Sanctuary.breedRarity(lure.result.breedId) else nil)
        end
    end
end

local function announceCatch(player: Player, cat: Sanctuary.Cat, newBreed: boolean)
    local rarity = Sanctuary.breedRarity(cat.breedId)
    local name = Sanctuary.breedName(cat.breedId)
    remote:FireClient(player, "CatCaught", {
        breed = cat.breedId, name = name, weight = cat.weight, newBreed = newBreed,
        trait = cat.trait, traitName = Sanctuary.traitName(cat.trait), mutation = cat.mutation, rarity = rarity,
    })
    if rarity >= 5 then
        remote:FireAllClients("RareCatCaught", {
            player = player.DisplayName, playerId = player.UserId, breed = name, rarity = rarity,
        })
    end
end

local function collectBowl(player: Player, data: Sanctuary.PlayerData, slot: number): (string, boolean)
    local lure = data.sanctuary.lureBowls[tostring(slot)]
    local newBreed = lure ~= nil and not data.catIndex.breeds[lure.result.breedId]
    local message, caught = Sanctuary.collectLure(data, workspace:GetServerTimeNow(), slot)
    if caught and lure then announceCatch(player, lure.result, newBreed) end
    return message, caught
end

local function status(player: Player, session: Session)
    syncLures(session)
    local data = session.profile.Data
    local rate, multiplier = Sanctuary.crewRate(data,WorldClock.weatherMood(weather))
    local fed = if data.sanctuary.foodSeconds>0 then 1 else .5
    local bowls = {}
    for slot = 1, Sanctuary.tier(data).bowls do
        local lure = data.sanctuary.lureBowls[tostring(slot)]
        table.insert(bowls, { readyAt = if lure then lure.readyAt else nil })
    end
    local decor = {}
    for id, item in Sanctuary.furniture do
        table.insert(decor, { name = item.name, coins = item.coins, scrap = item.scrap,
            mood = item.mood, owned = data.sanctuary.furniture[tostring(id)] == true })
    end
    remote:FireClient(player, "Status", {
        crewRate = rate * fed,
        crewMultiplier = multiplier * fed,
        furniture = decor,
        upgrades = Sanctuary.trainingOffers(data),
        shopIds = commerce.ids,
        shopMock = commerce.simulated,
        shopOwned = commerce.state(data),
        vip = Sanctuary.hasPass(data,"VIP"),
        collar = data.meta.goldCollar,
        collarPrice = Sanctuary.collarPrice,
        offlineCoins = session.offlineCoins,
        offlineSeconds = session.offlineSeconds,
        coins = data.currencies.pawCoins,
        catnip = data.currencies.goldenCatnip,
        sardines = data.inventory.bait.DriedSardine,
        mackerel = data.inventory.bait.FreshMackerel,
        salmon = data.inventory.bait.SmokedSalmon,
        tuna = data.inventory.bait.BluefinTuna or 0,
        koi = data.inventory.bait.GoldenKoi or 0,
        selectedBait = session.selectedBait,
        foodSeconds = data.sanctuary.foodSeconds,
        scrap = data.inventory.scrap,
        tier = data.sanctuary.tier,
        park = data.unlockedZones.CityPark,
        oldTown = data.unlockedZones.OldTown,
        pier = data.unlockedZones.FishermansPier,
        rooftops = data.unlockedZones.MansionRooftops,
        bowls = bowls,
        journey = Sanctuary.journey(data),
        crewCount = #data.sanctuaryCrew,
        upgradeCoins = Sanctuary.nextUpgrade(data) and Sanctuary.nextUpgrade(data).coins,
        upgradeScrap = Sanctuary.nextUpgrade(data) and Sanctuary.nextUpgrade(data).scrap,
        parkCoins = Sanctuary.parkCoins,
    })
end

local function snapshot(player: Player, session: Session, message: string?)
    for _, reward in Sanctuary.claimJourneyRewards(session.profile.Data) do
        remote:FireClient(player, "JourneyReward", reward)
    end
    status(player, session)
    local data = session.profile.Data
    local playtest = session.playtest
    if playtest then
        local milestones: { [string]: boolean } = {
            FirstCat = next(data.catIndex.breeds) ~= nil,
            FirstFullCrew = #data.sanctuaryCrew >= Sanctuary.tier(template).crew,
            UpgradeScrap = data.inventory.scrap >= Sanctuary.upgradeScrap,
            CityPark = data.unlockedZones.CityPark,
        }
        for name, reached in milestones do
            if reached and not playtest.marks[name] then
                playtest.marks[name] = true
                print(string.format("[Phase 2] %s %s %.1fs", player.Name, name, os.clock() - playtest.startedAt))
            end
        end
    end
    local cats = {}
    for uid, cat in data.cats do
        local team = if table.find(data.sanctuaryCrew, uid) then "Crew"
            elseif table.find(data.activeSquad, uid) then "Squad" else "Reserve"
        table.insert(cats, {
            baseRate = Sanctuary.catRate(cat),
            uid = uid,
            name = Sanctuary.breedName(cat.breedId),
            weight = cat.weight,
            trait = Sanctuary.traitName(cat.trait),
            mutation = cat.mutation,
            team = team,
            locked = cat.locked,
        })
    end
    local index = {}
    for breedId in data.catIndex.breeds do
        table.insert(index, Sanctuary.breedName(breedId))
    end
    table.sort(index)
    local variants, colossal = {}, {}
    for key in data.catIndex.mutations do
        local breed, mutation = string.match(key, "^([^|]+)|(.+)$")
        if breed and mutation then table.insert(variants, mutation .. " " .. Sanctuary.breedName(breed)) end
    end
    for breed in data.catIndex.colossal do table.insert(colossal, Sanctuary.breedName(breed)) end
    table.sort(variants)
    table.sort(colossal)
    remote:FireClient(player, "Roster", {
        cats = cats,
        index = index,
        discovery = Sanctuary.indexProgress(data), variants = variants, colossal = colossal,
        crewCount = #data.sanctuaryCrew,
        crewLimit = Sanctuary.tier(data).crew,
        squadCount = #data.activeSquad,
        squadLimit = Sanctuary.tier(data).squad,
        catLimit = Sanctuary.capacity(data),
        message = message,
    })
end

local function applySquadMovement(player: Player, data: Sanctuary.PlayerData)
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid then
        local title = Sanctuary.indexProgress(data).title
        local rec=data.meta.cup
        if rec and rec.rank>0 then title="Elite Tamer" end
        if rec and rec.best>=700 then title="★ Catch Pro"..(if title=="" then "" else " · "..title) end
        humanoid.DisplayName = if title ~= "" then player.DisplayName .. " · " .. title else player.DisplayName
        humanoid.WalkSpeed = Sanctuary.speed(data)
        humanoid.UseJumpPower = true
        humanoid.JumpPower = if Sanctuary.hasHighJumper(data) then 68 else 50
    end
end

local function showCats(player: Player, session: Session)
    local data = session.profile.Data
    local function visuals(team: { string })
        local members = {}
        for _, uid in team do
            local cat = data.cats[uid]
            if cat then
                table.insert(members, { id = cat.uid, breed = cat.breedId, scale = Sanctuary.catScale(cat.weight), trait = cat.trait, mutation = cat.mutation, collar = data.meta.goldCollar, halo = Sanctuary.wearing(data,"Halo") })
            end
        end
        return members
    end
    player:SetAttribute("TreasureSense", Sanctuary.hasTreasureSense(data))
    player:SetAttribute("CatVisuals", HttpService:JSONEncode({
        crew = visuals(data.sanctuaryCrew), squad = visuals(data.activeSquad),
    }))
    applySquadMovement(player, data)
    Hall.decorate(player,session.plot,data.meta.cup)
end

local function setDecorVisible(model: Model, visible: boolean)
    for _, part in model:GetDescendants() do
        if part:IsA("BasePart") then
            if part:GetAttribute("PlotVisibleTransparency") == nil then
                part:SetAttribute("PlotVisibleTransparency", part.Transparency)
                part:SetAttribute("PlotVisibleCollision", part.CanCollide)
            end
            part.Transparency = if visible then part:GetAttribute("PlotVisibleTransparency") :: number else 1
            part.CanCollide = visible and part:GetAttribute("PlotVisibleCollision") == true
        end
    end
end

local function showPlotLevel(plot: Alley.Plot, bowls: number, level: number?)
    for slot, lure in plot.lures do
        local enabled = slot <= bowls
        lure.Enabled = enabled
        local part = lure.Parent :: BasePart
        local visual = part:FindFirstChild("Visual")
        if visual and visual:IsA("Model") then
            setDecorVisible(visual, enabled)
        elseif slot > 1 then
            part.Transparency = if enabled then 0 else 1
            part.CanCollide = enabled
        end
    end
    local stage = level or 0
    setDecorVisible(plot.catTree, stage >= 3)
    setDecorVisible(plot.villaTrim, stage >= 4)
    setDecorVisible(plot.mansionTrim, stage >= 5)
end

local function updatePlot(session: Session)
    local data = session.profile.Data
    local tier = Sanctuary.tier(data)
    local plot = assert(session.plot)
    plot.food.ObjectText = string.format("Food Bowl · %d Paw Coins", tier.refill)
    local upgrade = Sanctuary.nextUpgrade(data)
    plot.upgrade.Enabled = upgrade ~= nil
    if upgrade then
        plot.upgrade.ObjectText = string.format("%s · %d coins + %d Scrap", upgrade.name, upgrade.coins, upgrade.scrap)
    end
    showPlotLevel(plot, tier.bowls, data.sanctuary.tier)
    local base = plot.shelter:GetAttribute("BaseColor")
    if not base then
        base = plot.shelter.Color
        plot.shelter:SetAttribute("BaseColor",base)
    end
    plot.shelter.Color = base
    if data.sanctuary.tier >= 5 then
        plot.shelter.Color = Color3.fromRGB(244, 232, 204)
        plot.shelter.Material = Enum.Material.Marble
    elseif data.sanctuary.tier >= 4 then
        plot.shelter.Color = Color3.fromRGB(232, 214, 186)
        plot.shelter.Material = Enum.Material.SmoothPlastic
    elseif data.sanctuary.tier >= 2 then
        plot.shelter.Color = Color3.fromRGB(165, 108, 67)
        plot.shelter.Material = Enum.Material.WoodPlanks
    end
    if Sanctuary.wearing(data,"RoseHouse") then plot.shelter.Color = Color3.fromRGB(255,142,174) end
    Alley.syncShelterStyle(plot)
end

commerce.changed = function(player)
    local session = sessions[player]
    if not session or not session.profile:IsActive() then return end
    if session.plot then updatePlot(session) end
    showCats(player,session)
    snapshot(player,session)
end

local function isNear(player: Player, prompt: ProximityPrompt): boolean
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local part = prompt.Parent
    return root ~= nil and root:IsA("BasePart") and humanoid ~= nil and humanoid.Health > 0
        and part ~= nil and part:IsA("BasePart") and (root.Position - part.Position).Magnitude <= prompt.MaxActivationDistance
end

local function active(player: Player): Session?
    local session = sessions[player]
    if session and session.profile:IsActive() and player.Parent == Players then
        return session
    end
    return nil
end

local function writable(player: Player): Session?
    local session = active(player)
    return if session and not session.trading and not player:GetAttribute("UpdateMoving") then session else nil
end

for _, plot in Alley.allPlots() do
    showPlotLevel(plot, 0)
    Alley.showFurniture(plot, {})
end

local dedicatedPlaza = Trading.isDedicatedPlaza()
local function getProfile(player: Player)
    local session = writable(player)
    if session then
        settle(session, os.time())
        return (session.profile :: any) :: SaveBarrier.Profile
    end
    return nil
end
local function setBusy(player: Player, busy: boolean)
    local session = sessions[player]
    if session then session.trading = busy end
end
local function publish(player: Player, message: string)
    local session = writable(player)
    if session and player.Parent == Players then
        showCats(player, session)
        snapshot(player, session, message)
    end
end
local trade = Trading.start(remote, useMock, storeName, getProfile, setBusy, publish)
local market = Market.start(remote, useMock, storeName, getProfile, setBusy, publish, trade.inProgress)

if dedicatedPlaza then
    workspace:WaitForChild("Alley District").Parent = game:GetService("ServerStorage")
end

local park = if dedicatedPlaza then nil else Park.start(remote, rollContext, function(player)
    local session = writable(player)
    if session then
        settle(session, os.time())
        return session.profile.Data
    end
    return nil
end, isNear, function(player)
    local session = writable(player)
    return if session then session.selectedBait else "DriedSardine"
end, function(player, message, changed)
    local session = writable(player)
    if session then
        if changed then
            showCats(player, session)
        end
        snapshot(player, session, message)
    end
end, announceCatch, function(player)
    return active(player) ~= nil
end)

local weekly=require(script.Parent.Weekly).start(remote,useMock,storeName,function(player)
    local session=sessions[player]
    return if session and session.profile:IsActive() then session.profile else nil
end,function(player)
    local session=sessions[player]
    if session then showCats(player,session) end
end,park)

Update.start(function(player: Player)
    local session=writable(player)
    if not session or not session.ready or market.busy(player) or trade.inProgress(player)
        or player:GetAttribute("InPawCup") or (park and park.busy(player)) then return nil end
    return session.profile
end,function(player: Player)
    settle(sessions[player],os.time())
end,trade.remove)

remote.OnServerEvent:Connect(function(player: Player, action: unknown, uid: unknown, destination: unknown)
    if action=="CupHold" then
        weekly.action(player,nil,action,uid,destination)
        return
    end
    local session = active(player)
    if not session or type(action) ~= "string" then
        return
    end
    if park and park.onAction(player, action, uid, destination) then
        return
    end
    session = writable(player)
    if not session then return end
    local receivedAt = os.clock()
    if receivedAt - session.lastRequest < 0.1 then
        if receivedAt - session.lastThrottleNotice >= 1 then
            session.lastThrottleNotice = receivedAt
            remote:FireClient(player, "Feedback", "Please wait a moment and try again.")
        end
        return
    end
    session.lastRequest = receivedAt
    if Update.draining() then
        toast(player,"Update in progress. Please wait.")
        return
    end
    if weekly.action(player,session.profile.Data,action,uid,destination) then return end
    if trade.onAction(player, action, uid, destination) then return end
    if market.onAction(player, action, uid, destination) then return end

    local now = os.time()
    local data = session.profile.Data
    local message: string?
    local changed = false
    if action == "SendSquad" and park then
        park.sendSquad(player, data, uid)
        return
    elseif action == "EquipBest" then
        settle(session, now)
        message, changed = Sanctuary.equipBest(data, WorldClock.weatherMood(weather))
    elseif action == "ClaimUpdate" then
        if not Update.live() or uid~=Release.version then return end
        if Release.claim(data,Release.version) then
            session.profile:Save()
            message=string.format("Update gift · +%d Paw Coins · +%d Scrap",Release.coins,Release.scrap)
        end
        player:SetAttribute("UpdateClaimed",Release.version)
    elseif action == "Sync" then
        settle(session, now)
    elseif action == "BuyTraining" and type(uid)=="string" then
        settle(session,now)
        message = Sanctuary.buyTraining(data,uid,destination)
        applySquadMovement(player,data)
    elseif action == "ShopPrompt" then
        commerce.prompt(player, uid)
    elseif action == "BuyFurniture" and type(uid) == "number" and uid % 1 == 0 and uid >= 1 and uid <= #Sanctuary.furniture then
        if session.plot then
            settle(session, now)
            message = Sanctuary.buyFurniture(data, uid)
            Alley.showFurniture(session.plot, data.sanctuary.furniture)
        end
    elseif action == "BuyCollar" then
        message = Sanctuary.buyCollar(data)
        showCats(player, session)
    elseif action == "Rankings" and type(uid) == "number" and (uid == 1 or uid == 2 or uid == 3) then
        remote:FireClient(player, "Rankings", { metric = uid, entries = rankings.get(uid) })
    elseif action == "DismissOffline" then
        session.offlineCoins = 0
        session.offlineSeconds = 0
    elseif action == "ClaimIndex" then
        message = Sanctuary.claimIndex(data)
        applySquadMovement(player, data)
    elseif action == "SelectBait" then
        if uid == "DriedSardine" or uid == "FreshMackerel" or uid == "SmokedSalmon" or uid == "BluefinTuna" or uid == "GoldenKoi" then
            local item = Sanctuary.bait[uid]
            if item.zone > Sanctuary.zone(data) then
                message = "Unlock its zone to select " .. item.name .. "."
            else
                session.selectedBait = uid
                status(player, session)
            end
        end
    elseif action == "Collect" and type(uid) == "number" and uid % 1 == 0 then
        local lure = session.plot and session.plot.lures[uid]
        if not lure or uid > Sanctuary.tier(data).bowls or not isNear(player, lure) then
            message = "Walk to your lure bowl to collect."
        else
            settle(session, now)
            message, changed = collectBowl(player, data, uid)
        end
    elseif type(uid) == "string" and #uid == 36 then
        if action == "Move" and type(destination) == "string" then
            settle(session, now)
            message, changed = Sanctuary.moveCat(data, uid, destination)
        elseif action == "Release" then
            message, changed = Sanctuary.releaseCat(data, uid)
        end
    end
    if changed then
        showCats(player, session)
    end
    if message or action == "Sync" then
        snapshot(player, session, message)
    end
end)

local function load(player: Player)
    if not useMock then
        while ProfileStore.DataStoreState == "NotReady" and player.Parent == Players do
            task.wait()
        end
        if player.Parent ~= Players then
            return
        end
        if ProfileStore.DataStoreState ~= "Access" then
            player:Kick("Your sanctuary could not access its data store. Please try again.")
            return
        end
    end

    local profile = store:StartSessionAsync(tostring(player.UserId), {
        Cancel = function()
            return player.Parent ~= Players
        end,
    })
    if not profile then
        if player.Parent == Players then
            player:Kick("Your sanctuary could not load. Please rejoin.")
        end
        return
    end
    if player.Parent ~= Players then
        profile:EndSession()
        return
    end
    if profile.Data.schemaVersion ~= 1 and profile.Data.schemaVersion ~= template.schemaVersion then
        profile:EndSession()
        player:Kick("This version cannot load your sanctuary.")
        return
    end

    profile:AddUserId(player.UserId)
    profile:Reconcile()
    Sanctuary.migrateProfile(profile.Data)
    Sanctuary.pruneMissingTeamCats(profile.Data)
    if not trade.recover((profile :: any) :: SaveBarrier.Profile) then
        profile:EndSession()
        if player.Parent == Players then player:Kick("Trade recovery could not reach storage. Please rejoin.") end
        return
    end
    if not market.recover((profile :: any) :: SaveBarrier.Profile) then
        profile:EndSession()
        if player.Parent == Players then player:Kick("Market recovery could not reach storage. Please rejoin.") end
        return
    end
    if player.Parent ~= Players or not profile:IsActive() then
        if profile:IsActive() then profile:EndSession() end
        return
    end
    for _, cat in profile.Data.cats do
        Sanctuary.recordCat(profile.Data, cat)
    end
    local joinedAt = os.time()
    if not commerce.load(player,profile.Data) then
        profile:EndSession()
        player:Kick("Roblox could not verify your passes. Please rejoin.")
        return
    end
    if player.Parent ~= Players or not profile:IsActive() then
        if profile:IsActive() then profile:EndSession() end
        return
    end
    local offlineCoins, offlineSeconds = Sanctuary.settleOffline(profile.Data, joinedAt)
    local slot = 1
    while slots[slot] do
        slot += 1
    end
    local plot = if dedicatedPlaza then nil else Alley.getPlot(slot)
    if not plot and not dedicatedPlaza then
        profile:EndSession()
        player:Kick("All sanctuary plots are occupied.")
        return
    end
    if plot then slots[slot] = true end
    local shelterColor = plot and plot.shelter.Color
    local shelterMaterial = plot and plot.shelter.Material
    local plotConnections: { RBXScriptConnection } = {}
    local session: Session = {
        profile = profile,
        plot = plot,
        trading = false,
        incomeAt = joinedAt,
        offlineCoins = offlineCoins,
        offlineSeconds = offlineSeconds,
        lastRequest = -math.huge,
        lastThrottleNotice = -math.huge,
        selectedBait = "DriedSardine",
        playtest = if studio and profile.SessionLoadCount == 1 then { startedAt = os.clock(), marks = {} } else nil,
    }
    sessions[player] = session
    weekly.join(player,profile.Data)
    player:SetAttribute("SanctuaryOrigin", if plot then plot.origin else nil)
    player:SetAttribute("SanctuaryCrewOrigin", if plot then plot.crewOrigin else nil)
    if profile.Data.meta.updateRewards and profile.Data.meta.updateRewards[Release.version] then
        player:SetAttribute("UpdateClaimed",Release.version)
    end
    if park then park.restore(player) end
    rankings.queue(player, profile.Data)
    profile.OnAfterSave:Connect(function(saved)
        if not saved.meta.pendingTrade and not saved.meta.purchase then rankings.queue(player, saved) end
    end)

    local function spawnAtPlot()
        if active(player) ~= session or player.Parent ~= Players then
            return
        end
        local loaded, err = pcall(function()
            player:LoadCharacterAsync()
        end)
        if not loaded and active(player) == session and player.Parent == Players then
            warn("Could not load sanctuary character:", err)
            player:Kick("Your character could not load. Please rejoin.")
        end
    end

    if plot then plot.spawn.Enabled = true end
    player.RespawnLocation = if plot then plot.spawn else trade.spawn
    -- Avatar appearance loading can replace the initial Head after CharacterAdded.
    local appearanceLoaded = player.CharacterAppearanceLoaded:Connect(function(character)
        if player.Character==character and sessions[player]==session then
            Hall.decorate(player,plot,profile.Data.meta.cup)
        end
    end)
    local characterAdded = player.CharacterAdded:Connect(function(character)
        local humanoid = character:WaitForChild("Humanoid", 10)
        if humanoid and humanoid:IsA("Humanoid") then
            applySquadMovement(player, profile.Data)
            Hall.decorate(player,plot,profile.Data.meta.cup)
            if humanoid.Health <= 0 then
                task.delay(Players.RespawnTime, spawnAtPlot)
            else
                humanoid.Died:Once(function()
                    task.delay(Players.RespawnTime, spawnAtPlot)
                end)
            end
        end
    end)

    profile.OnSessionEnd:Connect(function()
        appearanceLoaded:Disconnect()
        characterAdded:Disconnect()
        if park then park.remove(player) end
        trade.remove(player)
        market.remove(player)
        commerce.remove(player)
        weekly.remove(player)
        player:SetAttribute("CatVisuals", nil)
        player:SetAttribute("TreasureSense", nil)
        player:SetAttribute("SanctuaryOrigin", nil)
        player:SetAttribute("SanctuaryCrewOrigin", nil)
        sessions[player] = nil
        for _, connection in plotConnections do
            connection:Disconnect()
        end
        if plot then
            plot.upgrade.Enabled = false
            plot.cardboard.Enabled = false
            plot.food.Enabled = false
            local awards=plot.model:FindFirstChild("Cup Awards")
            if awards then awards:Destroy() end
            showPlotLevel(plot, 0)
            plot.spawn.Enabled = false
            local decor = plot.model:FindFirstChild("Purchased Furnishings")
            if decor then decor:Destroy() end
            plot.shelter.Color = assert(shelterColor)
            plot.shelter.Material = assert(shelterMaterial)
            Alley.syncShelterStyle(plot)
            Alley.showFurniture(plot, {})
            slots[slot] = nil
        end
        if player.Parent == Players then
            player:Kick("Your sanctuary session ended. Please rejoin.")
        end
    end)

    local function connect(prompt: ProximityPrompt, action: (Sanctuary.PlayerData) -> string)
        prompt.Enabled = true
        local connection = prompt.Triggered:Connect(function(requester)
            if requester ~= player or Update.draining() or writable(player) ~= session or not isNear(player, prompt) then
                return
            end
            settle(session, os.time())
            local message = action(profile.Data)
            showCats(player, session)
            snapshot(player, session, message)
        end)
        table.insert(plotConnections, connection)
    end

    if plot then
        for bowlSlot, prompt in plot.lures do
            connect(prompt, function(data)
                if data.sanctuary.lureBowls[tostring(bowlSlot)] then
                    return collectBowl(player, data, bowlSlot)
                end
                local context = rollContext(os.time())
                context.luck = Sanctuary.indexProgress(data).luck
                local message = Sanctuary.placeLure(data, workspace:GetServerTimeNow(), HttpService:GenerateGUID(false), function(min, max)
                    return random:NextInteger(min, max)
                end, bowlSlot, session.selectedBait, true, context)
                return message
            end)
        end
        connect(plot.upgrade, function(data)
            local message = Sanctuary.upgrade(data)
            updatePlot(session)
            return message
        end)
        connect(plot.cardboard, Sanctuary.searchCardboard)
        connect(plot.food, Sanctuary.refillFood)

        updatePlot(session)
        Alley.showFurniture(plot, profile.Data.sanctuary.furniture)
    end
    showCats(player, session)
    snapshot(player, session)
    spawnAtPlot()
    market.join(player, (profile :: any) :: SaveBarrier.Profile)
    session.ready=true
end

Players.PlayerRemoving:Connect(function(player)
    local session = sessions[player]
    if session and session.profile:IsActive() then
        local playtest = session.playtest
        if playtest and not playtest.marks.CityPark then
            print(string.format("[Phase 2] %s left before City Park %.1fs", player.Name, os.clock() - playtest.startedAt))
        end
        settle(session, os.time())
        session.profile:EndSession()
    end
end)

Players.PlayerAdded:Connect(load)
for _, player in Players:GetPlayers() do
    task.spawn(load, player)
end

task.spawn(function()
    local forced=false
    while not ProfileStore.IsClosing do
        task.wait(.25)
        local now=os.time()
        local special,ends=Update.event(now)
        if special then
            forced=true
            event,eventEndsAt=special,ends
        elseif forced or (event ~= "" and now >= eventEndsAt) then
            forced=false
            event = ""
            eventEndsAt=0
            nextEventAt = now + weatherRandom:NextInteger(1200, 1800) - 300
        elseif event == "" and now >= nextEventAt then
            event = WorldClock.eventFor(weatherRandom:NextInteger(1, 2))
            eventEndsAt = now + 300
        end
        worldState:SetAttribute("EventEndsAt",eventEndsAt)
        worldState:SetAttribute("ActiveEvent",event)
    end
end)

task.spawn(function()
    while not ProfileStore.IsClosing do
        task.wait(TICK_SECONDS)
        local now = os.time()
        updateWeather(now)
        worldState:SetAttribute("TimeOfDay", WorldClock.phase(now - cycleStartedAt))
        for player, session in sessions do
            if writable(player)==session then
                settleIncome(session, now)
                if Sanctuary.tryMidasDrop(session.profile.Data, now, function(min, max) return random:NextInteger(min, max) end) then
                    remote:FireClient(player, "Feedback", "Midas Paw found 1 Golden Catnip!")
                end
                if session.plot and Sanctuary.hasPass(session.profile.Data,"AutoCollect") then
                    local lastMessage
                    for slot = 1, Sanctuary.tier(session.profile.Data).bowls do
                        local message, caught = collectBowl(player, session.profile.Data, slot)
                        if caught then lastMessage = message end
                    end
                    if lastMessage then
                        showCats(player, session)
                        snapshot(player, session, lastMessage)
                    end
                end
                rankings.tick(player, session.profile.Data)
                status(player, session)
            end
        end
    end
end)


task.spawn(function()
    while not ProfileStore.IsClosing do
        task.wait(.25)
        for _,session in sessions do
            if session.plot and session.profile:IsActive() then syncLures(session) end
        end
    end
end)
