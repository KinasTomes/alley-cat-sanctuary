# Sanctuary props and menu pass

This pass keeps the approved trees, street houses and map layout. It replaces the three street carton piles and the sanctuary's carton pile, six bowls, two cat trees and five purchased furniture slots. Existing interaction Parts, prompts, furniture slot IDs, economy, progression and the 21 approved cat templates remain unchanged.

## Creator Store sources

All seven models were free when selected on 2026-12-13. `sources.json` records exact asset IDs, creators, dimensions and links. The reusable, cleaned source is `assets/SanctuaryPropMasters.rbxmx`.

| Master | Creator | Source |
| --- | --- | --- |
| Taped carton | NickiBreeki | [Cardboard Box](https://create.roblox.com/store/asset/12084344112) |
| Open carton | KnightStudio | [Open Cardboard Box](https://create.roblox.com/store/asset/249271009) |
| Climbing tower | Pookalookie | [Cat Tree](https://create.roblox.com/store/asset/9509788033) |
| Padded bed | cube3D | [Pet Bed](https://create.roblox.com/store/asset/74372495446189) |
| Empty bowl | pijusnewnew | [Dog Bowl](https://create.roblox.com/store/asset/5675676137) |
| Hammock mesh | Amongfse | [Hammock](https://create.roblox.com/store/asset/104710947189377) |
| Velvet chair | ssierck | [Velvet Chair](https://create.roblox.com/store/asset/669146383) |

Store scripts, click handlers and package links are removed before reuse. No third-party script is kept in the source masters or active map. The tower is recolored in sage and warm rope, bowls are sage, and furniture is scaled for the existing footprint. The hammock adds a small native timber stand and is turned across the plot so it clears the planter and beds. Its eight stand pieces are static decoration. No new assets were uploaded.

The tree/house replacement trial was cancelled before any replacement reached the map. Those candidate packs were discarded. Their selection does not change the approved neighborhood.

## Source and installation

`tools/sanctuary_props.py` runs as part of `python tools/build_map_gameplay.py`. It writes the placement schedule and 16 targeted Studio update records. `tools/install_sanctuary_props.luau` consumes one record at a time and clones the existing mesh/CSG masters by identity. P01's generated project also includes the source masters in ServerStorage. Rebuild with `p01-gameplay.project.json`; the default world project still selects its older map.

Native bowls use CSG data. The model and generated map must retain their SharedStrings tables. Tests verify those references as well as the absence of third-party scripts. No per-frame prop generation or extra physics contacts are introduced.

## Interface

`src/client/Interface.luau` provides the shared StyleSheet, compact HUD, modal backdrop, close buttons and responsive navigation. Four entries replace the mixed Community list: Cats, Sanctuary, Shop and Social. Shop items show 3D furniture previews, prices and unlock requirements; unaffordable or locked items are disabled. Trading and rankings have separate tabs, with the original review/confirm/cooldown behavior preserved.

Menus have distinct color families: warm gold for Cats, mint green for Sanctuary, sky blue for Shop and lilac for Social. Headers, navigation, actions and disabled cards share each menu's palette, with darker selected states and readable pale backgrounds. `Menu-Shop-BeforeColor.jpg` retains the earlier green-only design; `Menu-Shop.jpg` shows the current palette. The previous client scripts are also retained under `ServerStorage/Before Menu Colors` in the local place.

The cat roster supports search by breed, trait or mutation, team filters, approved-model portraits and eight cats per page. The index has its own header control. Bait is chosen from explicit options instead of a cycling button. The next objective stays on the HUD, while feeding and bowl details live in Sanctuary. Purchases, releases and assignments retain the existing server-validated actions. This pass adds no server remotes or changes to saved data.

## Backup and checks

- Full pre-change place: `AlleyCatSanctuary-BeforeCreatorStore-20261213.rbxlx` (local build artifact, ignored by Git).
- Old map: `ServerStorage/Before Carton Polish/Alley District`.
- Old HUD and client scripts: `ServerStorage/Before Sanctuary UI`.
- 15 map checks, 5 approved-cat checks and all 8 existing Luau regression suites pass; client scripts and installers compile.
- Studio Play completed five sanctuary/doorway waypoints with health 100 and horizontal error below one stud. All 213 content preload callbacks succeeded for 110 runtime mesh/CSG objects, with no client gameplay errors.
- A presentation-only 12-cat roster verified search, Reserve filtering and pagination. It did not add cats or alter profile data. Desktop menu switching, backdrop close, shop previews and Social tabs were exercised.
- Landscape layouts were checked on iPhone 17 Pro and Galaxy A06, then Studio was returned to its default viewport. The game remains LandscapeSensor. These are simulator layout checks, not device FPS measurements.

The active district contains 2,528 static BaseParts, including 100 MeshParts and 6 native unions. This pass does not claim an FPS gain. Real paid purchases, two-player trades, controller navigation and physical-phone performance were not retested. The local place is saved; nothing was published to the live experience.
