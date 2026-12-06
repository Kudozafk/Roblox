# DesertMap — SPEC (V3, CURRENT)

## What changed in V3 (2026-12-06)
Changed from V2: pond refill points; `OasisWater` and `PondWaterSource` live in `Gameplay.WaterSources` (Persistent).
Folder `DesertMap_V3/` holds the exact Studio source (file names are Studio paths).


**What it is:** the three builder scripts that make the v5 Green Desert map: the terrain, the world parts on it and the ruins. Exact Studio source in `DesertMap_V3/`; each file name is its Studio path. The full measured design (coordinates, sizes, what was tested) is in `MAP_DESIGN.md` next to this file.

| File | Studio location | What it builds |
|---|---|---|
| ServerStorage.ModelBuilders.Terrain.luau | `ServerStorage.ModelBuilders.Terrain` (ModuleScript) | The voxel terrain: lake with shelf, deep bowl and pockets, the island, cliffs, the dried canyon (3 tiers, ravine, spills, stairs cut), the climbable ridges, edge mountains, materials and colours. `T.patch(x0, z0, x1, z1, dirtyFn)` rewrites part of the map; `T.canyon`, `T.RIDGES`, `T.height`, `T.colours`. |
| ServerStorage.ModelBuilders.DesertMap.luau | `ServerStorage.ModelBuilders.DesertMap` (ModuleScript) | World parts: hub island, stone bridge, lake, the three waterfalls with their source ponds (`D.oasisFalls`), shore life, the oasis refill source with 242 RefillPoints (`D.oasisRefill`), canyon details, ruined stairs and arches (`D.canyonStairs`, `D.canyonCutStairs`, `D.ruinArch`), the wooden trestle bridge (`D.canyonBridge`), rocks and scatter. |
| ServerStorage.ModelBuilders.DesertRuins.luau | `ServerStorage.ModelBuilders.DesertRuins` (ModuleScript) | Ruins: columns, houses, temples, the two cities, and the colosseum (`R.colosseum(D)`: 72 bays, three storeys, walk-in inner arches, cavea of 552 seats, hypogeum). |

## How they are used
Run from the Studio command bar in Edit mode: clone the module, parent the clone under `ServerStorage.ModelBuilders` (it reads its siblings through `script.Parent`), require it, destroy the clone, then call the function you need, for example `D.oasisFalls(true)` (puts the cliff back, then builds the falls and ponds) or `R.colosseum(D)`. DesertRuins is required from its own path. No single "build everything" entry point is recorded in this save.

## What changed from the earlier map (this is the first save of the builders)
Canyon with arches and ruined stairs on both slopes and a deeper basin pit; oasis water with depth; waterfalls that sit in real cliff slots and start from a spring-fed pond; refill from anywhere on the oasis; a much more detailed colosseum with inner arches you can walk into and z-fighting removed; climbable ridges; orange-yellow sand.

## Dependencies
WaterSystem_V11 (Restore's no-land materials keep the canyon and mountains dry; Sources and Leaderboard use the `RefillPoint` attachments and `Map.LeaderboardSpot` built here), CamelRide_V1 (rides on this map), DesertVillager_V2 (the villager stands behind the tent counter, placed by `D.hub`).

## Fidelity and limits
- Builder scripts only, exact Studio source (length and checksum match at save time). The voxel terrain and the parts they place live in the place file (Roblox place version 122), not in GitHub.
- Not verified: a full character walk from the top seats into the third-storey corridor (a ray check found a continuous floor and clear head height); the z-fighting fix on screen (a still image cannot show flicker).
- Outstanding: built-in Sandstone/Limestone textures show purple-grey streaks (needs a custom MaterialVariant); StreamingEnabled is off; no Blender meshes yet.

## V2 change (2026-12-05)
- Hidden springs fix: the helper bottomOf measures invisible parts, so the five area springs are placed, not parked at -1,000,000.
- Not saved here: the Studio-only pool and rim-stone re-seat. Still to save.
