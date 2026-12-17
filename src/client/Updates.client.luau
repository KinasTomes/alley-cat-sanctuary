--!strict
local player=game.Players.LocalPlayer
local storage=game:GetService("ReplicatedStorage")
local state=storage:WaitForChild("WorldState")
local remote=storage:WaitForChild("SanctuaryRemote") :: RemoteEvent
local Tween=game:GetService("TweenService")
local Feedback=require(script.Parent.GameFeedback)

local gui=Instance.new("ScreenGui")
gui.Name,gui.ResetOnSpawn,gui.DisplayOrder="Sanctuary Updates",false,5
gui.Parent=player:WaitForChild("PlayerGui")
local sanctuary=player.PlayerGui:WaitForChild("Sanctuary")
local function syncMenu()
    gui.Enabled=sanctuary:GetAttribute("CompactMenuOpen")~=true
end
sanctuary:GetAttributeChangedSignal("CompactMenuOpen"):Connect(syncMenu)
syncMenu()
local ink=Color3.fromHex("22203B")
local gold=Color3.fromHex("FFCE66")
local mint=Color3.fromHex("8AF3D7")
local function round(obj: GuiObject, radius: number)
    Instance.new("UICorner",obj).CornerRadius=UDim.new(0,radius)
end
local function button(parent: Instance, name: string, width: number, height: number, y: number)
    local b=Instance.new("TextButton")
    b.Name,b.Text,b.Font,b.TextSize=name,name,Enum.Font.FredokaOne,17
    b.BackgroundColor3,b.TextColor3=ink,gold
    b.Size,b.Position,b.AnchorPoint=UDim2.fromOffset(width,height),UDim2.new(.5,0,0,y),Vector2.new(.5,0)
    round(b,14)
    b.Parent=parent
    return b
end
local badge=button(gui,"Release",238,38,6)
badge.TextScaled=true
local badgeLimit=Instance.new("UITextSizeConstraint",badge)
badge.Visible=false
local border=Instance.new("UIStroke",badge)
border.ApplyStrokeMode,border.Color,border.Thickness=Enum.ApplyStrokeMode.Border,gold,2
local card=Instance.new("Frame")
card.Name,card.Visible,card.BackgroundColor3="What's New",false,ink
card.AnchorPoint,card.Position,card.Size=Vector2.new(.5,.5),UDim2.fromScale(.5,.5),UDim2.fromOffset(378,300)
round(card,22)
card.Parent=gui
-- Lift the gift above the HUD only while open. Keep the timer below desktop menus.
card.Active=true
card:GetPropertyChangedSignal("Visible"):Connect(function()
    gui.DisplayOrder=if card.Visible then 11 else 5
end)
local scale=Instance.new("UIScale",card)
local function fit()
    scale.Scale=math.min(1,gui.AbsoluteSize.X/405,gui.AbsoluteSize.Y/320)
    badgeLimit.MaxTextSize=if gui.AbsoluteSize.X<700 then 14 else 17
    badge.Size=UDim2.fromOffset(if gui.AbsoluteSize.X<700 then 190 else 238,38)
    local mobile=sanctuary:GetAttribute("TouchHud")==true
    badge.Position=if mobile then UDim2.new(1,-8,0,4) else UDim2.new(.5,0,0,6)
    badge.AnchorPoint=Vector2.new(if mobile then 1 else .5,0)
    if mobile then
        badge.Size=UDim2.fromOffset(math.min(152,gui.AbsoluteSize.X*.22),36)
        badgeLimit.MaxTextSize=13
    end
end
sanctuary:GetAttributeChangedSignal("TouchHud"):Connect(fit)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()
local function line(y: number, value: string, size: number, color: Color3)
    local label=Instance.new("TextLabel")
    label.BackgroundTransparency,label.Font,label.TextSize=1,Enum.Font.FredokaOne,size
    label.Text,label.TextColor3,label.TextXAlignment=value,color,Enum.TextXAlignment.Left
    label.Position,label.Size=UDim2.fromOffset(24,y),UDim2.fromOffset(330,32)
    label.Parent=card
    return label
