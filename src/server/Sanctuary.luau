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
local UPGRADE_COINS, UPGRADE_SCRAP = 350, 25
local PARK_COINS = 650
local OLD_TOWN_COINS, OLD_TOWN_BREEDS = 25000, 6
local PIER_COINS = 250000
local ROOFTOPS_COINS = 2500000
local UPGRADES = {
    { name = "Cozy Hideout", coins = UPGRADE_COINS, scrap = UPGRADE_SCRAP },
    { name = "Cat Tree Park", coins = 10000, scrap = 90 },
    { name = "Luxury Cat Villa", coins = 80000, scrap = 140 },
    { name = "Royal Cat Mansion", coins = 1200000, scrap = 250 },
}

local FURNITURE = {
    { name = "Cardboard Cushion", coins = 50, scrap = 15, mood = 5 },
    { name = "Cozy Pet Bed", coins = 800, scrap = 40, mood = 8 },
    { name = "Wooden Cat Tree", coins = 10000, scrap = 90, mood = 12 },
    { name = "Fisherman Hammock", coins = 110000, scrap = 180, mood = 15 },
    { name = "Royal Velvet Throne", coins = 1300000, scrap = 350, mood = 20 },
}

export type Bait = "DriedSardine" | "FreshMackerel" | "SmokedSalmon" | "BluefinTuna" | "GoldenKoi"
export type Trait = "Chonky" | "Lazy" | "Nimble" | "OddEyed" | "MidasPaw"

