# Green Desert — Map Design (v5.3, approved 2026-11-29)

Measured in the Roblox place (Green, placeId 91740747444297), saved as Roblox version 122 on 2026-11-29. Approved by the owner ("approved") and saved to GitHub as DesertMap_V1 (builders), CamelRide_V1, RefillIndicator_V2 and WaterSystem_V11.

## Frame
- Map X -1080..1052, Z -1172..960 (2,132 studs square). North = -Z. Water level Y = 2.
- Builders (ServerStorage.ModelBuilders): Terrain (`T.patch` rewrites parts of the map; `T.canyon`, `T.RIDGES`), DesertMap (lake, falls, bridges, hub, rocks, oasis life, canyon details, ruin stairs and arches), DesertRuins (colosseum, cities).
- Rock formations are terrain hoodoos (no stacked parts). Terrain Sand colour #E2A856 (warmer, v5).

## Hub / oasis
- Lake ~784 x 524; hub island (20, 25), 260 x 190; spawn (18, 9, 23); tent (2, 9, 12) facing the bridge; leaderboard at Map.LeaderboardSpot (54, 8, 88), desert look (sandstone base, wood posts, bronze frame).
- Stone bridge island (72, 8, 62) -> landing (294, 6, 217), 270 x 32. Camel at the landing (collides with parts, climbs steps <= 3, stops at deep water).
- Shore life: continuous green shore band, 50 glint fields (owner's Sparkle texture), 127 shore ripples (owner's SplashRing), 26 lily-pad rafts, 114 reeds.

## Oasis water (v5.3, owner: "looks like a blue liquid, make it look like an oasis with depth, keep the shape")
- Same shoreline. The lake bed now has a shelf, a deep bowl (about 16 studs below the surface in the middle) and pockets; Mud on the deep bed, pale Salt patches in the shallows, so depth shows through the water.
- Water colour (10, 104, 118), transparency 0.88, reflectance 0.12, wave size 0.12, wave speed 10.

## Refill from anywhere on the oasis (v5.3, owner request)
- `Gameplay.OasisWater` (tag WaterSource, SourceName "Oasis", RefillDistance 16) carries 242 `RefillPoint` attachments round every shore.
- Water.Sources gives each attachment its own ProximityPrompt (Exclusivity OnePerButton, so only the nearest shows). RefillIndicator points at the nearest RefillPoint.
- Tested: from the far shore, a held client prompt refilled a tool 0 -> 3.

## Waterfalls (x -300, -110, 200) and their source ponds (v5.3)
- Sheer slots cut back to the real cliff lip, carved plunge pools with the owner's Ribbon texture in the fall, mist, spray, foam rings, sound and a soft light. Checked that none of the three falls passes through rock.
- Owner: "the falls come out of nowhere, make a small pond as a source". Each fall now starts from a spring-fed pond on the cliff top (radius 13 plus a second lobe, grass banks, boulders, spring rings and sparkles). A banked stream runs from the pond to 12 studs short of the lip; the last stretch is a rock sill with a flat flowing water sheet that tips into the fall. Terrain water is kept 12 studs from the edge, because water next to a drop drapes a sheet down the cliff face.

## Dried Waterfall Canyon (SE corner)
- Centre (740, 650); footprint x 478..1052, z 388..960; opens NW (-139°) to the oasis.
- Tier 3 dry basin r < ~150, floor 6-10, low point (712, 622). The pit is deeper (up to 15 studs lower at the low point) for a future oasis. Ground sediment, Slate gravel, Salt staining, dried channels.
- Tier 2 terrace r 150..262, ~52; ledge path 128° -> 80° from the basin.
- Ravine at 45°: half-width 34, floor ~19-26; main tier-1 spill channel 32 wide.
- Old wooden bridge across the ravine: 100 x 16, deck y 54, 7 trestle bents, ends (921, 760) / (850, 831).
- Tier 1 shelf r > 262 in -28°..118°, ~100-105, reached by old ruined stairs cut into its cliff north-east of the ravine (8° -> 28°): 49 sandstone steps, parapet, sand drifts, column gateways at both ends; 54 -> ~105.
- Left and right slopes (owner request): two radial gullies (142° and -55°, 9-14 wide) each with 47 ruined stairs rising from the basin rim to tier 2, a whole desert arch at the foot and a broken arch at the top (`D.canyonCutStairs`, `D.ruinArch`).
- Dry channels to spill notches at 45° (main), -5°, 62° (tier 1 only). 11 overhanging lips, 30 debris pillars, sediment fans. No water, no ruins on the basin floor.
- Restore: Ground, Salt, Limestone, Mud, Rock, Sandstone, Slate, Basalt are no-land (the canyon and mountains stay dry).

## Colosseum (v5.3, NW plateau, centre (-700, -790); replaces the old amphitheatre)
- Elliptical, semi-axes 140 x 116, 72 bays, three storeys of arches plus an attic, about 59 studs high; the face looks 48° and the far side (FACE + 180°) is collapsed with a raking edge (26 of 72 bays gone).
- Per bay: pier, engaged column with base and capital, 7-voussoir arch, haunches, string course, vault, inner wall (arched), attic with windows on alternate bays, corbels and cornice.
- Inside: cavea of 12 rows x 48 segments (552 seats) with stairway gaps, podium wall, hypogeum (46 parts, passage and cross walls, wooden floor at one end), four gates into the arena on level 1.
- Owner: "make the wall/arches higher and taller so it can be walked into". Inner arches are about 7.5 studs wide and 9-11 tall; the top seat row is level (y 41.2) with the third-storey corridor, and the corridor ceiling is flush with the next storey. A ray check found a continuous floor and clear head height from the top seats through an arch.
- Owner: "fix the glitching textures". Every stone block gets a random 0.02-0.09 stud size jitter so neighbouring faces never lie in one plane (z-fighting).
- About 5,100 parts.

## Ridges (climbable cuestas)
RidgeSouth (-180, 625) 380 x 190, ~88 high; RidgeNorth (-220, -585) 320 x 170, ~80; RidgeWest (-640, 735) 300 x 170, ~76. Gentle dip slope on one side (walk-tested to the crest), steep stratified face on the other.

## Camel
Server script CamelRide: kinematic body (Blockcast sweep with slide, so it cannot pass through objects), steps up to 3 studs, deep water blocks it, a probe part checks turns (allowed when clear or already touching). Spawns at the bridge landing (292, 0, 247) facing the island.

## Verified (2026-11-29)
Walk tests: island -> stone bridge -> landing; canyon basin -> ledge path -> tier 2; across the 100-stud wooden bridge; ruined stairs -> tier 1 (~105); both gully stairs -> tier 2; south ridge climbed to ~88; colosseum gate into the arena; refill from the far shore. The waterfall ponds were checked from the side and from above in Studio screenshots. The console shows only the usual Studio DataStore notices, no script errors. Not verified: a full character walk from the top seats into the third-storey corridor, and the new z-fighting fix on screen (a still image cannot show flicker).

## Outstanding
1. Studio's 3D view goes black intermittently on the owner's PC.
2. Built-in Sandstone/Limestone textures show purple-grey streaks on steep faces; a custom sandstone MaterialVariant would fix it.
3. Blender hero meshes not made (all terrain + parts so far).
4. Performance: StreamingEnabled still off; the colosseum alone is about 5,100 parts.
5. Canyon waterfalls and basin pool are a future update (the map is dry there on purpose).
