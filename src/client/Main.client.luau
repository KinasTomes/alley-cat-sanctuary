--!strict

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local remote = ReplicatedStorage:WaitForChild("SanctuaryRemote") :: RemoteEvent
require(script.Parent.CatVisuals)
local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("Sanctuary") :: typeof(game:GetService("StarterGui").Sanctuary)
require(script.Parent.GameMenu).start(gui, remote)
local panel = gui["Sanctuary Panel"]
local card = panel.HudCard
local title = card.TitleLabel :: TextLabel
local wallet = card.WalletLabel :: TextLabel
local food = card.FoodLabel :: TextLabel
local baitLabel = card.BaitLabel :: TextLabel
local chooseBait = card.ChooseBaitButton :: TextButton
local objective = card.ObjectiveLabel :: TextLabel
local toggle = card.ToggleRosterButton :: TextButton
local feedback = card.FeedbackLabel :: TextLabel

local lureControls = {}
for slot = 1, 5 do
    local lure = card["LureLabel" .. slot] :: TextLabel
    local collect = card["CollectButton" .. slot] :: TextButton
    collect.Activated:Connect(function()
        remote:FireServer("Collect", slot)
    end)
    table.insert(lureControls, { label = lure, collect = collect })
end

local roster = panel["Cat Roster"]
local closeRoster = roster.CloseRosterButton :: TextButton
local counts = roster.CountsLabel :: TextLabel
local index = roster.IndexLabel :: TextLabel
local catsList = roster.CatsList
local rosterFeedback = roster.RosterFeedbackLabel :: TextLabel
local catStack = catsList.UIListLayout
local rowTemplate = gui.CatRow
local indexMode = 1
local indexTab = closeRoster:Clone()
indexTab.Name, indexTab.Text, indexTab.LayoutOrder = "IndexTab", "Cat Index · Breeds", 1
indexTab.Parent = roster
local claimIndex = closeRoster:Clone()
claimIndex.Name, claimIndex.Text, claimIndex.LayoutOrder = "ClaimIndex", "Claim Index reward", 2
claimIndex.Visible = false
claimIndex.Parent = roster
index.LayoutOrder = 3
catsList.LayoutOrder = 6
local welcome = card.FeedbackLabel:Clone() :: TextLabel
welcome.Name, welcome.LayoutOrder, welcome.Visible = "OfflineSummary", 20, false
welcome.Parent = card
local dismiss = (card.ToggleRosterButton :: TextButton):Clone()
dismiss.Name, dismiss.Text, dismiss.LayoutOrder, dismiss.Visible = "DismissOffline", "Dismiss offline summary", 21, false
dismiss.Parent = card
dismiss.Activated:Connect(function()
    dismiss.Visible, welcome.Visible = false, false
    remote:FireServer("DismissOffline")
end)
claimIndex.Activated:Connect(function()
    remote:FireServer("ClaimIndex")
end)

