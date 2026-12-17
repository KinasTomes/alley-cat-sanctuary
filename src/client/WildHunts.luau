--!strict
-- Each player sees only their own unspent encounters. The server owns all rolls and claims.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local Rarity = require(game.ReplicatedStorage.Shared.Rarity)
local Feedback = require(script.Parent.GameFeedback)
local player = Players.LocalPlayer
local areas = {"Alley","City Park","Old Town","Fisherman's Pier","Mansion Rooftops"}
local bait = {"","Fresh Mackerel","Smoked Salmon","Bluefin Tuna","Golden Koi"}

local function column(anchor: BasePart, color: Color3)
    local base = Instance.new("Attachment",anchor)
    local top = Instance.new("Attachment",anchor)
    base.Position = Vector3.new(0,-.9,-1.8)
    top.Position = base.Position + Vector3.yAxis*135
    local beams = {}
    for i,width in {6,1.5} do
        local beam = Instance.new("Beam")
        beam.Name = "Hunt Light"
        beam.Enabled = false
        beam.Attachment0,beam.Attachment1 = base,top
        beam.FaceCamera,beam.LightEmission,beam.LightInfluence = true,.65,0
        beam.Width0,beam.Width1 = width,width*.55
        beam.Color = ColorSequence.new(if i==1 then color else color:Lerp(Color3.new(1,1,1),.55))
        beam.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0,.94),
            NumberSequenceKeypoint.new(.04,if i==1 then .6 else .12),
            NumberSequenceKeypoint.new(.75,if i==1 then .78 else .35),
            NumberSequenceKeypoint.new(1,1),
        })
        beam.Parent = anchor
        table.insert(beams,beam)
    end
    return beams
end

