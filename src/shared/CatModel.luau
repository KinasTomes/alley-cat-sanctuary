--!strict

local templates = game:GetService("ReplicatedStorage"):WaitForChild("CatTemplates")
local polished = templates:WaitForChild("Coats")
local CatModel = {}
local eyeAnchors = require(script.Parent.EyeAnchors)

function CatModel.create(breed: string, scale: number, trait: string?, mutation: string?, collar: boolean?): Model
    local template = (polished:FindFirstChild(breed) or polished:WaitForChild("Tabby")) :: Model
    local model = template:Clone()
    model.Name = breed
    model.WorldPivot = CFrame.identity
    model:ScaleTo(scale)
    if trait == "Chonky" then
        local body = model:FindFirstChild("Body")
        if body and body:IsA("BasePart") then
            body.Size = Vector3.new(body.Size.X * 1.35, body.Size.Y, body.Size.Z * 1.1)
        end
    elseif trait == "OddEyed" then
        local body = model:FindFirstChild("Body")
        if body and body:IsA("BasePart") then
            for side, anchor in eyeAnchors[breed] or eyeAnchors.Tabby do
                local color = if side == 1 then Color3.fromRGB(50,174,224) else Color3.fromRGB(227,171,51)
                local p = Instance.new("Part")
                p.Name, p.Size = "Odd Eye", Vector3.new(.30,.36,.035) * scale
                p.CFrame = body.CFrame * CFrame.new((anchor + Vector3.new(if side==1 then -.055 else .020,-.060,-.029)) * scale)
                p.Color, p.Material, p.Transparency = color, Enum.Material.SmoothPlastic, .52
                p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
                p.CastShadow, p.Parent = false, model
                -- Ball Parts clamp their visible radius; a sphere mesh preserves the flat oval.
                local lens = Instance.new("SpecialMesh")
                lens.MeshType, lens.Parent = Enum.MeshType.Sphere, p
                local glow = Instance.new("PointLight")
                glow.Color, glow.Brightness, glow.Range, glow.Shadows = color, .18, 1.2, false
                glow.Parent = p
            end
        end
    elseif trait == "MidasPaw" then
        local tail = model:FindFirstChild("Tail")
        if tail and tail:IsA("BasePart") then
            tail.Material = Enum.Material.Neon
            tail.Color = Color3.fromRGB(255, 215, 72)
        else
            local tip = model:FindFirstChild("Tail_03", true)
            if tip and tip:IsA("Bone") then
                local glow = Instance.new("PointLight")
                glow.Name = "Midas Glow"
                glow.Color = Color3.fromRGB(255, 215, 72)
                glow.Brightness, glow.Range = 0.5, 2
                glow.Parent = tip
            end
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
        local head = model:FindFirstChild("Head", true)
        if head and (head:IsA("BasePart") or head:IsA("Bone")) then
            local tag = Instance.new("Part")
            tag.Name = "Gold Collar Tag"
            tag.Shape = Enum.PartType.Ball
            tag.Size = Vector3.new(0.21, 0.22, 0.1) * scale
            local body = model:FindFirstChild("Body")
            if head:IsA("Bone") and body and body:IsA("BasePart") then
                tag.Position = body.Position + Vector3.new(0, -body.Size.Y * 0.35, -body.Size.Z / 2 - 0.02 * scale)
            else
                local position = if head:IsA("Bone") then head.WorldPosition else head.Position
                tag.Position = position + Vector3.new(0, -0.42, -0.54) * scale
            end
            tag.Material = Enum.Material.Metal
            tag.Color = Color3.fromRGB(255, 197, 78)
            tag.Anchored, tag.CanCollide, tag.CanTouch, tag.CanQuery = true, false, false, false
            tag.Parent = model
        end
    end
    return model
end

return CatModel