local BAIT: { [string]: { name: string, zone: number, price: number, stock: number } } = {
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
local SECRETS = { "MaleCalico", "Chimera", "KhaoManee" }
local MUTATIONS: { [string]: number } = { Drenched = 180, Frosted = 220, Gilded = 400, Spectral = 350 }
local OFFLINE_CAP = 8 * 60 * 60
local INDEX_REWARDS = {
    { pct = 25, catnip = 5, title = "Alley Friend", luck = 1.05 },
    { pct = 50, catnip = 10, title = "Cat Caretaker", luck = 1.08 },
    { pct = 75, catnip = 15, title = "Sanctuary Keeper", luck = 1.12 },
    { pct = 100, catnip = 25, title = "Cat Archivist", luck = 1.15 },
}
local BREED_TOTAL = #EVENT_LEGENDARIES + #SECRETS
for _, group in BREEDS do
    BREED_TOTAL += #group.ids
end
local BREED_NAMES = {
    OrangeCat = "Orange Cat", BritishShorthair = "British Shorthair",
    MaineCoon = "Maine Coon", RussianBlue = "Russian Blue", ScottishFold = "Scottish Fold",
    NorwegianForest = "Norwegian Forest", SavannahF1 = "Savannah F1", MaleCalico = "Male Calico", KhaoManee = "Khao Manee",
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

for _, id in SECRETS do
    breedIncome[id] = 8000
end

-- Weight bounds are in tenths of a kilogram; income multipliers are percentages.
local WEIGHTS = {
    { min = 15, max = 25, chance = 10, income = 120, scale = 0.75 },
    { min = 26, max = 60, chance = 68, income = 100, scale = 1 },
    { min = 61, max = 100, chance = 16, income = 150, scale = 1.3 },
    { min = 101, max = 150, chance = 5, income = 250, scale = 1.75 },
    { min = 151, max = 200, chance = 1, income = 500, scale = 2.3 },
}

export type RollContext = {
    weather: string?, night: boolean?, event: string?, luck: number?,
}
export type Cat = { mutation: string?, uid: string, breedId: string, weight: number, trait: Trait?, locked: boolean, caughtAt: number }
export type TradeAsset = { coins: number, cat: Cat? }
export type PendingTrade = { id: string, outgoing: TradeAsset, incoming: TradeAsset }
export type Listing = {
    id: string, seller: number, owner: string, cat: Cat, price: number, expires: number,
    status: string, buyer: number?, receipt: string?,
}
export type Purchase = {id: string, buyer: number, price: number, receipt: string}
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
        furniture: { [string]: boolean },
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
    catIndex: {
        breeds: { [string]: boolean }, mutations: { [string]: boolean },
        colossal: { [string]: boolean }, claimed: { [string]: boolean },
    },
    meta: {
        coinRemainderUnits: number,
        settledAt: number, heaviestTenths: number,
        receipts: { [string]: boolean },
        goldCollar: boolean,
        starterClaimed: boolean?,
        training: {[string]: number}?,
        cup: {best: number, rank: number, weeks: {[string]: number}}?,
        hiddenStyles: {[string]: boolean}?,
        journeyRewards: { [string]: boolean }?,
        updateRewards: { [string]: boolean }?,
        updateCheckpoint: string?,
        pendingTrade: PendingTrade?,
        listings: {[string]: Listing},
        purchase: Purchase?,
        dailyCatnipDrops: { dayIndex: number, count: number },
    },
}

local Sanctuary = {
    catLimit = CAT_LIMIT,
    furniture = FURNITURE,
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
        sanctuary = { tier = 1, foodSeconds = FOOD_SECONDS, lureBowls = {}, furniture = {} },
        unlockedZones = {
            TheAlley = true,
            CityPark = false,
            OldTown = false,
            FishermansPier = false,
            MansionRooftops = false,
        },
        catIndex = { breeds = {}, mutations = {}, colossal = {}, claimed = {} },
        meta = { coinRemainderUnits = 0, settledAt = 0, heaviestTenths = 0, receipts = {}, listings = {}, goldCollar = false, journeyRewards = {}, dailyCatnipDrops = { dayIndex = 0, count = 0 } },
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

-- Entitlements belong to the verified session, never to a saved profile snapshot.
local passes: {[PlayerData]: {[string]: boolean}} = setmetatable({}, {__mode = "k"}) :: any

function Sanctuary.setPasses(data: PlayerData, owned: {[string]: boolean})
    passes[data] = owned
    if owned.Starter and not data.meta.starterClaimed then
        data.meta.starterClaimed = true
        data.currencies.goldenCatnip += 25
        data.inventory.scrap += 30
    end
end

function Sanctuary.hasPass(data: PlayerData, key: string): boolean
    local owned = passes[data]
    return owned ~= nil and owned[key] == true
end

function Sanctuary.wearing(data: PlayerData, key: string): boolean
    return Sanctuary.hasPass(data,key) and not (data.meta.hiddenStyles and data.meta.hiddenStyles[key])
end

local training = {
    Storage = {cost={900,4000,16000,65000}, gate={2,2,3,4}, step=4},
    Speed = {cost={1200,5200,22000,90000}, gate={2,2,3,4}, step=1},
    Squad = {cost={12500,125000}, gate={3,4}, step=1},
}

local function level(data: PlayerData, key: string): number
    local levels = data.meta.training
    return if levels then levels[key] or 0 else 0
end

function Sanctuary.buyTraining(data: PlayerData, key: string, expected: unknown): string
    local spec = training[key]
    if not spec then return "Unknown upgrade." end
    local current = level(data,key)
    if expected ~= current then return "Upgrade changed. Check the next price." end
    local cost = spec.cost[current+1]
    if not cost then return "Fully upgraded." end
    if data.sanctuary.tier < spec.gate[current+1] then return "Upgrade your shelter first." end
    if data.currencies.pawCoins < cost then return "Not enough Paw Coins." end
    local levels = data.meta.training or {}
    levels[key] = current+1
    data.meta.training = levels
    data.currencies.pawCoins -= cost
    return key.." +"..spec.step.." unlocked!"
end

function Sanctuary.capacity(data: PlayerData): number
    return CAT_LIMIT + level(data,"Storage")*4 + (if Sanctuary.hasPass(data,"Storage") then 50 else 0)
end

function Sanctuary.tier(data: PlayerData)
    local base = TIERS[data.sanctuary.tier]
    local owned = passes[data] or {}
    local extra = level(data,"Squad")
    if extra==0 and not (owned.Bowls or owned.Squad) then return base end
    local tier = table.clone(base)
    if owned.Bowls then tier.bowls += 2 end
    tier.squad += extra + (if owned.Squad then 2 else 0)
    return tier
end

-- Saved milestone flags make these starter rewards safe across Sync, rejoin and retries.
function Sanctuary.claimJourneyRewards(data: PlayerData): { { id: string, name: string, coins: number, scrap: number } }
    local claimed = data.meta.journeyRewards or {}
    data.meta.journeyRewards = claimed
    local rewards = {}
    for _, step in {
        {id="firstCat",name="First friend",done=next(data.catIndex.breeds)~=nil,coins=100,scrap=5},
        {id="crew",name="A full little crew",done=#data.sanctuaryCrew>=4,coins=250,scrap=10},
        {id="cushion",name="Make them comfortable",done=data.sanctuary.furniture["1"]==true,coins=150,scrap=10},
        {id="hideout",name="A cozy home",done=data.sanctuary.tier>=2,coins=350,scrap=5},
    } do
        if step.done and not claimed[step.id] then
            claimed[step.id] = true
            data.currencies.pawCoins += step.coins
            data.inventory.scrap += step.scrap
            table.insert(rewards,{id=step.id,name=step.name,coins=step.coins,scrap=step.scrap})
        end
    end
    return rewards
end

function Sanctuary.journey(data: PlayerData): string
    if next(data.catIndex.breeds)==nil then return "firstCat" end
    if not (data.meta.journeyRewards and data.meta.journeyRewards.crew) and #data.sanctuaryCrew<4 then return "crew" end
    if not data.sanctuary.furniture["1"] then return "cushion" end
    if data.sanctuary.tier<2 then return "hideout" end
    return if data.unlockedZones.CityPark then "done" else "park"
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

function Sanctuary.speed(data: PlayerData): number
    return 16 + level(data,"Speed") + (if Sanctuary.hasNimble(data) then 2.4 else 0)
end

function Sanctuary.trainingOffers(data: PlayerData)
    local values = {Storage=Sanctuary.capacity(data),Speed=Sanctuary.speed(data),Squad=Sanctuary.tier(data).squad}
    local offers = {}
    for key,spec in training do
        local n = level(data,key)
        offers[key] = {level=n, max=#spec.cost, value=values[key], step=spec.step, cost=spec.cost[n+1], gate=spec.gate[n+1]}
    end
    return offers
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
    if table.find(EVENT_LEGENDARIES, breedId) then return 5 end
    if table.find(SECRETS, breedId) then return 6 end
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
    -- Escrow holds a roster slot until a sale or return is reconciled.
    local count = if data.meta.purchase then 1 else 0
    for _ in data.meta.listings do count += 1 end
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

-- Coins/minute at full food, before bonuses shared by the whole Crew.
function Sanctuary.catRate(cat: Cat): number
    local personal = if cat.trait then traitPersonalPct[cat.trait] or 100 else 100
    local mutation = if cat.mutation then MUTATIONS[cat.mutation] or 100 else 100
    return (breedIncome[cat.breedId] or 10) * weightTier(cat.weight).income * personal * mutation / 1000000
end

local function crewMultiplier(data: PlayerData, lazy: number, weather: number): number
    local mood = weather + math.min(LAZY_MOOD_CAP, lazy * LAZY_MOOD_PER_CAT)
    for index, item in FURNITURE do
        if data.sanctuary.furniture[tostring(index)] then mood += item.mood end
    end
    local multiplier = Sanctuary.tier(data).buff * (100 + mood) / 10000
    if Sanctuary.hasPass(data,"VIP") then multiplier *= 1.25 end
    if Sanctuary.hasPass(data,"DoubleCoins") then multiplier *= 2 end
    return multiplier
end

function Sanctuary.crewRate(data: PlayerData, weather: number): (number, number)
    local base, lazy = 0, 0
    for _, uid in data.sanctuaryCrew do
        local cat = data.cats[uid]
        if cat then
            base += Sanctuary.catRate(cat)
            if cat.trait == "Lazy" then lazy += 1 end
        end
    end
    local multiplier = crewMultiplier(data, lazy, weather)
    return base * multiplier, multiplier
end

-- For each possible Lazy count the highest individual rates win within each group.
-- Never pull a companion out of the player's Squad.
function Sanctuary.equipBest(data: PlayerData, weather: number): (string, boolean)
    local ordinary: {string}, lazy: {string} = {}, {}
    local rates: {[string]: number} = {}
    for uid, cat in data.cats do
        if not table.find(data.activeSquad, uid) then
            rates[uid] = Sanctuary.catRate(cat)
            table.insert(if cat.trait == "Lazy" then lazy else ordinary, uid)
        end
    end
    local function better(a: string, b: string): boolean
        if rates[a] ~= rates[b] then return rates[a] > rates[b] end
        return a < b
    end
    table.sort(ordinary, better)
    table.sort(lazy, better)
    local slots = math.min(Sanctuary.tier(data).crew, #ordinary + #lazy)
    if slots == 0 then return "No cats outside Squad.", false end
    local best = Sanctuary.crewRate(data, weather)
    local selected: {string}? = nil
    for count = math.max(0, slots - #ordinary), math.min(#lazy, slots) do
        local team: {string} = {}
        local base = 0
        for i = 1, slots do
            local uid = if i <= count then lazy[i] else ordinary[i-count]
            table.insert(team,uid)
            base += rates[uid]
        end
        local rate = base * crewMultiplier(data,count,weather)
        if rate > best + 1e-7 then
            best, selected = rate, team
        end
    end
    if not selected then return "Best Crew already equipped. Squad unchanged.", false end
    data.sanctuaryCrew = selected
    return "Best Crew equipped! Squad unchanged.", true
end

function Sanctuary.advanceIncome(data: PlayerData, elapsedSeconds: number, weatherMoodPct: number?, offline: boolean?)
    if #data.sanctuaryCrew == 0 then return end
    local fed = math.min(elapsedSeconds, data.sanctuary.foodSeconds)
    data.sanctuary.foodSeconds -= fed
    local rate = Sanctuary.crewRate(data, weatherMoodPct or 0)
    local earned = rate * (elapsedSeconds + fed) / 120 * (if offline then 0.3 else 1)
    local whole = math.floor(earned)
    local units = data.meta.coinRemainderUnits + (earned - whole) * COIN_UNITS
    -- Snap numerical noise near exact coin-unit boundaries without discarding true fractional units.
    if math.abs(units - math.round(units)) < 1e-5 then
        units = math.round(units)
    end
    data.currencies.pawCoins += whole + math.floor(units / COIN_UNITS)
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

function Sanctuary.settleOffline(data: PlayerData, now: number): (number, number)
    local last = data.meta.settledAt
    data.meta.settledAt = math.max(last, now)
    if last <= 0 then return 0, 0 end
    local elapsed = math.clamp(now - last, 0, OFFLINE_CAP)
    local before = data.currencies.pawCoins
    Sanctuary.advanceIncome(data, elapsed, 0, true)
    return data.currencies.pawCoins - before, elapsed
end

function Sanctuary.rollMutation(context: RollContext, roll: number): string?
    local weather = context.weather
    if weather == "Rain" then
        if roll <= 12 then return "Drenched" end
        roll -= 12
    elseif weather == "Snow" then
        if roll <= 10 then return "Frosted" end
        roll -= 10
    end
    if roll <= 2 then return "Gilded" end
    roll -= 2
    if roll <= (if context.event == "BloodMoon" then 15 elseif context.night then 5 else 0) then
        return "Spectral"
    end
    return nil
end

local function countSeen(entries: { [string]: boolean }): number
    local count = 0
    for _, seen in entries do
        if seen then count += 1 end
    end
    return count
end

function Sanctuary.indexProgress(data: PlayerData)
    local breeds = 0
    for id in breedIncome do
        if data.catIndex.breeds[id] then breeds += 1 end
    end
    local nextReward
    local title, luck = "", 1
    for _, reward in INDEX_REWARDS do
        if data.catIndex.claimed[tostring(reward.pct)] then
            title, luck = reward.title, reward.luck
        elseif not nextReward then
            nextReward = reward
        end
    end
    return {
        breeds = breeds, total = BREED_TOTAL, mutations = countSeen(data.catIndex.mutations),
        colossal = countSeen(data.catIndex.colossal), title = title, luck = luck,
        nextReward = nextReward, canClaim = nextReward ~= nil and breeds * 100 >= nextReward.pct * BREED_TOTAL,
    }
end

Sanctuary.collarPrice = 10
Sanctuary.catnipProductAmount = 50

function Sanctuary.buyFurniture(data: PlayerData, index: number): string
    local item = FURNITURE[index]
    if not item or data.sanctuary.tier < index then return "Upgrade your sanctuary to unlock this furniture." end
    local key = tostring(index)
    if data.sanctuary.furniture[key] then return "You already own " .. item.name .. "." end
    if data.currencies.pawCoins < item.coins or data.inventory.scrap < item.scrap then
        return string.format("%s needs %d Paw Coins and %d Scrap.", item.name, item.coins, item.scrap)
    end
    data.currencies.pawCoins -= item.coins
    data.inventory.scrap -= item.scrap
    data.sanctuary.furniture[key] = true
    return string.format("Placed %s. Crew Mood +%d%%.", item.name, item.mood)
end

function Sanctuary.buyCollar(data: PlayerData): string
    if data.meta.goldCollar then return "Your cats already wear the Gold Collar." end
    if data.currencies.goldenCatnip < Sanctuary.collarPrice then
        return "The Gold Collar costs " .. Sanctuary.collarPrice .. " Golden Catnip."
    end
    data.currencies.goldenCatnip -= Sanctuary.collarPrice
    data.meta.goldCollar = true
    return "Gold Collar equipped on your cats."
end

function Sanctuary.grantCatnipReceipt(data: PlayerData, receiptId: string, amount: number?): boolean
    if data.meta.receipts[receiptId] then return false end
    data.currencies.goldenCatnip += amount or Sanctuary.catnipProductAmount
    data.meta.receipts[receiptId] = true
    return true
end

function Sanctuary.claimIndex(data: PlayerData): string
    local progress = Sanctuary.indexProgress(data)
    local reward = progress.nextReward
    if not reward or not progress.canClaim then
        return "Keep discovering cats to unlock the next reward."
    end
    data.catIndex.claimed[tostring(reward.pct)] = true
    data.currencies.goldenCatnip += reward.catnip
    return string.format("Unlocked %s and earned %d Golden Catnip.", reward.title, reward.catnip)
end

function Sanctuary.recordCat(data: PlayerData, cat: Cat)
    data.catIndex.breeds[cat.breedId] = true
    if cat.mutation then data.catIndex.mutations[cat.breedId .. "|" .. cat.mutation] = true end
    if cat.weight >= 15.1 then data.catIndex.colossal[cat.breedId] = true end
    data.meta.heaviestTenths = math.max(data.meta.heaviestTenths, math.round(cat.weight * 10))
end

function Sanctuary.rollCat(
    zone: number, method: "lure" | "wild", uid: string, nextInteger: (number, number) -> number, withTrait: boolean?, context: RollContext?
): Cat
    local ids = BREEDS[1].ids
    if zone > 1 then
        local unit = if zone >= 5 and method == "wild" then 10 elseif zone >= 3 and method == "lure" then 2 else 1
        local boost = if context and context.luck then 1 + 0.5 * (context.luck - 1) else 1
        if boost ~= 1 then unit *= 1000 end
        local total = 0
        local pool: { { ids: { string }, weight: number } } = {}
        local function add(groupIds: { string }, weight: number, rarity: number)
            local scaled = math.round(weight * unit * (if rarity >= 3 then boost else 1))
            if scaled > 0 then
                total += scaled
                table.insert(pool, { ids = groupIds, weight = scaled })
            end
        end
        local event = context and context.event
        local spill = method == "wild" and zone == 4 and event == "FishTruckSpill"
        for index = if spill then 4 else 1, math.min(zone, #BREEDS) do
            local group = BREEDS[index]
            local groupIds = group.ids
            if index == 5 and event == "BloodMoon" then
                groupIds = table.clone(groupIds)
                table.insert(groupIds, EVENT_LEGENDARIES[1])
            end
            add(groupIds, if method == "lure" then group.lure else group.wild, index)
        end
        if spill then add(BREEDS[5].ids, BREEDS[5].wild, 5) end
        if zone == 5 and method == "wild" and context and (event == "BloodMoon" or context.weather == "Fog") then
            local secretIds = if event == "BloodMoon" and context.weather ~= "Fog" then { SECRETS[1], SECRETS[2] } else SECRETS
            add(secretIds, 0.3, 6)
        end
        local pick = nextInteger(1, total)
        for _, entry in pool do
            pick -= entry.weight
            if pick <= 0 then
                ids = entry.ids
                break
            end
        end
    end
    local breedId = ids[nextInteger(1, #ids)]

    local roll = nextInteger(1, 100)
    for _, tier in WEIGHTS do
        roll -= tier.chance
        if roll <= 0 then
            local trait: Trait? = if withTrait then Sanctuary.rollTrait(nextInteger, false) else nil
            local mutation = if context then Sanctuary.rollMutation(context, nextInteger(1, 100)) else nil
            return { mutation = mutation, uid = uid, breedId = breedId, weight = nextInteger(tier.min, tier.max) / 10, trait = trait, locked = false, caughtAt = 0 }
        end
    end
    error("Weight chances must cover every roll")
end

function Sanctuary.placeLure(
    data: PlayerData, now: number, uid: string, nextInteger: (number, number) -> number, slot: number?, kind: Bait?, withTrait: boolean?, context: RollContext?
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
    if Sanctuary.catCount(data) >= Sanctuary.capacity(data) then
        return "The roster is full. Release a reserve cat first.", false
    end
    if (data.inventory.bait[bait] or 0) < 1 then
        return "You are out of " .. BAIT[bait].name .. ".", false
    end

    local zone = math.min(Sanctuary.zone(data), BAIT[bait].zone)
    local cat = Sanctuary.rollCat(zone, "lure", uid, nextInteger, withTrait, context)
    data.inventory.bait[bait] -= 1
    data.sanctuary.lureBowls[key] = { readyAt = now + LURE_SECONDS, result = cat }
    return "Bait placed.", true
end

function Sanctuary.adoptCat(data: PlayerData, cat: Cat, now: number): (string, boolean)
    if Sanctuary.catCount(data) >= Sanctuary.capacity(data) then
        return "The roster is full. Release a reserve cat first.", false
    end
    local adopted = table.clone(cat)
    adopted.caughtAt = math.floor(now)
    data.cats[cat.uid] = adopted
    Sanctuary.recordCat(data, adopted)
    if #data.sanctuaryCrew < Sanctuary.tier(data).crew then
        table.insert(data.sanctuaryCrew, cat.uid)
    end
    local description = (cat.mutation and cat.mutation .. " " or "") .. Sanctuary.breedName(cat.breedId)
    local traitLabel = Sanctuary.traitName(cat.trait)
    return string.format("%s joined your sanctuary (%.1f kg%s).", description, cat.weight, traitLabel and ", " .. traitLabel or ""), true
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
        return false, nil, nil
    end
    if Sanctuary.catCount(data) >= Sanctuary.capacity(data) then
        return false, "The roster is full. Release a reserve cat first.", nil
    end
    local minimum = WILD_BAIT[encounterZone] :: Bait
    local bait: string = if selected then selected else minimum
    if (bait == "GoldenKoi" and encounterZone < 5)
        or BAIT[bait].zone < encounterZone
        or BAIT[bait].zone > Sanctuary.zone(data)
        or (data.inventory.bait[bait] or 0) < 1
    then
        bait = minimum
    end
    if (data.inventory.bait[bait] or 0) < 1 then
        return false, "This cat needs one " .. BAIT[minimum].name .. ".", nil
    end
    claimed[userId] = true
    data.inventory.bait[bait] -= 1
    return true, nil, bait :: Bait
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

local searchBait: {Bait} = {"DriedSardine","DriedSardine","FreshMackerel","SmokedSalmon","BluefinTuna"}

function Sanctuary.scavenge(data: PlayerData, zone: number, chest: boolean, bag: boolean,
    nextInteger: (number,number) -> number): (number, Bait?, number)
    local amount = if chest then 3 elseif zone==1 then (if bag then 1 else 2)
        elseif zone==2 then nextInteger(1,2) elseif zone==3 then nextInteger(2,3)
        else nextInteger(zone-2,zone)
    local bonus = if nextInteger(1,100)<=5 then searchBait[zone] else nil
    local delay = nextInteger(45,90) * (if Sanctuary.hasNimble(data) then .85 else 1)
    data.inventory.scrap += amount
    if bonus then data.inventory.bait[bonus] += 1 end
    return amount,bonus,delay
end

local squadCoins = {5, 16, 65, 280, 1150}

function Sanctuary.searchDuration(data: PlayerData): number?
    local power = 0
    for _,uid in data.activeSquad do
        local cat = data.cats[uid]
        if not cat then return nil end
        power += 1 + (Sanctuary.breedRarity(cat.breedId)-1)*.5
    end
    return if power > 0 then math.max(1.8, 3.2 - (power-1)*.2) else nil
end

function Sanctuary.squadSearch(data: PlayerData, zone: number, chest: boolean, bag: boolean,
    nextInteger: (number,number) -> number)
    local amount, bonus, delay = Sanctuary.scavenge(data,zone,chest,bag,nextInteger)
    if nextInteger(1,100) <= 20 then
        data.inventory.scrap += 1
        amount += 1
    end
    local coins = squadCoins[zone]
    data.currencies.pawCoins += coins
    return amount, bonus, delay, coins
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

function Sanctuary.tradeTax(coins: number): number
    return math.ceil(coins * 5 / 100)
end

function Sanctuary.tradeOffer(data: PlayerData, coins: unknown, uid: unknown): TradeAsset?
    if type(coins) ~= "number" or coins < 0 or coins > 1e12 or coins % 1 ~= 0 or coins > data.currencies.pawCoins then
        return nil
    end
    if uid == nil then return { coins = coins } end
    if type(uid) ~= "string" or #uid > 36 then return nil end
    local cat = data.cats[uid]
    if not cat or cat.locked or table.find(data.activeSquad, uid) or table.find(data.sanctuaryCrew, uid) then
        return nil
    end
    return { coins = coins, cat = table.clone(cat) }
end

function Sanctuary.reserveTrade(data: PlayerData, id: string, outgoing: TradeAsset, incoming: TradeAsset)
    assert(not data.meta.pendingTrade)
    data.meta.pendingTrade = { id = id, outgoing = outgoing, incoming = incoming }
    data.currencies.pawCoins -= outgoing.coins
    if outgoing.cat then data.cats[outgoing.cat.uid] = nil end
end

function Sanctuary.finishTrade(data: PlayerData, id: string, commit: boolean): Cat?
    local pending: PendingTrade? = data.meta.pendingTrade
    if not pending or pending.id ~= id then return nil end
    local received = if commit then pending.incoming else pending.outgoing
    data.currencies.pawCoins += received.coins - (if commit then Sanctuary.tradeTax(received.coins) else 0)
    if received.cat then data.cats[received.cat.uid] = received.cat end
    data.meta.pendingTrade = nil
    return if commit then received.cat else nil
end

function Sanctuary.listCat(data: PlayerData, id: string, seller: number, owner: string, uid: string, price: number, now: number): Listing?
    local count = 0
    for _ in data.meta.listings do count += 1 end
    if count >= 3 or data.meta.listings[id] or data.meta.purchase or data.meta.pendingTrade then return nil end
    if type(price) ~= "number" or price < 1 or price > 1e12 or price % 1 ~= 0 then return nil end
    local offer = Sanctuary.tradeOffer(data, 0, uid)
    local cat = offer and offer.cat
    if not cat or Sanctuary.breedRarity(cat.breedId) < 3 then return nil end
    local listing: Listing = {
        id = id, seller = seller, owner = owner, cat = cat, price = price,
        expires = now + 48*3600, status = "Open",
    }
    data.cats[uid] = nil
    data.meta.listings[id] = listing
    return listing
end

function Sanctuary.reservePurchase(data: PlayerData, row: Listing, buyer: number, receipt: string, now: number): Purchase?
    if row.status ~= "Open" or now >= row.expires or buyer == row.seller or data.meta.purchase
        or data.meta.pendingTrade or data.cats[row.cat.uid] or Sanctuary.catCount(data) >= Sanctuary.capacity(data)
        or data.currencies.pawCoins < row.price then return nil end
    local order = {id = row.id, buyer = buyer, receipt = receipt, price = row.price}
    data.currencies.pawCoins -= row.price
    data.meta.purchase = order
    return order
end

-- Pure UpdateAsync transform. A terminal record is never reopened, even after a server restart.
function Sanctuary.marketDecision(row: Listing, now: number, order: Purchase?, cancelSeller: number?): Listing
    if row.status ~= "Open" then return row end
    local result = table.clone(row)
    if now >= row.expires then
        result.status = "Expired"
    elseif cancelSeller == row.seller then
        result.status = "Cancelled"
    elseif order and order.id == row.id and order.price == row.price and order.buyer ~= row.seller then
        result.status, result.buyer, result.receipt = "Sold", order.buyer, order.receipt
    end
    return result
end

function Sanctuary.settleMarket(data: PlayerData, row: Listing): string?
    if row.status == "Open" then return nil end
    local listing = data.meta.listings[row.id]
    if listing and row.seller == listing.seller then
        data.meta.listings[row.id] = nil
        if row.status == "Sold" then
            local payout = listing.price - Sanctuary.tradeTax(listing.price)
            data.currencies.pawCoins += payout
            return string.format("%s sold! +%d Paw Coins", Sanctuary.breedName(listing.cat.breedId), payout)
        end
        data.cats[listing.cat.uid] = listing.cat
        return row.status.." • "..Sanctuary.breedName(listing.cat.breedId).." returned."
    end
    local order = data.meta.purchase
    if order and order.id == row.id then
        data.meta.purchase = nil
        if row.status == "Sold" and row.receipt == order.receipt and row.buyer == order.buyer then
            data.cats[row.cat.uid] = table.clone(row.cat)
            Sanctuary.recordCat(data, row.cat)
            return "Purchased "..Sanctuary.breedName(row.cat.breedId).."!"
        end
        data.currencies.pawCoins += order.price
        return "Listing closed. Paw Coins refunded."
    end
    return nil
end

return Sanctuary
