--!strict

local CAT_LIMIT = 18 + 6
local LURE_SECONDS = 10
local FOOD_SECONDS = 4 * 60 * 60
local WINDOW_SECONDS = 15 * 60
local COIN_UNITS = 120 * 100 * 100

local TIERS = {
    { crew = 4, squad = 3, bowls = 1, buff = 100, refill = 400 },
    { crew = 7, squad = 3, bowls = 2, buff = 115, refill = 3000 },
}
local UPGRADE_COINS, UPGRADE_SCRAP = 1500, 50
local PARK_COINS = 2500

export type Bait = "DriedSardine" | "FreshMackerel"
local BAIT: { [Bait]: { name: string, zone: number, price: number, stock: number } } = {
    DriedSardine = { name = "Dried Sardine", zone = 1, price = 50, stock = 30 },
    FreshMackerel = { name = "Fresh Mackerel", zone = 2, price = 600, stock = 20 },
}

local BREEDS: { { ids: { string }, income: number, lure: number, wild: number } } = {
    { ids = { "Tabby", "OrangeCat", "Tuxedo" }, income = 10, lure = 65, wild = 35 },
    { ids = { "Siamese", "BritishShorthair", "Persian" }, income = 35, lure = 25, wild = 30 },
}
local BREED_NAMES = { OrangeCat = "Orange Cat", BritishShorthair = "British Shorthair" }
local breedIncome: { [string]: number } = {}
for _, rarity in BREEDS do
    for _, id in rarity.ids do
        breedIncome[id] = rarity.income
    end
end

-- Weight bounds are in tenths of a kilogram; income multipliers are percentages.
local WEIGHTS = {
    { min = 15, max = 25, chance = 10, income = 120, scale = 0.75 },
    { min = 26, max = 60, chance = 68, income = 100, scale = 1 },
    { min = 61, max = 100, chance = 16, income = 150, scale = 1.3 },
    { min = 101, max = 150, chance = 5, income = 250, scale = 1.75 },
    { min = 151, max = 200, chance = 1, income = 500, scale = 2.3 },
}

export type Cat = { uid: string, breedId: string, weight: number, locked: boolean, caughtAt: number }
export type Bowl = { readyAt: number, result: Cat }
export type PlayerData = {
    schemaVersion: number,
    currencies: { pawCoins: number },
    inventory: {
        bait: { [string]: number },
        scrap: number,
        shopWindow: number,
        purchased: { [string]: number },
    },
    cats: { [string]: Cat },
    activeSquad: { string },
    sanctuaryCrew: { string },
    sanctuary: {
        tier: number,
        foodSeconds: number,
        lureBowls: { [string]: Bowl },
        lure: Bowl?, -- Phase 1 field, consumed by migration.
    },
    unlockedZones: { TheAlley: boolean, CityPark: boolean },
    catIndex: { breeds: { [string]: boolean } },
    meta: { coinRemainderUnits: number },
}

local Sanctuary = {
    catLimit = CAT_LIMIT,
    bait = BAIT,
    upgradeCoins = UPGRADE_COINS,
    upgradeScrap = UPGRADE_SCRAP,
    parkCoins = PARK_COINS,
}

function Sanctuary.newProfile(): PlayerData
    return {
        schemaVersion = 2,
        currencies = { pawCoins = 0 },
        inventory = { bait = { DriedSardine = TIERS[1].crew, FreshMackerel = 0 }, scrap = 0, shopWindow = -1, purchased = {} },
        cats = {},
        activeSquad = {},
        sanctuaryCrew = {},
        sanctuary = { tier = 1, foodSeconds = FOOD_SECONDS, lureBowls = {} },
        unlockedZones = { TheAlley = true, CityPark = false },
        catIndex = { breeds = {} },
        meta = { coinRemainderUnits = 0 },
    }
end

-- ProfileStore reconciles new fields before migrating a Phase 1 save.
function Sanctuary.migrateProfile(data: PlayerData)
    if data.schemaVersion == 1 then
        local legacy = data.sanctuary.lure
        if legacy then
            data.sanctuary.lureBowls["1"] = legacy
        end
        data.sanctuary.lure = nil
        data.meta.coinRemainderUnits *= 100 * 100
        data.schemaVersion = 2
    end
end

function Sanctuary.tier(data: PlayerData)
    return TIERS[data.sanctuary.tier]
end

function Sanctuary.breedName(breedId: string): string
    return BREED_NAMES[breedId] or breedId
end

function Sanctuary.isUncommon(breedId: string): boolean
    return table.find(BREEDS[2].ids, breedId) ~= nil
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
        local cat = data.cats[uid]
        rate += breedIncome[cat.breedId] * weightTier(cat.weight).income
    end

    -- Weight and tier are integer percentages, with hungry income divided by two.
    local units = data.meta.coinRemainderUnits + rate * Sanctuary.tier(data).buff * (elapsedSeconds + fed)
    data.currencies.pawCoins += math.floor(units / COIN_UNITS)
    data.meta.coinRemainderUnits = units % COIN_UNITS
end

