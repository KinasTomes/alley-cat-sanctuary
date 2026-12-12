# Street market stalls

The two S01 blockouts in P01 are now a stocked bait-and-tackle stall and a fishmonger's counter. The current local `AlleyCatSanctuary.rbxlx` uses these visuals. Other regional counters retain their previous designs.

The stalls have timber cabinets with individual boards, edged worktops, braced posts, attached rear shelves, hanging signs, product plaques, chalkboards and compact hanging lanterns. The bait stall displays tins, worm tubs and folded paper pouches. The fish stall displays six mackerel on ice in shallow timber trays, a weighing scale and a side crate. Green and blue trim distinguish the two businesses.

The curved, scalloped canopy and fish crate reuse the original Blender meshes from `../district-style-v1/District-Details.blend` and its uploaded asset registry. This pass creates no new cloud assets. Most construction and merchandise use editable native Parts; `tools/market_style.py` is their source recipe. The sign text uses SurfaceGui lettering facing the street with PixelsPerStud sizing.

## Rebuild and installation

Run `python tools/build_map_gameplay.py`, then `python tests/map_gameplay.py`. This updates the P01 source map, both existing installation manifests, this folder's `studio-install.json`, the placement schedule, and `AlleyCatSanctuary-P01.rbxlx`. Use `p01-gameplay.project.json` for the current gameplay build; `default.project.json` still selects the older world.

For a targeted Studio update, prepend one decoded record from `studio-install.json` as `local batch = ...` to `tools/install_market_stalls.luau`, and run in Edit mode once per stall. The installer clones already available meshes by MeshId, stages each complete stall before swapping, and retains the original models under `ServerStorage/Before Street Markets`. Existing interaction hubs, prompt names and gameplay scripts remain untouched. Local full-place backup: `AlleyCatSanctuary-BeforeStreetMarkets.rbxlx` (ignored build artifact).

There are 138 BaseParts in the bait stall and 131 in the fish stall, including their hidden pivots. Each has one hidden solid counter volume; all small decoration is anchored, non-collidable and excluded from queries. The complete map now contains 2,564 static BaseParts and 89 MeshParts, an increase of 239 BaseParts and 3 MeshParts from the botanical pass. No performance improvement is claimed.

## Validation

Studio Play completed ten waypoints around the fronts, outer sides and rear aisle, with every final horizontal distance below one stud and health 100. Both original buying prompts emitted PromptShown. The three reused mesh placements returned six successful preload callbacks with no failures; the client log contained no gameplay errors. Fourteen map checks and five approved-cat checks pass. Both Luau installers compile.

All existing script sources match the full-place backup, and all 21 approved cat templates remain. `Studio-Review.jpg` is a screenshot from Play, not an offline render. Purchasing and mobile/multi-client FPS were not retested.
