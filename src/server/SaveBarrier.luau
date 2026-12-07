--!strict

local Sanctuary = require(script.Parent.Sanctuary)
export type Profile = {
    Data: Sanctuary.PlayerData,
    LastSavedData: Sanctuary.PlayerData,
    IsActive: (any) -> boolean,
    Save: (any) -> (),
}

local SaveBarrier = {}

function SaveBarrier.wait(profile: Profile, recorded: (Sanctuary.PlayerData) -> boolean): boolean
    if recorded(profile.LastSavedData) then return true end
    if not profile:IsActive() then return false end
    local deadline = os.clock() + 20
    profile:Save()
    while profile:IsActive() and not recorded(profile.LastSavedData) and os.clock() < deadline do
        task.wait(0.25)
    end
    return recorded(profile.LastSavedData)
end

return SaveBarrier
