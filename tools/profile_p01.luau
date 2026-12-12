-- Run through Studio MCP on the Client; changes last only for this playtest.
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local Lighting = game:GetService("Lighting")
local camera = workspace.CurrentCamera
assert(camera.ViewportSize.X > 100 and camera.ViewportSize.Y > 100, "Open the game viewport before profiling")
local rendering = settings().Rendering
local originalQuality = rendering.QualityLevel
local originalCamera, originalType = camera.CFrame, camera.CameraType
local originalFov = camera.FieldOfView
local quality = Enum.QualityLevel.Level21
rendering.QualityLevel = quality
local player = game:GetService("Players").LocalPlayer
assert(player.Character and player.Character:FindFirstChild("HumanoidRootPart"), "Wait for the character to load")
local root = player.Character.HumanoidRootPart
local wasAnchored = root.Anchored
local originalRoot = root.CFrame
root.Anchored = true
root.CFrame = CFrame.new(44,10,500)

local function counts(container)
    local result = {instances=0, parts=0, visible=0, collidable=0, meshes=0}
    for _, node in container:GetDescendants() do
        result.instances += 1
        if node:IsA("BasePart") then
            result.parts += 1
            if node.Transparency < 1 then result.visible += 1 end
            if node.CanCollide then result.collidable += 1 end
            if node:IsA("MeshPart") then result.meshes += 1 end
        end
    end
    return result
end

local function memory()
    local result = {processMb=Stats:GetTotalMemoryUsageMb(), tagsMb={}}
    if Stats.MemoryTrackingEnabled then
        for _, tag in Enum.DeveloperMemoryTag:GetEnumItems() do
            result.tagsMb[tag.Name] = Stats:GetMemoryUsageMbForTag(tag)
        end
    end
    return result
end

local function distribution(values)
    table.sort(values)
    local total = 0
    for _, value in values do total += value end
    assert(#values > 0)
    return {mean=total/#values, p50=values[math.ceil(#values*.5)], p95=values[math.ceil(#values*.95)],
        p99=values[math.ceil(#values*.99)], max=values[#values]}
end

local target = camera.CFrame
local binding = "P01PerformanceCamera"
RunService:BindToRenderStep(binding, Enum.RenderPriority.Camera.Value+1, function()
    camera.CameraType = Enum.CameraType.Scriptable
    camera.CFrame = target
    camera.FieldOfView = 70
    Lighting.ClockTime, Lighting.Brightness = 14, 1.5
    Lighting.GlobalShadows, Lighting.EnvironmentSpecularScale, Lighting.EnvironmentDiffuseScale = true, 0, 0
    Lighting.OutdoorAmbient = Color3.fromRGB(138,143,153)
end)

local ok, result = xpcall(function()
    local output = {version=version(), viewport={camera.ViewportSize.X,camera.ViewportSize.Y}, quality=tostring(quality),
        playerCount=#game.Players:GetPlayers(), savedQuality=tostring(UserSettings():GetService("UserGameSettings").SavedQualityLevel),
        fov=70, avatarOutsideView=true, streaming=workspace.StreamingEnabled,
        district=counts(workspace["Alley District"]), plot=counts(workspace["Alley District"].Plots["Plot 1"]),
        workspace=counts(workspace), views={}}
    local views = {
        {name="plot-overview", position=Vector3.new(82,38,477), lookAt=Vector3.new(47,4,433)},
        {name="street", position=Vector3.new(162,7,391), lookAt=Vector3.new(190,9,340)},
    }
    for _, view in views do
        target = CFrame.lookAt(view.position, view.lookAt)
        task.wait(4)
        local samples = {}
        local started = os.clock()
        local connection = RunService.PreRender:Connect(function(dt)
            table.insert(samples, {dt*1000, Stats.RenderCPUFrameTime*1000, Stats.RenderGPUFrameTime*1000,
                Stats.PhysicsStepTime*1000, Stats.HeartbeatTime*1000, Stats.SceneDrawcallCount, Stats.SceneTriangleCount})
        end)
        task.wait(10)
        connection:Disconnect()
        local elapsed = os.clock()-started
        assert(#samples >= 30, "Insufficient rendered frames")
        local metrics, over33, over50, frameSamples, gpuZeroSamples = {}, 0, 0, {}, 0
        for column, label in {"frameMs","renderCpuMs","renderGpuMs","physicsMs","heartbeatMs","sceneDraws","sceneTriangles"} do
            local values = {}
            for _, row in samples do
                local value = row[column]
                if value == value and math.abs(value) < math.huge then table.insert(values, value) end
            end
            metrics[label] = if #values > 0 then distribution(values) else {}
            metrics[label].validSamples = #values
            metrics[label].invalidSamples = #samples-#values
        end
        for _, row in samples do
            table.insert(frameSamples, math.round(row[1]*1000)/1000)
            if row[3] == 0 then gpuZeroSamples += 1 end
            if row[1] > 33.333 then over33 += 1 end
            if row[1] > 50 then over50 += 1 end
        end
        local triangleOK, triangles = pcall(function() return game:GetService("SceneAnalysisService"):GetTriangleCompositionAsync() end)
        table.insert(output.views, {name=view.name, seconds=elapsed, frames=#samples, fps=1000/metrics.frameMs.mean,
            metrics=metrics, over33ms=over33, over50ms=over50, memory=memory(),
            renderPasses=if triangleOK then triangles else {error=tostring(triangles)},
            frameSamplesMs=frameSamples, gpuZeroSamples=gpuZeroSamples})
    end
    return output
end, debug.traceback)
RunService:UnbindFromRenderStep(binding)
rendering.QualityLevel = originalQuality
camera.CFrame, camera.CameraType = originalCamera, originalType
camera.FieldOfView = originalFov
root.CFrame = originalRoot
root.Anchored = wasAnchored
if not ok then error(result) end
return game:GetService("HttpService"):JSONEncode(result)
