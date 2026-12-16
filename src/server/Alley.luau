--!strict

local Alley = {}

export type Plot = {
    model: Model,
    origin: Vector3,
    crewOrigin: Vector3?,
    spawn: SpawnLocation,
    lures: { ProximityPrompt },
    upgrade: ProximityPrompt,
    shelter: Part,
    catTree: Model,
    villaTrim: Model,
    mansionTrim: Model,
    cardboard: ProximityPrompt,
    food: ProximityPrompt,
}

local city = workspace["Alley District"]
local markers = city.Markers
local town = city["Old Town"]
local townMarkers = town.Markers
local pier = city["Fisherman's Pier"]
local pierMarkers = pier.Markers
local rooftops = city["Mansion Rooftops"]
local roofMarkers = rooftops.Markers

local function prompt(parent: Instance): ProximityPrompt
    return (assert(parent:FindFirstChildOfClass("ProximityPrompt"), parent:GetFullName()))
end

local plots: { [number]: Plot } = {}
for _, model in city.Plots:GetChildren() do
    local slot = tonumber(model.Name:match("^Plot (%d+)$"))
    if slot and model:IsA("Model") then
        local shelter = model["Cardboard Shelter"] :: Part
        local crewOrigin = model:FindFirstChild("Crew Origin")
        local plot: Plot = {
            model = model,
            origin = model:GetPivot().Position,
            crewOrigin = if crewOrigin and crewOrigin:IsA("BasePart") then crewOrigin.Position else nil,
            spawn = model["Sanctuary Spawn"] :: SpawnLocation,
            lures = {
                prompt(model["Lure Bowl"]),
                prompt(model["Lure Bowl 2"]),
                prompt(model["Lure Bowl 3"]),
                prompt(model["Lure Bowl 4"]),
                prompt(model["Lure Bowl 5"]),
            },
            catTree = model["Cat Tree"] :: Model,
            villaTrim = model["Villa Trim"] :: Model,
            mansionTrim = model["Mansion Trim"] :: Model,
            upgrade = prompt(shelter),
            shelter = shelter,
            cardboard = prompt(model["Cardboard Pile"]),
            food = prompt(model["Food Bowl"]),
        }
        -- Extend the two authored rows with the same bowl and its matching hideout.
        for index, offset in {Vector3.new(-6,0,0),Vector3.new(6,0,0)} do
            local source = plot.lures[if index==1 then 4 else 5].Parent :: BasePart
            local bowl = source:Clone()
            bowl.Name = "Lure Bowl "..(index+5)
            bowl.CFrame += offset
            for _,part in bowl:GetDescendants() do
                if part:IsA("BasePart") then part.CFrame += offset end
            end
            bowl.Parent = model
            table.insert(plot.lures,prompt(bowl))
        end
        plots[slot] = plot
        for _, lure in plot.lures do
            lure.Enabled = false
        end
        plot.upgrade.Enabled = false
        plot.cardboard.Enabled = false
        plot.food.Enabled = false
        plot.spawn.Enabled = false
    end
end

function Alley.getPlot(slot: number): Plot?
    return plots[slot]
end

function Alley.allPlots(): { [number]: Plot }
    return plots
end

local function wildSpots(markersFolder: Instance, zone: number): {BasePart}
    local spots = { markersFolder["Wild Spot 1"] :: BasePart, markersFolder["Wild Spot 2"] :: BasePart }
    local dens = city:FindFirstChild("Wild Hideouts")
    if dens then
        for index = 3, 4 do
            table.insert(spots, dens["Spot " .. zone .. "-" .. index] :: BasePart)
        end
    end
    return spots
end

