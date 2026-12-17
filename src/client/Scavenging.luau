--!strict
local Collection = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local player = game.Players.LocalPlayer
local Feedback = require(script.Parent.GameFeedback)
local Icons = require(script.Parent.Icons)
local Scavenging = {}
local unlocked = 1
local markers: {[ProximityPrompt]: BillboardGui} = {}
local squadCount=0
local target: ProximityPrompt?=nil
local gui=player:WaitForChild("PlayerGui"):WaitForChild("Sanctuary")
local order=Instance.new("Highlight")
order.Name,order.FillTransparency,order.OutlineColor="Squad target",.78,Color3.fromHex("8CFFB6")
order.FillColor,order.Enabled,order.Parent=Color3.fromHex("39D890"),false,workspace
local visuals: {[Instance]:Instance}={}
local send=Instance.new("TextButton")
send.Name,send.Size,send.Font,send.TextSize="Send Squad",UDim2.fromOffset(176,46),Enum.Font.FredokaOne,17
send.AnchorPoint,send.Position,send.Visible=Vector2.new(.5,1),UDim2.new(.5,0,1,-12),false
send.TextColor3,send.BackgroundColor3=Color3.new(1,1,1),Color3.fromHex("298553")
Instance.new("UICorner",send).CornerRadius=UDim.new(0,12)
Instance.new("UIStroke",send).Thickness=2
send.Parent=gui:WaitForChild("Navigation")
local paw=Icons.new(send,"Cats")
local padding=Instance.new("UIPadding",send)
padding.PaddingLeft=UDim.new(0,25)
paw.Position=UDim2.fromOffset(-42,-2)
require(script.Parent.Interface).gradient(send,"FFFFFF","A0D7BC",90)
send.Activated:Connect(function()
    if target and not player:GetAttribute("DigTarget") then
        game.ReplicatedStorage.SanctuaryRemote:FireServer("SendSquad",target)
    end
end)

function Scavenging.setSquad(count: number)
    squadCount=count
end

local function watch(obj: Instance)
    if not obj:IsA("ProximityPrompt") or markers[obj] then return end
    local part = obj.Parent :: BasePart
    local marker = Instance.new("BillboardGui")
    marker.Name,marker.Size,marker.MaxDistance = "Search status",UDim2.fromOffset(110,32),36
    marker.StudsOffsetWorldSpace = Vector3.new(0,2.8,0)
    marker.Enabled = false
    marker.Parent = part
    local text = Instance.new("TextLabel")
    text.Size,text.BackgroundTransparency = UDim2.fromScale(1,1),1
    text.Font,text.TextSize,text.TextColor3 = Enum.Font.FredokaOne,15,Color3.fromHex("FFE599")
    Instance.new("UIStroke",text).Thickness=2
    text.Parent=marker
    markers[obj]=marker
    local visual: Instance? = part.Parent
    if part.Name=="Hidden Chest" or part.Name=="Scrap Crate" then
        visual=nil
        local district = workspace:FindFirstChild("Alley District")
        local zones = district and district:FindFirstChild("Approved Zones")
        local group = if part.Name=="Hidden Chest" then zones and zones:FindFirstChild("Old Town")
            else district and district:FindFirstChild("P01 Scenery")
        for _,m in (if group then group:GetChildren() else {}) do
            if m:IsA("Model") and (m.Name:find(" F04 ",1,true) or m.Name:find(" E04 ",1,true))
                and (m:GetPivot().Position-part.Position).Magnitude<4 then visual=m break end
        end
    end
    visuals[obj]=visual or part
    local shaking,held = false,false
    obj.PromptButtonHoldBegan:Connect(function()
        if shaking or Feedback.reducedMotion() or not visual or not visual:IsA("Model") then return end
        shaking,held=true,true
        local rest=visual:GetPivot()
        local start=time()
        while held and visual.Parent and time()-start<obj.HoldDuration do
            visual:PivotTo(rest*CFrame.Angles(0,0,.045*math.sin((time()-start)*30)))
            task.wait(.03)
        end
        if visual.Parent then visual:PivotTo(rest) end
        shaking=false
    end)
    obj.PromptButtonHoldEnded:Connect(function() held=false end)
