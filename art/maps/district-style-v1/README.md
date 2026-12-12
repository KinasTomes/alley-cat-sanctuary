# District relief revision 2

Park, Old Town, Fisherman's Pier and Mansion Rooftops now share the warm matte cream, terracotta and green palette used by P01. Source changes are in `tools/district_style.py`; generated models are `assets/AlleyDistrictP01.rbxmx` and `assets/DistrictSceneryP01.rbxmx`. The default project remains unchanged. Both local P01 and main place files contain this revision; main retains its separate review scene and backups.

Park has clustered canopies, pond coping, deck boards and paved bench aprons. Old Town has a pitched cafe roof, window reveals, awnings, chest hardware and counter trim. Pier has timber courses, rope rails, fish crates and hollow skiffs. Rooftops has a building below the terrace, parapets, pavers, pergola and vents. Seven old solid gate blocks are now hidden prompt controls inside open portals. Existing prompts and zone markers retain their gameplay contract.

## Blender assets and reuse

`District-Details.blend` contains eight editable master meshes and a review scene. `District-Details.glb` contains only those eight meshes with one embedded 256px palette. `Detail-Kit.png` previews the kit. Each master is watertight and below 20,000 triangles; the eight definitions total 9,828 triangles. Their 63 placements total 72,540 triangles before distance culling. Replacing 921 primitive preview parts with 63 MeshParts removes 858 instances from that preview. Final gameplay district: 1,420 BaseParts, including 63 MeshParts, all anchored; decorative meshes have no collision. This is an instance-count reduction, not a measured FPS improvement.

Upload request: one Model, asset **88659027333136**, approved. The importer also created eight mesh assets listed in `uploaded-assets.json` and one palette image, **82413722952568**. No duplicate upload requests were made. Creator user ID: 5529474915. Private test universe **10783782861**, place **105140881061800**, holds the imported kit for inspection. The initial scene-save step failed, so the full playable map remains in the local repo files; the private test is a kit review.

Imported meshes needed a 1/0.28 scale correction, explicit orientation and anchoring, and white tint to preserve the palette. The source XML stores `InitialSize` as well as `size`; omitting it distorts the mesh after reopening. Gameplay placements are independent local MeshParts and do not depend on package updates. The review kit's package copy has local scale/orientation repairs; reinserting the uploaded package requires the same repairs.

## Rebuild and validation

From the repo root:

```powershell
python tools/build_map_gameplay.py
& 'D:/Applications/Blender/blender.exe' --background --python tools/build_district_details.py
python tools/build_map_gameplay.py
python tests/map_gameplay.py
.tools/luau-compile.exe --null tools/install_map_gameplay.luau
```

The first build refreshes the modelling recipe; Blender refreshes the exported bounds; the second build uses those bounds for mesh placements. Reuse the checked-in uploaded IDs unless geometry changes require a new approved upload. The optional Studio installer requires the imported `District Detail Masters` library to be present. Opening the Rojo-built local place loads the mesh assets directly and does not need that library.

Validation: 11 structural/export checks passed, including unchanged non-plot prompts and zone markers, GLB mesh/triangle/UV/material checks, walkable gate controls and nonzero source mesh dimensions. Studio verified all eight imported masters, reopened the generated place to check mesh scale, and ran a character along one main route in each of the four zones; all completed with health 100. This does not retest the full purchase/unlock economy. ProfileStore uses mock storage in the unpublished local playtest. No new FPS benchmark or mobile test was performed.

Backup: `AlleyCatSanctuary-BeforeDistrictStyle.rbxlx` in the repo, plus `ServerStorage/Before District Style` in the main local place.
