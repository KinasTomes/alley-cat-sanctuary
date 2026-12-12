# Botanical neighborhood

The current local `AlleyCatSanctuary.rbxlx` and the P01 build use this pass. Eight street houses now have attached window recesses, casements, curtains, shutters, stone sills, doors, gutters, chimneys, flower boxes and alternating balconies. Four wall/shutter palettes reuse the same construction. Fourteen trees use branching botanical meshes instead of spherical crowns. Nine roof placements share one curved tile mesh with a restrained terracotta palette.

`Neighborhood.blend` is the editable source gallery; `Neighborhood.glb` contains six mesh masters: Pine, SnowPine, MapleGreen, MapleGold, MaplePlum and TownRoof. Snow and plum are available in the review gallery; gameplay currently places pine, green and gold trees. `Botanical-Review.png` is the Blender review, not a gameplay screenshot. The reference informed the branching and foliage silhouette; these are original geometry and textures.

Each pine uses 15,562 triangles, each maple 14,236, and the roof 9,888, all below Roblox's 20,000 triangle limit per mesh. Pine sprigs use closed thin cards, an original 1024px RGBA atlas, and `SurfaceAppearance.AlphaMode=Transparency` with part transparency 0. Maple leaves are solid geometry. Each tree has one small hidden trunk collider; foliage does not block players or raycasts.

After the botanical pass, gameplay scenery had 2,325 static BaseParts, including 86 MeshParts. The subsequent [street market pass](../market-v1/README.md) brings the current total to 2,564 BaseParts and 89 MeshParts. The botanical pass adds 23 mesh placements: 14 trees and 9 roofs. Facade detail increases the instance count; this pass does not claim an FPS improvement. Mobile and multi-client performance have not been measured.

## Rebuild

```powershell
python tools/build_foliage_atlas.py
& 'D:/Applications/Blender/blender.exe' --background --python tools/build_neighborhood_models.py
python tools/build_map_gameplay.py
python tests/map_gameplay.py
python tests/approved_cats.py
```

`palette.json` is shared by the atlas and Blender exporter. `tools/neighborhood_style.py` places the uploaded meshes and generates native facade geometry. `placements.json` records reuse. Keep `InitialSize` in the MeshPart XML. `rekey()` clears saved Studio UniqueIds so the new map can coexist with its old copy in ServerStorage.

Use `p01-gameplay.project.json` to rebuild the current gameplay map. To write that build to the main filename, use `rojo build p01-gameplay.project.json -o AlleyCatSanctuary.rbxlx` after closing Studio and keeping a backup. This recreates gameplay; it does not preserve the local review scene or ServerStorage backups. `default.project.json` still selects the older default world. The optional Studio installer now supports both mesh libraries, alpha appearance and fidelity properties.

## Uploaded assets

All assets belong to user 5529474915 (`thinhdztocomr`). `uploaded-assets.json` contains individual MeshIds and the current atlas.

- Model: **128107469802878**, six meshes, approved.
- Current image: **71027657042785**, the cohesive warm clay atlas, approved.
- Previous image: **111892620526927**, the first cutout atlas, retained for reference.
- The model importer also created image **131756300352695**.

There were three upload requests: one Model and two Images. The raw Model/package retains the first import's material and scale; reinserting it requires the registry atlas, white tint, anchoring, 1/0.28 scale correction and pine alpha setup. Gameplay uses independent MeshParts, so package updates cannot overwrite the repairs. The private review place **105140881061800**, universe **10783782861**, saved version 5 contains the repaired review gallery with the current atlas. No live experience was published.

## Validation and rollback

On 2026-12-12, Studio Play completed 18 waypoints across the plot entrance/house, street shops, park, Old Town, pier and rooftops, with health 100 throughout. Scene preload completed 180 asset callbacks for 90 runtime meshes, including four spawned wild cats, without a failure. All 42 approved cat mesh/coat assets loaded; Crew and Squad retained skin and animated bone poses. No gameplay errors were found in the client log. These are geometry and loading checks, not a full retest of the unlock/purchase economy.

The main local place retains the separate map review and all 21 approved cat templates and scripts. The previous main file is `AlleyCatSanctuary-BeforeNeighborhood.rbxlx`; the previous map is also stored at `ServerStorage/Before Botanical Neighborhood`. Local place and backup files are ignored by Git; tracked generators, XML, project files and asset registries reproduce the map.
