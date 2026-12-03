--!strict

local Alley = {}
local PLOT_SIZE = 36

export type Plot = {
    model: Model,
    origin: Vector3,
    spawn: SpawnLocation,
    lure: ProximityPrompt,
    cardboard: ProximityPrompt,
    food: ProximityPrompt,
    cats: Folder,
}

local function block(parent: Instance, name: string, origin: Vector3, size: Vector3, color: Color3): Part
    local part = Instance.new("Part")
    part.Name = name
    part.Anchored = true
    part.Size = size
    part.Position = origin
    part.Color = color
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    part.Parent = parent
    return part
end

local function prompt(parent: Part, action: string, object: string): ProximityPrompt
    local result = Instance.new("ProximityPrompt")
    result.ActionText = action
    result.ObjectText = object
    result.RequiresLineOfSight = false
    result.Parent = parent
    return result
end

function Alley.create(index: number, owner: string): Plot
    local origin = Vector3.new(((index - 1) % 5) * PLOT_SIZE, 0, math.floor((index - 1) / 5) * PLOT_SIZE)
    local model = Instance.new("Model")
    model.Name = owner .. "'s Sanctuary"
    local brick = Color3.fromRGB(130, 76, 70)
    local paper = Color3.fromRGB(180, 135, 83)

    block(model, "Alley Floor", origin, Vector3.new(PLOT_SIZE, 1, PLOT_SIZE), Color3.fromRGB(92, 103, 105))
    block(model, "Brick Wall", origin + Vector3.new(0, 4.5, 17), Vector3.new(36, 8, 2), brick).Material = Enum.Material.Brick
    block(model, "Crew Mat", origin + Vector3.new(0, 0.55, 11), Vector3.new(24, 0.1, 7), Color3.fromRGB(53, 105, 100))
    block(model, "Cardboard Shelter", origin + Vector3.new(12, 2, 13), Vector3.new(5, 3, 4), paper)

    local bowl = block(model, "Lure Bowl", origin + Vector3.new(0, 0.8, 2), Vector3.new(0.6, 3, 3), Color3.fromRGB(244, 164, 93))
    bowl.Shape = Enum.PartType.Cylinder
    bowl.Orientation = Vector3.new(0, 0, 90)
    local food = block(model, "Food Bowl", origin + Vector3.new(13, 0.8, 2), Vector3.new(0.6, 3, 3), Color3.fromRGB(111, 194, 170))
    food.Shape = Enum.PartType.Cylinder
    food.Orientation = Vector3.new(0, 0, 90)
    local box = block(model, "Cardboard Pile", origin + Vector3.new(-13, 1.5, 2), Vector3.new(4, 2, 3), paper)
    block(model, "Small Box", box.Position + Vector3.new(-0.8, 1.5, 0), Vector3.new(2, 1, 2), paper:Lerp(Color3.new(1, 1, 1), 0.2))

    local spawn = Instance.new("SpawnLocation")
    spawn.Name = "Sanctuary Spawn"
    spawn.Anchored = true
    spawn.CanCollide = false
    spawn.Neutral = true
    spawn.Transparency = 1
    spawn.Size = Vector3.new(4, 1, 4)
    spawn.Position = origin + Vector3.new(0, 0, -9)
    spawn.Duration = 0
    spawn.Parent = model

    local cats = Instance.new("Folder")
    cats.Name = "Sanctuary Crew"
    cats.Parent = model

    local lurePrompt = prompt(bowl, "Place Dried Sardine", "Lure Bowl")
    local foodPrompt = prompt(food, "Refill Food", "Food Bowl")
    local cardboardPrompt = prompt(box, "Search", "Cardboard Pile")
    cardboardPrompt.HoldDuration = 1
    model.Parent = workspace
    return { model = model, origin = origin, spawn = spawn, lure = lurePrompt, food = foodPrompt, cardboard = cardboardPrompt, cats = cats }
end

local colors: { [string]: Color3 } = {
    Tabby = Color3.fromRGB(153, 114, 91),
    OrangeCat = Color3.fromRGB(232, 138, 62),
    Tuxedo = Color3.fromRGB(46, 43, 55),
}

function Alley.showCat(plot: Plot, slot: number, breed: string, scale: number)
    local model = Instance.new("Model")
    model.Name = breed
    local origin = plot.origin + Vector3.new((slot - 2.5) * 5.5, 0.6, 11)
    local color = colors[breed] or Color3.fromRGB(160, 160, 160)
    local function piece(name: string, offset: Vector3, size: Vector3, tint: Color3): Part
        local part = block(model, name, origin + offset * scale, size * scale, tint)
        part.CanCollide = false
        return part
    end

    piece("Body", Vector3.new(0, 0.6, 0.25), Vector3.new(1.15, 1.2, 1.75), color)
    piece("Head", Vector3.new(0, 1.25, -0.5), Vector3.new(1.3, 1, 1.1), color)
    piece("Tail", Vector3.new(0, 0.55, 1.25), Vector3.new(0.25, 0.3, 1), color)
    for _, side in { -1, 1 } do
        piece("Ear", Vector3.new(side * 0.43, 1.88, -0.48), Vector3.new(0.32, 0.45, 0.32), color)
        piece("Eye", Vector3.new(side * 0.29, 1.35, -1.06), Vector3.new(0.16, 0.16, 0.05), Color3.fromRGB(230, 220, 149))
    end
    model.Parent = plot.cats
end

return Alley
