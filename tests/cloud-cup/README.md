# Weekly Paw Cup cross-server QA

Run on 2026-12-16 at commit 6e39ad1. The [task responses](results-20261216.json) record six independent Roblox jobs pinned to private test universe 10783782861, place 105140881061800, version 5. No publish or place save. Test keys remain in CupQA_5d96c52a_PawCup_v1 and CupQA_5d96c52a_Profiles.

The bundle loads Weekly, PawCup and the vendored ProfileStore directly from the repository. Weekly.start receives mock=false. Fixtures stand in for players and supply completed scores through the same join path used for a returning player. The remote, rendering callbacks and CupHall are test doubles. D–F advance the week and deadline in the task-local Cup module to exercise the production freeze after grace. The test does not measure actual boundary timing, two logged-in clients, avatar visuals or large-scale throughput.

- A and B save ten synthetic profiles and submit alternating scores for 102 fixtures, including a stale 500 for the leader. Both check all 100 persisted rows and their own Global Top 10.
- C reads the pre-freeze board from a fresh server and checks the tie for second.
- D and E independently finalize the same week and reopen disjoint profiles. Each joins twice. Expected grants total eight, including a tie extending past the 100-row cutoff. A lower score and an unsubmitted 999 are negative controls.
- F opens all ten sessions again, checks saved awards, zero duplicate grants, cleared weekly best, empty new board and preserved lifetime best. The replay-only reset assertions were added after A–C.

## Reproduction

Choose a fresh prefix matching CupQA_ followed by eight lowercase hexadecimal characters. Run `python tools/build_cup_cloud_test.py <prefix>` from the repo. Add a first line such as `local stage="A"` to the generated .tools/cup-cloud.luau in each task request. Use Roblox Open Cloud Luau execution tasks at the pinned version, timeout 150s. Start A and B together, wait for both, then C, then D and E together, finally F. Check COMPLETE plus the returned assertions/results for each task. Do not cross a real Monday UTC boundary during the test or reuse a prefix.
