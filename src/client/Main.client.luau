--!strict

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local remote = ReplicatedStorage:WaitForChild("SanctuaryRemote") :: RemoteEvent
local CatVisuals = require(script.Parent.CatVisuals)
local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("Sanctuary") :: typeof(game:GetService("StarterGui").Sanctuary)
local panel = gui["Sanctuary Panel"]
local card = panel.HudCard
local title = card.TitleLabel :: TextLabel

local food = card.FoodLabel :: TextLabel
local baitLabel = card.BaitLabel :: TextLabel
local chooseBait = card.ChooseBaitButton :: TextButton
local objective = card.ObjectiveLabel :: TextLabel
local toggle = card.ToggleRosterButton :: TextButton
local feedback = card.FeedbackLabel :: TextLabel

local lureControls = {}
for slot = 1, 7 do
    if slot > 5 then
        for _,prefix in {"LureLabel","CollectButton"} do
            local copy = card[prefix.."5"]:Clone()
            copy.Name = prefix..slot
            copy.Text = copy.Text:gsub("5",tostring(slot))
            copy.Parent = card
        end
    end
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

local Interface = require(script.Parent.Interface)
local ui = Interface.mount(gui)
local Feedback = require(script.Parent.GameFeedback)
Feedback.mount(gui)
local updateOnboarding = require(script.Parent.Onboarding).start(ui,remote)
local updateResources = require(script.Parent.ResourceHud).mount(gui)
local updateMobile = require(script.Parent.MobileHud).mount(gui,card)
local updateIndex = require(script.Parent.CatIndex).mount(ui,claimIndex)
require(script.Parent.GameMenu).start(gui, remote, ui)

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
    feedback.Visible = not ui.windows.Cats.Visible and not panel["Park Activity"].Visible
    rosterFeedback.Text = message
    rosterFeedback.Visible = true
    feedbackUntil = os.clock() + 4
    local lower=string.lower(message)
    if lower:find("not ",1,true) or lower:find("out of",1,true) or lower:find("is full",1,true) or lower:find("needs ",1,true)
        or lower:find("please",1,true) or lower:find("walk to",1,true) then Feedback.play("error") end
end

local updateHunts = require(script.Parent.WildHunts)(showFeedback)
local Scavenging = require(script.Parent.Scavenging)

local function setRoster(open: boolean)
    roster.Visible = true
    if open then ui.open("Cats") else ui.close() end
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
    local old = ui.careContent:FindFirstChild("Bait Choices")
    if old then old:Destroy() return end
    local choices = Instance.new("Frame")
    choices.Name, choices.BackgroundTransparency = "Bait Choices", 1
    choices.Size, choices.AutomaticSize, choices.LayoutOrder = UDim2.new(1,0,0,0), Enum.AutomaticSize.Y, chooseBait.LayoutOrder+1
    choices.Parent = ui.careContent
    local layout = Instance.new("UIListLayout")
    layout.Padding, layout.Parent = UDim.new(0,6), choices
    local available = {{"DriedSardine","Dried Sardine",true},{"FreshMackerel","Fresh Mackerel",true},
        {"SmokedSalmon","Smoked Salmon",oldTown},{"BluefinTuna","Bluefin Tuna",pier},{"GoldenKoi","Golden Koi",rooftops}}
    for _, entry in available do
        if entry[3] then
            Interface.button(choices, (if selectedBait==entry[1] then "Selected: " else "Use ") .. entry[2], function()
                remote:FireServer("SelectBait", entry[1])
                choices:Destroy()
            end)
        end
    end
end)

type CatView = { baseRate: number, mutation: string?, uid: string, name: string, weight: number, trait: string?, team: string, locked: boolean }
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
    crewRate: number, crewMultiplier: number,
    coins: number, catnip: number?, sardines: number, mackerel: number, salmon: number, tuna: number?, koi: number?,
    vip: boolean?, foodSeconds: number, scrap: number, tier: number, park: boolean, oldTown: boolean, pier: boolean?, rooftops: boolean?,
    selectedBait: string, bowls: { Bowl }, offlineCoins: number, offlineSeconds: number,
    journey: string?, crewCount: number?, upgradeCoins: number?, upgradeScrap: number?, parkCoins: number?,
}

