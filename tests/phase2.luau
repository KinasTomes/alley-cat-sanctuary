--!strict

local Sanctuary = require("../src/server/Sanctuary")
local Activities = require("../src/server/Activities")
type Data = Sanctuary.PlayerData

local function openPark(data: Data)
    data.currencies.pawCoins = assert(Sanctuary.nextUpgrade(data)).coins+Sanctuary.parkCoins
    data.inventory.scrap = Sanctuary.upgradeScrap
    Sanctuary.upgrade(data)
    local _, open = Sanctuary.unlockPark(data)
    assert(open)
end

local cases = 0
local function test(name: string, callback: () -> ())
    callback()
    cases += 1
    print("PASS " .. name)
end

test("Phase 1 migration preserves the pending cat, wallet and fractional coin", function()
    -- Start with the new fields as provided by ProfileStore:Reconcile().
    local data = Sanctuary.newProfile()
    data.schemaVersion = 1
    data.sanctuary.lure = { readyAt = 110, result = Sanctuary.rollCat(1, "lure", "saved", function(min) return min end) }
    data.currencies.pawCoins = 123
    data.inventory.bait.DriedSardine = 2
    data.meta.coinRemainderUnits = 60
    Sanctuary.migrateProfile(data)
    Sanctuary.migrateProfile(data)
    assert(data.schemaVersion == 2 and data.sanctuary.lure == nil)
    assert(data.currencies.pawCoins == 123 and data.meta.coinRemainderUnits == 600000)
    assert(data.inventory.bait.DriedSardine == 2 and data.inventory.bait.FreshMackerel == 0)
    local _, early = Sanctuary.collectLure(data, 109)
    local _, ready = Sanctuary.collectLure(data, 110)
    local _, duplicate = Sanctuary.collectLure(data, 110)
    assert(not early and ready and not duplicate and data.cats.saved)
end)

test("level and park purchases enforce requirements and charge once", function()
    local data = Sanctuary.newProfile()
    local _, noPark = Sanctuary.unlockPark(data)
    assert(not noPark)
    local cost=assert(Sanctuary.nextUpgrade(data)).coins
    data.currencies.pawCoins = cost+Sanctuary.parkCoins
    data.inventory.scrap = Sanctuary.upgradeScrap-1
    Sanctuary.upgrade(data)
    assert(data.sanctuary.tier == 1 and data.currencies.pawCoins == cost+Sanctuary.parkCoins)
    data.inventory.scrap += 1
    Sanctuary.upgrade(data)
    Sanctuary.upgrade(data)
    assert(data.sanctuary.tier == 2 and data.inventory.scrap == 0 and data.currencies.pawCoins == Sanctuary.parkCoins)
    assert(Sanctuary.tier(data).crew == 7 and Sanctuary.tier(data).bowls == 2 and Sanctuary.tier(data).squad == 3)
    local _, open = Sanctuary.unlockPark(data)
    local _, again = Sanctuary.unlockPark(data)
    assert(open and again and data.currencies.pawCoins == 0)
end)

test("shop stock is per bait per account in each UTC window", function()
    local data = Sanctuary.newProfile()
    data.currencies.pawCoins = 600
    Sanctuary.buyBait(data, "FreshMackerel", 899)
    assert(data.inventory.bait.FreshMackerel == 0 and data.currencies.pawCoins == 600)
    openPark(data)
    data.currencies.pawCoins = 20000
    for _ = 1, 31 do
        Sanctuary.buyBait(data, "DriedSardine", 899)
    end
    for _ = 1, 21 do
        Sanctuary.buyBait(data, "FreshMackerel", 899)
    end
    assert(data.inventory.bait.DriedSardine == 34 and data.inventory.bait.FreshMackerel == 20)
    assert(data.currencies.pawCoins == 6500)
    Sanctuary.buyBait(data, "FreshMackerel", 900)
    assert(data.inventory.bait.FreshMackerel == 21 and data.currencies.pawCoins == 5900)
end)

