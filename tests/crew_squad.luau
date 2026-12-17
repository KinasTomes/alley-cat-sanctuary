--!strict
local S=require("../src/server/Sanctuary")

local function add(data: S.PlayerData, id: string, breed: string, trait: S.Trait?)
    assert(select(2,S.adoptCat(data,{uid=id,breedId=breed,weight=4,trait=trait,locked=false,caughtAt=0},0)))
end

local d=S.newProfile()
assert(S.searchDuration(d)==nil)
assert(not select(2,S.equipBest(d,0)))
for i=1,4 do add(d,tostring(i),"Tabby") end
add(d,"companion","SavannahF1")
assert(select(2,S.moveCat(d,"companion","Squad")))
add(d,"reserve","MaineCoon")
local before=S.crewRate(d,10)
assert(math.abs(before-44)<1e-6)
assert(select(2,S.equipBest(d,10)))
assert(table.find(d.sanctuaryCrew,"reserve") and #d.sanctuaryCrew==4)
assert(#d.activeSquad==1 and d.activeSquad[1]=="companion")
assert(not select(2,S.equipBest(d,10)))
local rate,multiplier=S.crewRate(d,10)
assert(math.abs(rate-165)<1e-6 and multiplier==1.1)
for _=1,12 do S.advanceIncome(d,5,10) end
assert(d.currencies.pawCoins==165)
d.sanctuary.foodSeconds=0
S.advanceIncome(d,120,10)
assert(d.currencies.pawCoins==330)

-- A lower base rate can still raise total earnings by boosting the team.
local mood=S.newProfile()
for i=1,3 do add(mood,tostring(i),"Bengal") end
add(mood,"plain","Tabby")
add(mood,"lazy","Tabby","Lazy")
assert(select(2,S.equipBest(mood,0)))
assert(table.find(mood.sanctuaryCrew,"lazy") and not table.find(mood.sanctuaryCrew,"plain"))
local squad=S.newProfile()
add(squad,"helper","Tabby")
S.moveCat(squad,"helper","Squad")
assert(not select(2,S.equipBest(squad,0)))
S.advanceIncome(squad,60)
assert(squad.currencies.pawCoins==0 and S.searchDuration(squad)==3.2)
assert((S.searchDuration(d) or 99)<3.2)
for zone,coins in {5,16,65,280,1150} do
    local scrap=squad.inventory.scrap
    local balance=squad.currencies.pawCoins
    local qty,bait,delay,paid=S.squadSearch(squad,zone,false,false,function(lo,hi) return hi end)
    assert(paid==coins and squad.currencies.pawCoins==balance+coins)
    assert(not bait and delay==90 and qty==({2,2,3,4,5})[zone] and squad.inventory.scrap==scrap+qty)
end
local qty,bait,delay=S.squadSearch(squad,1,false,true,function(lo,hi) return lo end)
assert(qty==2 and bait=="DriedSardine" and delay==45)
-- A full lap, including the small bag, with no lucky rolls can still fund Lv.2.
local starter=S.newProfile()
for i=1,4 do add(starter,tostring(i),"Tabby") end
S.claimJourneyRewards(starter)
S.buyFurniture(starter,1)
S.claimJourneyRewards(starter)
S.moveCat(starter,"4","Squad")
for i=1,8 do S.squadSearch(starter,1,false,i==8,function(_,hi) return hi end) end
assert(starter.inventory.scrap==25 and starter.currencies.pawCoins==490)
S.upgrade(starter)
assert(starter.sanctuary.tier==2 and starter.inventory.scrap==0)
print("PASS Crew multiplier, optimal equipment, Squad isolation, search speed and payouts")
