-- Prepend a local `batch` table decoded from review-v1/map-review.json.
local offset = Vector3.new(1800, 0, 0)
local library = batch.library == true
local parent = if library then game:GetService("ServerStorage") else workspace
local name = if library then "Shared Map Components" else "Map Design P01"
local root = parent:FindFirstChild(name)
if root then
    assert(root:GetAttribute("Source") == "tools/build_map_review.py", "An unrelated review folder already exists")
else
    root = Instance.new("Folder")
    root.Name = name
    root:SetAttribute("Source", "tools/build_map_review.py")
    root:SetAttribute("ReviewOffset", if library then Vector3.zero else offset)
    root.Parent = parent
end

local count = 0
for _, record in batch.models do
    local folder = root
    if not library then
        folder = root:FindFirstChild(record.zone)
        if not folder then
            folder = Instance.new("Folder")
            folder.Name = record.zone
            folder.Parent = root
        end
    end
    assert(not folder:FindFirstChild(record.name), "This model is already installed: " .. record.name)
    local model = Instance.new("Model")
    model.Name = record.name
    model:SetAttribute("AssetID", record.asset or "")
    model:SetAttribute("PlacementID", record.instance or "")
    local delta = if library then Vector3.zero else offset
    local pivot = Instance.new("Part")
    pivot.Name = "Pivot"
    pivot.Anchored = true
    pivot.Transparency = 1
    pivot.CanCollide, pivot.CanTouch, pivot.CanQuery = false, false, false
    pivot.Size = Vector3.new(.1, .1, .1)
    pivot.Position = Vector3.new(table.unpack(record.pivot)) + delta
    pivot.Parent = model
    model.PrimaryPart = pivot
    for i, entry in record.parts do
        local part = Instance.new(if entry.shape == "wedge" then "WedgePart" else "Part")
        part.Name = "Part " .. i
        if part:IsA("Part") then
            part.Shape = if entry.shape == "ball" then Enum.PartType.Ball elseif entry.shape == "cylinder" then Enum.PartType.Cylinder else Enum.PartType.Block
        end
        part.Size = Vector3.new(table.unpack(entry.size))
        local r = entry.rotation
        local pos = Vector3.new(table.unpack(entry.position)) + delta
        part.CFrame = CFrame.new(pos.X, pos.Y, pos.Z, r[1][1], r[1][2], r[1][3], r[2][1], r[2][2], r[2][3], r[3][1], r[3][2], r[3][3])
        part.Color = Color3.fromHex(entry.color)
        part.Material = Enum.Material.SmoothPlastic
        part.Anchored = true
        part.CanCollide = entry.collide
        part.CanQuery = entry.collide
        part.CanTouch = false
        part.TopSurface = Enum.SurfaceType.Smooth
        part.BottomSurface = Enum.SurfaceType.Smooth
        part.Parent = model
    end
    model.Parent = folder
    count += #record.parts + 1
    if count >= 600 then
        count = 0
        task.wait()
    end
end
game:GetService("ChangeHistoryService"):SetWaypoint("Assembled map review batch")
return {models = #batch.models, root = root:GetFullName()}