end

Collection:GetInstanceAddedSignal("ScrapSearch"):Connect(watch)
Collection:GetInstanceRemovedSignal("ScrapSearch"):Connect(function(obj)
    if obj:IsA("ProximityPrompt") and markers[obj] then
        markers[obj]:Destroy()
        markers[obj]=nil
        visuals[obj]=nil
    end
end)
for _,obj in Collection:GetTagged("ScrapSearch") do watch(obj) end

task.spawn(function()
    while true do
        local now=workspace:GetServerTimeNow()
        local origin=player.Character and player.Character:GetPivot().Position
        local digging=player:GetAttribute("DigTarget")
        local closest=26
        target=nil
        for prompt,marker in markers do
            local allowed=unlocked>=prompt:GetAttribute("SearchZone")
            local left=math.ceil((player:GetAttribute(prompt:GetAttribute("RestockKey")) or 0)-now)
            local part=prompt.Parent
            local busy=part and part:IsA("BasePart") and digging==part.Position
            prompt.Enabled=allowed and left<=0 and not busy
            if squadCount>0 and origin and allowed and left<=0 and part and part:IsA("BasePart") then
                local delta=part.Position-origin
                if busy or (not digging and delta.Magnitude<closest and math.abs(delta.Y)<=8) then
                    closest,target=delta.Magnitude,prompt
                end
            end
            marker.Enabled=allowed
            local text=marker.TextLabel
            text.Text=if left>0 then "Empty · "..left.."s" else "✦ Scrap"
            text.TextColor3=if left>0 then Color3.fromRGB(205,209,218) else Color3.fromRGB(255,224,119)
        end
        local mobile=gui.Navigation:FindFirstChild("Mobile HUD")
        order.Adornee=if target then visuals[target] else nil
        order.Enabled=target~=nil and gui.Navigation.Visible
            and not (mobile and mobile.Visible and mobile.Action.Visible)
            and not gui["Sanctuary Panel"]["Park Activity"].Visible and not player:GetAttribute("InPawCup")
        send.Visible=order.Enabled
        send.Text=if digging then string.format("Digging  %.1fs",math.max(0,(player:GetAttribute("DigUntil") or now)-now))
            else "Send Squad  ›"
        task.wait(.25)
    end
end)

function Scavenging.setZone(zone: number)
    unlocked=zone
end

function Scavenging.nearest(): BasePart?
    local character=player.Character
    if not character then return nil end
    local origin=character:GetPivot().Position
    local nearest, distance=nil, math.huge
    for prompt in markers do
        local part=prompt.Parent
        if prompt.Enabled and part and part:IsA("BasePart") and prompt:GetAttribute("SearchZone")==1 then
            local d=(part.Position-origin).Magnitude
            if d<distance then nearest,distance=part,d end
        end
    end
    return nearest
end

function Scavenging.found(prompt: ProximityPrompt?)
    Feedback.play("reward")
    if not prompt or not prompt.Parent or Feedback.reducedMotion() then return end
    local pop=Instance.new("BillboardGui")
    pop.Size,pop.AlwaysOnTop,pop.StudsOffsetWorldSpace=UDim2.fromOffset(44,44),true,Vector3.yAxis*1.4
    local icon=Icons.new(pop,"Scrap")
    icon.Size=UDim2.fromScale(1,1)
    pop.Parent=prompt.Parent
    local info=TweenInfo.new(.65,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
    TweenService:Create(pop,info,{StudsOffsetWorldSpace=Vector3.yAxis*5}):Play()
    TweenService:Create(icon,TweenInfo.new(.25,Enum.EasingStyle.Linear,Enum.EasingDirection.Out,0,false,.4),{ImageTransparency=1}):Play()
    game:GetService("Debris"):AddItem(pop,.7)
end

return Scavenging
