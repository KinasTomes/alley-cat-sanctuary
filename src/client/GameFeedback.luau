--!strict
-- Client presentation only. This module never grants rewards or sends gameplay requests.
local SoundService = game:GetService("SoundService")
local GuiService = game:GetService("GuiService")
local Shared = game:GetService("ReplicatedStorage").Shared
local CatModel = require(Shared.CatModel)
local rarities = require(Shared.Rarity)
local Feedback = { muted = false, reduced = false }
local catalog = {
    click = { id = "88442833509532", volume = .12 },
    reward = { id = "99465753537158", volume = .18 },
    cat = { id = "134699420140804", volume = .18 },
    error = { id = "4436348714", volume = .10 },
}
local sounds: { [string]: Sound } = {}
local lastPlayed: { [string]: number } = {}
local root: ScreenGui? = nil

function Feedback.reducedMotion(): boolean
    local ok, value = pcall(function() return GuiService.ReducedMotionEnabled end)
    return Feedback.reduced or (ok and value == true)
end

-- Offset from the landing point. All hideouts open toward world +Z.
function Feedback.catLeap(t: number, distance: number, height: number): CFrame
    if t >= 1 then return CFrame.identity end
    local lift = 4 * t * (1 - t) * height
    local pitch = math.rad(18) * math.sin(2 * math.pi * t)
    return CFrame.new(0, lift, (t - 1) * distance) * CFrame.Angles(-pitch, 0, 0)
end

function Feedback.play(kind: string)
    if Feedback.muted or os.clock()-(lastPlayed[kind] or -math.huge)<.1 then return end
    local entry = catalog[kind]
    if not entry then return end
    lastPlayed[kind] = os.clock()
    local sound = sounds[kind]
    if not sound then
        sound = Instance.new("Sound")
        sound.Name, sound.SoundId = "Sanctuary "..kind,"rbxassetid://"..entry.id
        sound.Volume, sound.Parent = entry.volume, SoundService
        sounds[kind] = sound
    end
    sound:Play()
end

function Feedback.setMuted(muted: boolean)
    Feedback.muted = muted
    if muted then for _,sound in sounds do sound:Stop() end end
end

function Feedback.mount(gui: ScreenGui)
    root = gui
end

local function text(parent: Instance, name: string, value: string, size: number, color: Color3): TextLabel
    local t = Instance.new("TextLabel")
    t.Name,t.Text,t.Font,t.TextSize = name,value,Enum.Font.FredokaOne,size
    t.TextColor3,t.TextWrapped,t.BackgroundTransparency = color,true,1
    local stroke = Instance.new("UIStroke")
    stroke.Thickness,stroke.Color,stroke.Parent = 1.5,Color3.fromRGB(26,20,42),t
    t.Parent = parent
    return t
end

local RunService = game:GetService("RunService")
local queue = {}
local playing = false
local white = Color3.new(1,1,1)
local ink = Color3.fromRGB(25,17,48)

