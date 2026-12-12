-- Run once in Edit after importing Roblox-ApprovedCats.glb into the private test place.
local root = assert(workspace:FindFirstChild("Alley Cat | Breeds"), "Approved breed import is not present")
local records = {}
local function bones(parent)
    local children = {}
    for _, bone in parent:GetChildren() do
        if bone:IsA("Bone") then
            table.insert(children, {name=bone.Name, cf={bone.CFrame:GetComponents()}, children=bones(bone)})
        end
    end
    return children
end
for _, mesh in root:GetDescendants() do
    if mesh:IsA("MeshPart") then
        local surface = mesh:FindFirstChildOfClass("SurfaceAppearance")
        local texture = if mesh.TextureID ~= "" then mesh.TextureID else surface and surface.ColorMap or ""
        assert(texture ~= "", "Missing approved coat: " .. mesh.Name)
        assert(not records[mesh.Name], "Duplicate breed mesh: " .. mesh.Name)
        records[mesh.Name] = {
            mesh=mesh.MeshId, texture=texture,
            size={mesh.Size.X,mesh.Size.Y,mesh.Size.Z},
            meshSize={mesh.MeshSize.X,mesh.MeshSize.Y,mesh.MeshSize.Z},
            cf={mesh.CFrame:GetComponents()}, bones=bones(mesh),
        }
    end
end
return {json=game:GetService("HttpService"):JSONEncode(records)}
