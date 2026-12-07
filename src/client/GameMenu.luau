--!strict

local GameMenu = {}
local ink, cream, moss = Color3.fromRGB(46, 38, 42), Color3.fromRGB(255, 244, 222), Color3.fromRGB(51, 104, 91)

function GameMenu.start(gui: ScreenGui, remote: RemoteEvent)
    local function round(parent: GuiObject)
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 9)
        corner.Parent = parent
    end

    local function button(parent: Instance, text: string, action: () -> ()): TextButton
        local control = Instance.new("TextButton")
        control.Size = UDim2.new(1, 0, 0, 38)
        control.BackgroundColor3, control.TextColor3 = moss, cream
        control.Font, control.TextSize, control.Text = Enum.Font.GothamMedium, 15, text
        control.Parent = parent
        round(control)
        control.Activated:Connect(action)
        return control
    end

    local panel = Instance.new("ScrollingFrame")
    panel.Name = "Community Menu"
    panel.AnchorPoint = Vector2.new(1, 1)
    panel.Position = UDim2.new(1, -12, 1, -62)
    panel.Size = UDim2.new(1, -24, 0.55, 0)
    panel.CanvasSize = UDim2.new()
    panel.AutomaticCanvasSize = Enum.AutomaticSize.Y
    panel.BackgroundColor3, panel.ScrollBarThickness = ink, 5
    panel.Visible = false
    panel.ZIndex = 3
    panel.Parent = gui
    round(panel)
    local limit = Instance.new("UISizeConstraint")
    limit.MaxSize = Vector2.new(350, 450)
    limit.Parent = panel
    local padding = Instance.new("UIPadding")
    padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 12), UDim.new(0, 14)
    padding.PaddingTop, padding.PaddingBottom = UDim.new(0, 12), UDim.new(0, 12)
    padding.Parent = panel
    local layout = Instance.new("UIListLayout")
    layout.SortOrder, layout.Padding = Enum.SortOrder.LayoutOrder, UDim.new(0, 8)
    layout.Parent = panel

    local menuToggle = button(gui, "Community", function() panel.Visible = not panel.Visible end)
    menuToggle.AnchorPoint = Vector2.new(1, 1)
    menuToggle.Size = UDim2.fromOffset(132, 38)
    menuToggle.Position = UDim2.new(1, -12, 1, -14)
    menuToggle.ZIndex = 4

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
        label.BackgroundTransparency, label.TextColor3 = 1, cream
        label.Font, label.TextSize = Enum.Font.Gotham, 15
        label.TextXAlignment, label.TextWrapped = Enum.TextXAlignment.Left, true
        label.Size, label.AutomaticSize = UDim2.new(1, 0, 0, 0), Enum.AutomaticSize.Y
        label.Text, label.ZIndex, label.LayoutOrder = text, 4, nextOrder
        label.Parent = panel
        return label
    end

    addLine("Sanctuary Shop")
    local collar = addButton("Gold Collar", function() remote:FireServer("BuyCollar") end)
    local pass = addButton("Roblox · Auto-collect ready cats", function() remote:FireServer("ShopPrompt", "AutoCollect") end)
    local product = addButton("Roblox · Golden Catnip", function() remote:FireServer("ShopPrompt", "Catnip") end)
    pass.Visible, product.Visible = false, false
    addLine("Leaderboards")
    local standings = { "Paw Coins", "Heaviest Cat", "Breeds Discovered" }
    for metric, name in standings do
        addButton(name, function() remote:FireServer("Rankings", metric) end)
    end
    local scores = addLine("Choose a leaderboard.")
    local notice = addLine("")
    notice.Visible = false

    remote.OnClientEvent:Connect(function(kind, payload)
        if kind == "Status" then
            collar.Text = if payload.collar then "Gold Collar · equipped"
                else string.format("Gold Collar · %d Golden Catnip", payload.collarPrice)
            collar.Interactable = not payload.collar
            pass.Visible, product.Visible = payload.passEnabled and not payload.autoCollect, payload.productEnabled
            if product.Visible then product.Text = string.format("Roblox · %d Golden Catnip", payload.catnipAmount) end
        elseif kind == "Feedback" and panel.Visible then
            notice.Text, notice.Visible = payload, true
        elseif kind == "Rankings" then
            local lines = { standings[payload.metric] }
            for rank, entry in payload.entries do
                local score = if payload.metric == 2 then string.format("%.1f kg", entry.value / 10) else tostring(entry.value)
                table.insert(lines, string.format("%d. %s · %s", rank, entry.name, score))
            end
            if #lines == 1 then table.insert(lines, "No results yet.") end
            scores.Text = table.concat(lines, "\n")
        elseif kind == "FishStart" or kind == "TameStart" then
            panel.Visible = false
        end
    end)
end

return GameMenu
