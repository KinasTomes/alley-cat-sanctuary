--!strict
-- Shared menu shell. Gameplay remains in Main and GameMenu.
local Interface = {}
local Icons = require(script.Parent.Icons)
local tweenService = game:GetService("TweenService")
local Feedback = require(script.Parent.GameFeedback)
local starterGui = game:GetService("StarterGui")
local cream = Color3.new(1,1,1)
local display = Font.fromEnum(Enum.Font.FredokaOne)
Interface.display = display

-- Tile the full atlas at its native aspect ratio. Only its first eight
-- rows are raised studs, so restart the texture before the next pattern.
function Interface.studs(parent: GuiObject, pitch: number, tint: Color3, opacity: number, maxHeight: number?)
    local clip = Instance.new("Frame")
    clip.Name,clip.BackgroundTransparency,clip.ClipsDescendants = "Studs",1,true
    clip.Size,clip.ZIndex,clip.Parent = UDim2.fromScale(1,1),0,parent
    local band = pitch*8
    for y=0,(maxHeight or band)-1,band do
        local texture = Instance.new("ImageLabel")
        texture.BackgroundTransparency = 1
        texture.Image = "rbxasset://textures/studs.dds"
        texture.ScaleType = Enum.ScaleType.Tile
        texture.TileSize = UDim2.fromOffset(pitch*2,pitch*32)
        texture.ImageColor3,texture.ImageTransparency = tint,1-opacity
        texture.Position,texture.Size = UDim2.fromOffset(0,y),UDim2.new(1,0,0,band)
        texture.Parent = clip
    end
end
local ink = Color3.fromHex("191828")
local green = Color3.fromHex("199865")
local palettes = {
    Cats = {accent="FF9D26", button="D9651F", hover="FA8725", icon="Cats"},
    Sanctuary = {accent="FF617D", button="CB426E", hover="EF577D", icon="Sanctuary"},
    Shop = {accent="A6FF35", button="21DE24", hover="72FF53", icon="Shop"},
    Index = {accent="55E4FF", button="097FFF", hover="36BEFF", icon="Index"},
    Social = {accent="BF83FF", button="884ED0", hover="A264EE", icon="Social"},
}
local function tween(target: Instance, properties)
    local motion = tweenService:Create(target,TweenInfo.new(if Feedback.reducedMotion() then 0 else .2,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),properties)
    motion:Play()
    return motion
end

function Interface.outline(target: GuiObject, thickness: number, textOnly: boolean?)
    local stroke = Instance.new("UIStroke")
    stroke.Color, stroke.Thickness = if textOnly then Color3.fromHex("0B0910") else ink, thickness
    if not textOnly then stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border end
    stroke.Parent = target
    return stroke
end

function Interface.gradient(target: GuiObject, top: string, bottom: string, angle: number)
    local gradient = Instance.new("UIGradient")
    gradient.Color = ColorSequence.new(Color3.fromHex(top),Color3.fromHex(bottom))
    gradient.Rotation, gradient.Parent = angle, target
end

function Interface.label(parent: Instance, value: string, size: number)
    local label = Instance.new("TextLabel")
    label.Text, label.FontFace, label.TextSize = value, display, size
    label.BackgroundTransparency, label.TextColor3 = 1, cream
    label.Size, label.Parent = UDim2.fromScale(1,1), parent
    Interface.outline(label,math.max(1.8,size*.12),true)
    return label
end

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
    button.Activated:Connect(function() Feedback.play("click") action() end)
    return button
end

