local Release=require("../src/server/ReleasePlan")
local Sanctuary=require("../src/server/Sanctuary")
local at=1800000000
local p={version=Release.version,at=at,event="BloodMoon",duration=300}
assert(Release.validate(p)==p)
for _,bad in {false,{}, {at=at,version="invalid"}, {at=at,version=p.version,event="BloodMoon"},
    {at=at,version=p.version,event="unknown",duration=60}, {at=at,version=p.version,minPlaceVersion=-1}} do
    assert(Release.validate(bad)==nil)
end
assert(Release.phase(nil,at,6)=="idle")
assert(Release.phase(p,at-1,6)=="scheduled")
assert(Release.phase(p,at,6)=="live")
p.at+=3600
assert(Release.phase(p,at,6)=="scheduled")
p.minPlaceVersion=7
assert(Release.phase(p,p.at,6)=="restart")
assert(Release.phase(p,p.at,7)=="live")
local a,b=Sanctuary.newProfile(),Sanctuary.newProfile()
assert(not Release.claim(a,"v999.0.0"))
assert(Release.claim(a,Release.version))
assert(not Release.claim(a,Release.version))
assert(a.inventory.scrap==5 and a.currencies.pawCoins==100)
assert(Release.claim(b,Release.version))
assert(b.inventory.scrap==5 and b.currencies.pawCoins==100)
print("PASS schedule, rescheduling, invalid configs, restart version guard, independent one-time gifts")
