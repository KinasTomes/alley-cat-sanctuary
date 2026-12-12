-- Prepend `local batch = ...` from market-v1/studio-install.json, one stall at a time.
local scenery = workspace["Alley District"]["P01 Scenery"]
local storage = game:GetService("ServerStorage")
local backup = storage:FindFirstChild("Before Street Markets")
if not backup then
    backup = Instance.new("Folder")
    backup.Name = "Before Street Markets"
    backup.Parent = storage
end
local enumTypes = {Material=Enum.Material,shape=Enum.PartType,Face=Enum.NormalId,Font=Enum.Font,SizingMode=Enum.SurfaceGuiSizingMode,
    RenderFidelity=Enum.RenderFidelity,CollisionFidelity=Enum.CollisionFidelity}
local ids, pending = {}, {}
local masters = {}
for _, n in game:GetDescendants() do
    if n:IsA("MeshPart") then masters[n.MeshId] = n end
end
local function create(record)
    local object
    if record.kind == "MeshPart" then
        local master = masters[record.props.MeshId[2]]
        assert(master, "Existing Blender detail mesh is missing")
        object = master:Clone()
        object:ClearAllChildren()
    else
        object = Instance.new(record.kind)
    end
    ids[record.id] = object
    for key, entry in record.props do
        local kind, value = entry[1], entry[2]
        local target = if key == "size" then "Size" elseif key == "shape" then "Shape" else key
        if key == "MeshId" then
            assert(object.MeshId == value)
        elseif key == "InitialSize" then
            -- Read-only; the clone already carries the mesh's native size.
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
            for _, option in enumTypes[key]:GetEnumItems() do
                if option.Value == value then object[target] = option break end
            end
        else
            object[target] = value
        end
    end
    for _, recordChild in record.children do create(recordChild).Parent = object end
    return object
end
local replacement = create(batch)
for _, ref in pending do
    if ids[ref.id] then ref.object[ref.key] = ids[ref.id] end
end
assert(replacement:FindFirstChild("Market Counter"), "Missing interaction association")
local current = assert(scenery:FindFirstChild(replacement.Name), "Street stall is missing")
if not backup:FindFirstChild(current.Name) then current:Clone().Parent = backup end
current.Parent = nil
replacement.Parent = scenery
current:Destroy()
game:GetService("ChangeHistoryService"):SetWaypoint("Detailed street market stall")
return {name=replacement.Name, descendants=#replacement:GetDescendants(), backup=backup:GetFullName()}
