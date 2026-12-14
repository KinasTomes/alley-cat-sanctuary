
local seller=assert(ds:GetAsync("seller"))
local results={}
local winner
local owned=0
for _,who in {2,3} do
 local key="buyer"..who
 local d=assert(ds:GetAsync(key))
 local result=store.purchase(assert(d.meta.purchase))
 assert(S.settleMarket(d,result))
 if d.cats.race then winner=who owned+=1 assert(d.currencies.pawCoins==499)
 else assert(d.currencies.pawCoins==1000) end
 assert(not d.meta.purchase and not S.settleMarket(d,result))
 save(key,d)
 results[key]={coins=d.currencies.pawCoins,hasCat=d.cats.race~=nil}
end
assert(owned==1)
for id,row in table.clone(seller.meta.listings) do
 local result=store.sync(row,id=="cancel")
 assert(S.settleMarket(seller,result))
 assert(not S.settleMarket(seller,result))
end
assert(seller.currencies.pawCoins==1475 and seller.cats.cancel and seller.cats.expiry and not seller.cats.race)
assert(not next(seller.meta.listings))
save("seller",seller)
local listed=store.page(nil)
assert(#listed==0)
local a,b=ds:GetAsync("result2"),ds:GetAsync("result3")
assert(a.job~=b.job and a.buyer==winner and b.buyer==winner)
return {stage="verified",job=game.JobId,buyers=results,winner=winner,sellerCoins=seller.currencies.pawCoins,uniqueOwner=owned,cancelReturned=true,expiryReturned=true,noOpenListings=true,buyerJobs={a.job,b.job},prefix=prefix}
