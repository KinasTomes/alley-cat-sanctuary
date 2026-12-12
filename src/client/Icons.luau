--!strict
-- Original game icon atlas. Coordinates and source prompt are in art/ui/icons-v1.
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
    local cell = assert(cells[key], "Unknown icon "..key)
    local icon = Instance.new("ImageLabel")
    icon.Name = "Icon"
    icon.BackgroundTransparency = 1
    icon.Image = atlas
    icon.ImageRectOffset = Vector2.new(cell%3*cellSize,math.floor(cell/3)*cellSize)
    icon.ImageRectSize = Vector2.new(cellSize,cellSize)
    icon.Size = UDim2.fromOffset(48,48)
    icon.ScaleType = Enum.ScaleType.Fit
    local aspect = Instance.new("UIAspectRatioConstraint")
    aspect.AspectRatio = 1
    aspect.Parent = icon
    icon.Parent = parent
    return icon
end
return Icons
