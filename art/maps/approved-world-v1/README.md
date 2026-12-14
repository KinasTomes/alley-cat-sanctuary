# Approved gameplay world

City Park, Old Town, Fisherman's Pier and Mansion Rooftops now use the approved
MapDesignReview geometry at its authored coordinates. Interactive proxies and
wild markers were moved to the corresponding activity locations. The distant
Map Design P01 review copy is absent from the rebuilt gameplay place.

The existing edited Alley plot and two trading stalls are retained. This build
still has one playable sanctuary plot. Additional plot lawns remain scenery.
The source review asset is retained in the repo for authoring.

Existing maple meshes replace the review's spherical trees. Pier and roof
festival decorations are relocated to the new districts. Obsolete detail
placements at negative Z are removed. Each district has a solid foundation.

Lure bowls have alternating shrub/carton hideouts. The server publishes the
deadline and reveals the breed when ready. Client animation shakes the hideout
then hops an approved cat model towards the bowl. E collects a ready cat through
the existing server validation. Locked bowls hide their stations.

Rebuild with python tools/build_map_gameplay.py, then use Rojo to build
p01-gameplay.project.json into AlleyCatSanctuary.rbxlx. Both default and P01
projects reference the approved world. The dedicated trading build excludes
city festival decorations.

Backups in the repo root (ignored by Git) are AlleyCatSanctuary-BeforeApprovedWorld.rbxlx
and AlleyCatSanctuary-P01-BeforeApprovedWorld.rbxlx.

Validated in Studio Play with a real bait placement, countdown, cat reveal and E
collection. Raycasts against approved geometry confirmed floors at entries,
fishing spot and wild spots. All 17 map checks and 9 Luau suites pass.
FPS and a full progression playthrough have not been measured in this revision.
