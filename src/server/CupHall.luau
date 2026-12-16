--!strict
local Players=game:GetService("Players")
local CatModel=require(game.ReplicatedStorage.Shared.CatModel)
local Cup=require(game.ReplicatedStorage.Shared.PawCup)
local Hall={}
local gold=Color3.fromHex("FFDC51")

local function surface(part)
    local gui=Instance.new("SurfaceGui",part)
    gui.Face=Enum.NormalId.Front
    gui.LightInfluence=0
    gui.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud
    gui.PixelsPerStud=45
    return gui
end
local function label(parent,y,h,size,color)
    local t=Instance.new("TextLabel",parent)
    t.Size,t.Position=UDim2.fromScale(1,h),UDim2.fromScale(0,y)
    t.BackgroundTransparency,t.TextColor3,t.TextSize,t.Font=1,color,size,Enum.Font.FredokaOne
    t.TextScaled=true
    Instance.new("UITextSizeConstraint",t).MaxTextSize=size
    Instance.new("UIStroke",t).Thickness=2
    return t
end
local function board(part,title,color)
    local gui=surface(part)
    label(gui,0,.14,42,color).Text=title.."  •  TOP 10"
    local lines={}
    for i=1,10 do
        local t=label(gui,.14+(i-1)*.084,.081,27,if i<=3 then gold else Color3.new(1,1,1))
        t.BackgroundColor3,t.BackgroundTransparency=color,if i%2==0 then .86 else 1
        lines[i]=t
    end
    return function(rows)
        for i,t in lines do
            local row=rows[i]
            t.Text=if row then string.format("#%d    %s    %d",Cup.rank(rows,row.score),row.name,row.score)
                elseif i==1 then "Set the first score!" else "—"
        end
    end
end
local function statue(parent,position,row)
    local ok,avatar=pcall(Players.CreateHumanoidModelFromUserIdAsync,Players,row.id)
    if not parent.Parent then if ok then avatar:Destroy() end return end
    if ok then
        local human=avatar:FindFirstChildOfClass("Humanoid")
        if human then human.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None end
        avatar:ScaleTo(.78)
        for _,v in avatar:GetDescendants() do
            if v:IsA("BasePart") then
                v.Anchored,v.CanCollide,v.CanTouch,v.CanQuery=true,false,false,false
            elseif v:IsA("LuaSourceContainer") then v:Destroy() end
        end
        local cf,size=avatar:GetBoundingBox()
        avatar:PivotTo(avatar:GetPivot()+(position+Vector3.yAxis*(size.Y/2)-cf.Position))
        avatar.Parent=parent
    end
end

