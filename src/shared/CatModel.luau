--!strict

local templates = game:GetService("ReplicatedStorage"):WaitForChild("CatTemplates")
local CatModel = {}

function CatModel.create(breed: string, scale: number): Model
    local template = (templates:FindFirstChild(breed) or templates:WaitForChild("Default")) :: Model
    local model = template:Clone()
    model.Name = breed
    model:ScaleTo(scale)
    return model
end

return CatModel
