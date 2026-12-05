# RockFormations — SPEC (V1, CURRENT)

**What it is:** 22 Blender rock formations placed in the open desert, shaped after the owner's reference photos: layered sandstone outcrops, a layered mesa, mushroom hoodoos (Bayanzag), granite boulder piles (Joshua Tree) and wave-rounded rocks. They use the TerrainLook_V1 textures.

## Files in `RockFormations_V1/`
| File | What |
|---|---|
| `ServerStorage.ModelBuilders.RockFormations.luau` | ModuleScript: `build()` removes `Workspace.Map.Formations` and places 22 formations (seed 20261205, at least 120 studs apart, flat open sand); `clear()` removes them |
| `ServerStorage.RockKit.rebuild.luau` | How `ServerStorage.RockKit` (8 MeshParts) was made from the uploaded models: flatten, SurfaceAppearance, collision |
| `Blender/rock_formations.py` | Mesh generator (stacked slabs / pillars / spheres, voxel remesh, noise erosion, decimate, world-scale box UVs, 1 unit = 1 stud). Run inside Blender: `exec(...); build_all()`, then export each object as GLB. |

## Kit (`ServerStorage.RockKit`, Model assets by user 1376127518)
| MeshPart | Asset ID | Size (studs) | Look |
|---|---|---|---|
| GD_Outcrop1 | 120597001106558 | 43 x 37 x 38 | Sandstone |
| GD_Outcrop2 | 91118767353264 | 43 x 38 x 37 | Sandstone |
| GD_Mesa1 | 139694886174714 | 100 x 48 x 47 | Sandstone |
| GD_Hoodoo1 | 84283773958102 | 29 x 49 x 19 | Badlands |
| GD_Hoodoo2 | 122324804246318 | 25 x 48 x 20 | Badlands |
| GD_Boulders1 | 98169535026558 | 44 x 46 x 45 | Rock |
| GD_Boulders2 | 121448674064418 | 42 x 37 x 46 | Rock |
| GD_WaveRock1 | 76727055849995 | 46 x 27 x 27 | Sandstone |
10k-18k triangles each; CollisionFidelity PreciseConvexDecomposition.

## Placement rules
- Kept clear: spawn/hub (radius 120 round (18, 23)), bridge landing (60), colosseum (300), dried canyon (360), and every 24-stud cell holding a part under Map or Gameplay.
- Scale 0.85-1.3 (mesa 0.9-1.1), random turn, set on the lowest ground under the footprint and sunk 6% (boulders and wave rocks 12%) plus 1 stud.
- Run MapFill before RockFormations if both are rebuilt.

## Dependencies
- TerrainLook_V1 (texture asset IDs used by the kit's SurfaceAppearance).

## Verified / not verified
- Verified: Studio screenshots; a downward ray hits every formation's collision; play test: the client sees all 22; no script errors.
- Not verified: walking and climbing on the formations in play.

## Not on GitHub
The GLB meshes (`Green Desert/Terrain/Export/`) and `Terrain_Rocks_Source.blend` on the owner's PC; the meshes are also on Roblox under the IDs above.

## Fidelity
The module matches Studio by length and checksum. The Blender script matches the PC copy by SHA-1. The kit is saved as a rebuild script.
