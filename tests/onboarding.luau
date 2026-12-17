--!strict
local Sanctuary = require("../src/server/Sanctuary")
local data=Sanctuary.newProfile()
assert(Sanctuary.journey(data)=="firstCat")
assert(#Sanctuary.claimJourneyRewards(data)==0)
for i=1,4 do
    local cat={uid="starter"..i,breedId="Tabby",weight=4,locked=false,caughtAt=0}
    Sanctuary.adoptCat(data,cat,i*10)
    Sanctuary.claimJourneyRewards(data)
end
assert(data.currencies.pawCoins==350 and data.inventory.scrap==15)
assert(Sanctuary.journey(data)=="cushion")
Sanctuary.buyFurniture(data,1)
local rewards=Sanctuary.claimJourneyRewards(data)
assert(#rewards==1 and rewards[1].id=="cushion")
assert(data.currencies.pawCoins==450 and data.inventory.scrap==10)
assert(Sanctuary.journey(data)=="hideout")
-- One complete Alley circuit after buying the cushion.
for i=1,8 do
    Sanctuary.scavenge(data,1,false,i==8,function(_,hi) return hi end)
end
assert(data.inventory.scrap==25)
Sanctuary.upgrade(data)
Sanctuary.claimJourneyRewards(data)
assert(data.sanctuary.tier==2 and data.currencies.pawCoins==450)
assert(Sanctuary.journey(data)=="park")
for i=5,7 do Sanctuary.adoptCat(data,{uid="starter"..i,breedId="Tabby",weight=4,locked=false,caughtAt=0},i*10) end
Sanctuary.advanceIncome(data,180,10)
assert(data.currencies.pawCoins>=Sanctuary.parkCoins)
assert(select(2,Sanctuary.unlockPark(data)))
assert(Sanctuary.journey(data)=="done")
local coins,scrap=data.currencies.pawCoins,data.inventory.scrap
assert(#Sanctuary.claimJourneyRewards(data)==0)
assert(data.currencies.pawCoins==coins and data.inventory.scrap==scrap)
Sanctuary.moveCat(data,"starter1","Reserve")
assert(Sanctuary.journey(data)=="done")
print("PASS starter milestones, bounded early progression and one-time saved rewards")
