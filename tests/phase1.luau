--!strict
local Sanctuary = require("../src/server/Sanctuary")
type PlayerData = Sanctuary.PlayerData

local function place(data: PlayerData, uid: string, roll: number?, maxWeight: boolean?)
    local call = 0
    local _, placed = Sanctuary.placeLure(data, 100.25, uid, function(min, max)
        call += 1
        if call == 2 then
            return roll or 11
        end
        return if call == 3 and maxWeight then max else min
    end)
    return placed
end

local function collect(data: PlayerData, now: number): boolean
    local _, collected = Sanctuary.collectLure(data, now)
    return collected
end

local cases = 0

local function test(name: string, run: () -> ())
    run()
    cases += 1
    print("PASS " .. name)
end

test("starter bait, pending result, deadline, one claim, and Index", function()
    local original = Sanctuary.newProfile()
    assert(original.inventory.bait.DriedSardine == 4)
    assert(place(original, "first", 100, true))
    assert(original.inventory.bait.DriedSardine == 3)
    assert(not place(original, "duplicate"))
    assert(original.inventory.bait.DriedSardine == 3)
    assert(Sanctuary.catCount(original) == 0)

    -- Rebuild a pending bowl from saved fields; the runtime need not roll again.
    local pending = assert(original.sanctuary.lureBowls["1"])
    local restored = Sanctuary.newProfile()
    restored.inventory.bait.DriedSardine = original.inventory.bait.DriedSardine
    restored.sanctuary.lureBowls["1"] = { readyAt = pending.readyAt, result = table.clone(pending.result) }
    assert(pending.readyAt == 110.25)
    assert(not collect(restored, 110.24))
    assert(collect(restored, 110.25))
    assert(not collect(restored, 110.25))
    assert(restored.cats.first.weight == 20)
    assert(restored.cats.first.caughtAt == 110)
    assert(restored.catIndex.breeds.Tabby)
    assert(#restored.sanctuaryCrew == 1 and restored.sanctuaryCrew[1] == "first")
end)

test("zero-bait recovery and server-owned inventory", function()
    local data = Sanctuary.newProfile()
    data.inventory.bait.DriedSardine = 0
    assert(not place(data, "no-bait"))
    Sanctuary.searchCardboard(data)
    Sanctuary.searchCardboard(data)
    assert(data.inventory.bait.DriedSardine == 1)
    assert(place(data, "recovery"))
    assert(data.inventory.bait.DriedSardine == 0)
end)

test("full roster leaves the rolled cat pending", function()
    local data = Sanctuary.newProfile()
    assert(place(data, "pending"))
    for i = 1, Sanctuary.catLimit do
        local uid = tostring(i)
        data.cats[uid] = { uid = uid, breedId = "Tabby", weight = 3, locked = false, caughtAt = i }
    end
    assert(not collect(data, 111))
    assert(assert(data.sanctuary.lureBowls["1"]).result.uid == "pending")
    local _, released = Sanctuary.releaseCat(data, "1")
    assert(released and collect(data, 111))
    assert(data.cats.pending and Sanctuary.catCount(data) == 24)
    assert(not place(data, "at-cap"))
end)

test("crew and squad limits, exclusive assignment, and reserve release", function()
    local data = Sanctuary.newProfile()
    for i = 1, 8 do
        local uid = tostring(i)
        data.cats[uid] = { uid = uid, breedId = "Tuxedo", weight = 3, locked = i == 8, caughtAt = i }
        local _, changed = Sanctuary.moveCat(data, uid, if i <= 4 then "Crew" else "Squad")
        assert(changed == (i <= 7))
    end
    local _, squadFull = Sanctuary.moveCat(data, "1", "Squad")
    local _, crewFull = Sanctuary.moveCat(data, "5", "Crew")
    local _, releaseEquipped = Sanctuary.releaseCat(data, "5")
    local _, releaseLocked = Sanctuary.releaseCat(data, "8")
    assert(not squadFull and not crewFull and not releaseEquipped and not releaseLocked)
    Sanctuary.moveCat(data, "5", "Reserve")
    Sanctuary.moveCat(data, "1", "Squad")
    assert(not table.find(data.sanctuaryCrew, "1") and table.find(data.activeSquad, "1"))
    local _, released = Sanctuary.releaseCat(data, "5")
    assert(released and not data.cats["5"])
end)

test("loading a roster removes references to missing cats from both teams", function()
    local data = Sanctuary.newProfile()
    data.cats.home = { uid = "home", breedId = "Tabby", weight = 3, locked = false, caughtAt = 1 }
    data.cats.squad = { uid = "squad", breedId = "Tabby", weight = 3, locked = true, caughtAt = 2 }
    data.sanctuaryCrew = { "missing", "home", "gone", "other" }
    data.activeSquad = { "missing", "gone", "squad" }
    Sanctuary.pruneMissingTeamCats(data)
    assert(#data.sanctuaryCrew == 1 and data.sanctuaryCrew[1] == "home")
    assert(#data.activeSquad == 1 and data.activeSquad[1] == "squad")
    assert(Sanctuary.catCount(data) == 2)
    Sanctuary.advanceIncome(data, 60)
    assert(data.currencies.pawCoins == 10)
end)

test("all 100 weight rolls match the design distribution", function()
    local distribution: { [number]: number } = {}
    local incomeSum = 0
    for roll = 1, 100 do
        local data = Sanctuary.newProfile()
        assert(place(data, "cat", roll))
        assert(collect(data, 111))
        local weight = data.cats.cat.weight
        distribution[weight] = (distribution[weight] or 0) + 1
        Sanctuary.advanceIncome(data, 60)
        incomeSum += data.currencies.pawCoins
    end
    assert(distribution[1.5] == 10 and distribution[2.6] == 68 and distribution[6.1] == 16)
    assert(distribution[10.1] == 5 and distribution[15.1] == 1)
    assert(incomeSum == 1215) -- 12.15 coins/min per cat, or 48.60 for a full Crew.
end)

test("fractional income, hunger boundary, refill price, and non-crew cats", function()
    local data = Sanctuary.newProfile()
    assert(place(data, "normal") and collect(data, 111))
    for _ = 1, 12 do
        Sanctuary.advanceIncome(data, 5)
    end
    assert(data.currencies.pawCoins == 10 and data.meta.coinRemainderUnits == 0)
    data.sanctuary.foodSeconds = 6
    Sanctuary.advanceIncome(data, 12)
    assert(data.currencies.pawCoins == 11 and data.meta.coinRemainderUnits == 600000)
    assert(data.sanctuary.foodSeconds == 0)
    Sanctuary.advanceIncome(data, 6)
    assert(data.currencies.pawCoins == 12 and data.meta.coinRemainderUnits == 0)
    Sanctuary.refillFood(data)
    assert(data.currencies.pawCoins == 12 and data.sanctuary.foodSeconds == 0)
    data.currencies.pawCoins = 400
    Sanctuary.refillFood(data)
    assert(data.currencies.pawCoins == 0 and data.sanctuary.foodSeconds == 14400)
    Sanctuary.moveCat(data, "normal", "Squad")
    data.meta.coinRemainderUnits = 600000
    Sanctuary.advanceIncome(data, 60)
    assert(data.currencies.pawCoins == 0 and data.sanctuary.foodSeconds == 14400)
    assert(data.meta.coinRemainderUnits == 600000)
end)

print(string.format("%d Phase 1 checks passed.", cases))
