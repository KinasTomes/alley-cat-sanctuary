--!strict

local GameMenu = {}
local Interface = require(script.Parent.Interface)
local ink, cream, moss = Color3.fromHex("F5EFE2"), Color3.fromHex("263D36"), Color3.fromHex("487A65")

function GameMenu.start(gui: ScreenGui, remote: RemoteEvent, ui)
    local function round(parent: GuiObject)
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 9)
        corner.Parent = parent
    end

    local function button(parent: Instance, text: string, action: () -> ()): TextButton
        return Interface.button(parent, text, action)
    end

    local _, shop = ui.window("Shop")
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
    local rankings, trading = section("Rankings"), section("Trading")
    rankings.Visible = false
    local tabs = Instance.new("Frame")
    tabs.Name, tabs.BackgroundTransparency = "Social Tabs", 1
    tabs.Size, tabs.LayoutOrder, tabs.Parent = UDim2.new(1,0,0,44), 0, social
    local function socialTab(trade: boolean)
        rankings.Visible, trading.Visible = not trade, trade
        social.CanvasPosition = Vector2.zero
    end
    local rankTab = button(tabs,"Rankings",function() socialTab(false) end)
    rankTab.Size = UDim2.new(.5,-5,1,0)
    local tradeTab = button(tabs,"Trading",function() socialTab(true) end)
    tradeTab.Size, tradeTab.Position = UDim2.new(.5,-5,1,0), UDim2.fromScale(.5,0)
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
        label.BackgroundTransparency, label.TextColor3 = 1, cream
        label.Font, label.TextSize = Enum.Font.SourceSansSemibold, 17
        label.TextXAlignment, label.TextWrapped = Enum.TextXAlignment.Left, true
        label.Size, label.AutomaticSize = UDim2.new(1, 0, 0, 0), Enum.AutomaticSize.Y
        label.Text, label.ZIndex, label.LayoutOrder = text, 4, nextOrder
        label.Parent = panel
        return label
    end

    addLine("Upgrade your cats' home. Furniture unlocks as your sanctuary levels up.")
    local collar = addButton("Gold Collar", function() remote:FireServer("BuyCollar") end)
    local pass = addButton("Roblox · Auto-collect ready cats", function() remote:FireServer("ShopPrompt", "AutoCollect") end)
    local product = addButton("Roblox · Golden Catnip", function() remote:FireServer("ShopPrompt", "Catnip") end)
    collar.LayoutOrder, pass.LayoutOrder, product.LayoutOrder = 30,31,32
    pass.Visible, product.Visible = false, false
    local decor = {}
    for index = 1, 5 do
        local control = addButton("", function() remote:FireServer("BuyFurniture", index) end)
        control.Name, control.Size = "Furniture"..index, UDim2.new(1,0,0,78)
        control.TextXAlignment = Enum.TextXAlignment.Left
        local padding = Instance.new("UIPadding")
        padding.PaddingLeft, padding.PaddingRight, padding.Parent = UDim.new(0,88), UDim.new(0,12), control
        local preview = Instance.new("ViewportFrame")
        preview.Name, preview.Size, preview.Position = "Furniture Portrait", UDim2.fromOffset(66,66), UDim2.fromOffset(-76,6)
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
            model:PivotTo(CFrame.identity)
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
    addLine("Extras / Golden Catnip & Roblox purchases").LayoutOrder = 29
    panel = rankings
    addLine("Leaderboards")
    local standings = { "Paw Coins", "Heaviest Cat", "Breeds Discovered" }
    for metric, name in standings do
        addButton(name, function() remote:FireServer("Rankings", metric) end)
    end
    local scores = addLine("Choose a leaderboard.")
    local notice = addLine("")
    notice.Visible = false

    panel = trading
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
    coins.Size, coins.TextSize, coins.Font = UDim2.new(1, 0, 0, 44), 17, Enum.Font.SourceSans
    coins.Text, coins.PlaceholderText, coins.ClearTextOnFocus = "0", "Paw Coins to offer", false
    coins.BackgroundColor3, coins.TextColor3 = Color3.fromHex("E2DCCF"), cream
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
        if not socialWindow.Visible then ui.open("Social") end
        socialTab(true)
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
            collar.Interactable = not payload.collar and (payload.catnip or 0)>=payload.collarPrice
            for id, item in payload.furniture do
                local control = decor[id]
                control.Visible, control.Interactable = true, payload.tier >= id and not item.owned and payload.coins>=item.coins and payload.scrap>=item.scrap
                local offer = if item.owned then "placed" else string.format("%d coins + %d Scrap", item.coins, item.scrap)
                control.Text = string.format("%s · +%d%% Mood\n%s", item.name, item.mood, offer)
                if payload.tier < id then control.Text ..= string.format(" / Unlock at Lv.%d",id) end
            end
            pass.Visible, product.Visible = payload.passEnabled and not payload.autoCollect, payload.productEnabled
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
        elseif kind == "Roster" then
            table.clear(reserve)
            for _, cat in payload.cats do
                if cat.team == "Reserve" and not cat.locked then
                    table.insert(reserve, { uid = cat.uid, name = cat.name .. string.format(" (%.1f kg)", cat.weight) })
                end
            end
            table.sort(reserve, function(a, b) return a.uid < b.uid end)
            if catIndex > #reserve then catIndex = 0 end
            if socialWindow.Visible and payload.message then notice.Text, notice.Visible = payload.message, true end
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
            ui.close()
        end
    end)
    ui.resize()
end

return GameMenu
