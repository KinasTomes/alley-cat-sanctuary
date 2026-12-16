--!strict

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local WorldClock = require(ReplicatedStorage.Shared.WorldClock)
local state = ReplicatedStorage:WaitForChild("WorldState")
local atmosphere = Lighting:WaitForChild("WorldAtmosphere") :: Atmosphere
local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("Sanctuary")["Sanctuary Panel"].HudCard
local label = hud.WeatherLabel :: TextLabel
local particles = state:WaitForChild("WeatherParticles"):Clone() :: BasePart
local rain = particles:WaitForChild("Rain") :: ParticleEmitter
local snow = particles:WaitForChild("Snow") :: ParticleEmitter

local looks = {
    Sunny = { name = "Sunny", light = 1, density = 0.18, haze = 0.4, color = Color3.fromRGB(216, 230, 255) },
    Rain = { name = "Rain", light = 0.68, density = 0.35, haze = 2.1, color = Color3.fromRGB(156, 182, 211) },
    Snow = { name = "Snow", light = 0.82, density = 0.32, haze = 1.7, color = Color3.fromRGB(234, 244, 255) },
    Fog = { name = "Fog", light = 0.72, density = 0.55, haze = 3.2, color = Color3.fromRGB(191, 192, 221) },
}
local look = looks.Sunny
local transition: Tween?
local particleToken = 0
local cameraOffset = Vector3.new(0, 12, 0)
local dayAmbient = Lighting.Ambient
local lamps: {[MeshPart]: PointLight} = {}
local lampLenses: {[MeshPart]: Part} = {}
local dusk = 0
local LAMP_BRIGHTNESS = 0.68

local function lightLantern(part: Instance)
    if part.Name ~= "Lantern" or not part:IsA("MeshPart") or lamps[part] then return end
    local bulb = part:FindFirstChild("Lamp socket") or Instance.new("Attachment")
    if not bulb:IsA("Attachment") then return end
    bulb.Name = "Lamp socket"
    bulb.Position = Vector3.new(0, part.Size.Y * 0.38, 0)
    bulb.Parent = part
    local glow = bulb:FindFirstChildOfClass("PointLight") or part:FindFirstChildOfClass("PointLight") or Instance.new("PointLight")
    glow.Name = "Lantern Glow"
    glow.Color = Color3.fromRGB(255, 216, 158)
    glow.Range = 26
    glow.Shadows = false
    glow.Brightness = dusk * LAMP_BRIGHTNESS
    glow.Enabled = dusk > 0
    glow.Parent = bulb
    -- The imported mesh has an opaque, painted lens; a light alone cannot make it glow.
    local lens = part:FindFirstChild("Lantern Lens")
    if not lens then
        local pane = Instance.new("Part")
        pane.Name = "Lantern Lens"
        pane.Anchored = false
        pane.Massless = true
        pane.CanCollide = false
        pane.CanTouch = false
        pane.CanQuery = false
        pane.CastShadow = false
        pane.Material = Enum.Material.Neon
        pane.Color = glow.Color
        pane.Size = part.Size * Vector3.new(0.63, 0.125, 0.667)
        pane.CFrame = part.CFrame * bulb.CFrame
        pane.Transparency = 1 - dusk
        local weld = Instance.new("WeldConstraint")
        weld.Part0 = part
        weld.Part1 = pane
        weld.Parent = pane
        pane.Parent = part
        lens = pane
    end
    if lens:IsA("Part") then
        lens.Transparency = 1 - dusk
        lampLenses[part] = lens
    end
    lamps[part] = glow
end

workspace.DescendantAdded:Connect(lightLantern)
workspace.DescendantRemoving:Connect(function(part)
    if part:IsA("MeshPart") then
        lamps[part] = nil
        lampLenses[part] = nil
    end
end)
for _, part in workspace:GetDescendants() do lightLantern(part) end

local function aimParticles()
    local camera = workspace.CurrentCamera
    if camera then
        particles.CFrame = CFrame.new(camera.CFrame.Position + cameraOffset)
    end
end

local function updateWeather()
    local weather = state:GetAttribute("Weather")
    look = if weather == "Rain" then looks.Rain elseif weather == "Snow" then looks.Snow
        elseif weather == "Fog" then looks.Fog else looks.Sunny
    if state:GetAttribute("ActiveEvent") == "BloodMoon" then
        look = { name = look.name, light = 0.63, density = 0.35, haze = 2, color = Color3.fromRGB(220, 103, 120) }
    end
    rain.Enabled = weather == "Rain"
    snow.Enabled = weather == "Snow"
    particleToken += 1
    local token = particleToken
    if rain.Enabled or snow.Enabled then
        aimParticles()
        particles.Parent = workspace
    elseif particles.Parent then
        task.delay(1.5, function()
            if particleToken == token and not rain.Enabled and not snow.Enabled then
                particles.Parent = nil
            end
        end)
    end
    if transition then
        transition:Cancel()
    end
    local nextTransition = TweenService:Create(atmosphere, TweenInfo.new(1.5), {
        Density = look.density,
        Haze = look.haze,
        Color = look.color,
    })
    transition = nextTransition
    nextTransition:Play()
end

state:GetAttributeChangedSignal("Weather"):Connect(updateWeather)
state:GetAttributeChangedSignal("ActiveEvent"):Connect(updateWeather)
updateWeather()
RunService.PreRender:Connect(function()
    if particles.Parent then
        aimParticles()
    end
end)

while hud.Parent do
    local startedAt = state:GetAttribute("CycleStartedAt")
    if type(startedAt) == "number" then
        local elapsed = workspace:GetServerTimeNow() - startedAt
        local hour = WorldClock.clockTime(elapsed)
        Lighting.ClockTime = hour
        local sunlight = math.clamp((math.sin((hour - 6) * math.pi / 12) + 0.15) / 0.8, 0, 1)
        Lighting.Brightness = 0.72 + sunlight * (1.5 * look.light - 0.72)
        Lighting.Ambient = Color3.fromRGB(91, 98, 124):Lerp(dayAmbient, sunlight)
        Lighting.OutdoorAmbient = Color3.fromRGB(104, 118, 151):Lerp(Color3.fromRGB(138, 143, 153), sunlight)
        local intensity = 1 - sunlight
        if intensity ~= dusk then
            dusk = intensity
            for part, glow in lamps do
                glow.Enabled = dusk > 0
                glow.Brightness = dusk * LAMP_BRIGHTNESS
                local lens = lampLenses[part]
                if lens then lens.Transparency = 1 - dusk end
            end
        end
        local eventName = state:GetAttribute("ActiveEvent")
        local eventText = if eventName == "BloodMoon" then "Blood Moon · Rooftops"
            elseif eventName == "FishTruckSpill" then "Fish Truck Spill · Pier" else ""
        local text = if eventText ~= "" then eventText else WorldClock.phase(elapsed) .. "  •  " .. look.name
        if label.Text ~= text then
            label.Text = text
        end
    end
    task.wait(0.25)
end