local currentRoster: RosterView? = nil
local multiplier = 1
local teamFilter, searchText, page = "All", "", 1
local tools = Instance.new("Frame")
tools.Name, tools.BackgroundTransparency = "Roster Tools", 1
tools.Size, tools.LayoutOrder, tools.Parent = UDim2.new(1,0,0,96), 4, roster
local search = Instance.new("TextBox")
search.Name, search.PlaceholderText, search.Text = "Search Cats", "Search breed, trait or mutation...", ""
search.ClearTextOnFocus, search.TextSize, search.Font = false, 17, Enum.Font.SourceSans
search.TextColor3, search.BackgroundColor3 = Color3.fromHex("263D36"), Color3.fromHex("E2DCCF")
search.BorderSizePixel, search.TextXAlignment = 0, Enum.TextXAlignment.Left
local searchCorner = Instance.new("UICorner")
searchCorner.CornerRadius, searchCorner.Parent = UDim.new(0,10), search
local searchPadding = Instance.new("UIPadding")
searchPadding.PaddingLeft, searchPadding.Parent = UDim.new(0,12), search
search.Size, search.Parent = UDim2.new(1,0,0,44), tools
local filters = Instance.new("Frame")
filters.Name, filters.BackgroundTransparency = "Team Filters", 1
filters.Size, filters.Position, filters.Parent = UDim2.new(1,0,0,44), UDim2.fromOffset(0,52), tools
local empty = Instance.new("TextLabel")
empty.Name, empty.Text, empty.BackgroundTransparency = "Empty Roster", "No cats here yet. Place bait in a bowl to welcome your first cat.", 1
empty.TextColor3, empty.TextWrapped, empty.Font, empty.TextSize = Color3.fromHex("F1ECFF"), true, Enum.Font.SourceSans, 18
empty.Size, empty.LayoutOrder, empty.Parent = UDim2.new(1,0,0,62), 6, roster
local pages = Instance.new("Frame")
pages.Name, pages.BackgroundTransparency = "Pages", 1
pages.Size, pages.LayoutOrder, pages.Parent = UDim2.new(1,0,0,44), 8, roster
local pageLabel = Instance.new("TextLabel")
pageLabel.Size, pageLabel.Position, pageLabel.BackgroundTransparency = UDim2.new(.5,0,1,0), UDim2.fromScale(.25,0), 1
pageLabel.FontFace = Interface.display
pageLabel.TextColor3, pageLabel.TextSize, pageLabel.Parent = Color3.fromHex("FFFFFF"), 16, pages
index.Visible = false
local function showRoster(data: RosterView)
    loaded = true
    toggle.Visible = true
    counts.Text = string.format("Crew %d/%d   Squad %d/%d   Owned %d/%d",
        data.crewCount, data.crewLimit, data.squadCount, data.squadLimit, #data.cats, data.catLimit)
        ..(if data.squadCount==0 then "    •    Add a Squad cat to search for loot" else "    •    Send Squad near Scrap")
    counts.TextScaled=true
    currentRoster = data
    CatVisuals.setRates(data.cats,multiplier)
    Scavenging.setSquad(data.squadCount)
    if data.message then
        showFeedback(data.message)
        data.message=nil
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
    local filtered = {}
    for _, cat in data.cats do
        local searchable = string.lower(cat.name .. " " .. (cat.mutation or "") .. " " .. (cat.trait or ""))
        if (teamFilter=="All" or cat.team==teamFilter) and string.find(searchable, searchText, 1, true) then
            table.insert(filtered,cat)
        end
    end
    local maxPage = math.max(1,math.ceil(#filtered/8))
    page = math.clamp(page,1,maxPage)
    empty.Visible, pages.Visible = #filtered==0, #filtered>8
    empty.Text = if #data.cats==0 then "No cats yet. Place bait in a bowl to welcome your first cat."
        else "No matching cats. Try another name or team."
    pageLabel.Text = string.format("Page %d / %d",page,maxPage)
    for order = (page-1)*8+1, math.min(page*8,#filtered) do
        local cat = filtered[order]
        local row = rowTemplate:Clone()
        row.LayoutOrder = order
        row.Visible = true
        row.Parent = catsList
        local summary = row.Summary :: TextLabel
        row.Size, row.BackgroundColor3 = UDim2.new(1,0,0,110), Color3.fromHex("42435D")
        row.BackgroundTransparency, row.BorderSizePixel = 0,0
        local radius = Instance.new("UICorner")
        radius.CornerRadius, radius.Parent = UDim.new(0,10), row
        summary.Position, summary.Size, summary.TextWrapped = UDim2.fromOffset(88,8), UDim2.new(1,-96,0,44), true
        summary.TextColor3, summary.Font, summary.TextSize = Color3.fromHex("FFFFFF"), Enum.Font.BuilderSansExtraBold, 16
        local preview = Interface.portrait(row,cat.name,false)
        preview.Size,preview.Position = UDim2.fromOffset(78,78),UDim2.fromOffset(4,10)
        local traitTag = if cat.trait then "  •  " .. cat.trait else ""
        summary.Text = string.format("%s  •  %.1f kg%s  •  %s", (cat.mutation and cat.mutation .. " " or "") .. cat.name, cat.weight, traitTag, cat.team)
        summary.Text ..= if cat.team=="Crew" then string.format("\n+%.1f coins/min",cat.baseRate*multiplier)
            else string.format("\n%s  •  Base %.1f/min in Crew",if cat.team=="Squad" then "Searches for loot" else "Resting",cat.baseRate)
        summary.TextScaled=true
        Instance.new("UITextSizeConstraint",summary).MaxTextSize=16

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
            control.Size = UDim2.new(1/#actions, -88/#actions-4, 0, 44)
            control.Position = UDim2.new((column - 1)/#actions, 88*(1-(column-1)/#actions), 0, 58)
            control.FontFace, control.TextSize = Interface.display, 14
            control:AddTag("SanctuaryButton")
            control:ResetPropertyToDefault("BackgroundColor3")
            control:ResetPropertyToDefault("TextColor3")
            if action=="Release" then control.BackgroundColor3=Color3.fromHex("EA344A") end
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

search:GetPropertyChangedSignal("Text"):Connect(function()
    searchText, page = string.lower(search.Text), 1
    if currentRoster then showRoster(currentRoster) end
end)
for i, team in {"All","Crew","Squad","Reserve"} do
    local control = Interface.button(filters,team,function()
        teamFilter, page = team, 1
        for _, button in filters:GetChildren() do
            if button:IsA("TextButton") then button.Text = (if button.Name==team then "[ "..team.." ]" else button.Name) end
        end
        if currentRoster then showRoster(currentRoster) end
    end)
    control.TextSize = 14
    control.Name, control.Size, control.Position = team, UDim2.new(.25,-5,1,0), UDim2.fromScale((i-1)*.25,0)
end
local previousPage = Interface.button(pages,"< Previous",function() page=math.max(1,page-1);if currentRoster then showRoster(currentRoster) end end)
previousPage.Size = UDim2.new(.25,0,1,0)
local nextPage = Interface.button(pages,"Next >",function() page+=1;if currentRoster then showRoster(currentRoster) end end)
nextPage.Size, nextPage.Position = UDim2.new(.25,0,1,0), UDim2.fromScale(.75,0)
local searchOpen = false
local searchToggle=Interface.button(ui.windows.Cats,"Find",function()
    searchOpen=not searchOpen
    gui:SetAttribute("RosterSearchOpen",searchOpen)
end)
searchToggle.Name,searchToggle.Size,searchToggle.Position="Find cats",UDim2.fromOffset(58,36),UDim2.new(1,-112,0,4)
local best=Interface.button(ui.windows.Cats,"Equip Best",function() remote:FireServer("EquipBest") end)
best.Name,best.Size,best.Position="Equip Best",UDim2.fromOffset(116,36),UDim2.new(1,-236,0,4)
best.BackgroundColor3,best.TextSize=Color3.fromHex("208C57"),16
local function fitRoster()
    local compact=gui.AbsoluteSize.X<1000 or gui.AbsoluteSize.Y<540
    searchToggle.Visible=compact
    search.Visible=not compact or searchOpen
    tools.Size=UDim2.new(1,0,0,if compact then (if searchOpen then 74 else 32) else 96)
    search.Size=UDim2.new(1,0,0,if compact then 36 else 44)
    filters.Position=UDim2.fromOffset(0,if compact then (if searchOpen then 42 else 0) else 52)
    filters.Size=UDim2.new(1,0,0,if compact then 32 else 44)
    local limit=counts:FindFirstChildWhichIsA("UITextSizeConstraint") or Instance.new("UITextSizeConstraint",counts)
    limit.MaxTextSize=if compact then 13 else 17
    ui.roster.UIListLayout.Padding=UDim.new(0,if compact then 5 else 10)
end
gui:GetAttributeChangedSignal("RosterSearchOpen"):Connect(fitRoster)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitRoster)
fitRoster()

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
local inCup,cupScore=false,0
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
        remote:FireServer(if inCup then "CupHold" else "TameHold", tame.id, true)
    end
end

local function release()
    if tame and held then
        held = false
        remote:FireServer(if inCup then "CupHold" else "TameHold", tame.id, false)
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
    ui.close()
    feedback.Visible = false
    challenge.Visible = true
    ui.resize(true)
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
        timing.Text = if inCup then (if now<tame.starts then "Ready…" else string.format("%d pts   •   %.1fs",cupScore,math.max(0,tame.ends-now))) else string.format("Bond %d%%   ·   %.1fs", math.floor(bond * 100), math.max(0, tame.ends - math.max(now, tame.starts)))
    end
end)

remote.OnClientEvent:Connect(function(kind, payload)
    if kind=="ScrapFound" then Scavenging.found(payload) return end
    if kind == "Status" then
        local data: Status = payload
        if data.offlineCoins > 0 and not welcome.Visible and not welcome:GetAttribute("Shown") then
            welcome.Text = string.format("Welcome back! Your Crew earned %d Paw Coins over %dm offline.",
                data.offlineCoins, math.ceil(data.offlineSeconds / 60))
            welcome:SetAttribute("Shown", true)
            welcome.Visible, dismiss.Visible = true, true
        end
        title.Text = string.format("%sSanctuary  ·  Lv.%d", if data.vip then "VIP  ★  " else "", data.tier)
        title.TextColor3 = if data.vip then Color3.fromHex("FFDF54") else Color3.new(1,1,1)
        updateResources(data.coins,data.scrap,data.catnip or 0,data.crewRate)
        if multiplier~=data.crewMultiplier then
            multiplier=data.crewMultiplier
            if currentRoster then showRoster(currentRoster) end
        end
        baitLabel.Text = string.format("Sardine  %d   /   Mackerel  %d", data.sardines, data.mackerel)
        selectedBait = data.selectedBait
        oldTown = data.oldTown
        pier = data.pier == true
        rooftops = data.rooftops == true
        local unlocked = if rooftops then 5 elseif pier then 4 elseif oldTown then 3 elseif data.park then 2 else 1
        updateHunts(unlocked)
        Scavenging.setZone(unlocked)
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
        updateOnboarding(data)
        updateMobile(data)
    elseif kind == "CatCaught" then
        Feedback.caught(payload)
    elseif kind == "JourneyReward" then
        showFeedback(payload.name.."  •  +"..payload.coins.." Paw Coins  +"..payload.scrap.." Scrap")
        Feedback.play("reward")
    elseif kind == "RareCatCaught" then
        if payload.playerId ~= Players.LocalPlayer.UserId then
            showFeedback(payload.player.." found "..payload.breed.."!")
        end
    elseif kind == "Roster" then
        updateIndex(payload)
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
    elseif kind == "TameStart" or kind=="CupStart" then
        inCup,cupScore=kind=="CupStart",0
        local data: TameView = payload
        tame = data
        fish = nil
        held = false
        zoneCenter, marker, bond = 0.5, 0.5, 0
        challengeTitle.Text = if inCup then "Weekly Paw Cup" else "Tame " .. data.breed
        hint.Text = "Hold to raise the green zone. Release to lower it. Keep the marker inside."
        challengeButton.Text = if gui:GetAttribute("TouchHud") then "Hold to pet" else "Hold to pet  ·  Space"
        meter.Size = UDim2.fromOffset(58, 142)
        zone.Size = UDim2.fromScale(1, data.width)
        mark.Size = UDim2.new(1, 0, 0, 4)
        openChallenge()
    elseif kind=="CupProgress" and tame and inCup then
        zoneCenter,marker,cupScore=payload.zone,payload.target,payload.score
    elseif kind == "TameProgress" and tame then
        zoneCenter, marker, bond = payload.zone, payload.target, payload.bond
    elseif kind == "ActivityEnd" or kind=="CupResult" then
        inCup=false
        fish = nil
        tame = nil
        held = false
        heldInput = nil
        ContextActionService:UnbindAction(ACTION_NAME)
        challenge.Visible = false
        ui.resize(true)
        if kind=="ActivityEnd" then showFeedback(payload) end
    end
end)

while not loaded do
    remote:FireServer("Sync")
    task.wait(1)
end

while gui.Parent do
    renderLure()
    if (feedback.Visible or rosterFeedback.Visible) and os.clock() >= feedbackUntil then
        feedback.Visible = false
        rosterFeedback.Visible = false
    end
    task.wait(0.2)
end
