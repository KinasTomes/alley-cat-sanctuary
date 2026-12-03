--!strict

local Alley = {}
local PLOT_SIZE = 36

export type Plot = {
    model: Model,
    origin: Vector3,
    spawn: SpawnLocation,
    lures: { ProximityPrompt },
    upgrade: ProximityPrompt,
    shelter: Part,
    cardboard: ProximityPrompt,
    food: ProximityPrompt,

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
    local shelter = block(model, "Cardboard Shelter", origin + Vector3.new(12, 2, 13), Vector3.new(5, 3, 4), paper)

    local bowl = block(model, "Lure Bowl", origin + Vector3.new(-3, 0.8, 2), Vector3.new(0.6, 3, 3), Color3.fromRGB(244, 164, 93))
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

    local secondBowl = block(model, "Lure Bowl 2", origin + Vector3.new(3, 0.8, 2), bowl.Size, bowl.Color)
    secondBowl.Shape = bowl.Shape
    secondBowl.Orientation = bowl.Orientation
    local firstPrompt = prompt(bowl, "Place selected bait", "Lure Bowl 1")
    local secondPrompt = prompt(secondBowl, "Place selected bait", "Lure Bowl 2")
    firstPrompt.MaxActivationDistance = 6
    secondPrompt.MaxActivationDistance = 6
    secondPrompt.KeyboardKeyCode = Enum.KeyCode.F
    local foodPrompt = prompt(food, "Refill Food", "Food Bowl")
    foodPrompt.MaxActivationDistance = 6
    local cardboardPrompt = prompt(box, "Search for Sardine", "Cardboard Pile")
    cardboardPrompt.HoldDuration = 1
    local upgradePrompt = prompt(shelter, "Upgrade sanctuary", "Cozy Hideout")
    upgradePrompt.MaxActivationDistance = 7
    model.Parent = workspace
    return {
        model = model, origin = origin, spawn = spawn, lures = { firstPrompt, secondPrompt },
        cardboard = cardboardPrompt, food = foodPrompt, shelter = shelter,
        upgrade = upgradePrompt,
    }
end

function Alley.makeCity(maxPlayers: number)
    local city = Instance.new("Folder")
    city.Name = "Alley District"
    local rows = math.max(1, math.ceil(maxPlayers / 5))
    local stone = Color3.fromRGB(88, 100, 103)
    local grass = Color3.fromRGB(99, 143, 102)
    local sand = Color3.fromRGB(206, 181, 129)
    local orange = Color3.fromRGB(217, 144, 77)

    local depth = rows * PLOT_SIZE + 31
    block(city, "The Alley", Vector3.new(72, -0.1, depth / 2 - 43), Vector3.new(202, 1, depth), stone)
    local scraps = {}
    for _, x in { 0, 36, 72 } do
        local pile = block(city, "Scrap Crate", Vector3.new(x, 1.5, -28), Vector3.new(3, 2, 3), orange)
        local search = prompt(pile, "Search for Scrap", "Scrap Crate")
        search.HoldDuration = 1
        table.insert(scraps, search)
    end

    local shop = block(city, "Bait Stall", Vector3.new(106, 2, -28), Vector3.new(8, 3, 5), sand)
    local shopDried = prompt(shop, "Buy Dried Sardine", "Bait Stall")
    -- Attach the two shop prompts at distinct points so both are selectable.
    local mackerelPost = block(city, "Mackerel Counter", Vector3.new(117, 1.5, -28), Vector3.new(4, 2, 4), sand)
    local shopMackerel = prompt(mackerelPost, "Buy Fresh Mackerel", "Bait Stall")
    local gate = block(city, "City Park Gate", Vector3.new(144, 2, -30), Vector3.new(10, 3, 2), grass)
    local enter = prompt(gate, "Unlock / enter", "City Park")

    local park = Vector3.new(72, 0, -145)
    block(city, "City Park", park, Vector3.new(88, 1, 65), grass)
    block(city, "Garden Path", park + Vector3.new(0, 0.52, 0), Vector3.new(12, 0.1, 58), sand)
    local pond = block(city, "Pond", park + Vector3.new(24, 0.58, -4), Vector3.new(29, 0.15, 25), Color3.fromRGB(87, 157, 182))
    pond.CanCollide = false
    local bench = block(city, "Fishing Pier", park + Vector3.new(12, 1, -4), Vector3.new(7, 1, 7), sand)
    local fish = prompt(bench, "Cast line", "City Park Pond")
    for _, offset in { Vector3.new(-34, 0, -22), Vector3.new(-29, 0, 12), Vector3.new(31, 0, -24), Vector3.new(32, 0, 19) } do
        block(city, "Tree Trunk", park + offset + Vector3.new(0, 3.5, 0), Vector3.new(1.4, 6, 1.4), orange)
        local crown = block(city, "Tree Canopy", park + offset + Vector3.new(0, 7, 0), Vector3.new(7, 6, 7), grass)
        crown.Shape = Enum.PartType.Ball
    end
    local exit = prompt(block(city, "Alley Gate", park + Vector3.new(0, 2, 25), Vector3.new(10, 3, 2), stone), "Go to the Alley", "The Alley")

    city.Parent = workspace
    return {
        root = city, scraps = scraps, enter = enter, exit = exit, fish = fish, shopDried = shopDried, shopMackerel = shopMackerel,
        parkEntry = CFrame.new(park + Vector3.new(0, 4, 18)),
        alleyEntry = CFrame.new(144, 4, -22),
        wildSpots = { park + Vector3.new(-18, 0.5, -10), park + Vector3.new(-20, 0.5, 14) },
    }
end

function Alley.wildPrompt(parent: Instance, pos: Vector3): ProximityPrompt
    local marker = block(parent, "Wild Spot", pos, Vector3.new(3, 1, 3), Color3.new(1, 1, 1))
    marker.Transparency = 1
    marker.CanCollide = false
    return prompt(marker, "Offer Fresh Mackerel", "Wild Cat")
end

return Alley
