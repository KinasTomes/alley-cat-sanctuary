--!strict

local Alley = {}

export type Plot = {
    origin: Vector3,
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
        local plot: Plot = {
            origin = model:GetPivot().Position,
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
            [2] = { root = city, spots = { markers["Wild Spot 1"] :: BasePart, markers["Wild Spot 2"] :: BasePart } },
            [3] = { root = town, spots = { townMarkers["Wild Spot 1"] :: BasePart, townMarkers["Wild Spot 2"] :: BasePart } },
            [4] = { root = pier, spots = { pierMarkers["Wild Spot 1"] :: BasePart, pierMarkers["Wild Spot 2"] :: BasePart } },
            [5] = { root = rooftops, spots = { roofMarkers["Wild Spot 1"] :: BasePart, roofMarkers["Wild Spot 2"] :: BasePart } },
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
