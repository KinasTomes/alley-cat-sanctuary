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

type Fishing = { kind: "Fishing", id: string, prompt: ProximityPrompt, run: Activities.Fishing }
type Taming = { kind: "Taming", id: string, prompt: ProximityPrompt, run: Activities.Taming, cat: Sanctuary.Cat }
type Activity = Fishing | Taming
type Wild = {
    cat: Sanctuary.Cat,
    model: Model,
    ends: number,
    claimed: { [number]: boolean },
}

function Park.start(
    maxPlayers: number,
    remote: RemoteEvent,
    getData: (Player) -> Sanctuary.PlayerData?,
    isNear: (Player, ProximityPrompt) -> boolean,
    publish: (Player, string, boolean?) -> ()
)
    local city = Alley.makeCity(maxPlayers)
    city.enter.ObjectText = string.format("City Park · Level 2 + %d coins to unlock", Sanctuary.parkCoins)
    local random = Random.new()
    local activities: { [Player]: Activity } = {}
    local castAt: { [Player]: number } = {}
    local scrapsAt: { [Player]: { [ProximityPrompt]: number } } = {}
    local searchStarted: { [Player]: { [ProximityPrompt]: number } } = {}
    local wild: Wild? = nil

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

    local function shop(prompt: ProximityPrompt, kind: Sanctuary.Bait)
        local item = Sanctuary.bait[kind]
        prompt.ObjectText = string.format("Bait Stall · %d Paw Coins", item.price)
        connect(prompt, function(player, data)
            publish(player, Sanctuary.buyBait(data, kind, os.time()))
        end)
    end
    shop(city.shopDried, "DriedSardine")
    shop(city.shopMackerel, "FreshMackerel")

    for _, prompt in city.scraps do
        prompt.PromptButtonHoldBegan:Connect(function(player)
            if not isNear(player, prompt) or not getData(player) then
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
            if not began or now - began < prompt.HoldDuration - 0.1 then
                return
            end
            local picked = scrapsAt[player] or {}
            local untilRestock = (picked[prompt] or -math.huge) + SCRAP_COOLDOWN - now
            if untilRestock > 0 then
                tell(player, string.format("This crate restocks in %ds.", math.ceil(untilRestock)))
                return
            end
            picked[prompt] = now
            scrapsAt[player] = picked
            data.inventory.scrap += 1
            publish(player, "Found one Scrap.")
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
        activities[player] = { kind = "Fishing", id = id, prompt = city.fish, run = run }
        remote:FireClient(player, "FishStart", {
            id = id, starts = run.starts, ends = run.ends, target = run.target, window = run.window,
        })
    end)

    local function spawnWild(now: number)
        if wild then
            wild.model:Destroy()
        end
        local cat = Sanctuary.rollCat(2, "wild", HttpService:GenerateGUID(false), function(min, max)
            return random:NextInteger(min, max)
        end)
        local model = CatModel.create(cat.breedId, Sanctuary.catScale(cat.weight))
        local spot = city.wildSpots[random:NextInteger(1, #city.wildSpots)]
        model:SetAttribute("WildId", cat.uid)
        model:PivotTo(CFrame.new(spot))
        local prompt = Alley.wildPrompt(model, spot)
        prompt.ObjectText = Sanctuary.breedName(cat.breedId)
        CollectionService:AddTag(model, "WildCat")
        model.Parent = city.root
        local encounter: Wild = { cat = cat, model = model, ends = now + random:NextInteger(180, 300), claimed = {} }
        wild = encounter
        connect(prompt, function(player, data)
            local startedAt = time()
            if wild ~= encounter or startedAt >= encounter.ends or not data.unlockedZones.CityPark or activities[player] then
                return
            end
            local run = Activities.taming(startedAt + START_DELAY, random:NextNumber(0, 2 * math.pi),
                Sanctuary.isUncommon(cat.breedId), cat.weight)
            if run.ends > encounter.ends then
                tell(player, "This cat is leaving. Look for the next one.")
                return
            end
            local accepted, message = Sanctuary.offerWildBait(data, encounter.claimed, player.UserId)
            if not accepted then
                if message then
                    tell(player, message)
                end
                return
            end
            player:SetAttribute("ClaimedWildId", cat.uid)
            local id = HttpService:GenerateGUID(false)
            activities[player] = { kind = "Taming", id = id, prompt = prompt, run = run, cat = cat }
            publish(player, "One Fresh Mackerel offered.")
            remote:FireClient(player, "TameStart", {
                id = id, starts = run.starts, ends = run.ends, breed = Sanctuary.breedName(cat.breedId),
                width = Activities.zoneHalfWidth * 2,
            })
        end)
    end
    spawnWild(time())

    local function onAction(player: Player, action: string, id: unknown, value: unknown): boolean
        if action ~= "FishTap" and action ~= "TameHold" then
            return false
        end
        local activity = activities[player]
        if not activity or activity.id ~= id then
            return true
        end
        local data = getData(player)
        if not data or not data.unlockedZones.CityPark or not isNear(player, activity.prompt) then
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
                elseif not data.unlockedZones.CityPark or not isNear(player, activity.prompt) then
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
            if wild and now >= wild.ends then
                spawnWild(now)
            end
        end
    end)

    return {
        onAction = onAction,
        restore = function(player: Player)
            if wild and wild.claimed[player.UserId] then
                player:SetAttribute("ClaimedWildId", wild.cat.uid)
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
