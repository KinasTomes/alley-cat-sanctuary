local Sanctuary = require("../src/server/Sanctuary")
local data = Sanctuary.newProfile()
local function low(lo,hi) return lo end
local function high(lo,hi) return hi end
for zone,range in {{2,2,"DriedSardine"},{1,2,"DriedSardine"},{2,3,"FreshMackerel"},{2,4,"SmokedSalmon"},{3,5,"BluefinTuna"}} do
    local start = data.inventory.scrap
    local bait = data.inventory.bait[range[3]]
    local amount,bonus,seconds = Sanctuary.scavenge(data,zone,false,false,low)
    assert(amount==range[1] and bonus==range[3] and seconds==45)
    assert(data.inventory.bait[range[3]]==bait+1)
    amount,bonus,seconds = Sanctuary.scavenge(data,zone,false,false,high)
    assert(amount==range[2] and bonus==nil and seconds==90)
    assert(data.inventory.scrap==start+range[1]+range[2])
end
assert(Sanctuary.scavenge(data,3,true,false,low)==3)
data.cats.nimble={trait="Nimble"}
data.activeSquad={"nimble"}
local amount,_,delay = Sanctuary.scavenge(data,1,false,true,high)
assert(amount==1 and delay==76.5)
print("PASS scavenging yields, bait limits, chest, Nimble")