function Interface.portrait(parent: Instance, name: string, hidden: boolean)
    local preview = Instance.new("ViewportFrame")
    preview.Name,preview.BackgroundTransparency,preview.Parent = "Cat Portrait",1,parent
    preview.Ambient,preview.LightColor = Color3.fromRGB(215,215,215),cream
    if hidden then preview.ImageColor3 = ink end
    local coats = game:GetService("ReplicatedStorage").CatTemplates.Coats
    local source = coats:FindFirstChild((name:gsub("[^%w]","")))
    if source and source:IsA("Model") then
        local model = source:Clone()
        model:PivotTo(CFrame.identity)
        model.Parent = preview
        local cf,size = model:GetBoundingBox()
        local camera = Instance.new("Camera")
        camera.FieldOfView = 40
        local radius = math.max(size.X,size.Y,size.Z)
        camera.CFrame = CFrame.lookAt(cf.Position+Vector3.new(radius*.6,radius*.28,-radius*1.35),cf.Position)
        camera.Parent, preview.CurrentCamera = preview, camera
    end
    return preview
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
        FontFace=display, BorderSizePixel=0})
    rule(".SanctuaryButton::UICorner", {CornerRadius=UDim.new(0, 6)})
    rule(".SanctuaryButton:Hover", {BackgroundColor3=Color3.fromHex("60977D")})
    rule(".SanctuaryButton:Press", {BackgroundColor3=Color3.fromHex("315B4A")})
    rule(".SanctuaryButton:NonInteractable", {BackgroundColor3=Color3.fromHex("CBD1C2"), TextColor3=ink})
    rule(".ActiveNavigation", {BackgroundColor3=Color3.fromHex("C3A564"), TextColor3=ink})
    for name, palette in palettes do
        local nav, menu = ".Nav"..name, ".Menu"..name.." >> .SanctuaryButton"
        rule(nav, {BackgroundColor3=Color3.fromHex(palette.accent), TextColor3=cream})
        rule(nav..":Hover", {BackgroundColor3=Color3.fromHex(palette.hover)})
        rule(nav..".ActiveNavigation", {BackgroundColor3=Color3.fromHex(palette.button), TextColor3=cream})
        rule(menu, {BackgroundColor3=Color3.fromHex(palette.button), TextColor3=cream})
        rule(menu..":Hover", {BackgroundColor3=Color3.fromHex(palette.hover)})
        rule(menu..":NonInteractable", {BackgroundColor3=Color3.fromHex("525572"), TextColor3=cream})
    end

    rule(".SanctuaryButton::UIStroke", {Color=Color3.fromHex("0C0810"), Thickness=2.1})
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
    card.TitleLabel.FontFace,card.TitleLabel.TextSize = display,18
    Interface.outline(card.TitleLabel,2,true)
    card.WalletLabel.Visible = false
    card.WeatherLabel.TextSize = 13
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

    local blur = Instance.new("BlurEffect")
    blur.Name, blur.Size, blur.Parent = "Sanctuary Focus", 0, workspace.CurrentCamera
    gui.Destroying:Connect(function() blur:Destroy() end)
    local drawers = {Cats=true, Sanctuary=true}
    local positions = {}
    local motions = {}
    function api.close()
        local name = active
        if not name then return end
        active, shade.Visible = nil, false
        tween(blur,{Size=0})
        navButtons[name]:RemoveTag("ActiveNavigation")
        local window = windows[name]
        if drawers[name] then
            local motion = tween(window,{Position=positions[name]+UDim2.fromOffset(window.AbsoluteSize.X+110,0)})
            motions[name] = motion
            motion.Completed:Once(function()
                if motions[name]==motion then window.Visible=false end
            end)
        else
            window.Visible = false
        end
        if api.resize then api.resize(true) end
    end
    function api.open(name: string)
        local window = windows[name]
        assert(window, "Unknown sanctuary window: " .. name)
        if active == name then api.close() return end
        api.close()
        active, shade.Visible = name, not drawers[name]
        if api.resize then api.resize(true) end
        if shade.Visible then tween(blur,{Size=12}) end
        navButtons[name]:AddTag("ActiveNavigation")
        local goal = positions[name]
        if not window.Visible then
            window.Position = goal + (if drawers[name] then UDim2.fromOffset(window.AbsoluteSize.X+110,0) else UDim2.fromOffset(0,36))
        end
        window.Visible = true
        motions[name] = tween(window,{Position=goal})
    end
    shade.Activated:Connect(api.close)

    function api.window(name: string): (Frame, ScrollingFrame)
        local palette = palettes[name]
        local window = Instance.new("Frame")
        window.Name, window.BackgroundColor3 = name .. " Window", Color3.fromHex("222339")
        window:AddTag("Menu"..name)
        window.AnchorPoint, window.Position = Vector2.new(.5,.5), UDim2.fromScale(.55,.5)
        window.ZIndex, window.Visible, window.Parent = 10, false, gui
        window.BorderSizePixel = 0
        corner(window, 9)
        Interface.outline(window,4)
        Interface.gradient(window,"FFFFFF","BEBAD9",90)
        Interface.studs(window,19,Color3.fromHex("6F6E89"),.52,600)
        local header = Instance.new("Frame")
        header.Name, header.BackgroundColor3 = "Color Header", Color3.fromHex(palette.accent)
        header.Size, header.BorderSizePixel, header.Parent = UDim2.new(1,0,0,56), 0, window
        corner(header, 8)
        Interface.gradient(header,"FFFFFF","ACB1DA",75)
        Interface.outline(header,2)
        Interface.studs(header,18,header.BackgroundColor3,.27)
        for i=1,4 do
            local paw = Icons.new(header,"Cats")
            paw.Position, paw.Size = UDim2.new(1,-66-i*53,0,0),UDim2.fromOffset(50,56)
            paw.Rotation, paw.ImageTransparency = -18,.85
        end
        local title = Instance.new("TextLabel")
        title.Name, title.Text, title.TextColor3 = "Heading", if name=="Index" then "Cat Index" else name, cream
        title.TextSize, title.FontFace = 32, display
        Interface.outline(title,4,true)
        title.TextXAlignment, title.BackgroundTransparency = Enum.TextXAlignment.Left, 1
        title.Position, title.Size, title.Parent = UDim2.fromOffset(20,10), UDim2.new(1,-86,0,34), window
        local close = Interface.button(window, "X", api.close)
        close.Name, close.AnchorPoint = "Close", Vector2.new(1,0)
        close.Position, close.Size = UDim2.new(1,-10,0,6), UDim2.fromOffset(44,44)
        close.BackgroundColor3, close.TextSize = Color3.fromHex("F33640"),26
        Interface.outline(close,2)
        if drawers[name] then
            close.Text,close.AnchorPoint = ">",Vector2.new(1,.5)
            close.Position = UDim2.new(0,-10,.5,0)
        end
        local content = Instance.new("ScrollingFrame")
        content.Name, content.BackgroundTransparency = "Content", 1
        content.Position, content.Size = UDim2.fromOffset(12,66), UDim2.new(1,-24,1,-78)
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
                n.TextColor3, n.TextWrapped, n.AutomaticSize = cream, true, Enum.AutomaticSize.Y
                if n.Name=="FoodLabel" or n.Name=="BaitLabel" or n.Name:match("^LureLabel") then
                    n.Size,n.FontFace,n.TextSize = UDim2.new(1,-6,0,60),display,17
                    n.BackgroundTransparency,n.BackgroundColor3 = 0,Color3.fromHex("444363")
                    n.TextXAlignment = Enum.TextXAlignment.Center
                    corner(n,6)
                    Interface.outline(n,2,true)
                    local icon = Icons.new(n,if n.Name=="FoodLabel" then "Food" elseif n.Name=="BaitLabel" then "Bait" else "Cats")
                    icon.Size = UDim2.fromOffset(54,60)
                    local padding = Instance.new("UIPadding")
                    padding.PaddingLeft,padding.Parent = UDim.new(0,50),n
                    icon.Position = UDim2.fromOffset(-50,0)
                end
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
    guide.TextColor3, guide.Font, guide.TextSize, guide.TextWrapped = cream, Enum.Font.BuilderSansBold, 16, true
    guide.Size, guide.AutomaticSize, guide.LayoutOrder = UDim2.new(1,0,0,46), Enum.AutomaticSize.Y, -1
    guide.Parent = careContent
    guide.LayoutOrder = 75
    careContent.FoodLabel.LayoutOrder = 70
    careContent.BaitLabel.LayoutOrder = 1
    for i=1,7 do
        careContent["LureLabel"..i].LayoutOrder = 10+i*2
        careContent["CollectButton"..i].LayoutOrder = 11+i*2
    end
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
        if n:IsA("TextLabel") then n.TextColor3, n.Font = cream, Enum.Font.BuilderSansBold end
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
    local labels = {"Shop","Index","Social","Cats","Sanctuary"}
    for order, label in labels do
        local button = if label == "Cats" then toggle else Interface.button(navigation,label,function() api.open(label) end)
        button.Parent, button.LayoutOrder, button.ZIndex = navigation, order, 20
        button.Name, button.Text = label, label
        navButtons[label] = button
        button:AddTag("SanctuaryButton")
        button:AddTag("Nav"..label)
        for _, prop in {"BackgroundColor3","TextColor3","Font","TextSize"} do button:ResetPropertyToDefault(prop) end
        Interface.studs(button,16,Color3.fromHex(palettes[label].accent),.25)
        Interface.gradient(button,"FFFFFF","A9ADE1",90)
        button.Text = ""
        local caption = Interface.label(button,if label=="Sanctuary" then "Care" else label,21)
        caption.Name = "Caption"
        local icon = Icons.new(button,palettes[label].icon)
        icon.Size,icon.Position = UDim2.fromOffset(52,52),UDim2.fromOffset(-9,-1)
        Interface.outline(button,3)
        local scale = Instance.new("UIScale")
        scale.Parent = button
        button.MouseEnter:Connect(function() tween(scale,{Scale=1.04}) end)
        button.MouseLeave:Connect(function() tween(scale,{Scale=1}) end)
        button.MouseButton1Down:Connect(function() tween(scale,{Scale=.95}) end)
        button.MouseButton1Up:Connect(function() tween(scale,{Scale=1}) end)
    end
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
    local sound = Interface.button(careContent,"Sound · On",function()
        Feedback.setMuted(not Feedback.muted)
        careContent.SoundToggle.Text = if Feedback.muted then "Sound · Off" else "Sound · On"
    end)
    sound.Name,sound.LayoutOrder="SoundToggle",90
    local effects = Interface.button(careContent,"Effects · Full",function()
        Feedback.reduced = not Feedback.reduced
        careContent.EffectsToggle.Text = if Feedback.reduced then "Effects · Reduced" else "Effects · Full"
    end)
    effects.Name,effects.LayoutOrder="EffectsToggle",91

    local previousPlayerList: boolean? = nil
    local input = game:GetService("UserInputService")
    local function resize(keepMotion: boolean?)
        local viewport = gui.AbsoluteSize
        local mobile = input.PreferredInput == Enum.PreferredInput.Touch
        local compact = mobile or viewport.X < 1000 or viewport.Y < 540
        gui:SetAttribute("TouchHud",mobile)
        -- The default player list covers the close button on phone-sized menus.
        pcall(function()
            if compact and active then
                if previousPlayerList==nil then previousPlayerList=starterGui:GetCoreGuiEnabled(Enum.CoreGuiType.PlayerList) end
                starterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false)
            elseif previousPlayerList~=nil then
                starterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,previousPlayerList)
                previousPlayerList=nil
            end
        end)
        -- Reserve the center for the release countdown and world prompts.
        local badgeWidth = if viewport.X < 700 then 190 else 238
        local cardWidth = math.clamp((viewport.X-badgeWidth)/2-24,140,330)
        card.Size = UDim2.fromOffset(cardWidth,0)
        card.TitleLabel.TextSize = if cardWidth < 230 then 15 else 18
        card.ObjectiveLabel.TextSize = if compact then 13 else 14
        gui:SetAttribute("CompactMenuOpen", compact and active ~= nil)
        navigation.Size = UDim2.fromScale(1,1)
        navigation.Visible = not panel["Park Activity"].Visible and not (compact and active ~= nil)
        card.Visible = not mobile and navigation.Visible
        local resources = gui:FindFirstChild("Resources")
        if resources and resources:IsA("GuiObject") then resources.Visible = navigation.Visible end
        -- Keep the thumbstick and jump button clear on phones.
        local width = math.clamp((viewport.X-220)/5,52,96)
        -- Keep the left stack clear of the three resource rows on short desktops.
        local leftCenter = math.min(viewport.Y/2, viewport.Y-308)
        for i,name in labels do
            local button = navButtons[name]
            local right = i>3
            if mobile then
                local size = math.clamp(math.floor((viewport.Y-130)/3)-10,44,64)
                local row = if right then i-4 else i-1
                local top = math.max(8,(viewport.Y-110-3*(size+10))/2)
                button.Size = UDim2.fromOffset(size,size)
                button.Position = UDim2.new(if right then 1 else 0,if right then -size-12 else 12,0,
                    top+(row+(if right then .8 else 0))*(size+10))
                button.Icon.Size = UDim2.fromOffset(size-4,size-4)
                button.Icon.Position = UDim2.fromOffset(2,-3)
                button.Caption.Size = UDim2.new(1,6,0,18)
                button.Caption.Position = UDim2.new(0,-3,1,-15)
                button.Caption.TextSize = math.floor(size*.23)+2
                button.Caption.ZIndex = 3
                continue
            end
            local offset = if compact then 22 else 42
            button.Caption.Position = UDim2.fromOffset(offset,0)
            button.Caption.Size = UDim2.new(1,-offset,1,0)
            button.Caption.TextSize = if compact then 12 else 23
            button.Icon.Size = if compact then UDim2.fromOffset(30,38) else UDim2.fromOffset(64,64)
            button.Icon.Position = if compact then UDim2.fromOffset(-2,6) else UDim2.fromOffset(-6,-2)
            if compact and width < 82 then
                button.Icon.Position = UDim2.new(.5,-15,0,-4)
                button.Caption.Position = UDim2.fromOffset(0,30)
                button.Caption.Size = UDim2.new(1,0,0,18)
            end
            button.Size = UDim2.fromOffset(if compact then width-8 elseif right then 134 else 158,if compact then 50 else 60)
            button.Position = if compact then UDim2.new(.5,(i-3.5)*width+4,1,-60)
                elseif right then UDim2.new(1,-150,.5,(i-5)*76+6)
                else UDim2.fromOffset(16,leftCenter+(i-2)*76-30)
        end
        for name,window in windows do
            window.Heading.TextSize = if compact then 22 else 32
            local side = drawers[name]
            local w = if compact then viewport.X-20
                elseif side then 462 else math.min(920,viewport.X-384)
            local h = math.min(if side then 486 else 600,viewport.Y-(if compact then 16 else 60))
            window.AnchorPoint = Vector2.new(if side then 1 else .5,.5)
            positions[name] = UDim2.new(if side then 1 else .5,if side then (if compact then -10 else -170) else 0,.5,0)
            window["Color Header"].Size=UDim2.new(1,0,0,if compact then 44 else 56)
            window.Heading.Position=UDim2.fromOffset(14,if compact then 5 else 10)
            -- CatIndex sizes its own grid beside the selected cat and below progress.
            if name ~= "Index" then
                window.Content.Position=UDim2.fromOffset(12,if compact then 50 else 66)
                window.Content.Size=UDim2.new(1,-24,1,if compact then -58 else -78)
            end
            window.Close.Text=if side and not compact then ">" else "X"
            window.Close.AnchorPoint=if side and not compact then Vector2.new(1,.5) else Vector2.new(1,0)
            window.Close.Position=if side and not compact then UDim2.new(0,-10,.5,0) else UDim2.new(1,-6,0,0)
            if not keepMotion then
                if motions[name] then motions[name]:Cancel() end
                motions[name] = nil
                window.Position, window.Size = positions[name], UDim2.fromOffset(w,h)
                window.Visible = name==active
            end
        end
        feedback.Position = UDim2.new(.5,0,1,-70)
        feedback.Size = UDim2.new(if mobile then .44 else .65,0,0,44)
        feedback.TextXAlignment = if mobile then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
        for _,n in careContent:GetChildren() do
            if n:IsA("TextLabel") and (n.Name=="BaitLabel" or n.Name:match("^LureLabel") or n.Name=="FoodLabel") then
                n.AutomaticSize=Enum.AutomaticSize.None
                n.Size=UDim2.new(1,-6,0,if compact then 40 else 60)
                local icon=n:FindFirstChildWhichIsA("ImageLabel")
                if icon then icon.Size=UDim2.fromOffset(36,if compact then 40 else 60) end
            end
        end
    end
    api.resize = resize
    gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    input:GetPropertyChangedSignal("PreferredInput"):Connect(function() resize() end)
    resize()
    return api
end

return Interface
