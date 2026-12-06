# DesertMap — Version History

## DesertMap_V3 — 2026-12-06 (CURRENT)
- The pond source gets refill points round its rim (leading the refill marker), tagged `WaterSource`.
- Streaming: the builder finds `PondWaterSource` and creates `OasisWater` inside the persistent `Gameplay.WaterSources` model.
- Only `DesertMap` changed; `DesertRuins` and `Terrain` are unchanged from V2. The place's streaming settings and persistent models are documented in MapStreaming_V1.
- Approved: "approved" (2026-12-06), scope chosen as "Everything in Studio" (streaming plus all other unsaved work). Each file matches Studio by byte length and checksum. Not verified: a real phone, two players at once.
- Previous version preserved in `ARCHIVE/DesertMap_V2/`.

## DesertMap_V2 — 2026-12-05 (archived)
- Fix: the five area hidden springs (PondBasin, LavenderDunes, BirchHollow, PineRidge, SunflowerMeadow) were parked at (0, -1000000, 0), so nobody could find them. `bottomOf` returned -inf for invisible parts, and the springs were never placed. Now it measures hidden parts too and falls back to ground height.
- Tested in Studio play: all 5 springs found and shown.
- Not in this file: the Studio-only pool and rim-stone re-seat (stone heights and the pool's ground level). Those live in the place file and still need saving as a rebuild step.
- Owner: "approved springs" (2026-12-05). Previous version archived at `ARCHIVE/DesertMap_V1/`.

## DesertMap_V1 — 2026-11-29 (CURRENT)
- First approved version of the map builders (Terrain, DesertMap, DesertRuins) for the v5 Green Desert: dried waterfall canyon with ruined stairs, arches and a wooden trestle bridge; deeper basin pit; climbable ridges; oasis water with depth; refill from anywhere on the oasis; waterfalls in real cliff slots with spring-fed source ponds; colosseum with walk-in inner arches and no z-fighting; orange-yellow sand.
- Owner requests: build the Dried Waterfall Canyon brief; fix the boring oasis water; tall climbable ridges; accessible tier with old ruin stairs and a wider ravine; arches and ruined stairs on the left and right slopes with a deeper pit; water with depth and refill from anywhere; a more grand, detailed colosseum, open arches, walk-in inner arches, fix glitching textures; a small pond as the source of each waterfall.
- Approved: "approved". Verified: walk tests (island, stone bridge, canyon basin, ledge path, wooden bridge, ruin stairs, both gully stairs, south ridge, colosseum gate), refill from the far shore, console free of script errors; the 3 scripts match Studio by length and checksum. Not verified: see SPEC.
