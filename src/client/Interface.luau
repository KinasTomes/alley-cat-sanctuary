--!strict
-- Shared menu shell. Gameplay remains in Main and GameMenu.
local Interface = {}
local cream = Color3.fromHex("F5EFE2")
local ink = Color3.fromHex("263D36")
local green = Color3.fromHex("487A65")
local palettes = {
    Cats = {surface="FFF8E6", accent="F2C75D", button="966118", hover="AE792C", soft="F4E2B5"},
    Sanctuary = {surface="F0FAF2", accent="91D3AB", button="327453", hover="438B67", soft="D4EAD9"},
    Shop = {surface="F0F8FF", accent="8DC8F0", button="316E9D", hover="4389B9", soft="D7E9F5"},
    Social = {surface="F8F2FF", accent="C6ADEE", button="76539E", hover="906AB8", soft="E7DCF3"},
}

local function corner(object: GuiObject, radius: number)
    local c = object:FindFirstChildWhichIsA("UICorner") or Instance.new("UICorner")
    c.CornerRadius, c.Parent = UDim.new(0, radius), object
end

function Interface.button(parent: Instance, text: string, action: () -> ()): TextButton
    local button = Instance.new("TextButton")
    button.Name, button.Text = text, text
    button.Size = UDim2.new(1, 0, 0, 44)
    button.TextWrapped, button.AutoButtonColor = true, false
    button:AddTag("SanctuaryButton")
    button.Parent = parent
    button.Activated:Connect(action)
    return button
end

