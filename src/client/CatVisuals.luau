--!strict

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CatModel = require(ReplicatedStorage.Shared.CatModel)

local localPlayer = Players.LocalPlayer
local folder = Instance.new("Folder")
folder.Name = "Local Cat Models"
folder.Parent = workspace

type Cat = { id: string, breed: string, scale: number, trait: string?, mutation: string?, collar: boolean? }
type Visual = { model: Model, slot: number, squad: boolean, initialized: boolean, collar: boolean? }
type PlayerVisuals = { cats: { [string]: Visual }, squadCount: number, connections: { RBXScriptConnection } }
local players: { [Player]: PlayerVisuals } = {}

local function update(player: Player, visuals: PlayerVisuals)
    local encoded = player:GetAttribute("CatVisuals")
    local seen: { [string]: boolean } = {}
    visuals.squadCount = 0
    if type(encoded) == "string" then
        local data: { crew: { Cat }, squad: { Cat } } = HttpService:JSONDecode(encoded)
        visuals.squadCount = #data.squad
        for _, team in { "crew", "squad" } do
            local cats: { Cat } = if team == "crew" then data.crew else data.squad
            for slot, cat in cats do
                seen[cat.id] = true
                local visual: Visual? = visuals.cats[cat.id]
                if visual and visual.collar ~= cat.collar then
                    visual.model:Destroy()
                    visual = nil
                end
                if not visual then
                    local model = CatModel.create(cat.breed, cat.scale, cat.trait, cat.mutation, cat.collar)
                    visual = { model = model, slot = slot, squad = team == "squad", initialized = false, collar = cat.collar }
                    visuals.cats[cat.id] = visual
                end
                local modelVisual = assert(visual)
                modelVisual.slot = slot
                modelVisual.squad = team == "squad"
            end
        end
    end
    for uid, visual in visuals.cats do
        if not seen[uid] then
            visual.model:Destroy()
            visuals.cats[uid] = nil
        end
    end
end

local function track(player: Player)
    local visuals: PlayerVisuals = { cats = {}, squadCount = 0, connections = {} }
    players[player] = visuals
    table.insert(visuals.connections, player:GetAttributeChangedSignal("CatVisuals"):Connect(function()
        update(player, visuals)
    end))
    update(player, visuals)
end

Players.PlayerAdded:Connect(track)
Players.PlayerRemoving:Connect(function(player)
    local visuals = players[player]
    if visuals then
        for _, connection in visuals.connections do
            connection:Disconnect()
        end
        for _, visual in visuals.cats do
            visual.model:Destroy()
        end
        players[player] = nil
    end
end)
for _, player in Players:GetPlayers() do
    track(player)
end

local function updateWild(model: Instance)
    local id = model:GetAttribute("WildId")
    local zone = model:GetAttribute("WildZone")
    local hidden = id ~= nil and typeof(zone) == "number" and id == localPlayer:GetAttribute("ClaimedWildId" .. zone)
    for _, child in model:GetDescendants() do
        if child:IsA("BasePart") then
            child.LocalTransparencyModifier = if hidden then 1 else 0
        elseif child:IsA("ProximityPrompt") then
            child.Enabled = not hidden
        end
    end
end

CollectionService:GetInstanceAddedSignal("WildCat"):Connect(updateWild)
for zone = 2, 6 do
    localPlayer:GetAttributeChangedSignal("ClaimedWildId" .. zone):Connect(function()
        for _, model in CollectionService:GetTagged("WildCat") do
            updateWild(model)
        end
    end)
end
for _, model in CollectionService:GetTagged("WildCat") do
    updateWild(model)
end

local chest: BasePart? = nil
local highlight: Highlight? = nil

RunService.RenderStepped:Connect(function(dt)
    local localCharacter = localPlayer.Character
    local treasure = localPlayer:GetAttribute("TreasureSense") == true
    if treasure and not chest then
        local district = workspace:FindFirstChild("Alley District")
        local town = district and district:FindFirstChild("Old Town")
        local target = town and town:FindFirstChild("Hidden Chest")
        if target and target:IsA("BasePart") then
            chest = target
            local effect = target:FindFirstChild("Treasure Sense")
            if effect and effect:IsA("Highlight") then highlight = effect end
        end
    end
    if chest and highlight then
        highlight.Enabled = treasure and localCharacter ~= nil
            and (chest.Position - localCharacter:GetPivot().Position).Magnitude <= 55
    end
    local now = workspace:GetServerTimeNow()
    for player, visuals in players do
        local origin = player:GetAttribute("SanctuaryOrigin")
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local alive = root and root:IsA("BasePart") and humanoid and humanoid.Health > 0
        for _, visual in visuals.cats do
            local goal: CFrame? = nil
            if visual.squad and alive and root and root:IsA("BasePart") then
                local timeOffset = now * 8 + visual.slot
                local bob = if humanoid and humanoid.MoveDirection.Magnitude > 0 then math.abs(math.sin(timeOffset)) * 0.16 else 0
                local stride = (visual.slot - (visuals.squadCount + 1) / 2) * 3.25
                local point = root.CFrame:PointToWorldSpace(Vector3.new(stride, 0, 3.75))
                local ground = workspace:Raycast(point, Vector3.new(0, -12, 0))
                local baseY = if ground then ground.Position.Y else point.Y - 3
                local position = Vector3.new(point.X, baseY + bob, point.Z)
                goal = CFrame.lookAlong(position, root.CFrame.LookVector)
            elseif not visual.squad and typeof(origin) == "Vector3" then
                local angle = now * 0.58 + visual.slot
                local row = math.floor((visual.slot - 1) / 7)
                local column = (visual.slot - 1) % 7
                local point = origin + Vector3.new((column - 3) * 3.4 + math.cos(angle), 0.58, 11 - row * 3.5 + math.sin(angle) * 1.45)
                goal = CFrame.lookAlong(point, Vector3.new(-math.sin(angle), 0, math.cos(angle)))
            end
            if goal then
                local current = visual.model:GetPivot()
                if not visual.initialized or (current.Position - goal.Position).Magnitude > 30 then
                    visual.model:PivotTo(goal)
                else
                    visual.model:PivotTo(current:Lerp(goal, 1 - math.exp(-10 * dt)))
                end
                visual.model.Parent = folder
                visual.initialized = true
            elseif visual.initialized then
                visual.model.Parent = nil
                visual.initialized = false
            end
        end
    end
end)

return true
