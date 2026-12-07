--!strict
local Sanctuary = require("../src/server/Sanctuary")
local WorldClock = require("../src/shared/WorldClock")

local rollCounts: { [string]: number } = {}
for roll = 1, 100 do
    local mutation = Sanctuary.rollMutation({ weather = "Rain", night = true, event = "BloodMoon" }, roll) or "None"
    rollCounts[mutation] = (rollCounts[mutation] or 0) + 1
end
assert(rollCounts.Drenched == 12 and rollCounts.Gilded == 2 and rollCounts.Spectral == 15 and rollCounts.None == 71)
local function highest(_: number, max: number): number return max end
assert(Sanctuary.rollCat(5, "wild", "a", highest, false, { event = "BloodMoon" }).breedId == "Chimera")
assert(Sanctuary.rollCat(5, "wild", "b", highest, false, { weather = "Fog" }).breedId == "KhaoManee")
assert(Sanctuary.rollCat(4, "wild", "c", highest, false, { event = "FishTruckSpill" }).breedId == "Peterbald")
assert(WorldClock.merchantOpen(599) and not WorldClock.merchantOpen(600) and WorldClock.merchantOpen(3600))

local data = Sanctuary.newProfile()
assert(Sanctuary.settleOffline(data, 100) == 0)
Sanctuary.adoptCat(data, { uid = "cat", breedId = "Tabby", weight = 4, mutation = "Gilded", caughtAt = 0, locked = false }, 100)
data.sanctuary.foodSeconds = 30
local coins, seconds = Sanctuary.settleOffline(data, 160)
assert(coins == 9 and seconds == 60 and data.sanctuary.foodSeconds == 0)
assert(Sanctuary.settleOffline(data, 160) == 0)
local _, capped = Sanctuary.settleOffline(data, 50000)
assert(capped == 28800 and data.meta.settledAt == 50000)

for _, id in { "Tuxedo", "OrangeCat", "Siamese", "BritishShorthair", "Persian" } do
    Sanctuary.recordCat(data, { uid = id, breedId = id, weight = 16, caughtAt = 0, locked = false })
end
local progress = Sanctuary.indexProgress(data)
assert(progress.total == 21 and progress.breeds == 6 and progress.mutations == 1 and progress.colossal == 5 and progress.canClaim)
Sanctuary.claimIndex(data)
Sanctuary.claimIndex(data)
assert(data.currencies.goldenCatnip == 5 and Sanctuary.indexProgress(data).luck == 1.05)
print("PASS release mutation, event pools, offline cap and Cat Index rewards")