local function reveal(gui: ScreenGui, data)
    local tier = rarities[data.rarity]
    local accent = tier.color
    local special = data.newBreed or data.rarity >= 4
    local reduced = Feedback.reducedMotion()
    local intro = if reduced then 0 elseif special then .55 else .22
    local duration = intro + (if special then math.max(2,tier.hold) else 1.25)
    local overlay = Instance.new("Frame")
    overlay.Name,overlay.Size,overlay.ZIndex = "Cat Discovery",UDim2.fromScale(1,1),100
    overlay.BackgroundColor3,overlay.BackgroundTransparency = ink,.34
    overlay.BorderSizePixel = 0
    local stage = Instance.new("Frame")
    stage.BackgroundTransparency,stage.Size = 1,UDim2.fromOffset(480,420)
    stage.AnchorPoint,stage.Position = Vector2.new(.5,.5),UDim2.fromScale(.5,.5)
    stage.Parent = overlay
    local scale = Instance.new("UIScale",stage)
    local function resize()
        scale.Scale = math.min(1.25,gui.AbsoluteSize.X/490,gui.AbsoluteSize.Y/430)
    end
    resize()
    local function caption(value, y, size, color)
        local label = text(stage,"Caption",value,size,color)
        label.Position,label.Size = UDim2.fromOffset(0,y),UDim2.fromOffset(480,size+10)
        label.ZIndex = 5
        local outline = label:FindFirstChildOfClass("UIStroke") :: UIStroke
        outline.Thickness = math.max(1.8,size*.085)
        label.TextScaled = true
        local limit = Instance.new("UITextSizeConstraint",label)
        limit.MaxTextSize = size
        return label
    end
    local banner = caption("Who's there?",5,32,white)
    banner.Rotation = -3
    local rays = Instance.new("Frame",stage)
    rays.BackgroundTransparency,rays.Size = 1,UDim2.fromOffset(0,0)
    rays.Position = UDim2.fromOffset(240,164)
    for i=1,10 do
        local ray = Instance.new("Frame",rays)
        ray.BackgroundColor3,ray.BorderSizePixel = accent,0
        ray.AnchorPoint,ray.Rotation = Vector2.new(.5,.5),i*18
        ray.Size = UDim2.fromOffset(490,if i%2==0 then 17 else 9)
        local fade = Instance.new("UIGradient",ray)
        fade.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0,1), NumberSequenceKeypoint.new(.5,.15), NumberSequenceKeypoint.new(1,1),
        })
    end
    local sparks = {}
    for i=1,6+data.rarity*2 do
        local star = Instance.new("Frame",stage)
        local side = if i%2==0 then 15 else 8
        star.BackgroundColor3 = if i%3==0 then white else accent
        star.BorderSizePixel = 0
        star.AnchorPoint,star.Size = Vector2.new(.5,.5),UDim2.fromOffset(side,side)
        star.Rotation = 45
        star.ZIndex = 3
        table.insert(sparks,star)
    end
    local view = Instance.new("ViewportFrame",stage)
    view.Name,view.BackgroundTransparency,view.ZIndex = "Caught cat",1,2
    view.Size,view.Position = UDim2.fromOffset(350,254),UDim2.fromOffset(65,24)
    view.Ambient,view.LightColor = Color3.fromRGB(195,185,207),white
    view.LightDirection = Vector3.new(-.4,-.8,.7)
    local model = CatModel.create(data.breed,1,data.trait,data.mutation)
    model:PivotTo(CFrame.identity)
    model.Parent = view
    local cf,size = model:GetBoundingBox()
    local distance = math.max(size.X*.82,size.Y,size.Z*.84)*2.05
    local camera = Instance.new("Camera",view)
    camera.FieldOfView,view.CurrentCamera = 38,camera
    local name = caption(data.name or data.breed,266,40,white)
    local stats = caption(string.format("%s   •   %.1f kg",tier.name,data.weight),311,26,accent)
    local traits = caption((data.mutation or "Original coat")..(data.trait and "   •   "..(data.traitName or data.trait) or ""),349,20,white)
    local skip = Instance.new("TextButton",stage)
    skip.Name,skip.Text,skip.Font = "Dismiss","Tap to skip",Enum.Font.FredokaOne
    skip.BackgroundTransparency,skip.TextColor3,skip.TextSize = 1,white,17
    skip.Size,skip.Position,skip.ZIndex = UDim2.fromOffset(240,44),UDim2.fromOffset(120,376),6
    Instance.new("UIStroke",skip).Thickness = 2
    local dismissed = false
    skip.Activated:Connect(function() dismissed = true end)
    local shown = false
    local start = os.clock()
    local resized = gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    overlay.Parent = gui
    repeat
        local elapsed = os.clock()-start
        local age = elapsed-intro
        local ready = age >= 0
        if ready and not shown then
            shown = true
            banner.Text = if data.newBreed then "NEW BREED!" else "CAT CAUGHT!"
            banner.TextColor3 = accent
            Feedback.play(if data.rarity>=4 then "reward" else "cat")
        end
        name.Visible,stats.Visible,traits.Visible,rays.Visible = ready,ready,ready,ready
        local jump = if reduced then 1 else math.clamp(age/.48,0,1)
        local hop = 4*jump*(1-jump)
        local yaw = if ready then .31 + (1-jump)^3*2.8 else math.sin(age*25)*.19
        local zoom = if ready then 1-.09*hop else 1.55+math.sin(age*25)*.08
        local focus = cf.Position - Vector3.yAxis*size.Y*.12*hop
        camera.CFrame = CFrame.lookAt(focus + Vector3.new(math.sin(yaw),.22,-math.cos(yaw))*distance*zoom,focus)
        view.ImageColor3 = if ready then white else ink
        if not reduced then rays.Rotation = age*12 end
        for i,star in sparks do
            local angle = 2*math.pi*i/#sparks
            local radius = (1-(1-jump)^3)*(if i%2==0 then 1 else .83)
            star.Visible = ready
            star.Position = UDim2.fromOffset(240+math.cos(angle)*202*radius,164+math.sin(angle)*119*radius)
            if not reduced then star.Rotation = 45+20*math.sin(age*4+i) end
        end
        RunService.RenderStepped:Wait()
    until dismissed or not gui.Parent or os.clock()-start >= duration
    resized:Disconnect()
    overlay:Destroy()
end

function Feedback.caught(data)
    local gui = root
    if not gui then return end
    table.insert(queue,data)
    if playing then return end
    playing = true
    task.spawn(function()
        while #queue > 0 do
            local ok, err = pcall(reveal,gui,table.remove(queue,1))
            if not ok then warn("Cat reveal failed",err) end
        end
        playing = false
    end)
end

return Feedback
