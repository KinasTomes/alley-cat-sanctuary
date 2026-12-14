--!strict

local GameMenu = {}
local Interface = require(script.Parent.Interface)
local Icons = require(script.Parent.Icons)
local TradeMenu = require(script.Parent.TradeMenu)

function GameMenu.start(gui: ScreenGui, remote: RemoteEvent, ui)
    local function round(parent: GuiObject)
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 9)
        corner.Parent = parent
    end

    local function button(parent: Instance, text: string, action: () -> ()): TextButton
        return Interface.button(parent, text, action)
    end

    local shopWindow, shop = ui.window("Shop")
    local socialWindow, social = ui.window("Social")
    local function section(name: string): Frame
        local frame = Instance.new("Frame")
        frame.Name, frame.BackgroundTransparency = name, 1
        frame.Size, frame.AutomaticSize, frame.Parent = UDim2.new(1,0,0,0), Enum.AutomaticSize.Y, social
        frame.LayoutOrder = 1
        local layout = Instance.new("UIListLayout")
        layout.Padding, layout.SortOrder, layout.Parent = UDim.new(0,10), Enum.SortOrder.LayoutOrder, frame
        return frame
    end
    local rankings, trading, market = section("Rankings"), section("Trading"), section("Marketplace")
    local tabs = Instance.new("Frame")
    tabs.Name, tabs.BackgroundTransparency = "Social Tabs", 1
    tabs.Size, tabs.LayoutOrder, tabs.Parent = UDim2.new(1,0,0,44), 0, social
    local controls = {}
    local function socialTab(selected: Frame)
        for frame,control in controls do
            frame.Visible = frame == selected
            control.BackgroundColor3 = Color3.fromHex(if frame==selected then "A45AFF" else "444669")
        end
        socialWindow.Heading.Text = if selected==trading then "Trading Plaza" elseif selected==market then "Cat Marketplace" else "Rankings"
        social.CanvasPosition = Vector2.zero
    end
    local function reveal(frame: Frame)
        if not socialWindow.Visible then ui.open("Social") end
        socialTab(frame)
    end
    for i,frame in {rankings,trading,market} do
        local control = button(tabs,if frame==market then "Market" else frame.Name,function()
            socialTab(frame)
            if frame==market then remote:FireServer("MarketBrowse") end
        end)
        control.Size,control.Position = UDim2.new(1/3,-7,1,0),UDim2.fromScale((i-1)/3,0)
        controls[frame] = control
    end
    socialTab(trading)
    require(script.Parent.MarketMenu).mount(market,remote,function() reveal(market) end)
    local panel = shop :: Instance

    local nextOrder = 0
    local function addButton(text: string, action: () -> ()): TextButton
        nextOrder += 1
        local control = button(panel, text, action)
        control.ZIndex, control.LayoutOrder = 4, nextOrder
        return control
    end

    local function addLine(text: string): TextLabel
        nextOrder += 1
        local label = Instance.new("TextLabel")
        label.BackgroundTransparency, label.TextColor3 = 1, Color3.fromHex("FFFFFF")
        label.Font, label.TextSize = Enum.Font.BuilderSansBold, 17
        label.TextXAlignment, label.TextWrapped = Enum.TextXAlignment.Left, true
        label.Size, label.AutomaticSize = UDim2.new(1, 0, 0, 0), Enum.AutomaticSize.Y
        label.Text, label.ZIndex, label.LayoutOrder = text, 4, nextOrder
        label.Parent = panel
        return label
    end

    local banner = Interface.label(shop,"★   SANCTUARY FURNITURE   ★",25)
    banner.Size,banner.TextColor3 = UDim2.new(1,0,0,38),Color3.fromHex("FFDF4B")
    local shelf = Instance.new("Frame")
    shelf.Name,shelf.BackgroundTransparency,shelf.Parent = "Furniture",1,shop
    shelf.Size = UDim2.new(1,-6,0,382)
    local grid = Instance.new("UIGridLayout")
    grid.CellSize,grid.CellPadding = UDim2.new(1/3,-8,0,184),UDim2.fromOffset(10,10)
    grid.SortOrder,grid.Parent = Enum.SortOrder.LayoutOrder,shelf
    local colors = {"FFB53E","FF749F","34D9FE","9675FF","FFE142"}
    local collar = addButton("Gold Collar", function() remote:FireServer("BuyCollar") end)
    local pass = addButton("Roblox · Auto-collect ready cats", function() remote:FireServer("ShopPrompt", "AutoCollect") end)
    local product = addButton("Roblox · Golden Catnip", function() remote:FireServer("ShopPrompt", "Catnip") end)
    collar.LayoutOrder, pass.LayoutOrder, product.LayoutOrder = 30,31,32
    pass.Visible, product.Visible = false, false
    local decor = {}
    for index = 1, 5 do
        local control = addButton("", function() remote:FireServer("BuyFurniture", index) end)
        control.Name,control.Parent = "Furniture"..index,shelf
        control.BackgroundColor3 = Color3.fromHex(colors[index])
        Interface.gradient(control,"FFFFFF","958DD3",70)
        Interface.outline(control,2)
        Interface.studs(control,18,control.BackgroundColor3,.31,184)
        local itemName = Interface.label(control,"",19)
        itemName.Name,itemName.Size = "ItemName",UDim2.new(1,0,0,30)
        local mood = Interface.label(control,"",15)
        mood.Name,mood.Position,mood.Size = "Mood",UDim2.fromOffset(0,28),UDim2.new(1,0,0,18)
        local price = Interface.label(control,"",16)
        price.Name,price.BackgroundTransparency,price.TextWrapped = "Price",0,true
        price.Size,price.Position = UDim2.new(1,-12,0,44),UDim2.new(0,6,1,-50)
        round(price)
        local preview = Instance.new("ViewportFrame")
        preview.Name, preview.Size, preview.Position = "Furniture Portrait", UDim2.new(1,0,0,88), UDim2.fromOffset(0,45)
        preview.BackgroundTransparency, preview.Parent = 1, control
        preview.Ambient, preview.LightColor = Color3.fromRGB(210,210,210), Color3.new(1,1,1)
        local district = workspace:FindFirstChild("Alley District")
        local plot = district and district:FindFirstChild("Plots") and district.Plots:FindFirstChild("Plot 1")
        local furniture = plot and plot:FindFirstChild("Furniture")
        local source = furniture and furniture:FindFirstChild(tostring(index))
        if source and source:IsA("Model") then
            local model = source:Clone()
            for _, n in model:GetDescendants() do
                if n:IsA("BasePart") and n.Name~="Pivot" then n.Transparency=0 end
            end
            model:PivotTo(if index==5 then CFrame.Angles(0,math.pi,0) else CFrame.identity)
            model.Parent = preview
            local cf,size = model:GetBoundingBox()
            local camera = Instance.new("Camera")
            camera.FieldOfView = 40
            local radius = math.max(size.X,size.Y,size.Z)
            camera.CFrame = CFrame.lookAt(cf.Position+Vector3.new(radius*.8,radius*.5,-radius*1.1),cf.Position)
            camera.Parent, preview.CurrentCamera = preview, camera
        end
        control.Visible = false
        table.insert(decor, control)
    end
    collar.Parent,collar.Text = shelf,""
    collar.BackgroundColor3 = Color3.fromHex("50DAB5")
    Interface.gradient(collar,"FFFFFF","90A4CD",70)
    Interface.outline(collar,2)
    Interface.studs(collar,18,collar.BackgroundColor3,.31,184)
    local collarTitle = Interface.label(collar,"Gold Collar",19)
    collarTitle.Size = UDim2.new(1,0,0,32)
    local collarArt = Icons.new(collar,"Collar")
    collarArt.Size,collarArt.Position = UDim2.new(1,0,0,96),UDim2.new(.5,0,0,32)
    collarArt.AnchorPoint = Vector2.new(.5,0)
    local collarPrice = Interface.label(collar,"",16)
    collarPrice.Size,collarPrice.Position = UDim2.new(1,-12,0,44),UDim2.new(0,6,1,-50)
    collarPrice.BackgroundTransparency = 0
    round(collarPrice)
    local function fitShelf()
        local compact = shopWindow.AbsoluteSize.Y < 400
        local height = if compact then 148 else 184
        banner.Visible = not compact
        shelf.Size = UDim2.new(1,-6,0,height*2+14)
        grid.CellSize = UDim2.new(1/3,-8,0,height)
        for _,control in decor do
            control["Furniture Portrait"].Size = UDim2.new(1,0,0,height-96)
            control.ItemName.TextSize = if compact then 16 else 19
            control.Price.TextSize = if compact then 13 else 15
        end
        collarArt.Size = UDim2.new(1,0,0,height-88)
    end
    shopWindow:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitShelf)
    fitShelf()
    local extras = addLine("Extras / Roblox purchases")
    extras.LayoutOrder,extras.Visible = 29,false
    panel = rankings
    addLine("Leaderboards")
    local standings = { "Paw Coins", "Heaviest Cat", "Breeds Discovered" }
    for metric, name in standings do
        addButton(name, function() remote:FireServer("Rankings", metric) end)
    end
    local scores = addLine("Choose a leaderboard.")
    local notice = addLine("")
    notice.Visible = false

    TradeMenu.mount(trading, remote, function()
        reveal(trading)
    end)

    remote.OnClientEvent:Connect(function(kind, payload)
        if kind == "Status" then
            collarPrice.Text = if payload.collar then "Equipped"
                else string.format("%d Golden Catnip", payload.collarPrice)
            collar.Interactable = not payload.collar and (payload.catnip or 0)>=payload.collarPrice
            collarPrice.BackgroundColor3 = Color3.fromHex(if collar.Interactable then "48D82C" else "454460")
            for id, item in payload.furniture do
                local control = decor[id]
                control.Visible, control.Interactable = true, payload.tier >= id and not item.owned and payload.coins>=item.coins and payload.scrap>=item.scrap
                local offer = if item.owned then "placed" else string.format("%d coins + %d Scrap", item.coins, item.scrap)
                control.ItemName.Text = item.name
                control.Mood.Text = string.format("+%d%% Mood", item.mood)
                control.Price.BackgroundColor3 = Color3.fromHex(if control.Interactable then "48D82C" else "454460")
                control.Price.Text = if payload.tier < id then string.format("Level %d  •  %s",id,offer) else offer
            end
            pass.Visible, product.Visible = payload.passEnabled and not payload.autoCollect, payload.productEnabled
            extras.Visible = pass.Visible or product.Visible
            if product.Visible then product.Text = string.format("Roblox · %d Golden Catnip", payload.catnipAmount) end
        elseif kind == "Feedback" and socialWindow.Visible then
            notice.Text, notice.Visible = payload, true
        elseif kind == "Rankings" then
            local lines = { standings[payload.metric] }
            for rank, entry in payload.entries do
                local score = if payload.metric == 2 then string.format("%.1f kg", entry.value / 10) else tostring(entry.value)
                table.insert(lines, string.format("%d. %s · %s", rank, entry.name, score))
            end
            if #lines == 1 then table.insert(lines, "No results yet.") end
            scores.Text = table.concat(lines, "\n")
        elseif kind == "Roster" and socialWindow.Visible and payload.message then
            notice.Text, notice.Visible = payload.message, true
        elseif kind == "FishStart" or kind == "TameStart" then
            ui.close()
        end
    end)
    ui.resize()
end

return GameMenu
