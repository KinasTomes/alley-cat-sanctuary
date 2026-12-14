
assert(game.GameId==10783782861)
local d=S.newProfile() d.currencies.pawCoins=1000
for _,uid in {"race","cancel","expiry"} do d.cats[uid]={uid=uid,breedId="Chimera",weight=8,locked=false,caughtAt=1} end
local listing=assert(S.listCat(d,"race",1,"TestSeller","race",501,os.time()))
local cancel=assert(S.listCat(d,"cancel",1,"TestSeller","cancel",100,os.time()))
local expiry=assert(S.listCat(d,"expiry",1,"TestSeller","expiry",100,os.time()-172799))
save("seller",d)
for _,row in d.meta.listings do assert(store.sync(row,false)) end
local t=os.time()+22
save("start",{at=t})
return {stage="seed",job=game.JobId,go=t,prefix=prefix,listings=3,sellerCoins=d.currencies.pawCoins}
