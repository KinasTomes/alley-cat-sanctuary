--!strict

local Alley = {}

export type Plot = {
    origin: Vector3,
    spawn: SpawnLocation,
    lures: { ProximityPrompt },
    upgrade: ProximityPrompt,
    shelter: Part,
    catTree: Model,
    cardboard: ProximityPrompt,
    food: ProximityPrompt,
}

local city = workspace["Alley District"]
local markers = city.Markers
local town = city["Old Town"]
local townMarkers = town.Markers

local function prompt(parent: Instance): ProximityPrompt
    return (assert(parent:FindFirstChildOfClass("ProximityPrompt"), parent:GetFullName()))
end

local plots: { [number]: Plot } = {}
for _, model in city.Plots:GetChildren() do
    local slot = tonumber(model.Name:match("^Plot (%d+)$"))
    if slot and model:IsA("Model") then
        local shelter = model["Cardboard Shelter"] :: Part
        local plot: Plot = {
            origin = model:GetPivot().Position,
            spawn = model["Sanctuary Spawn"] :: SpawnLocation,
            lures = { prompt(model["Lure Bowl"]), prompt(model["Lure Bowl 2"]), prompt(model["Lure Bowl 3"]) },
            catTree = model["Cat Tree"] :: Model,
            upgrade = prompt(shelter),
            shelter = shelter,
            cardboard = prompt(model["Cardboard Pile"]),
            food = prompt(model["Food Bowl"]),
        }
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
        chest = prompt(town["Hidden Chest"]),
        shopSalmon = prompt(town["Smoked Salmon Counter"]),
        townEntry = (townMarkers.Entry :: BasePart).CFrame,
        townReturn = (markers["Old Town Return"] :: BasePart).CFrame,
        fish = prompt(city["Fishing Pier"]),
        shopDried = prompt(city["Bait Stall"]),
        shopMackerel = prompt(city["Mackerel Counter"]),
        parkEntry = (markers.ParkEntry :: BasePart).CFrame,
        alleyEntry = (markers.AlleyEntry :: BasePart).CFrame,
        wildZones = {
            [2] = { root = city, spots = { markers["Wild Spot 1"] :: BasePart, markers["Wild Spot 2"] :: BasePart } },
            [3] = { root = town, spots = { townMarkers["Wild Spot 1"] :: BasePart, townMarkers["Wild Spot 2"] :: BasePart } },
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

return Alley
