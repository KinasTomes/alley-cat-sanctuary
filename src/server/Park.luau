--!strict

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Activities = require(script.Parent.Activities)
local Alley = require(script.Parent.Alley)
local Sanctuary = require(script.Parent.Sanctuary)
local CatModel = require(ReplicatedStorage.Shared.CatModel)

local Park = {}
local SCRAP_COOLDOWN = 10
local CAST_COOLDOWN = 10
local START_DELAY = 0.5

type Fishing = { kind: "Fishing", zone: number, id: string, prompt: ProximityPrompt, run: Activities.Fishing }
type Taming = { kind: "Taming", zone: number, id: string, prompt: ProximityPrompt, run: Activities.Taming, cat: Sanctuary.Cat }
type Activity = Fishing | Taming
type Wild = {
    cat: Sanctuary.Cat,
    model: Model,
    ends: number,
    claimed: { [number]: boolean },
}

function Park.start(
    remote: RemoteEvent,
    getData: (Player) -> Sanctuary.PlayerData?,
    isNear: (Player, ProximityPrompt) -> boolean,
    selectedBait: (Player) -> Sanctuary.Bait,
    publish: (Player, string, boolean?) -> ()
)
    local city = Alley.getCity()
    city.enter.ObjectText = string.format("City Park · Level 2 + %d coins to unlock", Sanctuary.parkCoins)
    city.enterTown.ObjectText = string.format("Old Town · %d coins + %d breeds", Sanctuary.oldTownCoins, Sanctuary.oldTownBreeds)
    local random = Random.new()
    local activities: { [Player]: Activity } = {}
    local castAt: { [Player]: number } = {}
    local scrapsAt: { [Player]: { [ProximityPrompt]: number } } = {}
    local searchStarted: { [Player]: { [ProximityPrompt]: number } } = {}
    local wild: { [number]: Wild } = {}

    local function time(): number
        return workspace:GetServerTimeNow()
    end

    local function tell(player: Player, message: string)
        remote:FireClient(player, "Feedback", message)
    end

    local function finish(player: Player, message: string, changed: boolean?)
        activities[player] = nil
        remote:FireClient(player, "ActivityEnd", message)
        publish(player, message, changed)
    end

    local function connect(prompt: ProximityPrompt, run: (Player, Sanctuary.PlayerData) -> ())
        prompt.Triggered:Connect(function(player)
            if not isNear(player, prompt) then
                return
            end
            local data = getData(player)
            if data then
                run(player, data)
            end
        end)
    end

    connect(city.enter, function(player, data)
        local message, open = Sanctuary.unlockPark(data)
        if open and player.Character then
            player.Character:PivotTo(city.parkEntry)
        end
        publish(player, message)
    end)
    connect(city.exit, function(player)
        if player.Character then
            player.Character:PivotTo(city.alleyEntry)
        end
    end)

    connect(city.enterTown, function(player, data)
        local message, open = Sanctuary.unlockOldTown(data)
        if open and player.Character then
            player.Character:PivotTo(city.townEntry)
        end
        publish(player, message)
    end)
    connect(city.exitTown, function(player, data)
        if data.unlockedZones.OldTown and player.Character then
            player.Character:PivotTo(city.townReturn)
        end
    end)

    local function shop(prompt: ProximityPrompt, kind: Sanctuary.Bait)
        local item = Sanctuary.bait[kind]
        prompt.ObjectText = string.format("%s · %d Paw Coins", prompt.ObjectText, item.price)
        connect(prompt, function(player, data)
            publish(player, Sanctuary.buyBait(data, kind, os.time()))
        end)
    end
    shop(city.shopDried, "DriedSardine")
    shop(city.shopMackerel, "FreshMackerel")

    shop(city.shopSalmon, "SmokedSalmon")

    local sources = city.scraps
    table.insert(sources, city.chest)
    for _, prompt in sources do
        prompt.PromptButtonHoldBegan:Connect(function(player)
            local data = getData(player)
            if not isNear(player, prompt) or not data or (prompt == city.chest and not data.unlockedZones.OldTown) then
                return
            end
            local started = searchStarted[player] or {}
            started[prompt] = time()
            searchStarted[player] = started
        end)
        connect(prompt, function(player, data)
            local started = searchStarted[player]
            local began = started and started[prompt]
            if started then
                started[prompt] = nil
            end
            local now = time()
            if not began or now - began < prompt.HoldDuration - 0.1
                or (prompt == city.chest and not data.unlockedZones.OldTown) then
                return
            end
            local picked = scrapsAt[player] or {}
            local untilRestock = (picked[prompt] or -math.huge) + SCRAP_COOLDOWN - now
            if untilRestock > 0 then
                tell(player, string.format("Search again in %ds.", math.ceil(untilRestock)))
                return
            end
            picked[prompt] = now
            scrapsAt[player] = picked
            local amount = if prompt == city.chest then 3 else 1
            data.inventory.scrap += amount
            publish(player, if prompt == city.chest then "Found 3 Scrap in the hidden chest." else "Found one Scrap.")
        end)
    end

    connect(city.fish, function(player, data)
        if not data.unlockedZones.CityPark or activities[player] then
            return
        end
        local now = time()
        local remaining = (castAt[player] or -math.huge) + CAST_COOLDOWN - now
        if remaining > 0 then
            tell(player, string.format("You can cast again in %ds.", math.ceil(remaining)))
            return
        end
        castAt[player] = now
        local run = Activities.fishing(now + START_DELAY, random:NextNumber(0.65, 1.35))
        local id = HttpService:GenerateGUID(false)
        activities[player] = { kind = "Fishing", zone = 2, id = id, prompt = city.fish, run = run }
        remote:FireClient(player, "FishStart", {
            id = id, starts = run.starts, ends = run.ends, target = run.target, window = run.window,
        })
    end)

    local function spawnWild(zone: number, now: number)
        local area = city.wildZones[zone]
        local previous = wild[zone]
        if previous then
            previous.model:Destroy()
        end
        local cat = Sanctuary.rollCat(zone, "wild", HttpService:GenerateGUID(false), function(min, max)
            return random:NextInteger(min, max)
        end)
        local model = CatModel.create(cat.breedId, Sanctuary.catScale(cat.weight))
        local spot = area.spots[random:NextInteger(1, #area.spots)]
        model:SetAttribute("WildId", cat.uid)
        model:SetAttribute("WildZone", zone)
        model:PivotTo(spot.CFrame)
        local prompt = Alley.wildPrompt(model, spot)
        prompt.ObjectText = Sanctuary.breedName(cat.breedId)
        CollectionService:AddTag(model, "WildCat")
        model.Parent = area.root
        local encounter: Wild = { cat = cat, model = model, ends = now + random:NextInteger(180, 300), claimed = {} }
        wild[zone] = encounter
        connect(prompt, function(player, data)
            local startedAt = time()
            if wild[zone] ~= encounter or startedAt >= encounter.ends or Sanctuary.zone(data) < zone or activities[player] then
                return
            end
            local rarity = if Sanctuary.isRare(cat.breedId) then 3 elseif Sanctuary.isUncommon(cat.breedId) then 2 else 1
            local run = Activities.taming(startedAt + START_DELAY, random:NextNumber(0, 2 * math.pi), rarity, cat.weight)
            if run.ends > encounter.ends then
                tell(player, "This cat is leaving. Look for the next one.")
                return
            end
            local accepted, message, bait = Sanctuary.offerWildBait(data, encounter.claimed, player.UserId, zone, selectedBait(player))
            if not accepted then
                if message then
                    tell(player, message)
                end
                return
            end
            local baitItem = Sanctuary.bait[assert(bait)]
            local baitBonus = math.max(0, baitItem.zone - zone) * 0.04
            run.halfWidth += baitBonus
            player:SetAttribute("ClaimedWildId" .. zone, cat.uid)
            local id = HttpService:GenerateGUID(false)
            activities[player] = { kind = "Taming", zone = zone, id = id, prompt = prompt, run = run, cat = cat }
            publish(player, "One " .. baitItem.name .. " offered.")
            remote:FireClient(player, "TameStart", {
                id = id, starts = run.starts, ends = run.ends, breed = Sanctuary.breedName(cat.breedId),
                width = run.halfWidth * 2,
            })
        end)
    end
    for zone in city.wildZones do
        spawnWild(zone, time())
    end

    local function onAction(player: Player, action: string, id: unknown, value: unknown): boolean
        if action ~= "FishTap" and action ~= "TameHold" then
            return false
        end
        local activity = activities[player]
        if not activity or activity.id ~= id then
            return true
        end
        local data = getData(player)
        if not data or Sanctuary.zone(data) < activity.zone or not isNear(player, activity.prompt) then
            return true
        end
        local now = time()
        if action == "FishTap" and activity.kind == "Fishing" and now >= activity.run.starts then
            if Activities.hitFish(activity.run, now) then
                data.inventory.bait.FreshMackerel += 1
                finish(player, "Caught one Fresh Mackerel.")
            else
                finish(player, "The fish got away.")
            end
        elseif action == "TameHold" and activity.kind == "Taming" and type(value) == "boolean"
            and activity.run.held ~= value and now < activity.run.ends
        then
            Activities.advance(activity.run, now)
            activity.run.held = value
        end
        return true
    end

    task.spawn(function()
        while city.root.Parent do
            task.wait(0.1)
            local now = time()
            for player, activity in activities do
                local data = getData(player)
                if not data then
                    activities[player] = nil
                elseif Sanctuary.zone(data) < activity.zone or not isNear(player, activity.prompt) then
                    finish(player, "You left the activity.")
                elseif activity.kind == "Fishing" then
                    if now > activity.run.ends then
                        finish(player, "The fish got away.")
                    end
                else
                    local run = activity.run
                    Activities.advance(run, now)
                    local progress = Activities.progress(run)
                    if now >= run.ends then
                        if progress >= 1 then
                            local adopted = table.clone(activity.cat)
                            adopted.uid = HttpService:GenerateGUID(false)
                            local message, changed = Sanctuary.adoptCat(data, adopted, now)
                            finish(player, message, changed)
                        else
                            data.inventory.scrap += 1
                            finish(player, "The cat wandered off. You found one Scrap.")
                        end
                    else
                        remote:FireClient(player, "TameProgress", {
                            zone = run.zone, target = Activities.target(run, math.max(0, now - run.starts)), bond = progress,
                        })
                    end
                end
            end
            for zone, encounter in wild do
                if now >= encounter.ends then
                    spawnWild(zone, now)
                end
            end
        end
    end)

    return {
        onAction = onAction,
        restore = function(player: Player)
            for zone, encounter in wild do
                if encounter.claimed[player.UserId] then
                    player:SetAttribute("ClaimedWildId" .. zone, encounter.cat.uid)
                end
            end
        end,
        remove = function(player: Player)
            activities[player] = nil
            castAt[player] = nil
            scrapsAt[player] = nil
            searchStarted[player] = nil
        end,
    }
end

return Park
