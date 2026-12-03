--!strict

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ProfileStore = require(script.Parent.Parent.ProfileStore)
local Sanctuary = require(script.Parent.Sanctuary)
local Alley = require(script.Parent.Alley)
local Park = require(script.Parent.Park)
local remote = ReplicatedStorage:WaitForChild("SanctuaryRemote") :: RemoteEvent

local TICK_SECONDS = 5
local template = Sanctuary.newProfile()
local studio = RunService:IsStudio()
local useMock = studio and workspace:GetAttribute("UseStudioDataStore") ~= true
local profiles = ProfileStore.New(if studio then "AlleyCatSanctuary_Studio_v1" else "AlleyCatSanctuary_v1", template)
local store = if useMock then profiles.Mock else profiles
local random = Random.new()

type Session = {
    profile: typeof(assert(store:StartSessionAsync("", {}))),
    plot: Alley.Plot,
    incomeAt: number,
    lastRequest: number,
    lastThrottleNotice: number,
    selectedBait: Sanctuary.Bait,
    playtest: { startedAt: number, marks: { [string]: boolean } }?,
}
local sessions: { [Player]: Session } = {}
local slots: { [number]: boolean } = {}

local function settle(session: Session, now: number)
    if now > session.incomeAt then
        Sanctuary.advanceIncome(session.profile.Data, now - session.incomeAt)
        session.incomeAt = now
    end
end

local function status(player: Player, session: Session)
    local data = session.profile.Data
    local bowls = {}
    for slot = 1, Sanctuary.tier(data).bowls do
        local lure = data.sanctuary.lureBowls[tostring(slot)]
        table.insert(bowls, { readyAt = if lure then lure.readyAt else nil })
    end
    remote:FireClient(player, "Status", {
        coins = data.currencies.pawCoins,
        sardines = data.inventory.bait.DriedSardine,
        mackerel = data.inventory.bait.FreshMackerel,
        selectedBait = session.selectedBait,
        foodSeconds = data.sanctuary.foodSeconds,
        scrap = data.inventory.scrap,
        tier = data.sanctuary.tier,
        park = data.unlockedZones.CityPark,
        bowls = bowls,
    })
end

local function snapshot(player: Player, session: Session, message: string?)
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
            uid = uid,
            name = Sanctuary.breedName(cat.breedId),
            weight = cat.weight,
            team = team,
            locked = cat.locked,
        })
    end
    local index = {}
    for breedId in data.catIndex.breeds do
        table.insert(index, Sanctuary.breedName(breedId))
    end
    table.sort(index)
    remote:FireClient(player, "Roster", {
        cats = cats,
        index = index,
        crewCount = #data.sanctuaryCrew,
        crewLimit = Sanctuary.tier(data).crew,
        squadCount = #data.activeSquad,
        squadLimit = Sanctuary.tier(data).squad,
        catLimit = Sanctuary.catLimit,
        message = message,
    })
end

local function showCats(player: Player, session: Session)
    local data = session.profile.Data
    local function visuals(team: { string })
        local members = {}
        for _, uid in team do
            local cat = data.cats[uid]
            if cat then
                table.insert(members, { id = cat.uid, breed = cat.breedId, scale = Sanctuary.catScale(cat.weight) })
            end
        end
        return members
    end
    player:SetAttribute("CatVisuals", HttpService:JSONEncode({
        crew = visuals(data.sanctuaryCrew), squad = visuals(data.activeSquad),
    }))
end

local function updatePlot(session: Session)
    local data = session.profile.Data
    local tier = Sanctuary.tier(data)
    session.plot.food.ObjectText = string.format("Food Bowl · %d Paw Coins", tier.refill)
    local upgraded = data.sanctuary.tier == 2
    session.plot.upgrade.Enabled = not upgraded
    session.plot.lures[2].Enabled = upgraded
    local secondBowl = session.plot.lures[2].Parent :: BasePart
    secondBowl.Transparency = if upgraded then 0 else 1
    secondBowl.CanCollide = upgraded
    if upgraded then
        session.plot.shelter.Color = Color3.fromRGB(165, 108, 67)
        session.plot.shelter.Material = Enum.Material.WoodPlanks
    end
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
    if session and session.profile:IsActive() then
        return session
    end
    return nil
end

local park = Park.start(Players.MaxPlayers, remote, function(player)
    local session = active(player)
    if session then
        settle(session, os.time())
        return session.profile.Data
    end
    return nil
end, isNear, function(player, message, changed)
    local session = active(player)
    if session then
        if changed then
            showCats(player, session)
        end
        snapshot(player, session, message)
    end
end)