test("bait grade gates rarity and the new bowl does not consume the old bowl", function()
    local data = Sanctuary.newProfile()
    local function maximum(_: number, max: number): number
        return max
    end
    local _, lockedBowl = Sanctuary.placeLure(data, 1, "b", maximum, 2)
    assert(not lockedBowl and data.inventory.bait.DriedSardine == 4)
    openPark(data)
    data.inventory.bait.FreshMackerel = 1
    Sanctuary.placeLure(data, 1, "a", maximum, 1, "DriedSardine")
    Sanctuary.placeLure(data, 2, "b", maximum, 2, "FreshMackerel")
    assert(assert(data.sanctuary.lureBowls["1"]).result.breedId == "Tuxedo")
    assert(assert(data.sanctuary.lureBowls["2"]).result.breedId == "Persian")
    local _, early = Sanctuary.collectLure(data, 11, 2)
    local _, first = Sanctuary.collectLure(data, 11, 1)
    local _, second = Sanctuary.collectLure(data, 12, 2)
    assert(not early and first and second and data.cats.a and data.cats.b)
end)

test("rarity rolls match both City Park weight tables", function()
    local function countRare(total: number, method: "lure" | "wild"): number
        local uncommon = 0
        for pick = 1, total do
            local first = true
            local cat = Sanctuary.rollCat(2, method, "test", function(min, max)
                if first then
                    assert(max == total)
                    first = false
                    return pick
                end
                return min
            end)
            if Sanctuary.isUncommon(cat.breedId) then
                uncommon += 1
            end
        end
        return uncommon
    end
    assert(countRare(65 + 25, "lure") == 25)
    assert(countRare(35 + 30, "wild") == 30)
end)

test("level 2 and Uncommon earn the specified fractional rate", function()
    local data = Sanctuary.newProfile()
    openPark(data)
    Sanctuary.adoptCat(data, { uid = "a", breedId = "Tabby", weight = 4, locked = false, caughtAt = 0 }, 0)
    Sanctuary.adoptCat(data, { uid = "b", breedId = "Siamese", weight = 4, locked = false, caughtAt = 0 }, 0)
    for _ = 1, 12 do
        Sanctuary.advanceIncome(data, 5)
    end
    assert(data.currencies.pawCoins == 51 and data.meta.coinRemainderUnits == 900000) -- (10 + 35) × 1.15
    data.sanctuary.foodSeconds = 30
    data.currencies.pawCoins = 3000
    Sanctuary.refillFood(data)
    assert(data.currencies.pawCoins == 0 and data.sanctuary.foodSeconds == 14400)
end)

test("fishing only scores within the server window", function()
    local run = Activities.fishing(100, 1.1)
    assert(not Activities.hitFish(run, 99.99))
    assert(not Activities.hitFish(run, 100.90))
    assert(Activities.hitFish(run, 101.10))
    assert(Activities.hitFish(run, 101.27))
    assert(not Activities.hitFish(run, 101.30))
    assert(not Activities.hitFish(run, 102.01))
end)

test("wild bait is charged once per player per spawn", function()
    local first, second = Sanctuary.newProfile(), Sanctuary.newProfile()
    local claimed: { [number]: boolean } = {}
    first.inventory.bait.FreshMackerel = 2
    assert(not Sanctuary.offerWildBait(first, claimed, 10))
    assert(first.inventory.bait.FreshMackerel == 2 and not claimed[10])
    openPark(first)
    openPark(second)
    assert(not Sanctuary.offerWildBait(second, claimed, 20) and not claimed[20])
    local firstAccepted = Sanctuary.offerWildBait(first, claimed, 10)
    assert(firstAccepted)
    assert(not Sanctuary.offerWildBait(first, claimed, 10))
    assert(first.inventory.bait.FreshMackerel == 1)
    second.inventory.bait.FreshMackerel = 1
    local secondAccepted = Sanctuary.offerWildBait(second, claimed, 20)
    assert(secondAccepted)
    assert(second.inventory.bait.FreshMackerel == 0 and claimed[10] and claimed[20])
end)

test("taming can succeed by tracking while no input or holding alone fails", function()
    for _, phase in { 0, math.pi / 2, math.pi, 3 * math.pi / 2 } do
        local tracked = Activities.taming(100, phase, true, 20)
        for step = 0, 119 do
            local t = step / 20
            Activities.advance(tracked, tracked.starts + t + 0.00001)
            tracked.held = tracked.zone < Activities.target(tracked, t)
        end
        Activities.advance(tracked, tracked.ends)
        local untouched = Activities.taming(100, phase, true, 20)
        Activities.advance(untouched, untouched.ends)
        local held = Activities.taming(100, phase, true, 20)
        held.held = true
        Activities.advance(held, held.ends)
        assert(Activities.progress(tracked) == 1 and tracked.step == 120)
        assert(Activities.progress(untouched) < 1 and Activities.progress(held) < 1)
    end
end)

print(string.format("%d Phase 2 checks passed.", cases))