function Alley.getCity()
    local scraps: { ProximityPrompt } = {}
    for _, item in city:GetChildren() do
        if item:IsA("BasePart") and item.Name == "Scrap Crate" then
            table.insert(scraps, prompt(item))
        end
    end
    return {
        root = city,
        scraps = scraps,
        enter = prompt(city["City Park Gate"]),
        exit = prompt(city["Alley Gate"]),
        enterTown = prompt(city["Old Town Gate"]),
        exitTown = prompt(town["City Park Return"]),
        enterPier = prompt(town["Fisherman's Pier Gate"]),
        exitPier = prompt(pier["Old Town Return"]),
        enterRooftops = prompt(pier["Mansion Rooftops Gate"]),
        exitRooftops = prompt(rooftops["Pier Return"]),
        chest = prompt(town["Hidden Chest"]),
        shopSalmon = prompt(town["Smoked Salmon Counter"]),
        shopTuna = prompt(pier["Bluefin Tuna Counter"]),
        shopKoi = prompt(rooftops["Golden Koi Counter"]),
        townEntry = (townMarkers.Entry :: BasePart).CFrame,
        townReturn = (markers["Old Town Return"] :: BasePart).CFrame,
        pierEntry = (pierMarkers.Entry :: BasePart).CFrame,
        rooftopsEntry = (roofMarkers.Entry :: BasePart).CFrame,
        fish = prompt(city["Fishing Pier"]),
        pierFish = prompt(pier["Pier Fishing Spot"]),
        shopDried = prompt(city["Bait Stall"]),
        shopMackerel = prompt(city["Mackerel Counter"]),
        parkEntry = (markers.ParkEntry :: BasePart).CFrame,
        alleyEntry = (markers.AlleyEntry :: BasePart).CFrame,
        wildZones = {
            [2] = { root = city, spots = wildSpots(markers, 2) },
            [3] = { root = town, spots = wildSpots(townMarkers, 3) },
            [4] = { root = pier, spots = wildSpots(pierMarkers, 4) },
            [5] = { root = rooftops, spots = wildSpots(roofMarkers, 5) },
        },
    }
end

function Alley.wildPrompt(parent: Instance, spot: BasePart): ProximityPrompt
    local marker = spot:Clone()
    local control = prompt(marker)
    control.Enabled = true
    marker.Parent = parent
    return control
end

function Alley.showFurniture(plot: Plot, owned: { [string]: boolean })
    local placed = plot.model:FindFirstChild("Furniture")
    if placed then
        for _, model in placed:GetChildren() do
            for _, part in model:GetDescendants() do
                if part:IsA("BasePart") and part.Name ~= "Pivot" then
                    part.Transparency = if owned[model.Name] then 0 else 1
                end
            end
        end
        return
    end
    local original = plot.model:FindFirstChild("Purchased Furnishings")
    if original then original:Destroy() end
    local folder = Instance.new("Folder")
    folder.Name = "Purchased Furnishings"
    folder.Parent = plot.model
    local palette = {
        Color3.fromRGB(211, 166, 126), Color3.fromRGB(151, 180, 155), Color3.fromRGB(135, 92, 72),
        Color3.fromRGB(133, 161, 176), Color3.fromRGB(147, 89, 121),
    }
    local function prop(name: string, pos: Vector3, size: Vector3, color: Color3, material: Enum.Material)
        local part = Instance.new("Part")
        part.Name, part.Position, part.Size = name, plot.origin + pos, size
        part.Color, part.Material = color, material
        part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
        part.Parent = folder
    end
    for index, tint in palette do
        if owned[tostring(index)] then
            local x = (index - 3) * 4.9
            local y = if index >= 3 then 1.6 else 0.72
            prop("Seat", Vector3.new(x, y, -13.5), Vector3.new(2.7, 0.38, 2.1), tint, Enum.Material.Fabric)
            if index >= 2 then
                prop("Back rest", Vector3.new(x, y + 0.57, -14.45), Vector3.new(2.6, 1.0, 0.24), tint, Enum.Material.Fabric)
            end
            if index >= 3 then
                for _, side in { -1, 1 } do
                    prop("Furniture Post", Vector3.new(x + side, 1.05, -13.5), Vector3.new(0.27, 1.1, 1.9), tint, Enum.Material.WoodPlanks)
                end
            end
        end
    end
end

function Alley.syncShelterStyle(plot: Plot)
    local visual = plot.shelter:FindFirstChild("Visual")
    if visual then
        local matte = plot.shelter:FindFirstChild("Matte Finish") ~= nil
        for _, part in visual:GetDescendants() do
            if part:IsA("BasePart") and part.Name == "Wall" then
                part.Color = plot.shelter.Color
                part.Material = if matte then Enum.Material.SmoothPlastic else plot.shelter.Material
            end
        end
    end
end

return Alley
