--!strict

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CatModel = require(ReplicatedStorage.Shared.CatModel)

local localPlayer = Players.LocalPlayer
local folder = Instance.new("Folder")
folder.Name = "Local Cat Models"
folder.Parent = workspace

type Cat = { id: string, breed: string, scale: number, trait: string?, mutation: string?, collar: boolean?, halo: boolean? }
type PosePart = { part: BasePart | Bone, rest: CFrame, swing: number, kind: "tail" | "wing" | "leg" }
type Visual = {
    cat: Cat, model: Model?, pose: { PosePart }?, slot: number, squad: boolean,
}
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
                if visual and (visual.cat.halo ~= cat.halo or visual.cat.collar ~= cat.collar or visual.cat.breed ~= cat.breed
                    or visual.cat.scale ~= cat.scale or visual.cat.trait ~= cat.trait
                    or visual.cat.mutation ~= cat.mutation) then
                    if visual.model then visual.model:Destroy() end
                    visual = nil
                end
                if visual then
                    visual.cat = cat
                    visual.slot, visual.squad = slot, team == "squad"
                else
                    visuals.cats[cat.id] = { cat = cat, slot = slot, squad = team == "squad" }
                end
            end
        end
    end
    for uid, visual in visuals.cats do
        if not seen[uid] then
            if visual.model then visual.model:Destroy() end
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
            if visual.model then visual.model:Destroy() end
        end
        players[player] = nil
    end
end)
for _, player in Players:GetPlayers() do
    track(player)
end

local RENDER_DISTANCE = 110
local POSE_STEP = 1 / 24
local chest: BasePart? = nil
local highlight: Highlight? = nil

