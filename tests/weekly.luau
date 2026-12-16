local S=require("../src/server/Sanctuary")
local Cup=require("../src/shared/PawCup")
local p=S.newProfile()
p.currencies.pawCoins=1000000
S.buyTraining(p,"Speed",0)
assert(S.speed(p)==16 and p.currencies.pawCoins==1000000)
p.sanctuary.tier=5
S.buyTraining(p,"Storage",0)
S.buyTraining(p,"Storage",0)
assert(S.capacity(p)==28 and p.currencies.pawCoins==999100)
p.currencies.pawCoins=0
S.buyTraining(p,"Storage",1)
assert(S.capacity(p)==28)
p.currencies.pawCoins=1000000
for i=0,4 do
    for _,key in {"Storage","Speed","Squad"} do S.buyTraining(p,key,i) end
end
assert(S.speed(p)==20 and S.capacity(p)==40 and S.tier(p).squad==8)
assert(p.currencies.pawCoins==1000000-4000-16000-65000-1200-5200-22000-90000-12500-125000)
S.setPasses(p,{Storage=true,Squad=true})
assert(S.capacity(p)==90 and S.tier(p).squad==10)
p.cats.a={trait="Nimble"}
p.activeSquad={"a"}
assert(S.speed(p)==22.4)
assert(Cup.week(345599)==-1 and Cup.week(345600)==0)
for week=0,7 do
    assert(Cup.week(Cup.deadline(week))==week+1)
    local run=Cup.new(week,100)
    local idle=Cup.new(week,100)
    assert(Cup.advance(run,99)==0)
    for step=1,120 do
        local target=.5+(if week%8<4 then 1 else -1)*.28*math.sin(step/20*(.32+week%4*.01)*2*math.pi)
        run.held=target>run.center
        Cup.advance(run,100+step/20+.001)
    end
    local pts=Cup.advance(run,106)
    assert(pts>=850 and pts<=1000 and Cup.advance(run,123)==pts)
    assert(Cup.advance(idle,106)<400)
end
local rows=Cup.merge({{id=1,score=810},{id=2,score=821}},{{id=2,score=725},{id=3,score=821}})
assert(#rows==3 and rows[1].id==2 and rows[2].id==3 and Cup.rank(rows,810)==3)
local rec={weeks={["4"]=821,["5"]=810,["6"]=900},rank=0}
assert(Cup.finish(rec,4,rows,3)=="Rainbow Crown")
assert(Cup.finish(rec,4,rows,3)=="" and Cup.finish(rec,5,rows,1)=="" and rec.rank==1)
assert(Cup.finish(rec,6,rows,9)=="")
local many={}
for i=1,103 do table.insert(many,{id=i,score=1000-i}) end
rows=Cup.merge({},many)
assert(#rows==100 and Cup.rank(rows,899)==101)
for _,n in {1,2,3,4,10,11,100,101} do
    local r={weeks={["1"]=1000-n},rank=0}
    local reward=Cup.finish(r,1,rows,n)
    assert(reward==Cup.reward(n))
end
print("PASS training, weekly timing, attainable medals, ties, rollover and reward deduplication")
