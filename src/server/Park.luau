--!strict

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Activities = require(script.Parent.Activities)
local Alley = require(script.Parent.Alley)
local Sanctuary = require(script.Parent.Sanctuary)
local CatModel = require(ReplicatedStorage.Shared.CatModel)
local WorldClock = require(ReplicatedStorage.Shared.WorldClock)

local Park = {}
local Update = require(script.Parent.LiveUpdate)
local Scavenging = require(script.Parent.Scavenging)
local CAST_COOLDOWN = 10
local START_DELAY = 0.5

type Fishing = { kind: "Fishing", zone: number, id: string, prompt: ProximityPrompt, run: Activities.Fishing, hit: boolean? }
type Taming = { kind: "Taming", zone: number, id: string, prompt: ProximityPrompt, run: Activities.Taming, cat: Sanctuary.Cat }
type Activity = Fishing | Taming
type Wild = {
    index: number,
    cat: Sanctuary.Cat,
    model: Model,
    ends: number,
    claimed: { [number]: boolean },
}

function Park.start(
    remote: RemoteEvent,
    world: (number) -> Sanctuary.RollContext,
    getData: (Player) -> Sanctuary.PlayerData?,
    isNear: (Player, ProximityPrompt) -> boolean,
    selectedBait: (Player) -> Sanctuary.Bait,
    publish: (Player, string, boolean?) -> (),
    announceCatch: (Player, Sanctuary.Cat, boolean) -> (),
    isSessionActive: (Player) -> boolean
)
    local city = Alley.getCity()
    city.enter.ObjectText = string.format("City Park · Level 2 + %d coins to unlock", Sanctuary.parkCoins)
    city.enterTown.ObjectText = string.format("Old Town · %d coins + %d breeds", Sanctuary.oldTownCoins, Sanctuary.oldTownBreeds)
    city.enterPier.ObjectText = string.format("Fisherman's Pier · Level 4 + %d coins", Sanctuary.pierCoins)
    city.enterRooftops.ObjectText = string.format("Mansion Rooftops · %d coins + High Jumper", Sanctuary.rooftopsCoins)
    local random = Random.new()
    local activities: { [Player]: Activity } = {}
    local castAt: { [Player]: number } = {}
    local searchStarted: { [Player]: { [ProximityPrompt]: number } } = {}
    local wild: { [number]: {Wild} } = {}
    local eventParts = Instance.new("Folder")
    eventParts.Name = "Event Scenery"
    eventParts.Parent = city.root
    local shownEvent = ""
    local scheduledRefresh: { [number]: boolean } = {}

    local function time(): number
        return workspace:GetServerTimeNow()
    end

    local function tell(player: Player, message: string)
        remote:FireClient(player, "Feedback", message)
    end

    local function finish(player: Player, message: string, changed: boolean?)
        activities[player] = nil
        if player.Parent == Players then
            remote:FireClient(player, "ActivityEnd", message)
            publish(player, message, changed)
        end
    end

    local function connect(prompt: ProximityPrompt, run: (Player, Sanctuary.PlayerData) -> ())
        prompt.Triggered:Connect(function(player)
            if Update.draining() then return end
            if player:GetAttribute("InPawCup") or not prompt.Enabled or not isNear(player, prompt) then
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
            message ..= " Look for a light column. Offer Fresh Mackerel there."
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

    connect(city.enterPier, function(player, data)
        local message, open = Sanctuary.unlockPier(data)
        if open and player.Character then
            player.Character:PivotTo(city.pierEntry)
        end
        publish(player, message)
    end)
    connect(city.exitPier, function(player, data)
        if data.unlockedZones.FishermansPier and player.Character then
            player.Character:PivotTo(city.townEntry)
        end
    end)

    connect(city.enterRooftops, function(player, data)
        local message, open = Sanctuary.unlockRooftops(data)
        if open and player.Character then
            player.Character:PivotTo(city.rooftopsEntry)
        end
        publish(player, message)
    end)
    connect(city.exitRooftops, function(player, data)
        if data.unlockedZones.MansionRooftops and player.Character then
            player.Character:PivotTo(city.pierEntry)
        end
    end)

    local function shop(prompt: ProximityPrompt, kind: Sanctuary.Bait)
        local item = Sanctuary.bait[kind]
        prompt.ObjectText = string.format("%s · %d Paw Coins", prompt.ObjectText, item.price)
        connect(prompt, function(player, data)
            if kind == "GoldenKoi" and not WorldClock.merchantOpen(os.time()) then
                tell(player, "The merchant opens for the first 10 minutes of each UTC hour.")
                return
            end
            publish(player, Sanctuary.buyBait(data, kind, os.time()))
        end)
    end
    shop(city.shopDried, "DriedSardine")
    shop(city.shopMackerel, "FreshMackerel")
    shop(city.shopSalmon, "SmokedSalmon")
    shop(city.shopTuna, "BluefinTuna")
    shop(city.shopKoi, "GoldenKoi")

    local sites = Scavenging.install(city.root, city.scraps, city.chest)
    local jobs: {[Player]: ProximityPrompt} = {}
    local discover: (number, BasePart) -> boolean
    local function canSearch(player: Player, prompt: ProximityPrompt, character: Model): boolean
        local part = prompt.Parent
        local root = character:FindFirstChild("HumanoidRootPart")
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if not part or not part:IsA("BasePart") or not root or not root:IsA("BasePart")
            or not humanoid or humanoid.Health<=0 or player.Character~=character then return false end
        local distance = root.Position - part.Position
        return distance.Magnitude<=26 and math.abs(distance.Y)<=8 and prompt.Enabled
            and not Update.draining() and not activities[player] and not player:GetAttribute("InPawCup")
            and (player:GetAttribute(prompt:GetAttribute("RestockKey")) or 0)<=time()
    end

    local function sendSquad(player: Player, data: Sanctuary.PlayerData, target: unknown)
        if typeof(target)~="Instance" or not target:IsA("ProximityPrompt") or jobs[player] then return end
        local prompt = target
        local zone = sites[prompt]
        local character = player.Character
        if not zone or not character or Sanctuary.zone(data)<zone or not canSearch(player,prompt,character) then return end
        local duration = Sanctuary.searchDuration(data)
        if not duration then tell(player,"Move a cat to Squad in Cats first.") return end
        local team = table.concat(data.activeSquad,",")
        local key = prompt:GetAttribute("RestockKey")
        jobs[player]=prompt
        player:SetAttribute("DigUntil",time()+duration)
        player:SetAttribute("DigTarget",(prompt.Parent :: BasePart).Position)
        task.delay(duration,function()
            if jobs[player]~=prompt then return end
            jobs[player]=nil
            player:SetAttribute("DigTarget",nil)
            player:SetAttribute("DigUntil",nil)
            local current = getData(player)
            if not current or current~=data or not canSearch(player,prompt,character)
                or Sanctuary.zone(current)<zone or table.concat(current.activeSquad,",")~=team then
                if player.Parent==Players then tell(player,"Search cancelled. Stay nearby with your Squad.") end
                return
            end
            local amount, bonus, delay, coins = Sanctuary.squadSearch(current,zone,prompt==city.chest,
                prompt:GetAttribute("SmallCache")==true,function(lo,hi) return random:NextInteger(lo,hi) end)
            player:SetAttribute(key,time()+delay)
            remote:FireClient(player,"ScrapFound",prompt)
            local found = zone>=2 and random:NextInteger(1,100)<=8 and discover(zone,prompt.Parent :: BasePart)
            publish(player,string.format("Squad found +%d Scrap  •  +%d coins",amount,coins)
                ..(if bonus then "  •  +1 "..Sanctuary.bait[bonus].name else "")
                ..(if found then "  •  Wild cat nearby!" else ""))
        end)
    end

    for prompt, zone in sites do
        local key = prompt:GetAttribute("RestockKey")
        prompt.PromptButtonHoldBegan:Connect(function(player)
            local data = getData(player)
            if not isNear(player, prompt) or not data or Sanctuary.zone(data) < zone
                or (player:GetAttribute(key) or 0) > time() then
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
                or now - began > prompt.HoldDuration + 2 or Sanctuary.zone(data) < zone then
                return
            end
            if jobs[player]==prompt or (player:GetAttribute(key) or 0) > now then return end
            local amount, bonus, delay = Sanctuary.scavenge(data, zone, prompt==city.chest,
                prompt:GetAttribute("SmallCache")==true, function(lo,hi) return random:NextInteger(lo,hi) end)
            player:SetAttribute(key, now + delay)
            remote:FireClient(player,"ScrapFound",prompt)
            publish(player, "+"..amount.." Scrap"..(if bonus then "  •  +1 "..Sanctuary.bait[bonus].name else ""))
        end)
    end

    local function connectFishing(prompt: ProximityPrompt, reqZone: number)
        connect(prompt, function(player, data)
            if Sanctuary.zone(data) < reqZone or activities[player] then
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
            activities[player] = { kind = "Fishing", zone = reqZone, id = id, prompt = prompt, run = run }
            remote:FireClient(player, "FishStart", {
                id = id, starts = run.starts, ends = run.ends, target = run.target, window = run.window,
            })
        end)
    end
    connectFishing(city.fish, 2)
    connectFishing(city.pierFish, 4)

    local ground = RaycastParams.new()
    ground.FilterType = Enum.RaycastFilterType.Include
    ground.FilterDescendantsInstances = {city.root:FindFirstChild("Approved Zones") or city.root}
    ground.RespectCanCollide = true

    local function spawnWild(zone: number, slot: number, now: number, cacheFloor: Vector3?)
        local key = zone .. "_" .. slot
        local area = city.wildZones[zone]
        local pack = wild[zone]
        local previous = pack[slot]
        -- Start randomly, then maximize distance to the nearest active den.
        local spill = zone == 4 and shownEvent == "FishTruckSpill"
        local index = if previous then previous.index else slot
        if cacheFloor then
            index = 1 -- Reuse only the zone's prompt template.
        elseif spill and slot <= 2 then
            index = slot
        elseif #pack == 0 then
            index = random:NextInteger(1, #area.spots)
        else
            local best = 0
            for i, candidate in area.spots do
                if previous and previous.index == i then continue end
                local score = math.huge
                for other, active in pack do
                    if other ~= slot and other ~= 0 then
                        score = math.min(score, (candidate.Position - area.spots[active.index].Position).Magnitude)
                    end
                end
                if score > best then best, index = score, i end
            end
        end
        if previous then
            previous.model:Destroy()
        end
        local cat = Sanctuary.rollCat(zone, "wild", HttpService:GenerateGUID(false), function(min, max)
            return random:NextInteger(min, max)
        end, true, world(math.floor(now)))
        local model = CatModel.create(cat.breedId, Sanctuary.catScale(cat.weight), cat.trait, cat.mutation)
        local spot = area.spots[index]
        local ends = now + (if cacheFloor then 60 else random:NextInteger(180, 300))
        model:SetAttribute("Den", if cacheFloor then "Search cache" else "Den " .. zone .. "-" .. index)
        model:SetAttribute("LeavesAt", ends)
        model:SetAttribute("EventHunt", spill or (zone == 5 and shownEvent == "BloodMoon"))
        model:SetAttribute("WildId", cat.uid)
        model:SetAttribute("WildZone", zone)
        model:SetAttribute("WildSlot", key)
        model:SetAttribute("Rarity",Sanctuary.breedRarity(cat.breedId))
        model:SetAttribute("BreedName",Sanctuary.breedName(cat.breedId))
        -- Markers centre the prompt at hand height. Ground the scaled cat separately.
        local hit = workspace:Raycast(spot.Position + Vector3.yAxis, -Vector3.yAxis * 6, ground)
        local floor = cacheFloor or (if hit then hit.Position else spot.Position - Vector3.yAxis)
        model:PivotTo(CFrame.new(floor) * CFrame.Angles(0, math.pi, 0))
        local prompt = Alley.wildPrompt(model, spot)
        if cacheFloor then (prompt.Parent :: BasePart).Position=cacheFloor+Vector3.yAxis end
        prompt.ObjectText = (cat.mutation and cat.mutation .. " " or "") .. Sanctuary.breedName(cat.breedId)
        CollectionService:AddTag(model, "WildCat")
        model.Parent = area.root
        local encounter: Wild = { index = index, cat = cat, model = model, ends = ends, claimed = {} }
        pack[slot] = encounter
        connect(prompt, function(player, data)
            local startedAt = time()
            if wild[zone][slot] ~= encounter or scheduledRefresh[zone] or startedAt >= encounter.ends or Sanctuary.zone(data) < zone or activities[player] then
                return
            end
            local rarity = Sanctuary.breedRarity(cat.breedId)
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
            local baitItem = Sanctuary.bait[assert(bait) :: Sanctuary.Bait]
            local baitBonus = math.max(0, baitItem.zone - zone) * 0.04
            local charmBonus = if Sanctuary.hasCharm(data) then 0.02 else 0
            run.halfWidth += baitBonus + charmBonus
            player:SetAttribute("ClaimedWildId" .. key, cat.uid)
            local id = HttpService:GenerateGUID(false)
            activities[player] = { kind = "Taming", zone = zone, id = id, prompt = prompt, run = run, cat = cat }
            publish(player, "One " .. baitItem.name .. " offered.")
            remote:FireClient(player, "TameStart", {
                id = id, starts = run.starts, ends = run.ends, breed = Sanctuary.breedName(cat.breedId),
                width = run.halfWidth * 2,
            })
        end)
    end
    -- Slot zero is a temporary shared encounter. Normal dens keep their own timers.
    discover=function(zone,part)
        if wild[zone][0] or scheduledRefresh[zone] then return false end
        local hit=workspace:Raycast(part.Position+Vector3.new(0,4,3),-Vector3.yAxis*8,ground)
        if not hit or hit.Normal.Y<.8 or math.abs(hit.Position.Y-part.Position.Y)>2 then return false end
        spawnWild(zone,0,time(),hit.Position)
        return true
    end
    local function refreshZone(zone: number, now: number)
        for _, encounter in wild[zone] or {} do encounter.model:Destroy() end
        wild[zone] = {}
        local extra = (zone == 4 and shownEvent == "FishTruckSpill") or (zone == 5 and shownEvent == "BloodMoon")
        local count = if zone <= 3 or extra then 3 else 2
        for slot = 1, math.min(count, #city.wildZones[zone].spots) do
            spawnWild(zone, slot, now, nil)
        end
    end
    for zone in city.wildZones do
        refreshZone(zone, time())
    end

    local function changeEvent(name: string)
        eventParts:ClearAllChildren()
        if shownEvent == "FishTruckSpill" or name == "FishTruckSpill" then
            scheduledRefresh[4] = true
        end
        if shownEvent == "BloodMoon" or name == "BloodMoon" then
            scheduledRefresh[5] = true
        end
        shownEvent = name
        if name == "" then return end

        if name == "FishTruckSpill" then
            local spot = city.wildZones[4].spots[1].Position
            for index = 1, 3 do
                local crate = Instance.new("Part")
                crate.Name = "Spilled Fish Box"
                crate.Anchored = true
                crate.Size = Vector3.new(2.2, 1.1, 1.4)
                crate.CFrame = CFrame.new(spot + Vector3.new((index - 2) * 3, 0.6, 8)) * CFrame.Angles(0, index * 0.6, 0)
                crate.Material = Enum.Material.WoodPlanks
                crate.Color = Color3.fromRGB(104, 177, 176)
                crate.Parent = eventParts
                local prompt = Instance.new("ProximityPrompt")
                prompt.ObjectText, prompt.ActionText = "Fish Truck Spill", "Pick up Bluefin Tuna"
                prompt.Parent = crate
                local claimed: { [number]: boolean } = {}
                connect(prompt, function(player, data)
                    if world(os.time()).event ~= name or Sanctuary.zone(data) < 4 or claimed[player.UserId] then return end
                    claimed[player.UserId] = true
                    data.inventory.bait.BluefinTuna += 1
                    publish(player, "Picked up one Bluefin Tuna.")
                end)
            end
        end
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
        if not isSessionActive(player) or (data and Sanctuary.zone(data) < activity.zone) or not isNear(player, activity.prompt) then
            return true
        end
        local now = time()
        if action == "FishTap" and activity.kind == "Fishing" and activity.hit == nil and now >= activity.run.starts then
            -- Record timing now; only resolve inventory changes after the economy lock clears.
            activity.hit = Activities.hitFish(activity.run, now)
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
                if not isSessionActive(player) then
                    finish(player, "Your activity session ended.")
                elseif (data and Sanctuary.zone(data) < activity.zone) or not isNear(player, activity.prompt) then
                    finish(player, "You left the activity.")
                elseif activity.kind == "Fishing" then
                    if data and (activity.hit ~= nil or now > activity.run.ends) then
                        if activity.hit then
                            if activity.zone >= 4 then
                                if random:NextInteger(1, 4) == 1 then
                                    data.inventory.bait.BluefinTuna = (data.inventory.bait.BluefinTuna or 0) + 1
                                    finish(player, "Caught one Bluefin Tuna.")
                                else
                                    data.inventory.bait.SmokedSalmon = (data.inventory.bait.SmokedSalmon or 0) + 1
                                    finish(player, "Caught one Smoked Salmon.")
                                end
                            else
                                data.inventory.bait.FreshMackerel += 1
                                finish(player, "Caught one Fresh Mackerel.")
                            end
                        else
                            finish(player, "The fish got away.")
                        end
                    end
                else
                    local run = activity.run
                    Activities.advance(run, now)
                    local progress = Activities.progress(run)
                    if now >= run.ends then
                        if not data then continue end
                        if progress >= 1 then
                            local adopted = table.clone(activity.cat)
                            adopted.uid = HttpService:GenerateGUID(false)
                            local newBreed = not data.catIndex.breeds[adopted.breedId]
                            local message, changed = Sanctuary.adoptCat(data, adopted, now)
                            if changed then announceCatch(player, adopted, newBreed) end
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
            local name = world(math.floor(now)).event or ""
            if name ~= shownEvent then changeEvent(name) end
            for zone, pack in wild do
                if scheduledRefresh[zone] then continue end
                for slot, encounter in pack do
                    if now >= encounter.ends then
                        if slot==0 then
                            encounter.model:Destroy()
                            pack[0]=nil
                        else
                            spawnWild(zone, slot, now, nil)
                        end
                    end
                end
            end
            for zone in scheduledRefresh do
                local occupied = false
                for _, activity in activities do
                    if activity.kind == "Taming" and activity.zone == zone then
                        occupied = true
                        break
                    end
                end
                if not occupied then
                    scheduledRefresh[zone] = nil
                    refreshZone(zone, now)
                end
            end
        end
    end)

    return {
        busy = function(player: Player) return activities[player] ~= nil end,
        onAction = onAction,
        sendSquad = sendSquad,
        restore = function(player: Player)
            for _, pack in wild do
                for _, encounter in pack do
                    if encounter.claimed[player.UserId] then
                        player:SetAttribute("ClaimedWildId" .. encounter.model:GetAttribute("WildSlot"), encounter.cat.uid)
                    end
                end
            end
        end,
        remove = function(player: Player)
            if activities[player] then finish(player, "Your activity session ended.") end
            castAt[player] = nil
            searchStarted[player] = nil
            jobs[player] = nil
        end,
    }
end

return Park
