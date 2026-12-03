--!strict

local CAT_LIMIT = 18 + 6
local LURE_SECONDS = 10
local FOOD_SECONDS = 4 * 60 * 60
local WINDOW_SECONDS = 15 * 60
local COIN_UNITS = 120 * 100 * 100

local TIERS = {
    { crew = 4, squad = 3, bowls = 1, buff = 100, refill = 400 },
    { crew = 7, squad = 3, bowls = 2, buff = 115, refill = 3000 },
    { crew = 10, squad = 4, bowls = 3, buff = 135, refill = 20000 },
    { crew = 14, squad = 5, bowls = 4, buff = 160, refill = 120000 },
    { crew = 18, squad = 6, bowls = 5, buff = 200, refill = 800000 },
}
local UPGRADE_COINS, UPGRADE_SCRAP = 1500, 50
local PARK_COINS = 2500
local OLD_TOWN_COINS, OLD_TOWN_BREEDS = 25000, 6
local PIER_COINS = 250000
local ROOFTOPS_COINS = 2500000
local UPGRADES = {
    { name = "Cozy Hideout", coins = UPGRADE_COINS, scrap = UPGRADE_SCRAP },
    { name = "Cat Tree Park", coins = 10000, scrap = 90 },
    { name = "Luxury Cat Villa", coins = 80000, scrap = 140 },
    { name = "Royal Cat Mansion", coins = 1200000, scrap = 250 },
}

export type Bait = "DriedSardine" | "FreshMackerel" | "SmokedSalmon" | "BluefinTuna" | "GoldenKoi"
export type Trait = "Chonky" | "Lazy" | "Nimble" | "OddEyed" | "MidasPaw"

local BAIT: { [Bait]: { name: string, zone: number, price: number, stock: number } } = {
    DriedSardine = { name = "Dried Sardine", zone = 1, price = 50, stock = 30 },
    FreshMackerel = { name = "Fresh Mackerel", zone = 2, price = 600, stock = 20 },
    SmokedSalmon = { name = "Smoked Salmon", zone = 3, price = 6200, stock = 12 },
    BluefinTuna = { name = "Bluefin Tuna", zone = 4, price = 66000, stock = 8 },
    GoldenKoi = { name = "Golden Koi", zone = 5, price = 720000, stock = 5 },
}

local WILD_BAIT: { [number]: Bait } = {
    [2] = "FreshMackerel",
    [3] = "SmokedSalmon",
    [4] = "BluefinTuna",
    [5] = "GoldenKoi",
}

local TRAITS: { { id: Trait, name: string, chance: number, personalPct: number } } = {
    { id = "Chonky", name = "Chonky", chance = 40, personalPct = 125 },
    { id = "Lazy", name = "Lazy", chance = 30, personalPct = 80 },
    { id = "Nimble", name = "Nimble", chance = 20, personalPct = 100 },
    { id = "OddEyed", name = "Odd-Eyed", chance = 8, personalPct = 150 },
    { id = "MidasPaw", name = "Midas Paw", chance = 2, personalPct = 250 },
}
local traitPersonalPct: { [string]: number } = {}
local traitNames: { [string]: string } = {}
for _, trait in TRAITS do
    traitPersonalPct[trait.id] = trait.personalPct
    traitNames[trait.id] = trait.name
end
local LAZY_MOOD_PER_CAT = 3
local LAZY_MOOD_CAP = 15

