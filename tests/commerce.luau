--!strict
local Sanctuary = require("../src/server/Sanctuary")
local data = Sanctuary.newProfile()
Sanctuary.buyCollar(data)
assert(not data.meta.goldCollar and data.currencies.goldenCatnip == 0)
assert(Sanctuary.grantCatnipReceipt(data, "first"))
assert(not Sanctuary.grantCatnipReceipt(data, "first"))
assert(data.currencies.goldenCatnip == 50)
Sanctuary.buyCollar(data)
Sanctuary.buyCollar(data)
assert(data.meta.goldCollar and data.currencies.goldenCatnip == 40)
assert(Sanctuary.grantCatnipReceipt(data, "second") and data.currencies.goldenCatnip == 90)
print("PASS idempotent receipts and deterministic collar purchase")

local decor = Sanctuary.newProfile()
decor.currencies.pawCoins, decor.inventory.scrap = 150, 15
Sanctuary.buyFurniture(decor, 2)
assert(not decor.sanctuary.furniture["2"] and decor.currencies.pawCoins == 150)
Sanctuary.buyFurniture(decor, 1)
Sanctuary.buyFurniture(decor, 1)
assert(decor.sanctuary.furniture["1"] and decor.currencies.pawCoins == 100 and decor.inventory.scrap == 0)
Sanctuary.adoptCat(decor, { uid = "x", breedId = "Tabby", weight = 4, locked = false, caughtAt = 0 }, 0)
Sanctuary.advanceIncome(decor, 120)
assert(decor.currencies.pawCoins == 121)
print("PASS furniture tier gate, one-time cost and Mood income")

local paid = Sanctuary.newProfile()
local free = Sanctuary.newProfile()
local owned = {Starter=true, VIP=true, DoubleCoins=true, Bowls=true, Squad=true, Storage=true}
Sanctuary.setPasses(paid,owned)
Sanctuary.setPasses(paid,owned)
assert(paid.currencies.goldenCatnip==25 and paid.inventory.scrap==30)
assert(Sanctuary.grantCatnipReceipt(paid,"a",250))
assert(not Sanctuary.grantCatnipReceipt(paid,"a",1000))
assert(Sanctuary.grantCatnipReceipt(paid,"b",1000))
assert(paid.currencies.goldenCatnip==1275)
assert(Sanctuary.tier(paid).squad==5 and Sanctuary.tier(free).squad==3)
assert(Sanctuary.tier(paid).bowls==3 and Sanctuary.tier(free).bowls==1)
for _,profile in {paid,free} do
    profile.sanctuary.tier=5
    local _,ok=Sanctuary.placeLure(profile,1,"extra",function(min) return min end,7)
    assert(ok==(profile==paid))
    local _,caught=Sanctuary.collectLure(profile,12,7)
    assert(caught==(profile==paid))
end
assert(Sanctuary.tier(paid).squad==8 and Sanctuary.tier(free).squad==6)
assert(Sanctuary.capacity(paid)==74 and Sanctuary.capacity(free)==24)
for i=2,75 do
    local _,ok=Sanctuary.adoptCat(paid,{uid=tostring(i),breedId="Tabby",weight=4,locked=false,caughtAt=0},12)
    assert(ok==(i<=74))
end
for _,offline in {false,true} do
    local function income(pass)
        local profile=Sanctuary.newProfile()
        Sanctuary.setPasses(profile,pass)
        Sanctuary.adoptCat(profile,{uid="one",breedId="Tabby",weight=4,locked=false,caughtAt=0},0)
        Sanctuary.advanceIncome(profile,2400,0,offline)
        return profile.currencies.pawCoins
    end
    assert(income(owned)==income({})*2.5)
end
print("PASS shop grants, entitlement isolation, bowl 7, capacity and stacked Crew income")
