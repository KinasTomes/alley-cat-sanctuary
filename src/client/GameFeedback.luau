--!strict
-- Client presentation only. This module never grants rewards or sends gameplay requests.
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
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
local activeCard: Frame? = nil
local cardToken = 0

function Feedback.reducedMotion(): boolean
    local ok, value = pcall(function() return GuiService.ReducedMotionEnabled end)
    return Feedback.reduced or (ok and value == true)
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

function Feedback.caught(data)
    local gui = root
    if not gui then return end
    cardToken += 1
    local token = cardToken
    if activeCard then activeCard:Destroy() end
    local tier = rarities[math.clamp(data.rarity or 1,1,#rarities)]
    local card = Instance.new("Frame")
    card.Name, card.BackgroundColor3, card.ZIndex = "Cat Discovery",Color3.fromRGB(37,32,61),35
    card.AnchorPoint,card.Position = Vector2.new(.5,0),UDim2.new(.5,0,0,12)
    card.Size,card.Parent = UDim2.new(0,math.min(470,gui.AbsoluteSize.X-28),0,126),gui
    local corner = Instance.new("UICorner",card) corner.CornerRadius=UDim.new(0,12)
    local border = Instance.new("UIStroke",card) border.Color,border.Thickness=tier.color,3
    activeCard = card
    local preview = Instance.new("ViewportFrame")
    preview.Name,preview.BackgroundTransparency = "Caught cat",1
    preview.Position,preview.Size = UDim2.fromOffset(6,8),UDim2.fromOffset(114,110)
    preview.Ambient,preview.LightColor = Color3.fromRGB(205,205,220),Color3.new(1,1,1)
    preview.Parent = card
    local model = CatModel.create(data.breed,1,data.trait,data.mutation)
    model:PivotTo(CFrame.identity) model.Parent = preview
    local cf,size=model:GetBoundingBox()
    local radius=math.max(size.X,size.Y,size.Z)
    local camera=Instance.new("Camera")
    camera.FieldOfView=38
    camera.CFrame=CFrame.lookAt(cf.Position+Vector3.new(radius*.5,radius*.25,-radius*1.6),cf.Position)
    camera.Parent,preview.CurrentCamera=preview,camera
    local title=text(card,"Breed",data.name or data.breed,23,tier.color)
    title.Position,title.Size=UDim2.fromOffset(120,10),UDim2.new(1,-154,0,33)
    local stats=text(card,"Stats",tier.name.."  •  "..string.format("%.1f kg",data.weight),17,Color3.new(1,1,1))
    stats.Position,stats.Size=UDim2.fromOffset(120,46),UDim2.new(1,-132,0,24)
    local traits=text(card,"Traits",(data.mutation or "Original coat")..(data.trait and "  •  "..(data.traitName or data.trait) or ""),14,Color3.fromRGB(237,227,248))
    traits.Position,traits.Size=UDim2.fromOffset(120,76),UDim2.new(1,-132,0,37)
    local close=Instance.new("TextButton")
    close.Name,close.Text,close.Size="Dismiss","×",UDim2.fromOffset(36,36)
    close.AnchorPoint,close.Position=Vector2.new(1,0),UDim2.new(1,-2,0,0)
    close.TextColor3,close.Font,close.TextSize=Color3.new(1,1,1),Enum.Font.FredokaOne,24
    close.BackgroundTransparency,close.Parent=1,card
    close.Activated:Connect(function() if activeCard==card then activeCard=nil end card:Destroy() end)
    if not Feedback.reducedMotion() then
        local scale=Instance.new("UIScale",card) scale.Scale=.9
        TweenService:Create(scale,TweenInfo.new(.23,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
    end
    Feedback.play(if data.rarity>=4 then "reward" else "cat")
    task.delay(tier.hold,function()
        if cardToken==token and activeCard==card then activeCard=nil card:Destroy() end
    end)
end

return Feedback