local BREEDS: { { ids: { string }, income: number, lure: number, wild: number } } = {
    { ids = { "Tabby", "OrangeCat", "Tuxedo" }, income = 10, lure = 65, wild = 35 },
    { ids = { "Siamese", "BritishShorthair", "Persian" }, income = 35, lure = 25, wild = 30 },
    { ids = { "MaineCoon", "Ragdoll", "RussianBlue", "ScottishFold" }, income = 120, lure = 8.5, wild = 20 },
    { ids = { "Sphynx", "Bengal", "Munchkin", "NorwegianForest" }, income = 450, lure = 1.5, wild = 11 },
    -- Lykoi is reserved for the Blood Moon event and excluded from the normal Wild pool.
    { ids = { "SavannahF1", "Sokoke", "Peterbald" }, income = 1800, lure = 0, wild = 3.7 },
}
local EVENT_LEGENDARIES = { "Lykoi" }
local BREED_NAMES = {
    OrangeCat = "Orange Cat", BritishShorthair = "British Shorthair",
    MaineCoon = "Maine Coon", RussianBlue = "Russian Blue", ScottishFold = "Scottish Fold",
    NorwegianForest = "Norwegian Forest", SavannahF1 = "Savannah F1",
}
local breedIncome: { [string]: number } = {}
for _, rarity in BREEDS do
    for _, id in rarity.ids do
        breedIncome[id] = rarity.income
    end
end
for _, id in EVENT_LEGENDARIES do
    breedIncome[id] = BREEDS[5].income
end

-- Weight bounds are in tenths of a kilogram; income multipliers are percentages.
local WEIGHTS = {
    { min = 15, max = 25, chance = 10, income = 120, scale = 0.75 },
    { min = 26, max = 60, chance = 68, income = 100, scale = 1 },
    { min = 61, max = 100, chance = 16, income = 150, scale = 1.3 },
    { min = 101, max = 150, chance = 5, income = 250, scale = 1.75 },
    { min = 151, max = 200, chance = 1, income = 500, scale = 2.3 },
}

export type Cat = { uid: string, breedId: string, weight: number, trait: Trait?, locked: boolean, caughtAt: number }
export type Bowl = { readyAt: number, result: Cat }
export type PlayerData = {
    schemaVersion: number,
    currencies: { pawCoins: number, goldenCatnip: number },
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
    unlockedZones: {
        TheAlley: boolean,
        CityPark: boolean,
        OldTown: boolean,
        FishermansPier: boolean,
        MansionRooftops: boolean,
    },
    catIndex: { breeds: { [string]: boolean } },
    meta: {
        coinRemainderUnits: number,
        dailyCatnipDrops: { dayIndex: number, count: number },
    },
}

local Sanctuary = {
    catLimit = CAT_LIMIT,
    bait = BAIT,
    upgradeScrap = UPGRADE_SCRAP,
    parkCoins = PARK_COINS,
    oldTownCoins = OLD_TOWN_COINS,
    oldTownBreeds = OLD_TOWN_BREEDS,
    pierCoins = PIER_COINS,
    rooftopsCoins = ROOFTOPS_COINS,
}

