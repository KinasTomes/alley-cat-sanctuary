--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local remote = ReplicatedStorage:WaitForChild("SanctuaryRemote") :: RemoteEvent
local gui = Instance.new("ScreenGui")
gui.Name = "Sanctuary"
gui.ResetOnSpawn = false
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local cream = Color3.fromRGB(255, 243, 218)
local teal = Color3.fromRGB(56, 115, 100)
local brown = Color3.fromRGB(46, 36, 33)

local function round(parent: GuiObject)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 9)
    corner.Parent = parent
end

local function label(parent: Instance, name: string, height: number, size: number): TextLabel
    local result = Instance.new("TextLabel")
    result.Name = name
    result.BackgroundTransparency = 1
    result.Size = UDim2.new(1, 0, 0, height)
    result.Font = Enum.Font.GothamMedium
    result.TextSize = size
    result.TextColor3 = cream
    result.TextXAlignment = Enum.TextXAlignment.Left
    result.Text = name
    result.Parent = parent
    return result
end

local function button(parent: Instance, text: string, height: number): TextButton
    local result = Instance.new("TextButton")
    result.Size = UDim2.new(1, 0, 0, height)
    result.BackgroundColor3 = teal
    result.TextColor3 = cream
    result.Font = Enum.Font.GothamBold
    result.TextSize = 14
    result.Text = text
    result.Parent = parent
    round(result)
    return result
end

local function stack(parent: Instance, padding: number)
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, padding)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = parent
end

local panel = Instance.new("Frame")
panel.Name = "Sanctuary Panel"
panel.Position = UDim2.fromOffset(12, 12)
panel.Size = UDim2.new(1, -24, 1, -24)
panel.BackgroundTransparency = 1
panel.Parent = gui
local constraint = Instance.new("UISizeConstraint")
constraint.MaxSize = Vector2.new(370, constraint.MaxSize.Y)
constraint.Parent = panel

local card = Instance.new("Frame")
card.BackgroundColor3 = brown
card.Size = UDim2.new(1, 0, 0, 0)
card.AutomaticSize = Enum.AutomaticSize.Y
card.Parent = panel
round(card)
local padding = Instance.new("UIPadding")
padding.PaddingLeft = UDim.new(0, 12)
padding.PaddingRight = UDim.new(0, 12)
padding.PaddingTop = UDim.new(0, 9)
padding.PaddingBottom = UDim.new(0, 9)
padding.Parent = card
stack(card, 4)

label(card, "The Alley", 25, 20).LayoutOrder = 1
local wallet = label(card, "Loading your sanctuary…", 20, 15)
wallet.LayoutOrder = 2
local food = label(card, "", 18, 13)
food.LayoutOrder = 3
local lure = label(card, "", 19, 14)
lure.LayoutOrder = 4
local collect = button(card, "Collect cat", 36)
collect.LayoutOrder = 5
collect.Visible = false
local toggle = button(card, "Open roster", 36)
toggle.LayoutOrder = 6
toggle.Visible = false
local feedback = label(card, "", 0, 13)
feedback.LayoutOrder = 7
feedback.AutomaticSize = Enum.AutomaticSize.Y
feedback.TextWrapped = true
feedback.Visible = false

local roster = Instance.new("ScrollingFrame")
roster.Name = "Cat Roster"
roster.Size = UDim2.fromScale(1, 1)
roster.BackgroundColor3 = brown
roster.ScrollBarThickness = 5
roster.CanvasSize = UDim2.fromOffset(0, 0)
roster.AutomaticCanvasSize = Enum.AutomaticSize.Y
roster.Visible = false
roster.Parent = panel
round(roster)
local listPadding = padding:Clone()
listPadding.PaddingRight = UDim.new(0, 18)
listPadding.Parent = roster
stack(roster, 5)
local closeRoster = button(roster, "Close roster", 36)
local counts = label(roster, "", 20, 14)
counts.LayoutOrder = 1
local index = label(roster, "", 0, 13)
index.LayoutOrder = 2
index.AutomaticSize = Enum.AutomaticSize.Y
index.TextWrapped = true
local catsList = Instance.new("Frame")
catsList.BackgroundTransparency = 1
catsList.Size = UDim2.new(1, 0, 0, 0)
catsList.AutomaticSize = Enum.AutomaticSize.Y
catsList.Parent = roster
local rosterFeedback = label(roster, "", 0, 13)
rosterFeedback.AutomaticSize = Enum.AutomaticSize.Y
rosterFeedback.TextWrapped = true
rosterFeedback.LayoutOrder = 3
rosterFeedback.Visible = false
catsList.LayoutOrder = 4
local catStack = Instance.new("UIListLayout")
catStack.Padding = UDim.new(0, 5)
catStack.SortOrder = Enum.SortOrder.LayoutOrder
catStack.Parent = catsList

