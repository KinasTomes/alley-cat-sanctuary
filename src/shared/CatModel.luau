--!strict

local templates = game:GetService("ReplicatedStorage"):WaitForChild("CatTemplates")
local polished = templates:WaitForChild("Coats")
local CatModel = {}

local FALLBACK_COLORS: { [string]: Color3 } = {
    Sphynx = Color3.fromRGB(224, 186, 174),
    Bengal = Color3.fromRGB(214, 146, 72),
    Munchkin = Color3.fromRGB(196, 168, 134),
    NorwegianForest = Color3.fromRGB(222, 226, 232),
    SavannahF1 = Color3.fromRGB(226, 182, 98),
    Lykoi = Color3.fromRGB(76, 74, 84),
    Sokoke = Color3.fromRGB(134, 92, 62),
    Peterbald = Color3.fromRGB(204, 178, 168),
}

function CatModel.create(breed: string, scale: number, trait: string?, mutation: string?, collar: boolean?): Model
    local coat = polished:FindFirstChild(breed)
    local found = coat or templates:FindFirstChild(breed)
    local template = (found or templates:WaitForChild("Default")) :: Model
    local model = template:Clone()
    model.Name = breed
    if coat then model.WorldPivot = CFrame.identity end
    if not found then
        local tint = FALLBACK_COLORS[breed]
        if tint then
            for _, part in model:GetDescendants() do
                if part:IsA("BasePart") and part.Name ~= "Eye" then
                    part.Color = tint
                end
            end
        end
    end
    model:ScaleTo(scale)
    if trait == "Chonky" then
        local body = model:FindFirstChild("Body")
        if body and body:IsA("BasePart") then
            body.Size = Vector3.new(body.Size.X * 1.35, body.Size.Y, body.Size.Z * 1.1)
        end
    elseif trait == "OddEyed" then
        local eyeIndex = 0
        for _, part in model:GetDescendants() do
            if part:IsA("BasePart") and part.Name == "Eye" then
                eyeIndex += 1
                part.Material = Enum.Material.Neon
                part.Color = if eyeIndex == 1 then Color3.fromRGB(92, 224, 255) else Color3.fromRGB(255, 212, 76)
            end
        end
    elseif trait == "MidasPaw" then
        local tail = model:FindFirstChild("Tail")
        if tail and tail:IsA("BasePart") then
            tail.Material = Enum.Material.Neon
            tail.Color = Color3.fromRGB(255, 215, 72)
        end
    end
    if mutation then
        local style = {
            Drenched = { color = Color3.fromRGB(105, 178, 222), material = Enum.Material.SmoothPlastic },
            Frosted = { color = Color3.fromRGB(196, 238, 255), material = Enum.Material.Ice },
            Gilded = { color = Color3.fromRGB(240, 185, 74), material = Enum.Material.Metal },
            Spectral = { color = Color3.fromRGB(171, 148, 252), material = Enum.Material.ForceField },
        }
        local look = style[mutation]
        if look then
            for _, part in model:GetDescendants() do
                if part:IsA("BasePart") and (part.Name == "Body" or part.Name == "Tail") then
                    part.Material = look.material
                    part.Color = part.Color:Lerp(look.color, 0.62)
                end
            end
        end
    end
    if collar then
        local head = model:FindFirstChild("Head")
        if head and head:IsA("BasePart") then
            local tag = Instance.new("Part")
            tag.Name = "Gold Collar Tag"
            tag.Shape = Enum.PartType.Ball
            tag.Size = Vector3.new(0.21, 0.22, 0.1) * scale
            tag.Position = head.Position + Vector3.new(0, -0.42, -0.54) * scale
            tag.Material = Enum.Material.Metal
            tag.Color = Color3.fromRGB(255, 197, 78)
            tag.Anchored, tag.CanCollide, tag.CanTouch, tag.CanQuery = true, false, false, false
            tag.Parent = model
        end
    end
    return model
end

return CatModel