local function watch(model: Instance, unlocked: () -> number, notify: (string) -> ())
    local prompt = model:FindFirstChildWhichIsA("ProximityPrompt",true)
    while not prompt and model.Parent do
        task.wait(.2)
        prompt = model:FindFirstChildWhichIsA("ProximityPrompt",true)
    end
    if not prompt or not model.Parent then return end
    local anchor = prompt.Parent :: BasePart
    local key = model:GetAttribute("WildSlot")
    local zone = model:GetAttribute("WildZone")
    local id = model:GetAttribute("WildId")
    local rank = model:GetAttribute("Rarity") or 1
    local tier = Rarity[rank]
    local event = model:GetAttribute("EventHunt")
    local color = if event and zone==5 then Color3.fromRGB(255,66,96)
        elseif event then Color3.fromRGB(40,255,228)
        elseif rank==1 then Color3.fromRGB(255,220,109) else tier.color
    local beams = column(anchor,color)
    local plate = Instance.new("BillboardGui")
    plate.Name,plate.Size,plate.Adornee = "Wild title",UDim2.fromOffset(245,60),anchor
    plate.StudsOffsetWorldSpace = Vector3.new(0,3.3,0)
    plate.MaxDistance,plate.AlwaysOnTop,plate.Parent = if rank>=4 then 100 else 60,true,anchor
    local label = Instance.new("TextLabel",plate)
    label.Size,label.BackgroundTransparency = UDim2.fromScale(1,1),1
    label.Font,label.TextSize,label.TextWrapped = Enum.Font.FredokaOne,16,true
    label.TextColor3 = color
    Instance.new("UIStroke",label).Thickness = 2
    local eyes = Instance.new("BillboardGui",anchor)
    eyes.Name,eyes.Size,eyes.Adornee = "Peeking eyes",UDim2.fromOffset(40,19),anchor
    eyes.StudsOffsetWorldSpace = Vector3.new(0,.38,-1.15)
    eyes.AlwaysOnTop,eyes.MaxDistance = true,54
    for _,side in {-1,1} do
        local eye = Instance.new("Frame",eyes)
        eye.Position,eye.Size = UDim2.fromOffset(14+side*10,1),UDim2.fromOffset(12,16)
        eye.BackgroundColor3 = Color3.fromRGB(255,244,120)
        Instance.new("UICorner",eye).CornerRadius = UDim.new(.5,0)
        Instance.new("UIStroke",eye).Thickness = 2
        local pupil = Instance.new("Frame",eye)
        pupil.Position,pupil.Size = UDim2.fromOffset(4,3),UDim2.fromOffset(4,10)
        pupil.BackgroundColor3,pupil.BorderSizePixel = Color3.fromRGB(26,19,48),0
        Instance.new("UICorner",pupil).CornerRadius = UDim.new(.5,0)
    end
    local cover: Model? = nil
    local rest = CFrame.identity
    local moving, announced, approached = false,false,false
    local visible: boolean? = nil
    local jumped = false
    local takeoff = 0
    local landing: {[BasePart]: CFrame} = {}
    local function setVisible(obj: Instance)
        if obj:IsA("BasePart") and obj~=anchor then
            obj.LocalTransparencyModifier = if visible then 0 else 1
        elseif obj:IsA("PointLight") then
            obj.Enabled = visible == true
        end
    end
    local added = model.DescendantAdded:Connect(setVisible)
    local function settle()
        if moving and cover and cover.Parent then cover:PivotTo(rest) end
        moving = false
    end
    while model:IsDescendantOf(workspace) and anchor.Parent do
        local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
        local distance = if root then (anchor.Position-root.Position).Magnitude else math.huge
        local claimed = player:GetAttribute("ClaimedWildId"..key)==id
        local available = unlocked()>=zone and not claimed
        local near = distance<17
        local now = workspace:GetServerTimeNow()
        local remaining = math.max(0,math.ceil(model:GetAttribute("LeavesAt")-now))
        for _,beam in beams do beam.Enabled = available and not near end
        prompt.Enabled = available
        plate.Enabled = available or (claimed and distance<24)
        if claimed then
            label.Text = string.format("Next hunt  %d:%02d",remaining//60,remaining%60)
        elseif near then
            label.Text = model:GetAttribute("BreedName").."  •  "..tier.name.."\n"..remaining.."s"
        else
            label.Text = "Rustling…  •  "..bait[zone].."\n"..remaining.."s"
        end
        if visible ~= (available and near) then
            visible = available and near
            if visible and not jumped then
                jumped = true
                if not Feedback.reducedMotion() then
                    settle()
                    takeoff = now
                    -- Leave the prompt fixed so distance checks still use the server spot.
                    for _,part in model:GetDescendants() do
                        if part:IsA("BasePart") and part ~= anchor then landing[part] = part.CFrame end
                    end
                end
            end
            for _,obj in model:GetDescendants() do setVisible(obj) end
        end
        if next(landing) then
            local t = if visible and not Feedback.reducedMotion() then math.clamp((now-takeoff)/.62,0,1) else 1
            local origin = CFrame.new(anchor.Position - Vector3.yAxis)
            local delta = origin * Feedback.catLeap(t,if zone==2 then 2.6 else 3,3.25) * origin:Inverse()
            for part,cf in landing do
                if part.Parent then part.CFrame = if t==1 then cf else delta * cf end
            end
            if t==1 then table.clear(landing) end
        end
        if available and not announced and (rank>=3 or event) then
            announced = true
            notify(tier.name.." cat in "..areas[zone].."!  •  "..bait[zone])
        end
        if available and distance<42 and not approached then
            approached = true
            Feedback.play("cat")
        end
        local rustling = available and not near and distance<65
        local reduced = Feedback.reducedMotion()
        eyes.Enabled = rustling and (reduced or now%3.4>.16)
        if rustling and not reduced and now%2.5<.95 then
            if not cover or not cover.Parent then
                local district = workspace:FindFirstChild("Alley District")
                local dens = district and district:FindFirstChild("Wild Hideouts")
                cover = dens and dens:FindFirstChild(model:GetAttribute("Den")) :: Model?
                if cover then rest = cover:GetPivot() end
            end
            if cover then
                moving = true
                cover:PivotTo(rest*CFrame.new(.16*math.sin(now*21),0,0)*CFrame.Angles(0,0,.035*math.cos(now*21)))
            end
        else
            settle()
        end
        if next(landing) then RunService.PreRender:Wait() else task.wait(if moving then .04 else .18) end
    end
    added:Disconnect()
    settle()
end

return function(notify: (string) -> ())
    local level = 1
    local function unlocked() return level end
    CollectionService:GetInstanceAddedSignal("WildCat"):Connect(function(model)
        watch(model,unlocked,notify)
    end)
    for _,model in CollectionService:GetTagged("WildCat") do
        task.spawn(watch,model,unlocked,notify)
    end
    return function(zone: number) level = zone end
end
