-- Prepend a batch from gameplay-v1/studio-install.json. Install in Edit mode.
local district = workspace["Alley District"]
local storage = game:GetService("ServerStorage")
local backup = storage:FindFirstChild("Before P01 Integration")
if not backup then
    backup = Instance.new("Folder")
    backup.Name = "Before P01 Integration"
    backup.Parent = storage
    district:Clone().Parent = backup
    local scripts = Instance.new("Folder")
    scripts.Name = "Scripts"
    scripts.Parent = backup
    for _, script in {game.ServerScriptService.Server.Alley, game.ServerScriptService.Server.Main, game.StarterPlayer.StarterPlayerScripts.Client.CatVisuals} do
        script:Clone().Parent = scripts
    end
end
local enumTypes = {Material=Enum.Material,shape=Enum.PartType,TopSurface=Enum.SurfaceType,BottomSurface=Enum.SurfaceType,Face=Enum.NormalId,
    FrontSurface=Enum.SurfaceType,BackSurface=Enum.SurfaceType,LeftSurface=Enum.SurfaceType,RightSurface=Enum.SurfaceType,
    AlphaMode=Enum.AlphaMode,RenderFidelity=Enum.RenderFidelity,CollisionFidelity=Enum.CollisionFidelity,Font=Enum.Font,SizingMode=Enum.SurfaceGuiSizingMode,
    KeyboardKeyCode=Enum.KeyCode,GamepadKeyCode=Enum.KeyCode,Exclusivity=Enum.ProximityPromptExclusivity}
local names = {shape="Shape",size="Size"}
local ids, pending = {}, {}
local function create(record)
    local object
    if record.kind == "UnionOperation" then
        local library = assert(storage:FindFirstChild("Sanctuary Prop Masters"), "Missing Creator Store prop masters")
        local master = assert(library:FindFirstChild(record.props.Name[2], true), "Missing CSG prop master")
        object = master:Clone()
        object:ClearAllChildren()
    elseif record.kind == "MeshPart" then
        local master: MeshPart? = nil
        for _, libraryName in {"District Detail Masters", "Botanical Neighborhood Masters", "Sanctuary Prop Masters"} do
            local library = storage:FindFirstChild(libraryName) or workspace:FindFirstChild(libraryName)
            local candidate = library and library:FindFirstChild(record.props.Name[2], true)
            if candidate and candidate:IsA("MeshPart") and candidate.MeshId == record.props.MeshId[2] then
                master = candidate
                break
            end
        end
        assert(master, "Insert detail asset 88659027333136 and botanical asset 128107469802878 before installing mesh scenery")
        object = master:Clone()
        object:ClearAllChildren()
    else
        object = Instance.new(record.kind)
    end
    ids[record.id] = object
    for key, entry in record.props do
        local kind, value = entry[1], entry[2]
        local target = names[key] or key
        if key == "MeshId" then
            assert(object.MeshId == value, "Detail master asset differs from the build")
        elseif kind == "Content" then
            object[target] = value
        elseif kind == "Ref" then
            table.insert(pending, {object=object,key=target,id=value})
        elseif kind == "Vector3" then
            object[target] = Vector3.new(table.unpack(value))
        elseif kind == "CoordinateFrame" then
            object[target] = CFrame.new(table.unpack(value))
        elseif kind == "Color3" then
            object[target] = Color3.new(table.unpack(value))
        elseif kind == "UDim2" then
            object[target] = UDim2.new(table.unpack(value))
        elseif kind == "Color3uint8" then
            object.Color = Color3.fromRGB(math.floor(value/65536)%256, math.floor(value/256)%256, value%256)
        elseif enumTypes[key] then
            for _, item in enumTypes[key]:GetEnumItems() do
                if item.Value == value then object[target] = item break end
            end
        else
            object[target] = value
        end
    end
    for _, child in record.children do create(child).Parent = object end
    return object
end
if batch.district then
    local record = batch.district
    local children = record.children
    record.children = {}
    local replacement = create(record)
    -- Build off-world, then swap once, so a failed install preserves the visible map.
    for _, child in children do
        create(child).Parent = replacement
        task.wait()
    end
    for _, ref in pending do
        if ids[ref.id] then ref.object[ref.key] = ids[ref.id] end
    end
    local saved = storage:FindFirstChild("Before District Style")
    if not saved then
        saved = Instance.new("Folder")
        saved.Name = "Before District Style"
        saved.Parent = storage
        district:Clone().Parent = saved
    end
    district:Destroy()
    replacement.Parent = workspace
    for key, value in batch.lighting or {} do game:GetService("Lighting")[key] = value end
    game:GetService("ChangeHistoryService"):SetWaypoint("Styled Park Town Pier and Rooftops")
    return {descendants=#replacement:GetDescendants(), plots=#replacement.Plots:GetChildren()}
end
for _, record in batch.roots do
    local old = district:FindFirstChild(record.props.Name[2])
    if old then old:Destroy() end
    -- Flush each scenery model separately to keep parent operations small.
    local children = record.children
    record.children = {}
    local container = create(record)
    container.Parent = district
    for _, child in children do
        create(child).Parent = container
        task.wait()
    end
end
for _, ref in pending do
    if ids[ref.id] then ref.object[ref.key] = ids[ref.id] end
end
local oldFloor = district:FindFirstChild("The Alley")
if oldFloor then oldFloor:Destroy() end
for name, point in batch.anchors do
    local node = district[name]
    node.Position = Vector3.new(table.unpack(point))
    node.Transparency, node.CanCollide, node.CanQuery = 1, false, false
end
local index = 0
for _, node in district:GetChildren() do
    if node.Name == "Scrap Crate" then
        index += 1
        node.Position = Vector3.new(table.unpack(batch.scraps[index]))
        node.Transparency, node.CanCollide, node.CanQuery = 1, false, false
    end
end
district.Markers.AlleyEntry.Position = Vector3.new(table.unpack(batch.alley_entry))
for key, value in batch.lighting or {} do game:GetService("Lighting")[key] = value end
workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(90,70,490),Vector3.new(44,0,436))
game:GetService("ChangeHistoryService"):SetWaypoint("Installed playable P01 Alley and first plot")
return {plots=#district.Plots:GetChildren(), descendants=#district:GetDescendants()}