function Hall.start()
    local hall=workspace["Trading Plaza"]:WaitForChild("Weekly Paw Cup")
    local global=board(hall.Global,"GLOBAL",Color3.fromHex("C59AFF"))
    local localBoard=board(hall.Server,"SERVER",Color3.fromHex("61FCD9"))
    local header=surface(hall.Marquee)
    label(header,0,.56,66,gold).Text="★  WEEKLY PAW CUP  ★"
    local timer=label(header,.56,.4,42,Color3.new(1,1,1))
    local prompt=Instance.new("ProximityPrompt",hall["Enter cup"])
    prompt.ActionText,prompt.ObjectText,prompt.RequiresLineOfSight="Play","Weekly Paw Cup",false
    prompt.MaxActivationDistance=9
    local ends=0
    task.spawn(function()
        while hall.Parent do
            local left=math.max(0,ends-os.time())
            timer.Text=string.format("%dd  %02d:%02d:%02d",left//86400,left//3600%24,left//60%60,left%60)
            task.wait(1)
        end
    end)
    local slots={}
    for i=1,3 do
        local block=hall["Podium "..i]
        slots[i]={text=label(surface(block),0,1,34,Color3.new(1,1,1)),top=hall["Top "..i]}
    end
    return {prompt=prompt,update=function(world,server,deadline,previous)
        ends=deadline
        global(world)
        localBoard(server)
        for i,slot in slots do
            local row=world[i]
            slot.text.Text=if row then "#"..Cup.rank(world,row.score).."  "..row.name else "#"..i
            local signature=if row then row.id..row.breed else ""
            if slot.signature==signature then continue end
            slot.signature=signature
            if slot.model then slot.model:Destroy() end
            local model=Instance.new("Model",hall)
            model.Name="Winners "..i
            slot.model=model
            local pos=slot.top.Position+Vector3.yAxis*.12
            local cat=CatModel.create(if row then row.breed else ({"Tabby","Persian","Tuxedo"})[i],if row then .65 else 1)
            cat:PivotTo(CFrame.new(pos+Vector3.new(if row then -1.48 else 0,0,-.65)))
            cat.Parent=model
            if row then task.spawn(statue,model,pos+Vector3.new(.68,0,.35),row) end
        end
        if previous and previous[1] and hall:GetAttribute("WinnerWeek")~=deadline then
            hall:SetAttribute("WinnerWeek",deadline)
            local old=hall:FindFirstChild("Champion")
            if old then old:Destroy() end
            local trophy=CatModel.create(previous[1].breed,1.1,nil,"Gilded")
            trophy.Name="Champion"
            trophy:PivotTo(CFrame.new(-95,13.75,-92))
            trophy.Parent=hall
            local tag=Instance.new("BillboardGui",trophy.Body)
            tag.Size,tag.StudsOffset,tag.MaxDistance=UDim2.fromOffset(260,38),Vector3.yAxis*2,70
            label(tag,0,1,18,gold).Text="Champion • "..previous[1].name
        end
    end}
end

local function part(parent,name,cf,size,color)
    local p=Instance.new("Part")
    p.Name,p.Size,p.CFrame,p.Color=name,size,cf,color
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
    p.Material=Enum.Material.SmoothPlastic
    p.Parent=parent
    return p
end
function Hall.decorate(player,plot,rec)
    if not rec then return end
    if plot and rec.best>=400 then
        local awards=plot.model:FindFirstChild("Cup Awards") or Instance.new("Folder",plot.model)
        awards.Name="Cup Awards"
        local base=CFrame.new(plot.origin+Vector3.new(16,.1,-15))
        if not awards:FindFirstChild("Pole") then
            part(awards,"Pole",base*CFrame.new(0,3,0),Vector3.new(.16,6,.16),gold)
            local flag=part(awards,"Flag",base*CFrame.new(-1.6,5,0),Vector3.new(3.2,2,.1),Color3.fromHex("8241D8"))
            for _,face in {Enum.NormalId.Front,Enum.NormalId.Back} do
                local gui=surface(flag)
                gui.Face=face
                local icon=Instance.new("ImageLabel",gui)
                icon.BackgroundTransparency,icon.Size=1,UDim2.fromScale(1,1)
                icon.Image,icon.ScaleType="rbxassetid://135388956655624",Enum.ScaleType.Fit
                icon.ImageRectOffset,icon.ImageRectSize=Vector2.new(0,341),Vector2.new(341,341)
            end
        end
        if rec.best>=850 and not awards:FindFirstChild("Cup") then
            local cf=base*CFrame.new(-5,0,0)
            part(awards,"Plinth",cf*CFrame.new(0,.6,0),Vector3.new(2,1.2,2),Color3.fromHex("462760"))
            part(awards,"Stem",cf*CFrame.new(0,1.65,0),Vector3.new(.4,1,.4),gold)
            part(awards,"Cup",cf*CFrame.new(0,2.38,0),Vector3.new(1.75,1.75,1.75),gold).Shape=Enum.PartType.Ball
            for _,side in {-1,1} do
                part(awards,"Handle",cf*CFrame.new(side*.94,2.5,0),Vector3.new(.4,.75,.4),gold)
            end
            part(awards,"Rim",cf*CFrame.new(0,2.99,0)*CFrame.Angles(0,0,math.pi/2),Vector3.new(.22,1.85,1.85),gold).Shape=Enum.PartType.Cylinder
        end
    end
    local char=player.Character
    local head=char and char:FindFirstChild("Head")
    if not head or head:GetAttribute("CupRank")==rec.rank then return end
    head:SetAttribute("CupRank",rec.rank)
    local old=head:FindFirstChild("Cup Prize")
    if old then old:Destroy() end
    if rec.rank<=0 or rec.rank>10 then return end
    local folder=Instance.new("Folder",head)
    folder.Name="Cup Prize"
    if rec.rank<=3 then
        for i=1,12 do
            local cf=head.CFrame*CFrame.Angles(0,i*math.pi/6,0)*CFrame.new(0,.95,.64)
            local gem=part(folder,"Crown",cf,Vector3.new(.39,if i%2==0 then .66 else .34,.12),
                if rec.rank==1 then Color3.fromHSV(i/12,.86,1) else gold)
            gem.Massless=true
            gem.Anchored=false
            local weld=Instance.new("WeldConstraint",gem)
            weld.Part0,weld.Part1=head,gem
        end
    else
        local aura=Instance.new("Sparkles",head)
        aura.Name,aura.SparkleColor="Star Aura",Color3.fromHex("DB88FF")
        folder.Destroying:Connect(function() aura:Destroy() end)
    end
end
return Hall
