--!strict

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local remote = ReplicatedStorage:WaitForChild("SanctuaryRemote") :: RemoteEvent
require(script.Parent.CatVisuals)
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

local function label(parent: Instance, text: string, height: number, size: number, name: string?): TextLabel
    local result = Instance.new("TextLabel")
    result.Name = name or text
    result.BackgroundTransparency = 1
    result.Size = UDim2.new(1, 0, 0, height)
    result.Font = Enum.Font.GothamMedium
    result.TextSize = size
    result.TextColor3 = cream
    result.TextXAlignment = Enum.TextXAlignment.Left
    result.Text = text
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
card.Name = "HudCard"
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

local title = label(card, "The Alley", 25, 20, "TitleLabel")
title.LayoutOrder = 1
local wallet = label(card, "Loading your sanctuary…", 20, 15, "WalletLabel")
wallet.LayoutOrder = 2
local food = label(card, "", 18, 13, "FoodLabel")
food.LayoutOrder = 3
local baitLabel = label(card, "", 18, 13, "BaitLabel")
baitLabel.LayoutOrder = 4
local chooseBait = button(card, "Select bait", 32)
chooseBait.Name = "ChooseBaitButton"
chooseBait.LayoutOrder = 5
chooseBait.Visible = false
local objective = label(card, "", 0, 13, "ObjectiveLabel")
objective.LayoutOrder = 12
objective.AutomaticSize = Enum.AutomaticSize.Y
objective.TextWrapped = true
local lureControls = {}
for slot = 1, 2 do
    local lure = label(card, "", 19, 14, "LureLabel" .. slot)
    lure.LayoutOrder = 4 + slot * 2
    lure.Visible = false
    local collect = button(card, "Collect from bowl " .. slot, 34)
    collect.Name = "CollectButton" .. slot
    collect.LayoutOrder = lure.LayoutOrder + 1
    collect.Visible = false
    collect.Activated:Connect(function()
        remote:FireServer("Collect", slot)
    end)
    table.insert(lureControls, { label = lure, collect = collect })
end
local toggle = button(card, "Open roster", 36)
toggle.Name = "ToggleRosterButton"
toggle.LayoutOrder = 10
toggle.Visible = false
local feedback = label(card, "", 0, 13, "FeedbackLabel")
feedback.LayoutOrder = 11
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
closeRoster.Name = "CloseRosterButton"
local counts = label(roster, "", 20, 14, "CountsLabel")
counts.LayoutOrder = 1
local index = label(roster, "", 0, 13, "IndexLabel")
index.LayoutOrder = 2
index.AutomaticSize = Enum.AutomaticSize.Y
index.TextWrapped = true
local catsList = Instance.new("Frame")
catsList.Name = "CatsList"
catsList.BackgroundTransparency = 1
catsList.Size = UDim2.new(1, 0, 0, 0)
catsList.AutomaticSize = Enum.AutomaticSize.Y
catsList.Parent = roster
local rosterFeedback = label(roster, "", 0, 13, "RosterFeedbackLabel")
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
type Bowl = { readyAt: number? }
local bowls: { Bowl } = {}
local selectedBait = "DriedSardine"
local feedbackUntil = 0
local confirmUid: string?
local confirmButton: TextButton?

