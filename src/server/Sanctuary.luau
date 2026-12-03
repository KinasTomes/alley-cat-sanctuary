--!strict

local CREW_LIMIT = 4
local SQUAD_LIMIT = 3
local CAT_LIMIT = 18 + 6
local LURE_SECONDS = 10
local FOOD_SECONDS = 4 * 60 * 60
local REFILL_COST = 400
local BASE_COINS_PER_MINUTE = 10
local COIN_UNITS = 2 * 60

local BREEDS = {
    { id = "Tabby", name = "Tabby" },
    { id = "OrangeCat", name = "Orange Cat" },
    { id = "Tuxedo", name = "Tuxedo" },
}

-- Weight bounds are in tenths of a kilogram.
local WEIGHTS = {
    { min = 15, max = 25, chance = 10, coinsPerMinute = BASE_COINS_PER_MINUTE * 1.2, scale = 0.75 },
    { min = 26, max = 60, chance = 68, coinsPerMinute = BASE_COINS_PER_MINUTE, scale = 1 },
    { min = 61, max = 100, chance = 16, coinsPerMinute = BASE_COINS_PER_MINUTE * 1.5, scale = 1.3 },
    { min = 101, max = 150, chance = 5, coinsPerMinute = BASE_COINS_PER_MINUTE * 2.5, scale = 1.75 },
    { min = 151, max = 200, chance = 1, coinsPerMinute = BASE_COINS_PER_MINUTE * 5, scale = 2.3 },
}

export type Cat = { uid: string, breedId: string, weight: number, locked: boolean, caughtAt: number }
export type PlayerData = {
    schemaVersion: number,
    currencies: { pawCoins: number },
    inventory: { bait: { DriedSardine: number } },
    cats: { [string]: Cat },
    activeSquad: { string },
    sanctuaryCrew: { string },
    sanctuary: {
        tier: number,
        foodSeconds: number,
        lure: { readyAt: number, result: Cat }?,
    },
    unlockedZones: { TheAlley: boolean },
    catIndex: { breeds: { [string]: boolean } },
    meta: { coinRemainderUnits: number },
}

local Sanctuary = {
    crewLimit = CREW_LIMIT,
    squadLimit = SQUAD_LIMIT,
    catLimit = CAT_LIMIT,
    refillCost = REFILL_COST,
}

function Sanctuary.newProfile(): PlayerData
    return {
        schemaVersion = 1,
        currencies = { pawCoins = 0 },
        inventory = { bait = { DriedSardine = CREW_LIMIT } },
        cats = {},
        activeSquad = {},
        sanctuaryCrew = {},
        sanctuary = { tier = 1, foodSeconds = FOOD_SECONDS },
        unlockedZones = { TheAlley = true },
        catIndex = { breeds = {} },
        meta = { coinRemainderUnits = 0 },
    }
end

function Sanctuary.breedName(breedId: string): string
    for _, breed in BREEDS do
        if breed.id == breedId then
            return breed.name
        end
    end
    return breedId
end

local function weightTier(weight: number)
    local tenths = math.round(weight * 10)
    for _, tier in WEIGHTS do
        if tenths >= tier.min and tenths <= tier.max then
            return tier
        end
    end
    error("Invalid cat weight")
end

function Sanctuary.catScale(weight: number): number
    return weightTier(weight).scale
end

function Sanctuary.catCount(data: PlayerData): number
    local count = 0
    for _ in data.cats do
        count += 1
    end
    return count
end

function Sanctuary.pruneMissingTeamCats(data: PlayerData)
    for _, team in { data.sanctuaryCrew, data.activeSquad } do
        for index = #team, 1, -1 do
            if not data.cats[team[index]] then
                table.remove(team, index)
            end
        end
    end
end

function Sanctuary.advanceIncome(data: PlayerData, elapsedSeconds: number)
    if #data.sanctuaryCrew == 0 then
        return
    end
    local fed = math.min(elapsedSeconds, data.sanctuary.foodSeconds)
    data.sanctuary.foodSeconds -= fed

    local rate = 0
    for _, uid in data.sanctuaryCrew do
        rate += weightTier(data.cats[uid].weight).coinsPerMinute
    end

    -- One coin has 120 units so whole-second ticks keep fractional income exactly.
    local units = data.meta.coinRemainderUnits + rate * (elapsedSeconds + fed)
    data.currencies.pawCoins += math.floor(units / COIN_UNITS)
    data.meta.coinRemainderUnits = units % COIN_UNITS
