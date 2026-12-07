--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local state = ReplicatedStorage:WaitForChild("WorldState")
local remote = ReplicatedStorage:WaitForChild("SanctuaryRemote") :: RemoteEvent

local function audio(name: string, volume: number, loop: boolean): Sound?
    local id = state:GetAttribute(name)
    if type(id) ~= "number" or id < 1 or id % 1 ~= 0 then return nil end
    local sound = Instance.new("Sound")
    sound.Name, sound.SoundId = name, "rbxassetid://" .. id
    sound.Looped, sound.Volume, sound.Parent = loop, volume, SoundService
    return sound
end

local music = audio("AmbienceSoundId", 0.14, true)
local welcome = audio("AdoptSoundId", 0.24, false)
local event = audio("EventSoundId", 0.20, false)
if music then music:Play() end
if welcome then
    remote.OnClientEvent:Connect(function(kind, payload)
        if kind == "Roster" and type(payload.message) == "string" and string.find(payload.message, "joined your sanctuary", 1, true) then
            welcome:Play()
        end
    end)
end
if event then
    state:GetAttributeChangedSignal("ActiveEvent"):Connect(function()
        if state:GetAttribute("ActiveEvent") ~= "" then event:Play() end
    end)
end
