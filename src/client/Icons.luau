--!strict
-- Refined navigation art by Intelfy, inspired by Steal An Egg.
-- Source/version/credits: art/ui/virality-v1. Other icons are original game artwork.
local Icons = {}
local cells = {
    Shop=0, Index=1, Social=2,
    Cats=3, Sanctuary=4, Food=5,
    Bait=6, Collar=7, Coin=8,
}
local atlas = "rbxassetid://135388956655624"
-- Roblox scales uploaded textures to 1024 pixels.
local cellSize = 1024/3

function Icons.new(parent: Instance, key: string): ImageLabel
    local resourceCell = ({Coin=0,Scrap=1,Catnip=2})[key]
    local packCell = ({Shop=0,Index=1,Cats=2})[key]
    local cell = packCell or resourceCell or assert(cells[key], "Unknown icon "..key)
    local size = if resourceCell or packCell then 512 else cellSize
    local columns = if resourceCell or packCell then 2 else 3
    local icon = Instance.new("ImageLabel")
    icon.Name = "Icon"
    icon.BackgroundTransparency = 1
    icon.Image = if packCell then "rbxassetid://140348880901248" elseif resourceCell then "rbxassetid://78088803186519" else atlas
    icon.ImageRectOffset = Vector2.new(cell%columns*size,math.floor(cell/columns)*size)
    icon.ImageRectSize = Vector2.new(size,size)
    icon.Size = UDim2.fromOffset(48,48)
    icon.ScaleType = Enum.ScaleType.Fit
    local aspect = Instance.new("UIAspectRatioConstraint")
    aspect.AspectRatio = 1
    aspect.Parent = icon
    icon.Parent = parent
    return icon
end
return Icons