function Sanctuary.rollCat(zone: number, method: "lure" | "wild", uid: string, nextInteger: (number, number) -> number): Cat
    local common = if method == "lure" then BREEDS[1].lure else BREEDS[1].wild
    local uncommon = if method == "lure" then BREEDS[2].lure else BREEDS[2].wild
    local group = if zone == 2 and nextInteger(1, common + uncommon) > common then BREEDS[2] else BREEDS[1]
    local breedId = group.ids[nextInteger(1, #group.ids)]

    local roll = nextInteger(1, 100)
    for _, tier in WEIGHTS do
        roll -= tier.chance
        if roll <= 0 then
            return { uid = uid, breedId = breedId, weight = nextInteger(tier.min, tier.max) / 10, locked = false, caughtAt = 0 }
        end
    end
    error("Weight chances must cover every roll")
end

function Sanctuary.placeLure(
    data: PlayerData, now: number, uid: string, nextInteger: (number, number) -> number, slot: number?, kind: Bait?
): (string, boolean)
    local index = slot or 1
    local bait: Bait = kind or "DriedSardine"
    local key = tostring(index)
    if index < 1 or index % 1 ~= 0 or index > Sanctuary.tier(data).bowls then
        return "Upgrade your sanctuary to open this bowl.", false
    end
    if data.sanctuary.lureBowls[key] then
        return "The lure bowl already has bait.", false
    end
    if Sanctuary.catCount(data) >= CAT_LIMIT then
        return "The roster is full. Release a reserve cat first.", false
    end
    if data.inventory.bait[bait] == 0 then
        return "You are out of " .. BAIT[bait].name .. ".", false
    end

    local zone = if data.unlockedZones.CityPark then BAIT[bait].zone else 1
    local cat = Sanctuary.rollCat(zone, "lure", uid, nextInteger)
    data.inventory.bait[bait] -= 1
    data.sanctuary.lureBowls[key] = { readyAt = now + LURE_SECONDS, result = cat }
    return "Bait placed.", true
end

function Sanctuary.adoptCat(data: PlayerData, cat: Cat, now: number): (string, boolean)
    if Sanctuary.catCount(data) >= CAT_LIMIT then
        return "The roster is full. Release a reserve cat first.", false
    end
    local adopted = table.clone(cat)
    adopted.caughtAt = math.floor(now)
    data.cats[cat.uid] = adopted
    data.catIndex.breeds[cat.breedId] = true
    if #data.sanctuaryCrew < Sanctuary.tier(data).crew then
        table.insert(data.sanctuaryCrew, cat.uid)
    end
    return string.format("%s joined your sanctuary (%.1f kg).", Sanctuary.breedName(cat.breedId), cat.weight), true
end

function Sanctuary.collectLure(data: PlayerData, now: number, slot: number?): (string, boolean)
    local key = tostring(slot or 1)
    local lure = data.sanctuary.lureBowls[key]
    if not lure or now < lure.readyAt then
        return "The lure bowl is not ready.", false
    end
    local message, collected = Sanctuary.adoptCat(data, lure.result, now)
    if collected then
        data.sanctuary.lureBowls[key] = nil
    end
    return message, collected
end

function Sanctuary.offerWildBait(data: PlayerData, claimed: { [number]: boolean }, userId: number): (boolean, string?)
    if claimed[userId] or not data.unlockedZones.CityPark then
        return false, nil
    end
    if Sanctuary.catCount(data) >= CAT_LIMIT then
        return false, "The roster is full. Release a reserve cat first."
    end
    if data.inventory.bait.FreshMackerel < 1 then
        return false, "This cat needs one Fresh Mackerel."
    end
    claimed[userId] = true
    data.inventory.bait.FreshMackerel -= 1
    return true, nil
end

function Sanctuary.upgrade(data: PlayerData): string
    if data.sanctuary.tier >= 2 then
        return "Your sanctuary is already Level 2."
    end
    if data.currencies.pawCoins < UPGRADE_COINS or data.inventory.scrap < UPGRADE_SCRAP then
        return string.format("Level 2 needs %d Paw Coins and %d Scrap.", UPGRADE_COINS, UPGRADE_SCRAP)
    end
    data.currencies.pawCoins -= UPGRADE_COINS
    data.inventory.scrap -= UPGRADE_SCRAP
    data.sanctuary.tier = 2
    return "Sanctuary upgraded to Level 2."
end

function Sanctuary.unlockPark(data: PlayerData): (string, boolean)
    if data.unlockedZones.CityPark then
        return "Welcome to City Park.", true
    end
    if data.sanctuary.tier < 2 or data.currencies.pawCoins < PARK_COINS then
        return string.format("City Park needs Sanctuary Level 2 and %d Paw Coins.", PARK_COINS), false
    end
    data.currencies.pawCoins -= PARK_COINS
    data.unlockedZones.CityPark = true
    return "City Park unlocked.", true
end

function Sanctuary.buyBait(data: PlayerData, kind: Bait, now: number): string
    local item = BAIT[kind]
    if item.zone == 2 and not data.unlockedZones.CityPark then
        return "Unlock City Park to buy Fresh Mackerel."
    end
    local inventory = data.inventory
    local window = math.floor(now / WINDOW_SECONDS)
    if inventory.shopWindow ~= window then
        inventory.shopWindow = window
        table.clear(inventory.purchased)
    end
    local bought = inventory.purchased[kind] or 0
    if bought >= item.stock then
        return "No stock left this window. The shop restocks every 15 minutes."
    end
    if data.currencies.pawCoins < item.price then
        return string.format("You need %d Paw Coins.", item.price)
    end
    data.currencies.pawCoins -= item.price
    inventory.bait[kind] += 1
    inventory.purchased[kind] = bought + 1
    return "Bought one " .. item.name .. "."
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
    local refillCost = Sanctuary.tier(data).refill
    if data.currencies.pawCoins < refillCost then
        return string.format("You need %d Paw Coins to refill.", refillCost)
    end
    data.currencies.pawCoins -= refillCost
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
        if crewIndex or #data.sanctuaryCrew >= Sanctuary.tier(data).crew then
            return "No available Crew slot.", false
        end
    elseif destination == "Squad" then
        if squadIndex or #data.activeSquad >= Sanctuary.tier(data).squad then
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
