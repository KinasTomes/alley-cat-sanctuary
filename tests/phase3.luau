--!strict

local Sanctuary = require("../src/server/Sanctuary")
local Activities = require("../src/server/Activities")

local data = Sanctuary.newProfile()
data.currencies.pawCoins = 40000
data.inventory.scrap = Sanctuary.upgradeScrap+89
local firstCost=assert(Sanctuary.nextUpgrade(data)).coins+Sanctuary.parkCoins
Sanctuary.upgrade(data)
local _, park = Sanctuary.unlockPark(data)
assert(data.sanctuary.tier == 2 and park)
Sanctuary.upgrade(data)
assert(data.sanctuary.tier == 2 and data.currencies.pawCoins == 40000-firstCost)
data.inventory.scrap += 1
Sanctuary.upgrade(data)
Sanctuary.upgrade(data)
local tier = Sanctuary.tier(data)
assert(data.sanctuary.tier == 3 and tier.crew == 10 and tier.squad == 4 and tier.bowls == 3 and tier.buff == 135)
assert(data.currencies.pawCoins == 30000-firstCost and data.inventory.scrap == 0)
print("PASS Lv.3 cost, limits and repeat purchase")

data.inventory.bait.SmokedSalmon = 1
for _, breed in { "Tabby", "Tuxedo", "OrangeCat", "Siamese", "BritishShorthair" } do
    data.catIndex.breeds[breed] = true
end
data.catIndex.breeds.Invalid = true
local _, locked = Sanctuary.unlockOldTown(data)
assert(not locked and data.currencies.pawCoins == 30000-firstCost)
data.catIndex.breeds.Persian = true
local _, unlocked = Sanctuary.unlockOldTown(data)
local _, revisited = Sanctuary.unlockOldTown(data)
assert(unlocked and revisited and data.currencies.pawCoins == 5000-firstCost)
print("PASS Old Town requires six real breeds and charges only once")

local function high(_: number, max: number): number return max end
local _, placed = Sanctuary.placeLure(data, 1, "rare", high, 3, "SmokedSalmon")
assert(placed and data.inventory.bait.SmokedSalmon == 0)
local _, collected = Sanctuary.collectLure(data, 11, 3)
assert(collected and data.cats.rare.breedId == "ScottishFold")

for _, method in { "lure" :: "lure" | "wild", "wild" } do
    local total = if method == "lure" then 197 else 85
    local rare = 0
    for pick = 1, total do
        local first = true
        local cat = Sanctuary.rollCat(3, method, "test", function(min, max)
            if first then
                first = false
                assert(max == total)
                return pick
            end
            return min
        end)
        if Sanctuary.isRare(cat.breedId) then
            rare += 1
        end
    end
    assert(rare == (if method == "lure" then 17 else 20))
end
print("PASS third bowl and Old Town rarity weights")

data.inventory.bait.FreshMackerel = 1
data.inventory.bait.SmokedSalmon = 2
local claimed = {}
local ok, _, bait = Sanctuary.offerWildBait(data, claimed, 1, 3, "FreshMackerel")
assert(ok and bait == "SmokedSalmon" and data.inventory.bait.SmokedSalmon == 1)
assert(data.inventory.bait.FreshMackerel == 1 and not Sanctuary.offerWildBait(data, claimed, 1, 3))
local otherSpot = {}
local otherAccepted = Sanctuary.offerWildBait(data, otherSpot, 1, 2, "SmokedSalmon")
assert(otherAccepted)
assert(data.inventory.bait.SmokedSalmon == 0)
assert(not Sanctuary.offerWildBait(data, {}, 1, 3, "FreshMackerel"))
print("PASS bait grade and independent encounter claims")

Sanctuary.adoptCat(data, { uid = "blue", breedId = "RussianBlue", weight = 4, locked = false, caughtAt = 0 }, 0)
assert(not Sanctuary.hasTreasureSense(data))
assert(select(2, Sanctuary.moveCat(data, "blue", "Squad")))
assert(Sanctuary.hasTreasureSense(data))
assert(select(2, Sanctuary.moveCat(data, "blue", "Reserve")))
assert(not Sanctuary.hasTreasureSense(data))
print("PASS Treasure Sense follows the Active Squad")

local uncommonTame = Activities.taming(100, 0, 2, 5)
local rareTame = Activities.taming(100, 0, 3, 5)
local boostedTame = Activities.taming(100, 0, 2, 5, 0.04)
assert(rareTame.frequency > uncommonTame.frequency)
assert(boostedTame.halfWidth > uncommonTame.halfWidth)
print("PASS Rare taming difficulty and higher-tier bait bonus")
