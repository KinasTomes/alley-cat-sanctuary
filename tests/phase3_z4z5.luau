--!strict

local Sanctuary = require("../src/server/Sanctuary")
local Activities = require("../src/server/Activities")

local data = Sanctuary.newProfile()
data.currencies.pawCoins = 4500000
data.inventory.scrap = Sanctuary.upgradeScrap+90+140+250

-- Upgrade Lv.1 -> Lv.5 and verify costs & caps
assert(Sanctuary.upgrade(data) == "Sanctuary upgraded to Level 2.")
local _, parkOk = Sanctuary.unlockPark(data)
assert(parkOk)
assert(Sanctuary.upgrade(data) == "Sanctuary upgraded to Level 3.")
for _, breed in { "Tabby", "OrangeCat", "Tuxedo", "Siamese", "BritishShorthair", "Persian" } do
    data.catIndex.breeds[breed] = true
end
local _, townOk = Sanctuary.unlockOldTown(data)
assert(townOk)

-- Fisherman's Pier requires Lv.4
local _, pierEarly = Sanctuary.unlockPier(data)
assert(not pierEarly)
assert(Sanctuary.upgrade(data) == "Sanctuary upgraded to Level 4.")
local lv4 = Sanctuary.tier(data)
assert(lv4.crew == 14 and lv4.squad == 5 and lv4.bowls == 4 and lv4.buff == 160 and lv4.refill == 120000)

local _, pierOk = Sanctuary.unlockPier(data)
assert(pierOk)

-- Mansion Rooftops requires High Jumper in Active Squad
local _, roofNoJumper = Sanctuary.unlockRooftops(data)
assert(not roofNoJumper)
Sanctuary.adoptCat(data, { uid = "bengal-1", breedId = "Bengal", weight = 5, locked = false, caughtAt = 0 }, 0)
assert(select(2, Sanctuary.moveCat(data, "bengal-1", "Squad")))
assert(Sanctuary.hasHighJumper(data))
local _, roofOk = Sanctuary.unlockRooftops(data)
assert(roofOk)

-- Sanctuary Lv.5
assert(Sanctuary.upgrade(data) == "Sanctuary upgraded to Level 5.")
local lv5 = Sanctuary.tier(data)
assert(lv5.crew == 18 and lv5.squad == 6 and lv5.bowls == 5 and lv5.buff == 200 and lv5.refill == 800000)
assert(data.inventory.scrap == 0)
print("PASS Lv.4-5 upgrades, Fisherman's Pier, and Mansion Rooftops gates")

-- Golden Koi must be rejected in Lure Bowls and never burned in Zone 2-4 Wild encounters
data.inventory.bait.GoldenKoi = 1
data.inventory.bait.FreshMackerel = 1
local _, koiLure = Sanctuary.placeLure(data, 1, "koi-lure", function(min) return min end, 1, "GoldenKoi")
assert(not koiLure and data.inventory.bait.GoldenKoi == 1)
local parkWildOk, _, usedParkBait = Sanctuary.offerWildBait(data, {}, 99, 2, "GoldenKoi")
assert(parkWildOk and usedParkBait == "FreshMackerel" and data.inventory.bait.GoldenKoi == 1 and data.inventory.bait.FreshMackerel == 0)
local roofWildOk, _, usedRoofBait = Sanctuary.offerWildBait(data, {}, 99, 5, "GoldenKoi")
assert(roofWildOk and usedRoofBait == "GoldenKoi" and data.inventory.bait.GoldenKoi == 0)

-- Exact rarity weights for Z4 Lure (Epic = 3/200) & Z5 Wild (Legendary = 37/997, Lykoi excluded from normal Wild)
local z4Epic = 0
for pick = 1, 200 do
    local first = true
    local cat = Sanctuary.rollCat(4, "lure", "z4", function(min, max)
        if first then
            assert(max == 200)
            first = false
            return pick
        end
        return min
    end)
    if Sanctuary.isEpic(cat.breedId) then
        z4Epic += 1
    end
end
assert(z4Epic == 3)

local z5Leg = 0
for pick = 1, 997 do
    local first = true
    local cat = Sanctuary.rollCat(5, "wild", "z5", function(min, max)
        if first then
            assert(max == 997)
            first = false
            return pick
        end
        return max
    end)
    assert(cat.breedId ~= "Lykoi")
    if Sanctuary.isLegendary(cat.breedId) then
        z5Leg += 1
    end
end
assert(z5Leg == 37)
print("PASS Golden Koi lure block, Z4 Epic lure, and Z5 Legendary wild weights (no Lykoi)")

-- Trait income & Lazy cap (+15% max even with 6 Lazy cats)
local tData = Sanctuary.newProfile()
tData.sanctuary.tier = 5 -- x2.00 buff, 18 Crew
for i = 1, 6 do
    Sanctuary.adoptCat(tData, { uid = "lazy-" .. i, breedId = "Tabby", weight = 4, trait = "Lazy", locked = false, caughtAt = 0 }, 0)
end
-- 6 Tabby (base 10) * Normal (1.0) * Lazy personal (0.8) = 48 base/min
-- Sanctuary buff = 2.00 * (1 + 0.15 cap) = 2.30 -> 48 * 2.30 = 110.4 coins/min -> 110 coins + remainder
Sanctuary.advanceIncome(tData, 60)
assert(tData.currencies.pawCoins == 110)

local mData = Sanctuary.newProfile()
Sanctuary.adoptCat(mData, { uid = "midas-1", breedId = "Tabby", weight = 4, trait = "MidasPaw", locked = false, caughtAt = 0 }, 0)
Sanctuary.advanceIncome(mData, 60)
-- 10 * 1.0 * 2.5 * 1.0 = 25 coins/min
assert(mData.currencies.pawCoins == 25)

-- Midas Paw Golden Catnip drop is disabled until finalized in docs/progression.md
assert(not Sanctuary.tryMidasDrop(mData, 86400 * 10, function(min) return min end))
assert(mData.currencies.goldenCatnip == 0)
print("PASS Traits (Lazy cap +15%, Midas Paw x2.5 & Catnip drop disabled)")

-- Passives & Epic/Legendary taming scaling
local pData = Sanctuary.newProfile()
Sanctuary.adoptCat(pData, { uid = "s1", breedId = "Sphynx", weight = 4, trait = "Nimble", locked = false, caughtAt = 0 }, 0)
Sanctuary.adoptCat(pData, { uid = "s2", breedId = "Ragdoll", weight = 4, locked = false, caughtAt = 0 }, 0)
Sanctuary.moveCat(pData, "s1", "Squad")
Sanctuary.moveCat(pData, "s2", "Squad")
assert(Sanctuary.hasTreasureSense(pData) and Sanctuary.hasNimble(pData) and Sanctuary.hasCharm(pData))
assert(Activities.taming(100, 0, 5, 10).frequency > Activities.taming(100, 0, 4, 10).frequency)
print("PASS Squad passives and Epic/Legendary taming scaling")