remote.OnServerEvent:Connect(function(player: Player, action: unknown, uid: unknown, destination: unknown)
    local session = active(player)
    if not session or type(action) ~= "string" then
        return
    end
    if park.onAction(player, action, uid, destination) then
        return
    end
    local receivedAt = os.clock()
    if receivedAt - session.lastRequest < 0.1 then
        if receivedAt - session.lastThrottleNotice >= 1 then
            session.lastThrottleNotice = receivedAt
            remote:FireClient(player, "Feedback", "Please wait a moment and try again.")
        end
        return
    end
    session.lastRequest = receivedAt

    local now = os.time()
    local data = session.profile.Data
    local message: string?
    local changed = false
    if action == "Sync" then
        settle(session, now)
    elseif action == "SelectBait" then
        if uid == "DriedSardine" or uid == "FreshMackerel" then
            if uid == "FreshMackerel" and not data.unlockedZones.CityPark then
                message = "Unlock City Park to use Fresh Mackerel."
            else
                session.selectedBait = uid
                status(player, session)
            end
        end
    elseif action == "Collect" and type(uid) == "number" and (uid == 1 or uid == 2) then
        if uid > Sanctuary.tier(data).bowls or not isNear(player, session.plot.lures[uid]) then
            message = "Walk to your lure bowl to collect."
        else
            settle(session, now)
            message, changed = Sanctuary.collectLure(data, workspace:GetServerTimeNow(), uid)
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
    local slot = 1
    while slots[slot] do
        slot += 1
    end
    slots[slot] = true
    local plot = Alley.create(slot, player.DisplayName)
    local session: Session = {
        profile = profile,
        plot = plot,
        incomeAt = os.time(),
        lastRequest = -math.huge,
        lastThrottleNotice = -math.huge,
        selectedBait = "DriedSardine",
        playtest = if studio and profile.SessionLoadCount == 1 then { startedAt = os.clock(), marks = {} } else nil,
    }
    sessions[player] = session
    player:SetAttribute("SanctuaryOrigin", plot.origin)
    park.restore(player)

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

    player.RespawnLocation = plot.spawn
    local characterAdded = player.CharacterAdded:Connect(function(character)
        local humanoid = character:WaitForChild("Humanoid", 10)
        if humanoid and humanoid:IsA("Humanoid") then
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
        characterAdded:Disconnect()
        park.remove(player)
        player:SetAttribute("CatVisuals", nil)
        player:SetAttribute("SanctuaryOrigin", nil)
        sessions[player] = nil
        plot.model:Destroy()
        slots[slot] = nil
        if player.Parent == Players then
            player:Kick("Your sanctuary session ended. Please rejoin.")
        end
    end)

    local function connect(prompt: ProximityPrompt, action: (Sanctuary.PlayerData) -> string)
        prompt.Triggered:Connect(function(requester)
            if requester ~= player or active(player) ~= session or not isNear(player, prompt) then
                return
            end
            settle(session, os.time())
            snapshot(player, session, action(profile.Data))
        end)
    end

    for bowlSlot, prompt in plot.lures do
        connect(prompt, function(data)
            local message = Sanctuary.placeLure(data, workspace:GetServerTimeNow(), HttpService:GenerateGUID(false), function(min, max)
                return random:NextInteger(min, max)
            end, bowlSlot, session.selectedBait)
            return message
        end)
    end
    plot.upgrade.ObjectText = string.format("Cozy Hideout · %d coins + %d Scrap", Sanctuary.upgradeCoins, Sanctuary.upgradeScrap)
    connect(plot.upgrade, function(data)
        local message = Sanctuary.upgrade(data)
        updatePlot(session)
        return message
    end)
    connect(plot.cardboard, Sanctuary.searchCardboard)
    connect(plot.food, Sanctuary.refillFood)

    updatePlot(session)
    showCats(player, session)
    snapshot(player, session)
    spawnAtPlot()
end

Players.PlayerRemoving:Connect(function(player)
    local session = active(player)
    if session then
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
    while not ProfileStore.IsClosing do
        task.wait(TICK_SECONDS)
        local now = os.time()
        for player, session in sessions do
            if session.profile:IsActive() and player.Parent == Players then
                settle(session, now)
                status(player, session)
            end
        end
    end
end)
