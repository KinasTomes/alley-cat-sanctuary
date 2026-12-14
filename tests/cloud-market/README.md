# Real DataStore marketplace test

Executed against private universe 10783782861, place 105140881061800, version 5.
See results-20261214.json for task paths, server JobIds and final balances.

Four independent headless Roblox servers loaded the exact Sanctuary and MarketStore
module sources from commit c355c66. No place version was published or modified.
The seller server finished before the two competing buyer servers claimed the listing.
A fourth server recovered both persisted buyer orders, settled the offline seller,
cancelled one listing and returned one expired cat. One owner remained.

These are real DataStoreService and OrderedDataStore calls with mock=false.
Synthetic profiles were persisted in a separate test DataStore. This does not exercise
ProfileStore session locking, player teleportation or UI across two logged-in accounts.
No production player keys were accessed. Test records are retained as evidence.

## Reproduction

Change the unique prefix in common.luau before another run. Set a future race start
in seed.luau to give both buyers enough time to start.
Generate JSON task bodies from the repo root with

```powershell
python tools/build_market_cloud_test.py tests/cloud-market/seed.luau .tools/market-seed.json
python tools/build_market_cloud_test.py tests/cloud-market/buyer.luau .tools/market-buyer2.json --buyer 2
python tools/build_market_cloud_test.py tests/cloud-market/buyer.luau .tools/market-buyer3.json --buyer 3
python tools/build_market_cloud_test.py tests/cloud-market/verify.luau .tools/market-verify.json
```

Submit seed via Roblox Studio MCP open_cloud_invoke to the private place's
luau-execution-session-tasks endpoint. After it completes, submit both buyer tasks,
then run verify after both complete. Poll the returned task paths.