local loaded = false
local readyAt: number? = nil
local feedbackUntil = 0
local confirmUid: string?
local confirmButton: TextButton?

local function renderLure()
    local deadline = readyAt
    if deadline then
        local remaining = math.max(0, math.ceil(deadline + 0.1 - workspace:GetServerTimeNow()))
        collect.Visible = remaining == 0
        lure.Text = if remaining > 0 then string.format("Lure bowl  •  %ds", remaining) else "Lure bowl  •  Cat ready"
    else
        collect.Visible = false
        if loaded then
            lure.Text = "Place bait at the lure bowl."
        end
    end
end

local function showFeedback(message: string)
    feedback.Text = message
    feedback.Visible = true
    rosterFeedback.Text = message
    rosterFeedback.Visible = true
    feedbackUntil = os.clock() + 4
end

local function setRoster(open: boolean)
    roster.Visible = open
    card.Visible = not open
    if confirmButton then
        confirmButton.Text = "Release"
    end
    confirmUid = nil
    confirmButton = nil
end

toggle.Activated:Connect(function()
    setRoster(true)
end)
closeRoster.Activated:Connect(function()
    setRoster(false)
end)
collect.Activated:Connect(function()
    remote:FireServer("Collect")
end)

type CatView = { uid: string, name: string, weight: number, team: string, locked: boolean }
type RosterView = {
    cats: { CatView },
    index: { string },
    crewCount: number,
    crewLimit: number,
    squadCount: number,
    squadLimit: number,
    catLimit: number,
    message: string?,
}
type Status = { coins: number, bait: number, foodSeconds: number, readyAt: number? }

local function showRoster(data: RosterView)
    loaded = true
    toggle.Visible = true
    counts.Text = string.format("Crew %d/%d   Squad %d/%d   Owned %d/%d",
        data.crewCount, data.crewLimit, data.squadCount, data.squadLimit, #data.cats, data.catLimit)
    index.Text = "Cat Index  •  " .. (if #data.index > 0 then table.concat(data.index, ", ") else "Empty")
    toggle.Text = string.format("Roster  •  %d/%d Crew", data.crewCount, data.crewLimit)
    if data.message then
        showFeedback(data.message)
    end
    confirmUid = nil
    confirmButton = nil
    for _, row in catsList:GetChildren() do
        if row ~= catStack then
            row:Destroy()
        end
    end
    table.sort(data.cats, function(a, b)
        if a.team ~= b.team then
            return a.team < b.team
        end
        if a.name ~= b.name then
            return a.name < b.name
        end
        return a.uid < b.uid
    end)
    for order, cat in data.cats do
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 62)
        row.BackgroundTransparency = 1
        row.LayoutOrder = order
        row.Parent = catsList
        label(row, string.format("%s  •  %.1f kg  •  %s", cat.name, cat.weight, cat.team), 24, 14)

        local actions = {}
        for _, team in { "Crew", "Squad", "Reserve" } do
            if cat.team ~= team then
                table.insert(actions, team)
            end
        end
        if cat.team == "Reserve" and not cat.locked then
            table.insert(actions, "Release")
        end
        for column, action in actions do
            local control = button(row, action, 34)
            control.Size = UDim2.new(1 / #actions, -4, 0, 34)
            control.Position = UDim2.new((column - 1) / #actions, 0, 0, 26)
            control.Activated:Connect(function()
                if action ~= "Release" then
                    remote:FireServer("Move", cat.uid, action)
                elseif confirmUid == cat.uid then
                    confirmUid = nil
                    control.Text = "Release"
                    remote:FireServer("Release", cat.uid)
                else
                    if confirmButton then
                        confirmButton.Text = "Release"
                    end
                    confirmUid = cat.uid
                    confirmButton = control
                    control.Text = "Confirm release"
                end
            end)
        end
    end
end

remote.OnClientEvent:Connect(function(kind, payload)
    if kind == "Status" then
        local data: Status = payload
        wallet.Text = string.format("Paw Coins  %d    /    Dried Sardines  %d", data.coins, data.bait)
        food.Text = if data.foodSeconds > 0
            then string.format("Food  %dh %02dm", math.floor(data.foodSeconds / 3600), math.floor(data.foodSeconds / 60) % 60)
            else "Food bowl empty  •  Crew earns half"
        readyAt = data.readyAt
        renderLure()
    elseif kind == "Roster" then
        showRoster(payload)
        renderLure()
    elseif kind == "Feedback" then
        showFeedback(payload)
    end
end)

while not loaded do
    remote:FireServer("Sync")
    task.wait(1)
end

while gui.Parent do
    renderLure()
    if feedback.Visible and os.clock() >= feedbackUntil then
        feedback.Visible = false
        rosterFeedback.Visible = false
    end
    task.wait(0.2)
end