local function renderLure()
    local now = workspace:GetServerTimeNow()
    for slot, control in lureControls do
        local bowl = bowls[slot]
        local deadline = bowl and bowl.readyAt
        if deadline then
            local remaining = math.max(0, math.ceil(deadline + 0.1 - now))
            control.collect.Visible = remaining == 0
            control.label.Text = if remaining > 0
                then string.format("Bowl %d  •  %ds", slot, remaining)
                else string.format("Bowl %d  •  Cat ready", slot)
        else
            control.collect.Visible = false
            control.label.Text = string.format("Bowl %d  •  Empty", slot)
        end
        control.label.Visible = bowl ~= nil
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
chooseBait.Activated:Connect(function()
    remote:FireServer("SelectBait", if selectedBait == "DriedSardine" then "FreshMackerel" else "DriedSardine")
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
type Status = {
    coins: number, sardines: number, mackerel: number, foodSeconds: number,
    scrap: number, tier: number, park: boolean, selectedBait: string, bowls: { Bowl },
}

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

type FishView = { id: string, starts: number, ends: number, target: number, window: number }
type TameView = { id: string, starts: number, ends: number, breed: string, width: number }

local challenge = Instance.new("Frame")
challenge.Name = "Park Activity"
challenge.Size = UDim2.new(1, 0, 0, 0)
challenge.AutomaticSize = Enum.AutomaticSize.Y
challenge.BackgroundColor3 = brown
challenge.Visible = false
challenge.Parent = panel
round(challenge)
padding:Clone().Parent = challenge
stack(challenge, 6)

local challengeTitle = label(challenge, "", 24, 18)
challengeTitle.LayoutOrder = 1
local hint = label(challenge, "", 0, 13)
hint.AutomaticSize = Enum.AutomaticSize.Y
hint.TextWrapped = true
hint.LayoutOrder = 2
local meter = Instance.new("Frame")
meter.BackgroundColor3 = Color3.fromRGB(84, 65, 58)
meter.LayoutOrder = 3
meter.ClipsDescendants = true
meter.Parent = challenge
round(meter)
local zone = Instance.new("Frame")
zone.BorderSizePixel = 0
zone.BackgroundColor3 = teal
zone.Parent = meter
local mark = Instance.new("Frame")
mark.BorderSizePixel = 0
mark.BackgroundColor3 = cream
mark.Parent = meter
local timing = label(challenge, "", 18, 13)
timing.LayoutOrder = 4
local challengeButton = button(challenge, "", 42)
challengeButton.LayoutOrder = 5

local fish: FishView? = nil
local tame: TameView? = nil
local tapped = false
local held = false
local heldInput: InputObject? = nil
local zoneCenter, marker, bond = 0.5, 0.5, 0
local ACTION_NAME = "SanctuaryParkActivity"

local function press()
    if fish and not tapped and workspace:GetServerTimeNow() >= fish.starts then
        tapped = true
        remote:FireServer("FishTap", fish.id)
    elseif tame and not held then
        held = true
        remote:FireServer("TameHold", tame.id, true)
    end
end

local function release()
    if tame and held then
        held = false
        remote:FireServer("TameHold", tame.id, false)
    end
end

challengeButton.Activated:Connect(function()
    if fish then
        press()
    end
end)
challengeButton.InputBegan:Connect(function(input)
    if tame and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
        heldInput = input
        press()
    end
end)
UserInputService.InputEnded:Connect(function(input: InputObject)
    local pressed = heldInput
    if pressed and (input == pressed or (pressed.UserInputType == Enum.UserInputType.MouseButton1
        and input.UserInputType == Enum.UserInputType.MouseButton1))
    then
        heldInput = nil
        release()
    end
end)
UserInputService.WindowFocusReleased:Connect(function()
    heldInput = nil
    release()
end)

local function openChallenge()
    roster.Visible = false
    card.Visible = false
    challenge.Visible = true
    ContextActionService:BindActionAtPriority(ACTION_NAME, function(_, state)
        if state == Enum.UserInputState.Begin then
            press()
        elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
            release()
        end
        return Enum.ContextActionResult.Sink
    end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.Space, Enum.KeyCode.ButtonA)
end

RunService.RenderStepped:Connect(function()
    if not fish and not tame then
        return
    end
    local now = workspace:GetServerTimeNow()
    if fish then
        local elapsed = math.clamp((now - fish.starts) / (fish.ends - fish.starts), 0, 1)
        mark.Position = UDim2.new(elapsed, -2, 0, 0)
        timing.Text = if now < fish.starts then "Get ready…" elseif tapped then "Waiting for the catch…" else "Tap inside the green zone"
    elseif tame then
        zone.Position = UDim2.fromScale(0, 1 - zoneCenter - tame.width / 2)
        mark.Position = UDim2.new(0, 0, 1 - marker, -2)
        timing.Text = string.format("Bond %d%%   ·   %.1fs", math.floor(bond * 100), math.max(0, tame.ends - math.max(now, tame.starts)))
    end
end)

remote.OnClientEvent:Connect(function(kind, payload)
    if kind == "Status" then
        local data: Status = payload
        title.Text = string.format("Sanctuary  ·  Lv.%d", data.tier)
        wallet.Text = string.format("Paw Coins  %d   /   Scrap  %d", data.coins, data.scrap)
        baitLabel.Text = string.format("Sardine  %d   /   Mackerel  %d", data.sardines, data.mackerel)
        selectedBait = data.selectedBait
        chooseBait.Visible = data.park
        chooseBait.Text = if selectedBait == "DriedSardine" then "Bait: Dried Sardine" else "Bait: Fresh Mackerel"
        objective.Text = if data.park then "Fish or look for a wild cat in City Park."
            elseif data.tier == 1 then "Find Scrap crates on the street and upgrade at your shelter."
            else "Unlock City Park at the gate at the far end of the street."
        food.Text = if data.foodSeconds > 0
            then string.format("Food  %dh %02dm", math.floor(data.foodSeconds / 3600), math.floor(data.foodSeconds / 60) % 60)
            else "Food bowl empty  •  Crew earns half"
        bowls = data.bowls
        renderLure()
    elseif kind == "Roster" then
        showRoster(payload)
        renderLure()
    elseif kind == "Feedback" then
        showFeedback(payload)
    elseif kind == "FishStart" then
        local data: FishView = payload
        fish = data
        tame = nil
        tapped = false
        challengeTitle.Text = "Fishing"
        hint.Text = "Tap or press Space when the marker enters the green zone."
        challengeButton.Text = "Reel in"
        meter.Size = UDim2.new(1, 0, 0, 26)
        local duration = data.ends - data.starts
        zone.Size = UDim2.fromScale(data.window * 2 / duration, 1)
        zone.Position = UDim2.fromScale((data.target - data.starts - data.window) / duration, 0)
        mark.Size = UDim2.new(0, 4, 1, 0)
        openChallenge()
    elseif kind == "TameStart" then
        local data: TameView = payload
        tame = data
        fish = nil
        held = false
        zoneCenter, marker, bond = 0.5, 0.5, 0
        challengeTitle.Text = "Tame " .. data.breed
        hint.Text = "Hold to raise the green zone. Release to lower it. Keep the marker inside."
        challengeButton.Text = "Hold to pet  ·  Space"
        meter.Size = UDim2.fromOffset(58, 142)
        zone.Size = UDim2.fromScale(1, data.width)
        mark.Size = UDim2.new(1, 0, 0, 4)
        openChallenge()
    elseif kind == "TameProgress" and tame then
        zoneCenter, marker, bond = payload.zone, payload.target, payload.bond
    elseif kind == "ActivityEnd" then
        fish = nil
        tame = nil
        held = false
        heldInput = nil
        ContextActionService:UnbindAction(ACTION_NAME)
        challenge.Visible = false
        card.Visible = true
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
