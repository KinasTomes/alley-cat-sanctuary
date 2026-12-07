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
    local decor = {}
    for index = 1, 5 do
        local control = addButton("", function() remote:FireServer("BuyFurniture", index) end)
        control.Visible = false
        table.insert(decor, control)
    end
    addLine("Leaderboards")
    local standings = { "Paw Coins", "Heaviest Cat", "Breeds Discovered" }
    for metric, name in standings do
        addButton(name, function() remote:FireServer("Rankings", metric) end)
    end
    local scores = addLine("Choose a leaderboard.")
    local notice = addLine("")
    notice.Visible = false

    addLine("Trading Plaza")
    addButton("Enter Plaza", function() remote:FireServer("TradeEnter") end)
    addButton("Leave Plaza", function() remote:FireServer("TradeExit") end)
    addButton("Find players nearby", function() remote:FireServer("TradeList") end)
    local peerRows = Instance.new("Frame")
    nextOrder += 1
    peerRows.BackgroundTransparency = 1
    peerRows.Size, peerRows.AutomaticSize = UDim2.new(1, 0, 0, 0), Enum.AutomaticSize.Y
    peerRows.LayoutOrder, peerRows.Parent = nextOrder, panel
    local peerLayout = Instance.new("UIListLayout")
    peerLayout.Padding, peerLayout.Parent = UDim.new(0, 5), peerRows

    type Reserve = { uid: string, name: string }
    local reserve: { Reserve } = {}
    local catIndex = 0
    local tradeId: string? = nil
    local revision, readyAt = 0, math.huge
    local bothReviewed, heldByServer, working = false, false, false

    local tradeText = addLine("")
    local join = addButton("Accept invitation", function() remote:FireServer("TradeJoin", tradeId) end)
    local cancel = addButton("Cancel trade", function() remote:FireServer("TradeCancel", tradeId) end)
    local catChoice = addButton("Offer cat: none", function()
        catIndex = (catIndex + 1) % (#reserve + 1)
    end)
    nextOrder += 1
    local coins = Instance.new("TextBox")
    coins.LayoutOrder, coins.ZIndex = nextOrder, 4
    coins.Size, coins.TextSize, coins.Font = UDim2.new(1, 0, 0, 38), 15, Enum.Font.Gotham
    coins.Text, coins.PlaceholderText, coins.ClearTextOnFocus = "0", "Paw Coins to offer", false
    coins.BackgroundColor3, coins.TextColor3 = Color3.fromRGB(87, 68, 66), cream
    coins.Parent = panel
    round(coins)
    local offer = addButton("Update offer", function()
        local chosen = reserve[catIndex]
        remote:FireServer("TradeOffer", tradeId, { coins = tonumber(coins.Text), cat = chosen and chosen.uid })
    end)
    local accept = addButton("Review offer", function()
        remote:FireServer(if bothReviewed then "TradeConfirm" else "TradeReview", tradeId, revision)
    end)
    local function editor(visible: boolean)
        catChoice.Visible, coins.Visible, offer.Visible, accept.Visible = visible, visible, visible, visible
    end
    editor(false)
    join.Visible, cancel.Visible = false, false

    local function revealTrade()
        panel.Visible = true
        task.defer(function() panel.CanvasPosition = Vector2.new(0, panel.AbsoluteCanvasSize.Y) end)
    end

    task.spawn(function()
        while gui.Parent do
            if tradeId and accept.Visible then
                local remaining = math.max(0, math.ceil(readyAt - workspace:GetServerTimeNow()))
                local chosen = reserve[catIndex]
                catChoice.Text = "Offer cat: " .. (chosen and chosen.name or "none")
                offer.Interactable, cancel.Interactable = not working, not working
                accept.Interactable = remaining == 0 and not heldByServer and not working
                accept.Text = if working then "Saving…" elseif remaining > 0 then string.format("Offer locked for %ds", remaining)
                    elseif heldByServer then "Waiting for the other player"
                    elseif bothReviewed then "Confirm trade" else "Review offer"
            end
            task.wait(0.2)
        end
    end)

    remote.OnClientEvent:Connect(function(kind, payload)
        if kind == "Status" then
            collar.Text = if payload.collar then "Gold Collar · equipped"
                else string.format("Gold Collar · %d Golden Catnip", payload.collarPrice)
            collar.Interactable = not payload.collar
            for id, item in payload.furniture do
                local control = decor[id]
                control.Visible, control.Interactable = payload.tier >= id, not item.owned
                local offer = if item.owned then "placed" else string.format("%d coins + %d Scrap", item.coins, item.scrap)
                control.Text = string.format("%s · +%d%% Mood\n%s", item.name, item.mood, offer)
            end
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
        elseif kind == "Roster" then
            table.clear(reserve)
            for _, cat in payload.cats do
                if cat.team == "Reserve" and not cat.locked then
                    table.insert(reserve, { uid = cat.uid, name = cat.name .. string.format(" (%.1f kg)", cat.weight) })
                end
            end
            table.sort(reserve, function(a, b) return a.uid < b.uid end)
            if catIndex > #reserve then catIndex = 0 end
            if panel.Visible and payload.message then notice.Text, notice.Visible = payload.message, true end
        elseif kind == "TradeList" then
            for _, row in peerRows:GetChildren() do
                if row ~= peerLayout then row:Destroy() end
            end
            tradeText.Text = if #payload == 0 then "No other players are available here." else "Choose a player to invite."
            for _, other in payload do
                button(peerRows, "Invite " .. other.name, function() remote:FireServer("TradeInvite", other.id) end).ZIndex = 4
            end
            revealTrade()
        elseif kind == "TradeInvite" then
            tradeId = payload.id
            tradeText.Text = payload.name .. " invited you to trade."
            join.Visible, cancel.Visible = true, true
            editor(false)
            revealTrade()
        elseif kind == "TradeWaiting" then
            tradeId = payload
            tradeText.Text = "Waiting for the player to accept."
            cancel.Visible, join.Visible = true, false
            editor(false)
            revealTrade()
        elseif kind == "TradeState" then
            if not offer.Visible then
                coins.Text, catIndex = "0", 0
                revealTrade()
            end
            tradeId, revision, readyAt = payload.id, payload.revision, payload.readyAt
            bothReviewed, working = payload.bothReviewed == true, payload.working
            heldByServer = if bothReviewed then payload.confirmed else payload.reviewed
            tradeText.Text = string.format("Trade with %s\nYou offer: %s\nThey offer: %s", payload.other, payload.mine, payload.theirs)
            cancel.Visible, join.Visible = true, false
            editor(true)
        elseif kind == "TradeNotice" then
            tradeText.Text ..= "\n" .. payload
        elseif kind == "TradeEnd" then
            tradeId = nil
            tradeText.Text = payload
            join.Visible, cancel.Visible = false, false
            editor(false)
            revealTrade()
        elseif kind == "FishStart" or kind == "TameStart" then
            panel.Visible = false
        end
    end)
end

return GameMenu