function Sanctuary.newProfile(): PlayerData
    return {
        schemaVersion = 2,
        currencies = { pawCoins = 0, goldenCatnip = 0 },
        inventory = {
            bait = { DriedSardine = TIERS[1].crew, FreshMackerel = 0, SmokedSalmon = 0, BluefinTuna = 0, GoldenKoi = 0 },
            scrap = 0,
            shopWindow = -1,
            purchased = {},
        },
        cats = {},
        activeSquad = {},
        sanctuaryCrew = {},
        sanctuary = { tier = 1, foodSeconds = FOOD_SECONDS, lureBowls = {} },
        unlockedZones = {
            TheAlley = true,
            CityPark = false,
            OldTown = false,
            FishermansPier = false,
            MansionRooftops = false,
        },
        catIndex = { breeds = {} },
        meta = { coinRemainderUnits = 0, dailyCatnipDrops = { dayIndex = 0, count = 0 } },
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

function Sanctuary.nextUpgrade(data: PlayerData)
    return UPGRADES[data.sanctuary.tier]
end

function Sanctuary.zone(data: PlayerData): number
    return if data.unlockedZones.MansionRooftops then 5
        elseif data.unlockedZones.FishermansPier then 4
        elseif data.unlockedZones.OldTown then 3
        elseif data.unlockedZones.CityPark then 2
        else 1
end

function Sanctuary.hasTreasureSense(data: PlayerData): boolean
    for _, uid in data.activeSquad do
        local cat = data.cats[uid]
        if cat and (cat.breedId == "RussianBlue" or cat.breedId == "Sphynx") then
            return true
        end
    end
    return false
end

function Sanctuary.hasHighJumper(data: PlayerData): boolean
    for _, uid in data.activeSquad do
        local cat = data.cats[uid]
        if cat and (cat.breedId == "Bengal" or cat.breedId == "SavannahF1") then
            return true
        end
    end
    return false
end

function Sanctuary.hasCharm(data: PlayerData): boolean
    for _, uid in data.activeSquad do
        local cat = data.cats[uid]
        if cat and (cat.breedId == "Siamese" or cat.breedId == "Ragdoll") then
            return true
        end
    end
    return false
end

function Sanctuary.hasNimble(data: PlayerData): boolean
    for _, uid in data.activeSquad do
        local cat = data.cats[uid]
        if cat and cat.trait == "Nimble" then
            return true
        end
    end
    return false
end

function Sanctuary.traitName(trait: string?): string?
    return if trait then traitNames[trait] or trait else nil
end

function Sanctuary.breedName(breedId: string): string
    return BREED_NAMES[breedId] or breedId
end

function Sanctuary.breedRarity(breedId: string): number
    for rarity, group in BREEDS do
        if table.find(group.ids, breedId) ~= nil then
            return rarity
        end
    end
    return 1
end

function Sanctuary.isUncommon(breedId: string): boolean
    return table.find(BREEDS[2].ids, breedId) ~= nil
end

function Sanctuary.isRare(breedId: string): boolean
    return table.find(BREEDS[3].ids, breedId) ~= nil
end

function Sanctuary.isEpic(breedId: string): boolean
    return table.find(BREEDS[4].ids, breedId) ~= nil
end

function Sanctuary.isLegendary(breedId: string): boolean
    return table.find(BREEDS[5].ids, breedId) ~= nil or table.find(EVENT_LEGENDARIES, breedId) ~= nil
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

function Sanctuary.advanceIncome(data: PlayerData, elapsedSeconds: number, weatherMoodPct: number?)
    if #data.sanctuaryCrew == 0 then
        return
    end
    local fed = math.min(elapsedSeconds, data.sanctuary.foodSeconds)
    data.sanctuary.foodSeconds -= fed

    local rate = 0
    local lazyCount = 0
    for _, uid in data.sanctuaryCrew do
        local cat = data.cats[uid]
        if cat then
            local personalPct = if cat.trait then (traitPersonalPct[cat.trait] or 100) else 100
            if cat.trait == "Lazy" then
                lazyCount += 1
            end
            rate += breedIncome[cat.breedId] * weightTier(cat.weight).income * personalPct / 100
        end
    end

    local lazyMoodPct = math.min(LAZY_MOOD_CAP, lazyCount * LAZY_MOOD_PER_CAT)
    local sanctuaryBuff = Sanctuary.tier(data).buff * (100 + lazyMoodPct + (weatherMoodPct or 0)) / 100

    -- Weight and tier are integer percentages, with hungry income divided by two.
    local units = data.meta.coinRemainderUnits + rate * sanctuaryBuff * (elapsedSeconds + fed)
    data.currencies.pawCoins += math.floor(units / COIN_UNITS)
    data.meta.coinRemainderUnits = units % COIN_UNITS
end

function Sanctuary.rollTrait(nextInteger: (number, number) -> number, guaranteed: boolean?): Trait?
    if not guaranteed and nextInteger(1, 100) > 20 then
        return nil
    end
    local roll = nextInteger(1, 100)
    for _, trait in TRAITS do
        roll -= trait.chance
        if roll <= 0 then
            return trait.id
        end
    end
    return nil
end

function Sanctuary.rollCat(
    zone: number, method: "lure" | "wild", uid: string, nextInteger: (number, number) -> number, withTrait: boolean?
): Cat
    local group = BREEDS[1]
    if zone > 1 then
        local total = 0
        -- Scale fractional rarity weights to integers:
        -- Z3 lure uses x2 (8.5 -> 17), Z4+ lure uses x2 (8.5 -> 17, 1.5 -> 3), Z5 wild uses x10 (3.7 -> 37).
        local unit = if zone >= 5 and method == "wild" then 10
            elseif zone >= 3 and method == "lure" then 2
            else 1
        for index = 1, math.min(zone, #BREEDS) do
            total += math.round(BREEDS[index][method] * unit)
        end
        local pick = nextInteger(1, total)
        for index = 1, math.min(zone, #BREEDS) do
            group = BREEDS[index]
            pick -= math.round(group[method] * unit)
            if pick <= 0 then
                break
            end
        end
    end
    local breedId = group.ids[nextInteger(1, #group.ids)]

    local roll = nextInteger(1, 100)
    for _, tier in WEIGHTS do
        roll -= tier.chance
        if roll <= 0 then
            local trait: Trait? = if withTrait then Sanctuary.rollTrait(nextInteger, false) else nil
            return { uid = uid, breedId = breedId, weight = nextInteger(tier.min, tier.max) / 10, trait = trait, locked = false, caughtAt = 0 }
        end
    end
    error("Weight chances must cover every roll")
end

function Sanctuary.placeLure(
    data: PlayerData, now: number, uid: string, nextInteger: (number, number) -> number, slot: number?, kind: Bait?, withTrait: boolean?
): (string, boolean)
    local index = slot or 1
    local bait: Bait = kind or "DriedSardine"
    local key = tostring(index)
    if bait == "GoldenKoi" then
        return "Golden Koi is only for Wild encounters on Mansion Rooftops.", false
    end
    if index < 1 or index % 1 ~= 0 or index > Sanctuary.tier(data).bowls then
        return "Upgrade your sanctuary to open this bowl.", false
    end
    if data.sanctuary.lureBowls[key] then
        return "The lure bowl already has bait.", false
    end
    if Sanctuary.catCount(data) >= CAT_LIMIT then
        return "The roster is full. Release a reserve cat first.", false
    end
    if (data.inventory.bait[bait] or 0) < 1 then
        return "You are out of " .. BAIT[bait].name .. ".", false
    end

    local zone = math.min(Sanctuary.zone(data), BAIT[bait].zone)
    local cat = Sanctuary.rollCat(zone, "lure", uid, nextInteger, withTrait)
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
    local traitLabel = Sanctuary.traitName(cat.trait)
    if traitLabel then
        return string.format("%s joined your sanctuary (%.1f kg, %s).", Sanctuary.breedName(cat.breedId), cat.weight, traitLabel), true
    end
    return string.format("%s joined your sanctuary (%.1f kg).", Sanctuary.breedName(cat.breedId), cat.weight), true
end

-- Disabled until the Golden Catnip drop rate is finalized in docs/progression.md.
function Sanctuary.tryMidasDrop(_data: PlayerData, _now: number, _nextInteger: (number, number) -> number): boolean
    return false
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

function Sanctuary.offerWildBait(
    data: PlayerData, claimed: { [number]: boolean }, userId: number, zone: number?, selected: Bait?
): (boolean, string?, Bait?)
    local encounterZone = zone or 2
    if claimed[userId] or Sanctuary.zone(data) < encounterZone then
        return false, nil
    end
    if Sanctuary.catCount(data) >= CAT_LIMIT then
        return false, "The roster is full. Release a reserve cat first."
    end
    local minimum = WILD_BAIT[encounterZone]
    local bait = selected or minimum
    if (bait == "GoldenKoi" and encounterZone < 5)
        or BAIT[bait].zone < encounterZone
        or BAIT[bait].zone > Sanctuary.zone(data)
        or (data.inventory.bait[bait] or 0) < 1
    then
        bait = minimum
    end
    if (data.inventory.bait[bait] or 0) < 1 then
        return false, "This cat needs one " .. BAIT[minimum].name .. "."
    end
    claimed[userId] = true
    data.inventory.bait[bait] -= 1
    return true, nil, bait
end

function Sanctuary.upgrade(data: PlayerData): string
    local upgrade = Sanctuary.nextUpgrade(data)
    if not upgrade then
        return "Your sanctuary is already Level 5."
    end
    local nextTier = data.sanctuary.tier + 1
    if data.currencies.pawCoins < upgrade.coins or data.inventory.scrap < upgrade.scrap then
        return string.format("Level %d needs %d Paw Coins and %d Scrap.", nextTier, upgrade.coins, upgrade.scrap)
    end
    data.currencies.pawCoins -= upgrade.coins
    data.inventory.scrap -= upgrade.scrap
    data.sanctuary.tier = nextTier
    return string.format("Sanctuary upgraded to Level %d.", nextTier)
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

function Sanctuary.unlockOldTown(data: PlayerData): (string, boolean)
    if data.unlockedZones.OldTown then
        return "Welcome to Old Town.", true
    end
    local breeds = 0
    for id, seen in data.catIndex.breeds do
        if seen and breedIncome[id] then
            breeds += 1
        end
    end
    if not data.unlockedZones.CityPark then
        return "Enter through City Park first.", false
    end
    if breeds < OLD_TOWN_BREEDS or data.currencies.pawCoins < OLD_TOWN_COINS then
        return string.format("Old Town needs %d Paw Coins and %d breeds in the Cat Index (%d/%d).",
            OLD_TOWN_COINS, OLD_TOWN_BREEDS, breeds, OLD_TOWN_BREEDS), false
    end
    data.currencies.pawCoins -= OLD_TOWN_COINS
    data.unlockedZones.OldTown = true
    return "Old Town unlocked.", true
end

function Sanctuary.unlockPier(data: PlayerData): (string, boolean)
    if data.unlockedZones.FishermansPier then
        return "Welcome to Fisherman's Pier.", true
    end
    if not data.unlockedZones.OldTown then
        return "Unlock Old Town first.", false
    end
    if data.sanctuary.tier < 4 or data.currencies.pawCoins < PIER_COINS then
        return string.format("Fisherman's Pier needs Sanctuary Level 4 and %d Paw Coins.", PIER_COINS), false
    end
    data.currencies.pawCoins -= PIER_COINS
    data.unlockedZones.FishermansPier = true
    return "Fisherman's Pier unlocked.", true
end

function Sanctuary.unlockRooftops(data: PlayerData): (string, boolean)
    if data.unlockedZones.MansionRooftops then
        return "Welcome to Mansion Rooftops.", true
    end
    if not data.unlockedZones.FishermansPier then
        return "Unlock Fisherman's Pier first.", false
    end
    if not Sanctuary.hasHighJumper(data) or data.currencies.pawCoins < ROOFTOPS_COINS then
        return string.format("Mansion Rooftops needs %d Paw Coins and a High Jumper cat (Bengal or Savannah F1) in Active Squad.", ROOFTOPS_COINS), false
    end
    data.currencies.pawCoins -= ROOFTOPS_COINS
    data.unlockedZones.MansionRooftops = true
    return "Mansion Rooftops unlocked.", true
end

function Sanctuary.buyBait(data: PlayerData, kind: Bait, now: number): string
    local item = BAIT[kind]
    if item.zone > Sanctuary.zone(data) then
        local zoneNames = { [2] = "City Park", [3] = "Old Town", [4] = "Fisherman's Pier", [5] = "Mansion Rooftops" }
        return "Unlock " .. (zoneNames[item.zone] or "the zone") .. " to buy " .. item.name .. "."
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
    inventory.bait[kind] = (inventory.bait[kind] or 0) + 1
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
