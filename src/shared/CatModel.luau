--!strict

local CatModel = {}

local COLORS = {
    Tabby = Color3.fromRGB(153, 114, 91),
    OrangeCat = Color3.fromRGB(232, 138, 62),
    Tuxedo = Color3.fromRGB(46, 43, 55),
    Siamese = Color3.fromRGB(220, 193, 151),
    BritishShorthair = Color3.fromRGB(105, 124, 148),
    Persian = Color3.fromRGB(240, 220, 190),
}

function CatModel.create(breed: string, scale: number): Model
    local model = Instance.new("Model")
    model.Name = breed
    local color = COLORS[breed] or Color3.fromRGB(160, 160, 160)

    local function piece(name: string, offset: Vector3, size: Vector3, tint: Color3)
        local part = Instance.new("Part")
        part.Name = name
        part.Anchored = true
        part.CanCollide = false
        part.CanTouch = false
        part.CanQuery = false
        part.Size = size * scale
        part.Position = offset * scale
        part.Color = tint
        part.TopSurface = Enum.SurfaceType.Smooth
        part.BottomSurface = Enum.SurfaceType.Smooth
        part.Parent = model
    end

    piece("Body", Vector3.new(0, 0.6, 0.25), Vector3.new(1.15, 1.2, 1.75), color)
    piece("Head", Vector3.new(0, 1.25, -0.5), Vector3.new(1.3, 1, 1.1), color)
    piece("Tail", Vector3.new(0, 0.55, 1.25), Vector3.new(0.25, 0.3, 1), color)
    for _, side in { -1, 1 } do
        piece("Ear", Vector3.new(side * 0.43, 1.88, -0.48), Vector3.new(0.32, 0.45, 0.32), color)
        piece("Eye", Vector3.new(side * 0.29, 1.35, -1.06), Vector3.new(0.16, 0.16, 0.05), Color3.fromRGB(230, 220, 149))
    end
    model.WorldPivot = CFrame.identity
    return model
end

return CatModel