function Interface.mount(gui: ScreenGui)
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.DisplayOrder = 10
    gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
    local sheet = Instance.new("StyleSheet")
    sheet.Name, sheet.Parent = "Sanctuary Styles", gui
    local link = Instance.new("StyleLink")
    link.StyleSheet, link.Parent = sheet, gui
    local function rule(selector: string, properties)
        local r = Instance.new("StyleRule")
        r.Selector, r.Parent = selector, sheet
        r:SetProperties(properties)
    end
    rule(".SanctuaryButton", {BackgroundColor3=green, TextColor3=cream, TextSize=16,
        Font=Enum.Font.SourceSansSemibold, BorderSizePixel=0})
    rule(".SanctuaryButton::UICorner", {CornerRadius=UDim.new(0, 10)})
    rule(".SanctuaryButton:Hover", {BackgroundColor3=Color3.fromHex("60977D")})
    rule(".SanctuaryButton:Press", {BackgroundColor3=Color3.fromHex("315B4A")})
    rule(".SanctuaryButton:NonInteractable", {BackgroundColor3=Color3.fromHex("CBD1C2"), TextColor3=ink})
    rule(".ActiveNavigation", {BackgroundColor3=Color3.fromHex("C3A564"), TextColor3=ink})
    for name, palette in palettes do
        local nav, menu = ".Nav"..name, ".Menu"..name.." >> .SanctuaryButton"
        rule(nav, {BackgroundColor3=Color3.fromHex(palette.accent), TextColor3=ink})
        rule(nav..":Hover", {BackgroundColor3=Color3.fromHex(palette.soft)})
        rule(nav..".ActiveNavigation", {BackgroundColor3=Color3.fromHex(palette.button), TextColor3=cream})
        rule(menu, {BackgroundColor3=Color3.fromHex(palette.button), TextColor3=cream})
        rule(menu..":Hover", {BackgroundColor3=Color3.fromHex(palette.hover)})
        rule(menu..":NonInteractable", {BackgroundColor3=Color3.fromHex(palette.soft), TextColor3=ink})
    end

    local panel = gui["Sanctuary Panel"]
    local card = panel.HudCard
    panel.Position, panel.Size = UDim2.fromOffset(12, 10), UDim2.new(1, -24, 1, -20)
    local constraint = panel:FindFirstChildWhichIsA("UISizeConstraint")
    if constraint then constraint:Destroy() end
    card.BackgroundColor3, card.BackgroundTransparency = ink, .08
    card.Size, card.AutomaticSize = UDim2.fromOffset(330, 0), Enum.AutomaticSize.Y
    corner(card, 14)
    for _, n in card:GetDescendants() do
        if n:IsA("TextLabel") then
            n.Font, n.TextColor3, n.TextSize = Enum.Font.SourceSansSemibold, cream, 15
        end
    end
    card.TitleLabel.TextSize = 20
    card.WalletLabel.TextSize = 17
    card.WalletLabel.TextWrapped, card.WalletLabel.AutomaticSize = true, Enum.AutomaticSize.Y
    card.WeatherLabel.TextSize = 13
    card.WalletLabel.Text = "Loading sanctuary..."
    card.WeatherLabel.Text = "Day / Sunny"

    local shade = Instance.new("TextButton")
    shade.Name, shade.Text = "Modal Backdrop", ""
    shade.BackgroundColor3, shade.BackgroundTransparency = Color3.new(), .55
    shade.Size, shade.ZIndex, shade.Visible = UDim2.fromScale(1, 1), 9, false
    shade.AutoButtonColor, shade.Parent = false, gui
    local windows = {}
    local active: string? = nil
    local navButtons = {}
    local api = {windows=windows, navButtons=navButtons, card=card}

    function api.close()
        for _, window in windows do window.Visible = false end
        for _, button in navButtons do button:RemoveTag("ActiveNavigation") end
        shade.Visible, active = false, nil
    end
    function api.open(name: string)
        local window = windows[name]
        assert(window, "Unknown sanctuary window: " .. name)
        if active == name then api.close() return end
        api.close()
        window.Visible, shade.Visible, active = true, true, name
        if navButtons[name] then navButtons[name]:AddTag("ActiveNavigation") end
    end
    shade.Activated:Connect(api.close)

    function api.window(name: string): (Frame, ScrollingFrame)
        local palette = palettes[name]
        local window = Instance.new("Frame")
        window.Name, window.BackgroundColor3 = name .. " Window", Color3.fromHex(palette.surface)
        window:AddTag("Menu"..name)
        window.AnchorPoint, window.Position = Vector2.new(.5,.5), UDim2.fromScale(.55,.5)
        window.ZIndex, window.Visible, window.Parent = 10, false, gui
        window.BorderSizePixel = 0
        corner(window, 16)
        local header = Instance.new("Frame")
        header.Name, header.BackgroundColor3 = "Color Header", Color3.fromHex(palette.accent)
        header.Size, header.BorderSizePixel, header.Parent = UDim2.new(1,0,0,56), 0, window
        corner(header, 16)
        local title = Instance.new("TextLabel")
        title.Name, title.Text, title.TextColor3 = "Heading", string.upper(name), ink
        title.TextSize, title.Font = 23, Enum.Font.SourceSansBold
        title.TextXAlignment, title.BackgroundTransparency = Enum.TextXAlignment.Left, 1
        title.Position, title.Size, title.Parent = UDim2.fromOffset(20,10), UDim2.new(1,-86,0,34), window
        local close = Interface.button(window, "X", api.close)
        close.Name, close.AnchorPoint = "Close", Vector2.new(1,0)
        close.Position, close.Size = UDim2.new(1,-10,0,6), UDim2.fromOffset(44,44)
        local content = Instance.new("ScrollingFrame")
        content.Name, content.BackgroundTransparency = "Content", 1
        content.Position, content.Size = UDim2.fromOffset(18,56), UDim2.new(1,-36,1,-70)
        content.CanvasSize, content.AutomaticCanvasSize = UDim2.new(), Enum.AutomaticSize.Y
        content.ScrollBarThickness, content.BorderSizePixel, content.Parent = 5, 0, window
        local layout = Instance.new("UIListLayout")
        layout.Padding, layout.SortOrder, layout.Parent = UDim.new(0,10), Enum.SortOrder.LayoutOrder, content
        windows[name] = window
        return window, content
    end

    local care, careContent = api.window("Sanctuary")
    for _, n in card:GetChildren() do
        if n:IsA("GuiObject") and n.Name ~= "TitleLabel" and n.Name ~= "WalletLabel" and n.Name ~= "WeatherLabel" and n.Name ~= "ObjectiveLabel" then
            n.Parent = careContent
            if n:IsA("TextLabel") then
                n.TextColor3, n.TextWrapped, n.AutomaticSize = ink, true, Enum.AutomaticSize.Y
            elseif n:IsA("TextButton") then
                n.Size = UDim2.new(1,0,0,44)
                n:AddTag("SanctuaryButton")
                for _, key in {"BackgroundColor3","TextColor3","Font","TextSize"} do n:ResetPropertyToDefault(key) end
            end
        end
    end
    card.ObjectiveLabel.TextSize = 14
    local guide = Instance.new("TextLabel")
    guide.Text = "At your shelter: upgrade at the door, refill the food bowl, or place bait in a lure bowl to attract a cat."
    guide.Name, guide.BackgroundTransparency = "Care Guide", 1
    guide.TextColor3, guide.Font, guide.TextSize, guide.TextWrapped = ink, Enum.Font.SourceSans, 17, true
    guide.Size, guide.AutomaticSize, guide.LayoutOrder = UDim2.new(1,0,0,46), Enum.AutomaticSize.Y, -1
    guide.Parent = careContent
    local roster = panel["Cat Roster"]
    local catsWindow, catsContent = api.window("Cats")
    roster.Parent = catsContent
    roster.BackgroundTransparency, roster.Size = 1, UDim2.new(1,0,0,0)
    roster.AutomaticSize, roster.AutomaticCanvasSize = Enum.AutomaticSize.Y, Enum.AutomaticSize.None
    roster.AutomaticSize, roster.ScrollingEnabled, roster.ClipsDescendants = Enum.AutomaticSize.None, false, false
    local function rosterHeight()
        roster.Size = UDim2.new(1,0,0,roster.UIListLayout.AbsoluteContentSize.Y+24)
    end
    roster.UIListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(rosterHeight)
    roster.ScrollBarThickness, roster.Visible = 0, true
    local rosterLimit = roster:FindFirstChildWhichIsA("UISizeConstraint")
    if rosterLimit then rosterLimit:Destroy() end
    roster.CloseRosterButton.Visible = false
    for _, n in roster:GetDescendants() do
        if n:IsA("TextLabel") then n.TextColor3, n.Font = ink, Enum.Font.SourceSans end
        if n:IsA("TextButton") then
            n:AddTag("SanctuaryButton")
            n:ResetPropertyToDefault("BackgroundColor3")
            n:ResetPropertyToDefault("TextColor3")
        end
    end
    local toggle = careContent.ToggleRosterButton
    toggle.Parent = gui
    local navigation = Instance.new("Frame")
    navigation.Name, navigation.BackgroundTransparency = "Navigation", 1
    navigation.ZIndex = 20
    navigation.Parent = gui
    local labels = {"Cats", "Sanctuary", "Shop", "Social"}
    for order, label in labels do
        local button = if label == "Cats" then toggle else Interface.button(navigation,label,function() api.open(label) end)
        button.Parent, button.LayoutOrder, button.ZIndex = navigation, order, 20
        button.Name, button.Text = label, label
        navButtons[label] = button
        button:AddTag("SanctuaryButton")
        button:AddTag("Nav"..label)
        for _, prop in {"BackgroundColor3","TextColor3","Font","TextSize"} do button:ResetPropertyToDefault(prop) end
    end
    local layout = Instance.new("UIListLayout")
    layout.Padding, layout.SortOrder, layout.Parent = UDim.new(0,8), Enum.SortOrder.LayoutOrder, navigation
    local feedback = careContent.FeedbackLabel
    feedback.Parent, feedback.ZIndex = gui, 30
    feedback.BackgroundColor3, feedback.BackgroundTransparency = ink, .05
    feedback.TextColor3, feedback.TextWrapped = cream, true
    feedback.AnchorPoint = Vector2.new(.5,1)
    feedback.Size, feedback.AutomaticSize = UDim2.new(.65,0,0,44), Enum.AutomaticSize.Y
    corner(feedback,10)
    local toastLimit = Instance.new("UISizeConstraint")
    toastLimit.MaxSize, toastLimit.Parent = Vector2.new(580,150), feedback
    api.careContent, api.roster, api.feedback = careContent, roster, feedback
    api.catsContent = catsContent

    local function resize()
        local viewport = gui.AbsoluteSize
        local compact = viewport.X < 1000 or viewport.Y < 540
        local portrait = viewport.X < viewport.Y
        card.Size = UDim2.fromOffset(math.min(330,viewport.X-24),0)
        navigation.AnchorPoint = if compact then Vector2.new(.5,1) else Vector2.new(0,.5)
        navigation.Position = if compact then UDim2.new(.5,0,1,if portrait then -140 else -10) else UDim2.new(0,16,.5,0)
        navigation.Size = if compact then UDim2.fromOffset(math.min(392,viewport.X-24),50) else UDim2.fromOffset(108,232)
        layout.FillDirection = if compact then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
        for _, button in navButtons do button.Size = if compact then UDim2.new(.25,-6,1,0) else UDim2.new(1,0,0,50) end
        for _, window in windows do
            window.AnchorPoint = if compact and not portrait then Vector2.new(.5,0) else Vector2.new(.5,.5)
            window.Position = if compact and not portrait then UDim2.new(.5,0,0,8)
                else UDim2.fromScale(if compact then .5 else .55,if portrait then .45 else .5)
            window.Size = UDim2.fromOffset(math.min(760,viewport.X-(if compact then 24 else 170)), math.min(620,viewport.Y-(if portrait then 320 elseif compact then 80 else 60)))
        end
        feedback.Position = UDim2.new(.5,0,1,if compact then -70 else -18)
    end
    api.resize = resize
    gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    resize()
    return api
end

return Interface