end

function Sanctuary.placeLure(data: PlayerData, now: number, uid: string, nextInteger: (number, number) -> number): (string, boolean)
    if data.sanctuary.lure then
        return "The lure bowl already has bait.", false
    end
    if Sanctuary.catCount(data) >= CAT_LIMIT then
        return "The roster is full. Release a reserve cat first.", false
    end
    if data.inventory.bait.DriedSardine == 0 then
        return "Search the cardboard pile for a Dried Sardine.", false
    end

    local breed = BREEDS[nextInteger(1, #BREEDS)]
    local roll = nextInteger(1, 100)
    for _, tier in WEIGHTS do
        roll -= tier.chance
        if roll <= 0 then
            local weight = nextInteger(tier.min, tier.max) / 10
            data.inventory.bait.DriedSardine -= 1
            data.sanctuary.lure = {
                readyAt = now + LURE_SECONDS,
                result = { uid = uid, breedId = breed.id, weight = weight, locked = false, caughtAt = 0 },
            }
            return "Bait placed.", true
        end
    end
    error("Weight chances must cover every roll")
end

function Sanctuary.collectLure(data: PlayerData, now: number): (string, boolean)
    local lure = data.sanctuary.lure
    if not lure or now < lure.readyAt then
        return "The lure bowl is not ready.", false
    end
    if Sanctuary.catCount(data) >= CAT_LIMIT then
        return "The roster is full. Your cat will wait in the bowl.", false
    end

    local cat = lure.result
    cat.caughtAt = math.floor(now)
    data.cats[cat.uid] = cat
    data.catIndex.breeds[cat.breedId] = true
    if #data.sanctuaryCrew < CREW_LIMIT then
        table.insert(data.sanctuaryCrew, cat.uid)
    end
    data.sanctuary.lure = nil
    return string.format("%s joined your sanctuary (%.1f kg).", Sanctuary.breedName(cat.breedId), cat.weight), true
end

function Sanctuary.searchCardboard(data: PlayerData): string
    if data.inventory.bait.DriedSardine > 0 then
        return "Use your remaining Dried Sardines first."
    end
    data.inventory.bait.DriedSardine = 1
    return "You found a Dried Sardine."
end

function Sanctuary.refillFood(data: PlayerData): string
    if data.sanctuary.foodSeconds == FOOD_SECONDS then
        return "The food bowl is full."
    end
    if data.currencies.pawCoins < REFILL_COST then
        return string.format("You need %d Paw Coins to refill.", REFILL_COST)
    end
    data.currencies.pawCoins -= REFILL_COST
    data.sanctuary.foodSeconds = FOOD_SECONDS
    return "Food bowl refilled."
end

function Sanctuary.moveCat(data: PlayerData, uid: string, destination: string): (string, boolean)
    if not data.cats[uid] then
        return "This cat is unavailable.", false
    end
    local crewIndex = table.find(data.sanctuaryCrew, uid)
    local squadIndex = table.find(data.activeSquad, uid)
    if destination == "Crew" then
        if crewIndex or #data.sanctuaryCrew >= CREW_LIMIT then
            return "No available Crew slot.", false
        end
    elseif destination == "Squad" then
        if squadIndex or #data.activeSquad >= SQUAD_LIMIT then
            return "No available Squad slot.", false
        end
    elseif destination ~= "Reserve" or not (crewIndex or squadIndex) then
        return "This move is unavailable.", false
    end

    if crewIndex then
        table.remove(data.sanctuaryCrew, crewIndex)
    elseif squadIndex then
        table.remove(data.activeSquad, squadIndex)
    end
    if destination == "Crew" then
        table.insert(data.sanctuaryCrew, uid)
    elseif destination == "Squad" then
        table.insert(data.activeSquad, uid)
    end
    return "Moved to " .. destination .. ".", true
end

function Sanctuary.releaseCat(data: PlayerData, uid: string): (string, boolean)
    local cat = data.cats[uid]
    if not cat or cat.locked or table.find(data.sanctuaryCrew, uid) or table.find(data.activeSquad, uid) then
        return "Only unlocked reserve cats can be released.", false
    end
    data.cats[uid] = nil
    return "Cat released.", true
end

return Sanctuary
