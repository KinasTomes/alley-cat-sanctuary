--!strict
local Prompts = game:GetService("ProximityPromptService")
local player = game:GetService("Players").LocalPlayer
local Interface = require(script.Parent.Interface)
local Icons = require(script.Parent.Icons)
local Resources = require(script.Parent.ResourceHud)
local MobileHud = {}

local function round(frame: GuiObject)
    Instance.new("UICorner",frame).CornerRadius=UDim.new(0,10)
    Interface.outline(frame,2.6)
end

function MobileHud.mount(gui,card)
    local challenge=gui["Sanctuary Panel"]["Park Activity"]
    local hud=Instance.new("Frame")
    hud.Name,hud.BackgroundTransparency,hud.Size="Mobile HUD",1,UDim2.fromScale(1,1)
    hud.Parent=gui.Navigation
    local bar=Instance.new("Frame")
    bar.Name,bar.AnchorPoint,bar.Position="Next upgrade",Vector2.new(.5,0),UDim2.new(.5,0,0,6)
    bar.Size,bar.BackgroundColor3,bar.Parent=UDim2.new(.5,0,0,32),Color3.fromHex("6840AC"),hud
    Instance.new("UISizeConstraint",bar).MaxSize=Vector2.new(380,32)
    round(bar)
    Interface.gradient(bar,"FFFFFF","8960C4",90)
    local fill=Instance.new("Frame")
    fill.Name,fill.Size,fill.BackgroundColor3="Progress",UDim2.new(),Color3.fromHex("FFDB44")
    fill.Parent=bar
    Instance.new("UICorner",fill).CornerRadius=UDim.new(0,10)
    Interface.gradient(fill,"FFFFBC","FF8A13",90)
    local level=Interface.label(bar,"",16)
    level.TextScaled=true
    Instance.new("UITextSizeConstraint",level).MaxTextSize=17
    level.Position,level.Size=UDim2.fromOffset(21,0),UDim2.new(1,-28,1,0)
    local home=Icons.new(bar,"Sanctuary")
    home.Position=UDim2.fromOffset(-19,-8)
    local goal=Interface.label(bar,"",15)
    goal.Position,goal.Size=UDim2.fromOffset(0,34),UDim2.new(1,0,0,36)
    goal.TextWrapped,goal.TextScaled=true,true
    Instance.new("UITextSizeConstraint",goal).MaxTextSize=15
    local weather=Interface.label(hud,"",13)
    weather.Size,weather.Position=UDim2.fromOffset(150,22),UDim2.new(1,-158,1,-24)
    local function syncText()
        weather.Text=card.WeatherLabel.Text
        goal.Text=card.ObjectiveLabel:GetAttribute("ShortGoal") or card.ObjectiveLabel.Text
    end
    card.WeatherLabel:GetPropertyChangedSignal("Text"):Connect(syncText)
    card.ObjectiveLabel:GetPropertyChangedSignal("Text"):Connect(syncText)
    card.ObjectiveLabel:GetAttributeChangedSignal("ShortGoal"):Connect(syncText)
    syncText()

    local action=Instance.new("TextButton")
    action.Name,action.Text,action.Visible="Action","",false
    action.AnchorPoint,action.Position=Vector2.new(.5,1),UDim2.new(.5,0,1,-12)
    action.Size,action.BackgroundColor3=UDim2.fromOffset(168,48),Color3.fromHex("FFDA46")
    action.Parent=hud
    round(action)
    Interface.studs(action,14,Color3.fromHex("FFBB37"),.3)
    Interface.gradient(action,"FFFFCE","FF891F",90)
    local caption=Interface.label(action,"",20)
    caption.Position,caption.Size=UDim2.fromOffset(28,0),UDim2.new(1,-34,1,0)
    caption.TextScaled=true
    Instance.new("UITextSizeConstraint",caption).MaxTextSize=20
    local bait=Icons.new(action,"Bait")
    bait.Position,bait.Size=UDim2.fromOffset(-20,-5),UDim2.fromOffset(58,58)
    local paw=Icons.new(action,"Cats")
    paw.Position,paw.Size=bait.Position,bait.Size
    local arrow=Interface.label(action,"↓",32)
    arrow.Position,arrow.Size=UDim2.fromOffset(0,-40),UDim2.new(1,0,0,36)
    local scale=Instance.new("UIScale",action)
    action.MouseButton1Down:Connect(function() scale.Scale=.94 end)
    action.MouseButton1Up:Connect(function() scale.Scale=1 end)
    action.MouseLeave:Connect(function() scale.Scale=1 end)

    -- Mirror only instant prompts already offered by Roblox. Hold actions stay native.
    local current: ProximityPrompt?=nil
    local deadlineChanged: RBXScriptConnection?=nil
    local breedChanged: RBXScriptConnection?=nil
    local first=false
    local function refresh()
        hud.Visible=gui:GetAttribute("TouchHud")==true and not challenge.Visible
        local prompt=current
        local target=prompt and prompt.Parent
        action.Visible=false
        if not prompt or not target or not prompt.Enabled then return end
        local bowl=target:GetAttribute("LureEnabled")
        local deadline=target:GetAttribute("LureDeadline")
        if bowl~=nil then
            local origin=player:GetAttribute("SanctuaryOrigin")
            local plot=target.Parent
            if not bowl or not plot or not plot:IsA("Model") or typeof(origin)~="Vector3"
                or (plot:GetPivot().Position-origin).Magnitude>1 then return end
            if deadline and not target:GetAttribute("LureBreed") then return end
        end
        paw.Visible=deadline~=nil or prompt.ActionText:match("^Offer")~=nil
        bait.Visible=not paw.Visible
        caption.Text=if bowl then (if deadline then "Collect cat!" else "Place bait!")
            elseif prompt.ActionText:match("^Offer") then "Tame cat!" else prompt.ActionText
        arrow.Visible=first and bowl==true and not gui.FeedbackLabel.Visible
        action.Visible=true
    end
    local function selectPrompt(prompt: ProximityPrompt?)
        if deadlineChanged then deadlineChanged:Disconnect() deadlineChanged=nil end
        if breedChanged then breedChanged:Disconnect() breedChanged=nil end
        current=prompt
        if prompt and prompt.Parent then
            deadlineChanged=prompt.Parent:GetAttributeChangedSignal("LureDeadline"):Connect(refresh)
            breedChanged=prompt.Parent:GetAttributeChangedSignal("LureBreed"):Connect(refresh)
        end
        refresh()
    end
    Prompts.PromptShown:Connect(function(prompt)
        if prompt.HoldDuration==0 and (prompt.ActionText=="Place selected bait"
            or prompt.ActionText:match("^Cast ") or prompt.ActionText:match("^Offer ")) then
            selectPrompt(prompt)
        end
    end)
    Prompts.PromptHidden:Connect(function(prompt)
        if current==prompt then selectPrompt(nil) end
    end)
    action.Activated:Connect(function()
        local prompt=current
        if prompt and action.Visible and prompt.Enabled and prompt.Parent and prompt.HoldDuration==0 then
            prompt:InputHoldBegin()
            prompt:InputHoldEnd()
        end
    end)
    gui:GetAttributeChangedSignal("TouchHud"):Connect(refresh)
    gui.FeedbackLabel:GetPropertyChangedSignal("Visible"):Connect(refresh)
    challenge:GetPropertyChangedSignal("Visible"):Connect(refresh)
    refresh()

    local popup=Instance.new("Frame")
    popup.Name,popup.AnchorPoint,popup.Position="Unlocked",Vector2.new(.5,0),UDim2.new(.5,0,0,45)
    popup.BackgroundColor3,popup.Size,popup.Visible=Color3.fromHex("262039"),UDim2.fromOffset(260,56),false
    popup.Parent=hud
    round(popup)
    local icon=Icons.new(popup,"Sanctuary")
    icon.Position=UDim2.fromOffset(6,4)
    local message=Interface.label(popup,"",16)
    message.Position,message.Size=UDim2.fromOffset(54,0),UDim2.new(1,-56,1,0)
    message.TextColor3,message.TextWrapped=Color3.fromHex("FFDD60"),true
    local lastTier,lastZone=nil,nil
    local serial=0
    return function(data)
        first=data.journey=="firstCat"
        local zone=if data.rooftops then 5 elseif data.pier then 4 elseif data.oldTown then 3 elseif data.park then 2 else 1
        if lastTier and lastZone and (data.tier>lastTier or zone>lastZone) and hud.Visible then
            local names={"Alley","City Park","Old Town","Fisherman's Pier","Mansion Rooftops"}
            message.Text=if zone>lastZone then names[zone].." unlocked!" else "Sanctuary Lv."..data.tier.." unlocked!"
            popup.Visible,goal.Visible=true,false
            serial+=1
            local token=serial
            task.delay(3,function()
                if token==serial then popup.Visible,goal.Visible=false,true end
            end)
        end
        lastTier,lastZone=data.tier,zone
        local cost,scrap=data.upgradeCoins,data.upgradeScrap
        local progress=if cost and scrap then math.min(1,data.coins/cost,data.scrap/scrap) else 1
        fill.Size=UDim2.fromScale(progress,1)
        local needs=if cost and scrap then Resources.format(cost).." coins + "..scrap.." scrap" else "MAX"
        level.Text=(if data.vip then "VIP  " else "").."Lv."..data.tier.."   •   "..needs
        refresh()
    end
end
return MobileHud
