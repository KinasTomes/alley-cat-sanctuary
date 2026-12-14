--!strict
-- Local cosmetic animation. Collection and the roll remain owned by the server.
local Run = game:GetService("RunService")
local coats = game.ReplicatedStorage:WaitForChild("CatTemplates"):WaitForChild("Coats")
local district = workspace:WaitForChild("Alley District")
local tracked = {}
local function add(station)
    if station.Name~="Lure Hideout" or not station:IsA("Model") then return end
    local origin=station:FindFirstChild("Reveal Origin")
    if not origin or not origin:IsA("BasePart") then return end
    local parts={}
    for _,p in station:GetDescendants() do
        if p:IsA("BasePart") and p~=origin then table.insert(parts,{p=p,cf=p.CFrame,alpha=p.Transparency}) end
    end
    local label=Instance.new("BillboardGui")
    label.Name,label.Size,label.StudsOffsetWorldSpace,label.MaxDistance = "Lure progress",UDim2.fromOffset(130,32),Vector3.new(0,4,0),45
    label.Parent=origin
    local text=Instance.new("TextLabel")
    text.BackgroundTransparency,text.Size,text.Font,text.TextSize = 1,UDim2.fromScale(1,1),Enum.Font.FredokaOne,19
    text.TextColor3,text.Parent=Color3.fromRGB(255,230,100),label
    local stroke=Instance.new("UIStroke",text) stroke.Thickness=2
    tracked[station]={parts=parts,origin=origin.CFrame,text=text,bowl=station.Parent}
end
for _,v in district:GetDescendants() do add(v) end
district.DescendantAdded:Connect(add)
Run.RenderStepped:Connect(function()
    local now=workspace:GetServerTimeNow()
    for station,s in tracked do
        if not station.Parent then
            if s.cat then s.cat:Destroy() end
            tracked[station]=nil
            continue
        end
        local enabled=s.bowl:GetAttribute("LureEnabled")==true
        local deadline=s.bowl:GetAttribute("LureDeadline")
        local waiting=enabled and deadline and now<deadline
        for _,v in s.parts do
            v.p.Transparency=if enabled then v.alpha else 1
            v.p.CFrame=v.cf*(if waiting then CFrame.new(math.sin(now*22)*.07,0,0)*CFrame.Angles(0,0,math.sin(now*18)*.035) else CFrame.identity)
        end
        s.text.Text=if not enabled then "" elseif waiting then "Rustle… "..math.ceil(deadline-now).."s"
            elseif deadline then "Cat ready! Collect" else "Place bait"
        local breed=enabled and s.bowl:GetAttribute("LureBreed")
        if breed~=s.breed then
            if s.cat then s.cat:Destroy() s.cat=nil end
            s.breed=breed
            if breed then
                local source=coats:FindFirstChild(breed)
                if source and source:IsA("Model") then
                    local cat=source:Clone()
                    for _,p in cat:GetDescendants() do
                        if p:IsA("BasePart") then p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false end
                    end
                    cat.Name="Lured Cat"
                    cat:ScaleTo(.8)
                    cat.Parent=station
                    cat:PivotTo(CFrame.identity)
                    local cf,size=cat:GetBoundingBox()
                    s.offset=cat:GetPivot().Position.Y-cf.Position.Y+size.Y/2
                    s.cat,s.started=cat,now
                end
            end
        end
        if s.cat then
            local t=math.clamp((now-s.started)/.55,0,1)
            local hop=math.sin(t*math.pi)*2
            s.cat:PivotTo(s.origin*CFrame.new(0,s.offset+hop,t*1.8)*CFrame.Angles(0,math.pi,0))
        end
    end
end)
