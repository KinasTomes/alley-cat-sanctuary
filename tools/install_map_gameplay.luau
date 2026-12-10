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
local enumTypes = {Material=Enum.Material,shape=Enum.PartType,TopSurface=Enum.SurfaceType,BottomSurface=Enum.SurfaceType,
    KeyboardKeyCode=Enum.KeyCode,GamepadKeyCode=Enum.KeyCode,Exclusivity=Enum.ProximityPromptExclusivity}
local names = {shape="Shape",size="Size"}
local ids, pending = {}, {}
local function create(record)
    local object = Instance.new(record.kind)
    ids[record.id] = object
    for key, entry in record.props do
        local kind, value = entry[1], entry[2]
        local target = names[key] or key
        if kind == "Ref" then
            table.insert(pending, {object=object,key=target,id=value})
        elseif kind == "Vector3" then
            object[target] = Vector3.new(table.unpack(value))
        elseif kind == "CoordinateFrame" then
            object[target] = CFrame.new(table.unpack(value))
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