end
local version=line(16,"",15,mint)
line(48,"What's new",30,gold)
line(92,"01   Find 10 wild cats across four zones",16,Color3.new(1,1,1))
line(129,"02   Watch cats leap from hiding spots",16,Color3.new(1,1,1))
line(166,"03   Search 35 spots for Scrap and bait",16,Color3.new(1,1,1))
local close=button(card,"×",38,38,12)
close.Position,close.TextSize=UDim2.fromOffset(345,10),28
local gift=button(card,"Claim",330,51,224)
gift.BackgroundColor3,gift.TextColor3=gold,ink
close.Activated:Connect(function() card.Visible=false end)
badge.Activated:Connect(function()
    if state:GetAttribute("ReleasePhase")=="live" then card.Visible=not card.Visible end
end)
gift.Activated:Connect(function()
    if state:GetAttribute("ReleasePhase")=="live" and player:GetAttribute("UpdateClaimed")~=state:GetAttribute("BuildVersion") then
        remote:FireServer("ClaimUpdate",state:GetAttribute("BuildVersion"))
    end
end)

local function celebrate()
    Feedback.play("reward")
    if Feedback.reducedMotion() then return end
    local colors={gold,mint,Color3.fromHex("FF8299"),Color3.fromHex("A5A4FF")}
    for _,x in {.22,.78} do
        for i=1,18 do
            local spark=Instance.new("Frame")
            local a=i*math.pi/9
            spark.BorderSizePixel,spark.BackgroundColor3=0,colors[i%4+1]
            spark.Size,spark.Position,spark.Rotation=UDim2.fromOffset(6,13),UDim2.fromScale(x,.34),20*i
            spark.Parent=gui
            local target=UDim2.fromScale(x+.14*math.cos(a),.34+.23*math.sin(a))
            local burst=Tween:Create(spark,TweenInfo.new(.4,Enum.EasingStyle.Quad),{Position=target,Rotation=20*i+120})
            burst.Completed:Once(function()
                Tween:Create(spark,TweenInfo.new(.9,Enum.EasingStyle.Quad,Enum.EasingDirection.In),
                    {Position=target+UDim2.fromScale(.02,.32),Rotation=20*i+360,BackgroundTransparency=1}):Play()
            end)
            burst:Play()
            game:GetService("Debris"):AddItem(spark,1.5)
        end
    end
end

local previous,previousAt=math.huge,0
local lastPhase=""
local noticeUntil=0
local notice=""
local seen=false
local playing=false
remote.OnClientEvent:Connect(function(kind)
    if kind=="FishStart" or kind=="TameStart" or kind=="CupStart" then
        playing=true
        card.Visible=false
    elseif kind=="ActivityEnd" or kind=="CupResult" then
        playing=false
    end
end)
while gui.Parent do
    local phase=state:GetAttribute("ReleasePhase") or "idle"
    local at=state:GetAttribute("ReleaseAt") or 0
    local remaining=math.max(0,math.ceil(at-workspace:GetServerTimeNow()))
    local build=state:GetAttribute("BuildVersion") or ""
    if at~=previousAt then
        previous=remaining+1
        previousAt=at
        noticeUntil=0
    end
    if phase~="live" or playing then card.Visible=false end
    badge.Visible=not playing and not card.Visible and phase~="idle" and (phase~="scheduled" or remaining<=3600)
    if phase=="scheduled" and badge.Visible then
        for _,threshold in {3600,1800,600,60} do
            if previous>threshold and remaining<=threshold then
                notice=string.format("Update in %d min",threshold/60)
                noticeUntil=time()+3
                Feedback.play("click")
            end
        end
        if remaining<=10 and remaining<previous then Feedback.play("click") end
        badge.Text=if remaining<=10 then "UPDATE  ·  "..remaining elseif time()<noticeUntil then notice
            else string.format("UPDATE  ·  %02d:%02d:%02d",remaining//3600,remaining//60%60,remaining%60)
    elseif phase=="live" then
        local claimed=player:GetAttribute("UpdateClaimed")==build
        badge.Text=build..(if claimed then "  ·  What's new" else "  ·  Claim gift")
        version.Text="ALLEY CAT SANCTUARY   /   "..build
        gift.Text=if claimed then "Gift collected" else string.format("Claim  %d Paw Coins  +  %d Scrap",
            state:GetAttribute("UpdateCoins") or 0,state:GetAttribute("UpdateScrap") or 0)
        gift.BackgroundColor3=if claimed then mint else gold
        gift.Interactable=not claimed
        if not playing and not seen and not claimed and player:GetAttribute("SanctuaryOrigin") then
            seen=true
            if lastPhase=="scheduled" or math.abs(workspace:GetServerTimeNow()-at)<2 then celebrate() end
            if not player:GetAttribute("InPawCup") then card.Visible=true end
        end
    elseif phase=="restart" then
        badge.Text=if player:GetAttribute("UpdateMoving") then "Saving · switching servers" else "Update · finishing activities"
    elseif phase=="paused" then
        badge.Text="Update paused · keep playing"
    end
    previous,lastPhase=remaining,phase
    task.wait(.15)
end
