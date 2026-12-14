--!strict
local S = require("../src/server/Sanctuary")
local function profile()
    local p = S.newProfile()
    p.currencies.pawCoins = 2000
    return p
end
local seller = profile()
for _,uid in {"a","b","c","d","e"} do
    seller.cats[uid] = {uid=uid,breedId=if uid=="e" then "Tabby" else "Ragdoll",weight=6,locked=false,caughtAt=1}
end
for _,price in {0,-1,2.5,math.huge,0/0,1e12+1} do
    assert(not S.listCat(seller,"1",1,"seller","a",price,50))
end
assert(not S.listCat(seller,"1",1,"seller","e",5,50))
seller.cats.a.locked=true
assert(not S.listCat(seller,"1",1,"seller","a",5,50))
seller.cats.a.locked=false
table.insert(seller.activeSquad,"a")
assert(not S.listCat(seller,"1",1,"seller","a",5,50))
table.clear(seller.activeSquad)
local first = assert(S.listCat(seller,"1",1,"seller","a",501,50))
local second = assert(S.listCat(seller,"2",1,"seller","b",500,50))
local third = assert(S.listCat(seller,"3",1,"seller","c",500,50))
assert(not S.listCat(seller,"4",1,"seller","d",500,50))
assert(not S.tradeOffer(seller,0,"a") and S.catCount(seller)==5)
assert(first.expires==50+172800)
assert(S.marketDecision(first,51,nil,2).status=="Open")
assert(not S.reservePurchase(seller,first,1,"own",52))
local a,b = profile(),profile()
b.currencies.pawCoins=500
assert(not S.reservePurchase(b,first,3,"poor",51))
b.currencies.pawCoins=2000
local orderA = assert(S.reservePurchase(a,first,2,"win",52))
local orderB = assert(S.reservePurchase(b,first,3,"lose",52))
assert(not S.reservePurchase(a,second,2,"second",52))
local sold = S.marketDecision(first,53,orderA,nil)
assert(sold.status=="Sold" and sold.buyer==2)
assert(S.marketDecision(sold,54,orderB,nil)==sold)
assert(S.marketDecision(sold,55,nil,1)==sold)
-- Simulate restart after winning the claim but before either profile settles.
assert(S.marketDecision(sold,first.expires+10,orderA,nil)==sold)
assert(S.settleMarket(a,sold) and a.cats.a and a.catIndex.breeds.Ragdoll)
assert(S.settleMarket(b,sold) and not b.cats.a and b.currencies.pawCoins==2000)
assert(S.settleMarket(seller,sold))
assert(not S.settleMarket(a,sold) and not S.settleMarket(seller,sold))
assert(seller.currencies.pawCoins==2475 and a.currencies.pawCoins==1499)
local cancelled = S.marketDecision(second,60,nil,1)
assert(cancelled.status=="Cancelled" and S.settleMarket(seller,cancelled) and seller.cats.b)
local late = assert(S.reservePurchase(b,third,3,"late",third.expires-1))
local expired = S.marketDecision(third,third.expires,late,nil)
assert(expired.status=="Expired" and S.settleMarket(b,expired) and b.currencies.pawCoins==2000)
assert(S.settleMarket(seller,expired) and seller.cats.c and not seller.cats.a)
assert(not next(seller.meta.listings) and S.catCount(seller)==4)
for i=1,S.catLimit do
    local uid=tostring(i)
    b.cats[uid]={uid=uid,breedId="Tabby",weight=3,locked=false,caughtAt=1}
end
assert(not S.reservePurchase(b,first,3,"full",51))
print("PASS market eligibility, slots, escrow, competing claims, offline proceeds, tax, replay, cancellation, expiry, capacity")