local accumulated = 0
RunService.RenderStepped:Connect(function(frameTime)
    accumulated += frameTime
    if accumulated < POSE_STEP then return end
    local dt = accumulated
    accumulated = 0
    local camera = workspace.CurrentCamera
    if not camera then return end
    local viewing = camera.CFrame.Position
    local localCharacter = localPlayer.Character
    local treasure = localPlayer:GetAttribute("TreasureSense") == true
    if treasure and (not chest or not highlight or not highlight.Parent) then
        local district = workspace:FindFirstChild("Alley District")
        local town = district and district:FindFirstChild("Old Town")
        local target = town and town:FindFirstChild("Hidden Chest")
        if target and target:IsA("BasePart") then
            chest = target
            local zones = district and district:FindFirstChild("Approved Zones")
            local approvedTown = zones and zones:FindFirstChild("Old Town")
            if approvedTown then
                for _, model in approvedTown:GetChildren() do
                    if model:IsA("Model") and model.Name:find(" E04 ",1,true) then
                        local effect = Instance.new("Highlight")
                        effect.Name = "Treasure Sense"
                        effect.Adornee = model
                        effect.FillColor = Color3.fromRGB(255,212,77)
                        effect.FillTransparency = .68
                        effect.OutlineColor = Color3.fromRGB(255,242,173)
                        effect.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                        effect.Enabled = false
                        effect.Parent = model
                        highlight = effect
                        break
                    end
                end
            end
        end
    end
    if chest and highlight then
        highlight.Enabled = treasure and localCharacter ~= nil
            and (chest.Position - localCharacter:GetPivot().Position).Magnitude <= 55
    end
    local now = workspace:GetServerTimeNow()
    for player, visuals in players do
        local origin = player:GetAttribute("SanctuaryOrigin")
        local crewOrigin = player:GetAttribute("SanctuaryCrewOrigin")
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local alive = root and root:IsA("BasePart") and humanoid and humanoid.Health > 0
        local leader = if alive and root and root:IsA("BasePart") and (root.Position - viewing).Magnitude < RENDER_DISTANCE then root else nil
        local moving = leader ~= nil and leader.AssemblyLinearVelocity.Magnitude > 1
        local crewBase = if typeof(origin) == "Vector3" and (origin - viewing).Magnitude < RENDER_DISTANCE
            then (if typeof(crewOrigin) == "Vector3" then crewOrigin else origin + Vector3.new(0,.58,7.5)) else nil
        for _, visual in visuals.cats do
            local goal: CFrame? = nil
            local walking = false
            if visual.squad and leader then
                walking = moving
                local timeOffset = now * 8 + visual.slot
                local bob = if walking then math.abs(math.sin(timeOffset)) * 0.16 else 0
                local width = if visuals.squadCount>5 then math.ceil(visuals.squadCount/2) else visuals.squadCount
                local back = visual.slot>width
                local count = if back then visuals.squadCount-width else width
                local stride = ((visual.slot-1)%width - (count-1)/2) * 3.25
                local point = leader.CFrame:PointToWorldSpace(Vector3.new(stride, 0, if back then 7 else 3.75))
                local ground = workspace:Raycast(point, Vector3.new(0, -12, 0))
                local baseY = if ground then ground.Position.Y else point.Y - 3
                local position = Vector3.new(point.X, baseY + bob, point.Z)
                goal = CFrame.lookAlong(position, leader.CFrame.LookVector)
            elseif not visual.squad and crewBase then
                walking = true
                local angle = now * 0.58 + visual.slot
                local row = math.floor((visual.slot - 1) / 7)
                local column = (visual.slot - 1) % 7
                local x, z = math.cos(angle), math.sin(angle)
                local point = crewBase + Vector3.new((column - 3) * 3.4 + x, 0, 3.5 - row * 3.5 + z * 1.45)
                goal = CFrame.lookAlong(point, Vector3.new(-z, 0, x))
            end
            if goal then
                local pivot = goal
                local model = visual.model
                if not model then
                    local cat = visual.cat
                    local created = CatModel.create(cat.breed, cat.scale, cat.trait, cat.mutation, cat.collar)
                    if cat.halo then
                        local body = created:FindFirstChild("Body") :: BasePart
                        local center = body.Position + Vector3.yAxis*(body.Size.Y/2+.32*cat.scale)
                        for i=1,12 do
                            local arc = Instance.new("Part")
                            arc.Name,arc.Material,arc.Color = "Starlight",Enum.Material.Neon,Color3.fromRGB(255,197,48)
                            arc.Anchored,arc.CanCollide,arc.CanTouch,arc.CanQuery,arc.CastShadow = true,false,false,false,false
                            arc.Size = Vector3.new(.38,.075,.08)*cat.scale
                            arc.CFrame = CFrame.new(center)*CFrame.Angles(0,i*math.pi/6,0)*CFrame.new(0,0,.64*cat.scale)
                            arc.Parent = created
                        end
                    end
                    local rest = created:GetPivot()
                    local selected: { PosePart } = {}
                    for _, part in created:GetDescendants() do
                        if part:IsA("BasePart") and (part.Name == "Leg" or part.Name == "Paw" or part.Name == "Tail Tip") then
                            local relative = rest:ToObjectSpace(part.CFrame)
                            local inverse = (relative.X < 0) ~= (relative.Z < 0)
                            table.insert(selected, { part = part, rest = relative, kind = if part.Name == "Tail Tip" then "tail" else "leg", swing = if inverse then -1 else 1 })
                        elseif part:IsA("Bone") and (part.Name:match("^Front_Upper_") or part.Name:match("^Hind_Upper_") or part.Name == "Tail_01" or part.Name:match("^Wing_.*_Base$")) then
                            local left = part.Name:sub(-2) == "_L"
                            local front = part.Name:match("^Front_") ~= nil
                            local wing = part.Name:match("^Wing_") ~= nil
                            table.insert(selected, { part = part, rest = part.CFrame,
                                kind = if wing then "wing" elseif part.Name == "Tail_01" then "tail" else "leg",
                                swing = if wing then (if part.Name:find("_L_",1,true) then 1 else -1) elseif left == front then 1 else -1 })
                        end
                    end
                    visual.model, visual.pose = created, selected
                    created:PivotTo(goal)
                    created.Parent = folder
                else
                    local current = model:GetPivot()
                    pivot = if (current.Position - goal.Position).Magnitude > 30 then goal else current:Lerp(goal, 1 - math.exp(-10 * dt))
                    model:PivotTo(pivot)
                end
                local pose = visual.pose
                if pose then
                    local stride = if walking then math.sin(now * 9 + visual.slot) * .27 else 0
                    local forward, backward = CFrame.Angles(stride,0,0), CFrame.Angles(-stride,0,0)
                    for _, limb in pose do
                        local offset = if limb.kind == "tail" then CFrame.Angles(0, math.sin(now * 3 + visual.slot) * limb.swing * .18, 0)
                            elseif limb.kind == "wing" then CFrame.Angles(0,0,math.sin(now*(if walking then 4 else 1.8)+visual.slot)*limb.swing*(if walking then .10 else .035))
                            elseif limb.swing == 1 then forward else backward
                        if limb.part:IsA("Bone") then
                            limb.part.Transform = offset
                        else
                            limb.part.CFrame = pivot * limb.rest * offset
                        end
                    end
                end
            elseif visual.model then
                visual.model:Destroy()
                visual.model, visual.pose = nil, nil
            end
        end
    end
end)

return true
