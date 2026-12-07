--!strict

local Sanctuary = require("../src/server/Sanctuary")
local a, b = Sanctuary.newProfile(), Sanctuary.newProfile()
a.currencies.pawCoins, b.currencies.pawCoins = 100, 10
a.cats.meow = { uid = "meow", breedId = "Tabby", weight = 3, caughtAt = 10, locked = false }
assert(not Sanctuary.tradeOffer(a, -1, nil))
assert(not Sanctuary.tradeOffer(a, 1.5, nil))
assert(not Sanctuary.tradeOffer(a, 101, nil))
table.insert(a.sanctuaryCrew, "meow")
assert(not Sanctuary.tradeOffer(a, 0, "meow"))
table.clear(a.sanctuaryCrew)
local offerA, offerB = assert(Sanctuary.tradeOffer(a, 80, "meow")), assert(Sanctuary.tradeOffer(b, 10, nil))
-- Crash after only one account is reserved: recovery refunds it and nothing reaches the other side.
Sanctuary.reserveTrade(a, "aborted", offerA, offerB)
assert(a.currencies.pawCoins == 20 and not a.cats.meow)
Sanctuary.finishTrade(a, "aborted", false)
Sanctuary.finishTrade(b, "aborted", false)
assert(a.currencies.pawCoins == 100 and a.cats.meow and b.currencies.pawCoins == 10 and not b.cats.meow)
-- After both reserves and durable commit, each side can reconcile separately or retry.
Sanctuary.reserveTrade(a, "committed", offerA, offerB)
Sanctuary.reserveTrade(b, "committed", offerB, offerA)
Sanctuary.finishTrade(a, "committed", true)
assert(a.currencies.pawCoins == 29 and not a.cats.meow and b.meta.pendingTrade)
local cat = assert(Sanctuary.finishTrade(b, "committed", true))
Sanctuary.recordCat(b, cat)
assert(b.currencies.pawCoins == 76 and b.cats.meow and b.catIndex.breeds.Tabby)
assert(not Sanctuary.finishTrade(b, "committed", true))
assert(a.currencies.pawCoins + b.currencies.pawCoins == 105)
print("PASS offer validation, partial reserve refund, separate reconciliation and 5% coin tax")
