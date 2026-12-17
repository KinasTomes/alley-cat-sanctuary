--!strict
-- Local cosmetic animation. Collection and the roll remain owned by the server.
local Run = game:GetService("RunService")
local coats = game.ReplicatedStorage:WaitForChild("CatTemplates"):WaitForChild("Coats")
local CatModel = require(game.ReplicatedStorage.Shared.CatModel)
local Rarity = require(game.ReplicatedStorage.Shared.Rarity)
local Feedback = require(script.Parent.GameFeedback)
local district = workspace:WaitForChild("Alley District")
local tracked = {}
local function add(station)
    if station.Name=="Reveal Origin" then add(station.Parent) return end
    if station.Name~="Lure Hideout" or not station:IsA("Model") then return end
    if tracked[station] then return end
    local origin=station:FindFirstChild("Reveal Origin")
    if not origin or not origin:IsA("BasePart") then return end
    local parts={}
    for _,p in station:GetDescendants() do
        if p:IsA("BasePart") and p~=origin then table.insert(parts,{p=p,cf=p.CFrame,alpha=p.Transparency}) end
    end
    local label=Instance.new("BillboardGui")
    label.Name,label.Size,label.StudsOffsetWorldSpace,label.MaxDistance = "Lure progress",UDim2.fromOffset(200,50),Vector3.new(0,4,0),45
    label.Parent=origin
    local text=Instance.new("TextLabel")
    text.BackgroundTransparency,text.Size,text.Font,text.TextSize = 1,UDim2.fromScale(1,1),Enum.Font.FredokaOne,16
    text.TextWrapped = true
    text.TextColor3,text.Parent=Color3.fromRGB(255,230,100),label
    local stroke=Instance.new("UIStroke",text) stroke.Thickness=2
    tracked[station]={parts=parts,origin=origin.CFrame,text=text,bowl=station.Parent}
end
for _,v in district:GetDescendants() do add(v) end
district.DescendantAdded:Connect(add)
local nextScan=0
Run.RenderStepped:Connect(function()
    local now=workspace:GetServerTimeNow()
    local camera=workspace.CurrentCamera
    if not camera then return end
    local scan=now>=nextScan
    if scan then nextScan=now+.1 end
    local viewing=camera.CFrame.Position
    for station,s in tracked do
        -- Poll idle bowls at 10 Hz. Keep rustles and leaps at render speed.
        if not scan and not s.shaking and not s.leaping then continue end
        if not station.Parent then
            if s.cat then s.cat:Destroy() end
            tracked[station]=nil
            continue
        end
        local enabled=s.bowl:GetAttribute("LureEnabled")==true
        local nearby=(s.origin.Position-viewing).Magnitude<100
        -- Idle hideouts across all 12 plots only need a visibility update on state changes.
        if enabled==s.enabled and not nearby and not s.shaking then
            if s.cat then s.cat:Destroy() s.cat=nil s.signature=nil end
            s.leaping=false
            continue
        end
        local deadline=s.bowl:GetAttribute("LureDeadline")
        local waiting=enabled and deadline and now<deadline
        local shaking=nearby and waiting and not Feedback.reducedMotion()
        if enabled~=s.enabled or shaking or s.shaking then
            for _,v in s.parts do
                if enabled~=s.enabled then v.p.Transparency=if enabled then v.alpha else 1 end
                v.p.CFrame=v.cf*(if shaking then CFrame.new(math.sin(now*22)*.07,0,0)*CFrame.Angles(0,0,math.sin(now*18)*.035) else CFrame.identity)
            end
        end
        s.enabled,s.shaking=enabled,shaking
        s.text.Text=if not enabled then "" elseif waiting then "Rustle… "..math.ceil(deadline-now).."s"
            elseif deadline then "Cat ready! Collect" else "Place bait"
        local breed=enabled and nearby and s.bowl:GetAttribute("LureBreed")
        local scale = s.bowl:GetAttribute("LureScale") or 1
        local trait = s.bowl:GetAttribute("LureTrait")
        local mutation = s.bowl:GetAttribute("LureMutation")
        local signature = if breed then table.concat({tostring(breed),tostring(scale),tostring(trait),tostring(mutation)},"|") else nil
        if signature~=s.signature then
            s.leaping=false
            if s.cat then s.cat:Destroy() s.cat=nil end
            s.signature=signature
            if breed then
                local source=coats:FindFirstChild(breed)
                if source and source:IsA("Model") then
                    s.breedName=source:GetAttribute("IndexName") or breed
                    local cat=CatModel.create(breed,scale,trait,mutation)
                    for _,p in cat:GetDescendants() do
                        if p:IsA("BasePart") then p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false end
                    end
                    cat.Name="Lured Cat"
                    cat.Parent=station
                    cat:PivotTo(CFrame.identity)
                    local cf,size=cat:GetBoundingBox()
                    s.offset=cat:GetPivot().Position.Y-cf.Position.Y+size.Y/2
                    s.cat,s.started=cat,now
                    s.leaping=true
                    Feedback.play("cat")
                end
            end
        end
        if s.cat and s.leaping then
            local t=if Feedback.reducedMotion() then 1 else math.clamp((now-s.started)/.6,0,1)
            s.leaping=t<1
            s.cat:PivotTo(s.origin*CFrame.new(0,0,1.8)*Feedback.catLeap(t,1.8,2.65)
                *CFrame.new(0,s.offset,0)*CFrame.Angles(0,math.pi,0))
        end
        if s.cat then
            local rarity=Rarity[s.bowl:GetAttribute("LureRarity") or 1]
            s.text.Text=(mutation and mutation.." " or "")..(s.breedName or breed).." · "..string.format("%.1f kg",s.bowl:GetAttribute("LureWeight") or 3).."\nCollect · "..rarity.name
            s.text.TextColor3=rarity.color
        else
            s.text.TextColor3=Color3.fromRGB(255,230,100)
        end
    end
end)
