--!strict
local Interface = require(script.Parent.Interface)
local CatIndex = {}
local tiers = {"Common","Uncommon","Rare","Epic","Legendary","Secret"}
local colors = {"A6B4CC","59E876","29C1FF","CB65FF","FFBF23","FF4A77"}

function CatIndex.mount(ui, claim: TextButton)
    local window, content = ui.window("Index")
    local coats = game:GetService("ReplicatedStorage").CatTemplates.Coats:GetChildren()
    local tab, selected = 1, nil
    local data
    local progress = Instance.new("Frame")
    progress.BackgroundColor3 = Color3.fromHex("151427")
    progress.Position,progress.Size,progress.Parent = UDim2.fromOffset(12,66),UDim2.new(1,-24,0,36),window
    local fill = Instance.new("Frame")
    fill.BackgroundColor3,fill.Size,fill.Parent = Color3.fromHex("45DB71"),UDim2.new(),progress
    local total = Interface.label(progress,"Loading...",20)
    local side = Instance.new("ScrollingFrame")
    side.Name,side.BackgroundTransparency,side.BorderSizePixel = "Selected Cat",1,0
    side.ScrollBarThickness,side.CanvasSize,side.AutomaticCanvasSize = 4,UDim2.new(),Enum.AutomaticSize.Y
    side.Parent = window
    local stack = Instance.new("UIListLayout")
    stack.SortOrder,stack.Padding,stack.Parent = Enum.SortOrder.LayoutOrder,UDim.new(0,8),side
    local detail = Instance.new("Frame")
    detail.BackgroundColor3,detail.Parent = Color3.fromHex("41425D"),side
    Interface.outline(detail,2)
    Interface.gradient(detail,"FFFFFF","7166A2",90)
    local name = Interface.label(detail,"",19)
    name.Position,name.Size,name.TextWrapped = UDim2.new(0,0,1,-68),UDim2.new(1,0,0,44),true
    local rarity = Interface.label(detail,"",17)
    rarity.Position,rarity.Size = UDim2.new(0,0,1,-26),UDim2.new(1,0,0,24)
    local reward = Interface.label(side,"",16)
    reward.TextWrapped,reward.Size,reward.LayoutOrder = true,UDim2.new(1,-6,0,46),1
    claim.Parent,claim.LayoutOrder,claim.Size = side,2,UDim2.new(1,-6,0,44)
    local bar = Instance.new("Frame")
    bar.BackgroundTransparency,bar.LayoutOrder = 1,-1
    local function resize()
        local small = window.AbsoluteSize.Y < 400
        bar.Parent = if small then window else content
        bar.Position = UDim2.fromOffset(154,6)
        bar.Size = if small then UDim2.new(1,-218,0,44) else UDim2.new(1,-4,0,44)
        local y = if small then 66 else 112
        side.Position,side.Size = UDim2.new(.68,4,0,y),UDim2.new(.32,-16,1,-y-10)
        detail.Size = UDim2.new(1,-6,0,if small then 148 else 202)
        progress.Size = if small then UDim2.new(.68,-20,0,36) else UDim2.new(1,-24,0,36)
        content.Position,content.Size = UDim2.fromOffset(12,112),UDim2.new(.68,-20,1,-124)
    end
    window:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    resize()
    local grid = Instance.new("Frame")
    grid.BackgroundTransparency,grid.Parent = 1,content
    local layout = Instance.new("UIGridLayout")
    layout.CellSize,layout.CellPadding = UDim2.new(.25,-8,0,114),UDim2.fromOffset(8,8)
    layout.SortOrder,layout.Parent = Enum.SortOrder.LayoutOrder,grid
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        grid.Size = UDim2.new(1,-4,0,layout.AbsoluteContentSize.Y)
    end)
    local summary = Interface.label(content,"",17)
    summary.TextWrapped,summary.AutomaticSize = true,Enum.AutomaticSize.Y
    summary.Size,summary.LayoutOrder = UDim2.new(1,-6,0,60),2
    local tabs = {}
    local rendered
    local function render()
        if not data then return end
        for i,b in tabs do b.BackgroundColor3 = Color3.fromHex(if tab==i then "118CD9" else "51526E") end
        grid.Visible,summary.Visible = tab==1,tab~=1
        if tab~=1 then
            local list = if tab==2 then data.variants else data.colossal
            summary.Text = if #list>0 then table.concat(list,"  •  ") else "None discovered yet"
        end
        if rendered==data then return end
        rendered = data
        local d = data.discovery
        total.Text = string.format("Discovered   %d / %d   %s",d.breeds,d.total,d.title)
        fill.Size = UDim2.fromScale(d.breeds/math.max(1,d.total),1)
        claim.Visible = d.canClaim
        reward.Text = if d.nextReward then string.format("%d%% reward\n+%d Golden Catnip",d.nextReward.pct,d.nextReward.catnip) else "All rewards claimed!"
        for _,child in grid:GetChildren() do
            if child:IsA("TextButton") then child:Destroy() end
        end
        table.sort(coats,function(a,b)
            local x,y = a:GetAttribute("IndexRarity") or 1,b:GetAttribute("IndexRarity") or 1
            return if x==y then a.Name<b.Name else x<y
        end)
        local focus = selected or data.index[1]
        for i,coat in coats do
            local breed = coat:GetAttribute("IndexName") or coat.Name
            local tier = coat:GetAttribute("IndexRarity") or 1
            local locked = not table.find(data.index,breed)
            local caption = if locked then "???" else breed
            local tile = Instance.new("TextButton")
            tile.Name,tile.Text,tile.LayoutOrder = "Breed "..i,"",i
            tile.BackgroundColor3,tile.Parent = Color3.fromHex(colors[tier]),grid
            Interface.gradient(tile,"FFFFFF","8575CE",70)
            Interface.outline(tile,2)
            Interface.studs(tile,16,tile.BackgroundColor3,.4)
            local model = Interface.portrait(tile,breed,locked)
            model.Position,model.Size = UDim2.fromOffset(0,1),UDim2.new(1,0,1,-35)
            local title = Interface.label(tile,caption,14)
            title.TextWrapped,title.Position,title.Size = true,UDim2.new(0,0,1,-37),UDim2.new(1,0,0,36)
            local function selectBreed()
                selected = breed
                side.CanvasPosition = Vector2.zero
                local old = detail:FindFirstChild("Cat Portrait")
                if old then old:Destroy() end
                local preview = Interface.portrait(detail,breed,locked)
                preview.Size = UDim2.new(1,0,1,-70)
                detail.BackgroundColor3 = tile.BackgroundColor3
                rarity.Text,name.Text = tiers[tier],caption
            end
            tile.Activated:Connect(selectBreed)
            if focus==breed or (not focus and i==1) then selectBreed() end
        end
    end
    for i,caption in {"Breeds","Mutations","Colossal"} do
        local b = Interface.button(bar,caption,function()
            tab = i
            content.CanvasPosition = Vector2.zero
            render()
        end)
        b.Size,b.Position = UDim2.new(1/3,-5,1,0),UDim2.fromScale((i-1)/3,0)
        tabs[i] = b
    end
    window:GetPropertyChangedSignal("Visible"):Connect(function()
        if window.Visible then render() end
    end)
    return function(payload)
        data = payload
        if window.Visible then render() end
    end
end
return CatIndex
