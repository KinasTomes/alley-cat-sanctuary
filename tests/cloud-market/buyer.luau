local who=assert(({...})[1],"Set who to 2 or 3 in the task script")

local rows=store.page(nil)
local row
for _,r in rows do if r.id=="race" then row=r end end
assert(row,"Cross-server discovery missing")
local d=S.newProfile() d.currencies.pawCoins=1000
local receipt="buyer"..who
local order=assert(S.reservePurchase(d,row,who,receipt,os.time()))
save(receipt,d)
local at=ds:GetAsync("start").at
while os.time()<at do task.wait(.2) end
local result=store.purchase(order)
-- Leave profile pending to force recovery in a different server.
save("result"..who,{status=result.status,buyer=result.buyer,receipt=result.receipt,job=game.JobId})
return {stage="buyer",who=who,job=game.JobId,winner=result.buyer,receipt=result.receipt}