local loaded = false
type Bowl = { readyAt: number? }
local bowls: { Bowl } = {}
local selectedBait = "DriedSardine"
local oldTown = false
local pier = false
local rooftops = false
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
    local available = { "DriedSardine", "FreshMackerel" }
    if oldTown then
        table.insert(available, "SmokedSalmon")
    end
    if pier then
        table.insert(available, "BluefinTuna")
    end
    if rooftops then
        table.insert(available, "GoldenKoi")
    end
    local idx = table.find(available, selectedBait) or 1
    local nextBait = available[(idx % #available) + 1]
    remote:FireServer("SelectBait", nextBait)
end)

type CatView = { mutation: string?, uid: string, name: string, weight: number, trait: string?, team: string, locked: boolean }
type RosterView = {
    cats: { CatView },
    index: { string }, variants: { string }, colossal: { string },
    discovery: { breeds: number, total: number, title: string, canClaim: boolean, nextReward: { pct: number, catnip: number }? },
    crewCount: number,
    crewLimit: number,
    squadCount: number,
    squadLimit: number,
    catLimit: number,
    message: string?,
}
type Status = {
    coins: number, catnip: number?, sardines: number, mackerel: number, salmon: number, tuna: number?, koi: number?,
    foodSeconds: number, scrap: number, tier: number, park: boolean, oldTown: boolean, pier: boolean?, rooftops: boolean?,
    selectedBait: string, bowls: { Bowl }, offlineCoins: number, offlineSeconds: number,
}

local currentRoster: RosterView? = nil
local function renderIndex(data: RosterView)
    local tab = ({ "Breeds", "Mutations", "Colossal" })[indexMode]
    local list = if indexMode == 1 then data.index elseif indexMode == 2 then data.variants else data.colossal
    local header = string.format("Breeds discovered: %d/%d", data.discovery.breeds, data.discovery.total)
    if data.discovery.title ~= "" then header ..= " · " .. data.discovery.title end
    indexTab.Text = "Cat Index · " .. tab .. "  ↻"
    index.Text = header .. "\n" .. (if #list > 0 then table.concat(list, ", ") else "None discovered yet")
    local reward = data.discovery.nextReward
    if reward and not data.discovery.canClaim then
        index.Text ..= string.format("\nNext reward at %d%%: %d Golden Catnip", reward.pct, reward.catnip)
    end
    claimIndex.Visible = data.discovery.canClaim
end
indexTab.Activated:Connect(function()
    indexMode = indexMode % 3 + 1
    if currentRoster then renderIndex(currentRoster) end
end)

local function showRoster(data: RosterView)
    loaded = true
    toggle.Visible = true
    counts.Text = string.format("Crew %d/%d   Squad %d/%d   Owned %d/%d",
        data.crewCount, data.crewLimit, data.squadCount, data.squadLimit, #data.cats, data.catLimit)
    currentRoster = data
    renderIndex(data)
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
        local row = rowTemplate:Clone()
        row.LayoutOrder = order
        row.Visible = true
        row.Parent = catsList
        local summary = row.Summary :: TextLabel
        local traitTag = if cat.trait then "  •  " .. cat.trait else ""
        summary.Text = string.format("%s  •  %.1f kg%s  •  %s", (cat.mutation and cat.mutation .. " " or "") .. cat.name, cat.weight, traitTag, cat.team)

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
            local control = (row.Action :: TextButton):Clone()
            control.Name = action
            control.Text = action
            control.Visible = true
            control.Parent = row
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

local challenge = panel["Park Activity"]
local challengeTitle = challenge.ChallengeTitle :: TextLabel
local hint = challenge.Hint :: TextLabel
local meter = challenge.Meter :: Frame
local zone = meter:WaitForChild("Zone") :: Frame
local mark = meter:WaitForChild("Mark") :: Frame
local timing = challenge.Timing :: TextLabel
local challengeButton = challenge.ChallengeButton :: TextButton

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
        if data.offlineCoins > 0 and not welcome.Visible and not welcome:GetAttribute("Shown") then
            welcome.Text = string.format("Welcome back! Your Crew earned %d Paw Coins over %dm offline.",
                data.offlineCoins, math.ceil(data.offlineSeconds / 60))
            welcome:SetAttribute("Shown", true)
            welcome.Visible, dismiss.Visible = true, true
        end
        title.Text = string.format("Sanctuary  ·  Lv.%d", data.tier)
        local catnipTag = if (data.catnip or 0) > 0 then string.format("   /   Catnip  %d", data.catnip or 0) else ""
        wallet.Text = string.format("Paw Coins  %d   /   Scrap  %d%s", data.coins, data.scrap, catnipTag)
        baitLabel.Text = string.format("Sardine  %d   /   Mackerel  %d", data.sardines, data.mackerel)
        selectedBait = data.selectedBait
        oldTown = data.oldTown
        pier = data.pier == true
        rooftops = data.rooftops == true
        if oldTown then
            baitLabel.Text ..= string.format("   /   Salmon  %d", data.salmon)
        end
        if pier then
            baitLabel.Text ..= string.format("   /   Tuna  %d", data.tuna or 0)
        end
        if rooftops then
            baitLabel.Text ..= string.format("   /   Koi  %d", data.koi or 0)
        end
        chooseBait.Visible = data.park
        local baitLabels = {
            DriedSardine = "Bait: Dried Sardine",
            FreshMackerel = "Bait: Fresh Mackerel",
            SmokedSalmon = "Bait: Smoked Salmon",
            BluefinTuna = "Bait: Bluefin Tuna",
            GoldenKoi = "Bait: Golden Koi",
        }
        chooseBait.Text = baitLabels[selectedBait] or "Bait: Dried Sardine"
        objective.Text = if rooftops then "Hunt Legendary cats on Mansion Rooftops with Golden Koi."
            elseif pier then "Catch Bengal at Fisherman's Pier and save 2.5M coins for Mansion Rooftops."
            elseif oldTown then "Upgrade to Sanctuary Lv.4 and save 250K coins to unlock Fisherman's Pier."
            elseif data.park then "Fish and collect 6 breeds to unlock Old Town at the park gate."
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
