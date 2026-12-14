--!strict
local UI = require(script.Parent.Interface)
local Icons = require(script.Parent.Icons)
local hex = Color3.fromHex


local function place(obj: GuiObject, x, dx, y, w, dw, h)
    obj.Position, obj.Size = UDim2.new(x,dx,0,y), UDim2.new(w,dw,0,h)
end

local function skin(obj: GuiObject, color: string)
    obj.BackgroundColor3, obj.BorderSizePixel = hex(color), 0
    local corner = Instance.new("UICorner")
    corner.CornerRadius, corner.Parent = UDim.new(0,9), obj
    UI.outline(obj,2)
    UI.gradient(obj,"FFFFFF","ACA3DD",85)
end

local function box(parent: Instance, name: string, color: string?)
    local f = Instance.new("Frame")
    f.Name, f.Parent = name, parent
    if color then skin(f,color) else f.BackgroundTransparency = 1 end
    return f
end

local function label(parent: Instance, value: string, size: number)
    local l = UI.label(parent,value,size)
    l.TextScaled = true
    local limit = Instance.new("UITextSizeConstraint")
    limit.MaxTextSize, limit.Parent = size,l
    return l
end

local function button(parent: Instance, value: string, color: string, action: () -> ())
    local b = Instance.new("TextButton")
    b.Text, b.Name, b.Parent = "",value,parent
    skin(b,color)
    UI.studs(b,16,hex(color),.28)
    local caption = label(b,value,21)
    caption.Name = "Caption"
    place(caption,0,6,0,1,-12,44)
    b:GetPropertyChangedSignal("Interactable"):Connect(function()
        b.BackgroundColor3 = hex(if b.Interactable then color else "575D7E")
    end)
    b.Activated:Connect(action)
    return b,caption
end

local function icon(parent: Instance, key: string, x, dx, y, size)
    local i = Icons.new(parent,key)
    place(i,x,dx,y,0,size,size)
    return i
end

local function amount(n: number)
    local s = string.reverse(tostring(n)):gsub("(%d%d%d)","%1,")
    return (string.reverse(s):gsub("^,",""))
end

return {place=place,skin=skin,box=box,label=label,button=button,icon=icon,amount=amount}
