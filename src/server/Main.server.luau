--!strict

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ProfileStore = require(script.Parent.Parent.ProfileStore)
local Sanctuary = require(script.Parent.Sanctuary)
local Alley = require(script.Parent.Alley)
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
    local lure = data.sanctuary.lure
    remote:FireClient(player, "Status", {
        coins = data.currencies.pawCoins,
        bait = data.inventory.bait.DriedSardine,
        foodSeconds = data.sanctuary.foodSeconds,
        readyAt = if lure then lure.readyAt else nil,
    })
end

local function snapshot(player: Player, session: Session, message: string?)
    status(player, session)
    local data = session.profile.Data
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
        crewLimit = Sanctuary.crewLimit,
        squadCount = #data.activeSquad,
        squadLimit = Sanctuary.squadLimit,
        catLimit = Sanctuary.catLimit,
        message = message,
    })
end

local function showCrew(session: Session)
    session.plot.cats:ClearAllChildren()
    local data = session.profile.Data
    for slot, uid in data.sanctuaryCrew do
        local cat = data.cats[uid]
        if cat then
            Alley.showCat(session.plot, slot, cat.breedId, Sanctuary.catScale(cat.weight))
        end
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

remote.OnServerEvent:Connect(function(player: Player, action: unknown, uid: unknown, destination: unknown)
    local session = active(player)
    if not session or type(action) ~= "string" then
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
    elseif action == "Collect" then
        if not isNear(player, session.plot.lure) then
            message = "Walk to your lure bowl to collect."
        else
            settle(session, now)
            message, changed = Sanctuary.collectLure(data, workspace:GetServerTimeNow())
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
        showCrew(session)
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
    if profile.Data.schemaVersion ~= template.schemaVersion then
        profile:EndSession()
        player:Kick("This version cannot load your sanctuary.")
        return
    end

    profile:AddUserId(player.UserId)
    profile:Reconcile()
    Sanctuary.pruneMissingTeamCats(profile.Data)
    local slot = 1
    while slots[slot] do
        slot += 1
    end
    slots[slot] = true
    local plot = Alley.create(slot, player.DisplayName)
    plot.food.ObjectText = string.format("Food Bowl · %d Paw Coins", Sanctuary.refillCost)
    local session = {
        profile = profile,
        plot = plot,
        incomeAt = os.time(),
        lastRequest = -math.huge,
        lastThrottleNotice = -math.huge,
    }
    sessions[player] = session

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

    connect(plot.lure, function(data)
        local message = Sanctuary.placeLure(data, workspace:GetServerTimeNow(), HttpService:GenerateGUID(false), function(min, max)
            return random:NextInteger(min, max)
        end)
        return message
    end)
    connect(plot.cardboard, Sanctuary.searchCardboard)
    connect(plot.food, Sanctuary.refillFood)

    showCrew(session)
    snapshot(player, session)
    spawnAtPlot()
end

Players.PlayerRemoving:Connect(function(player)
    local session = active(player)
    if session then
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
