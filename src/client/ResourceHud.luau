--!strict
local Interface = require(script.Parent.Interface)
local Icons = require(script.Parent.Icons)
local Feedback = require(script.Parent.GameFeedback)
local TweenService = game:GetService("TweenService")
local ResourceHud = {}

local function exact(value: number): string
    local digits = string.format("%.0f",value)
    local grouped = digits:reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
    return grouped
end

function ResourceHud.format(value: number): string
    for _,unit in {{1e12,"T"},{1e9,"B"},{1e6,"M"},{1e3,"K"}} do
        if value>=unit[1] then
            local scaled = math.floor(value/unit[1]*10)/10
            return string.format("%.1f",scaled):gsub("%.0$","")..unit[2]
        end
    end
    return exact(value)
end

function ResourceHud.mount(gui: ScreenGui)
    local hud = Instance.new("Frame")
    hud.Name,hud.BackgroundTransparency,hud.ZIndex = "Resources",1,5
    hud.Parent = gui
    local rows = {}
    local values = {0,0,0}
    local names = {"Paw Coins","Scrap","Golden Catnip"}
    local colors = {"87FF48","BEE6FF","FFDB39"}
    for i,key in {"Coin","Scrap","Catnip"} do
        local row = Instance.new("TextButton")
        row.Name,row.Text,row.BackgroundTransparency = key,"",1
        row.AutoButtonColor = false
        row.Parent = hud
        local icon = Icons.new(row,key)
        local count = Interface.label(row,"0",38)
        count.Name,count.TextColor3,count.TextXAlignment = "Amount",Color3.fromHex(colors[i]),Enum.TextXAlignment.Left
        local limit = Instance.new("UITextSizeConstraint")
        limit.MinTextSize,limit.MaxTextSize,limit.Parent = 10,38,count
        local label = Interface.label(row,names[i],12)
        label.Name,label.TextColor3,label.TextXAlignment = "Resource Name",Color3.fromHex("FFFFFF"),Enum.TextXAlignment.Left
        local detail = false
        local function show(exactValue: boolean?)
            if exactValue ~= nil then detail = exactValue end
            count.Text = if detail then exact(values[i]) else ResourceHud.format(values[i])
        end
        row.MouseEnter:Connect(function() show(true) end)
        row.MouseLeave:Connect(function() show(false) end)
        row.Activated:Connect(function() show(not detail) end)
        local delta=Interface.label(row,"",17)
        delta.Name,delta.AnchorPoint,delta.Position,delta.Size="Delta",Vector2.new(1,0),UDim2.new(1,0,0,0),UDim2.fromOffset(110,28)
        delta.TextColor3,delta.TextXAlignment,delta.Visible=Color3.fromRGB(144,255,135),Enum.TextXAlignment.Right,false
        rows[i] = {row=row,icon=icon,count=count,label=label,show=show,delta=delta,token=0}
    end
    local income=Interface.label(hud,"",15)
    income.Name,income.TextColor3,income.TextScaled="Crew income",Color3.fromHex("9CFF6D"),true
    income.TextXAlignment=Enum.TextXAlignment.Left
    Instance.new("UITextSizeConstraint",income).MaxTextSize=16
    local function resize()
        local compact = gui.AbsoluteSize.X<1000 or gui.AbsoluteSize.Y<540
        local height = if compact then 37 else 58
        hud.AnchorPoint = if compact then Vector2.new(1,0) else Vector2.new(0,1)
        hud.Position = if compact then UDim2.new(1,-12,0,8) else UDim2.new(0,14,1,-12)
        hud.Size = UDim2.fromOffset(if compact then 132 else 330,height*3)
        local mobile = gui:GetAttribute("TouchHud")==true
        if mobile then
            height=30
            hud.AnchorPoint=Vector2.new(0,1)
            hud.Position=UDim2.new(0,if gui.AbsoluteSize.X<600 then 86 else 110,1,-6)
            hud.Size=UDim2.fromOffset(96,height*3)
        end
        income.Position=if mobile then UDim2.fromOffset(0,-21)
            elseif compact then UDim2.fromOffset(0,height*3) else UDim2.fromOffset(6,-22)
        income.Size=UDim2.new(1,0,0,20)
        for i,entry in rows do
            entry.label.Visible=not mobile
            entry.delta.Position = if compact then UDim2.fromOffset(-4,0) else UDim2.new(1,0,0,0)
            entry.row.Position,entry.row.Size = UDim2.fromOffset(0,(i-1)*height),UDim2.new(1,0,0,height)
            entry.icon.Size = UDim2.fromOffset(height,height)
            entry.count.Position,entry.count.Size = UDim2.fromOffset(height+6,0),UDim2.new(1,-height-6,0,height-16)
            entry.count.TextSize = if compact then 24 else 38
            entry.count.UIStroke.Thickness = if compact then 2.5 else 3.5
            entry.count.TextScaled = true
            entry.count.UITextSizeConstraint.MaxTextSize = if compact then 24 else 38
            entry.count.TextTruncate = Enum.TextTruncate.None
            entry.count.TextWrapped = false
            entry.label.Position,entry.label.Size = UDim2.fromOffset(height+6,height-16),UDim2.new(1,-height-6,0,16)
            entry.label.TextSize = if compact then 10 else 12
            if mobile then
                entry.count.Size=UDim2.new(1,-32,1,0)
                entry.count.Position=UDim2.fromOffset(32,0)
                entry.count.UITextSizeConstraint.MaxTextSize=19
                entry.delta.Position=UDim2.new(1,0,0,if i==1 then -48 else -18)
            end
        end
    end
    gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    gui:GetAttributeChangedSignal("TouchHud"):Connect(resize)
    resize()
    return function(coins: number, scrap: number, catnip: number, rate: number)
        income.Text="+"..(if rate>=1000 then ResourceHud.format(rate) else string.format("%.1f",rate)).."/min"
        local previous=values
        values = {coins,scrap,catnip}
        for i,entry in rows do
            entry.show()
            local difference=values[i]-previous[i]
            if difference~=0 then
                entry.token+=1
                local token=entry.token
                entry.delta.Text=(if difference>0 then "+" else "")..ResourceHud.format(difference)
                entry.delta.TextColor3=if difference>0 then Color3.fromRGB(144,255,135) else Color3.fromRGB(255,151,153)
                entry.delta.Visible=true
                if difference>0 then Feedback.play("reward") end
                task.delay(1.2,function() if token==entry.token then entry.delta.Visible=false end end)
                if not Feedback.reducedMotion() then
                    entry.icon.Rotation=-8
                    TweenService:Create(entry.icon,TweenInfo.new(.25,Enum.EasingStyle.Back),{Rotation=0}):Play()
                end
            end
        end
    end
end
return ResourceHud
