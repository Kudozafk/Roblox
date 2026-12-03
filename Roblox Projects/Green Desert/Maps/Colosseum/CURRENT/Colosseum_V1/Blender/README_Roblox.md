# Colosseum - Roblox export package

Everything here was generated from `Colosseum_Source.blend` by `scripts/colosseum_export_roblox.py`.
**Not imported into the game yet.** The colosseum currently in the place (v5.3, parts) is approved work and is only
replaced after the owner approves it.

## Contents
- `Meshes/` 143 FBX files: every unique mesh once, split by material (one SurfaceAppearance each), Y-up, in studs,
  each under 18,000 triangles (largest 16,568).
- `Collision/` 8 FBX files: simplified box collision for the arch modules and the gate portal (piers, lintel,
  column, balustrade - arch openings stay walkable).
- `Textures/` Color / Normal (OpenGL) / Roughness maps for every material (1024 stone + sand, 512 wood/plant/cloth).
- `colosseum_placements.json`: 4285 placements - mesh name, Roblox CFrame (x, y, z + 3x3 rotation), Size, collide flag,
  double-sided flag, plus the material -> texture manifest (with tint for the warm stone).

## Coordinates
- Roblox X = Blender X, Roblox Y = Blender Z, Roblox Z = -Blender Y. Origin = arena centre at arena-floor level.
- Each CFrame is the bounding-box centre of its mesh (Roblox MeshPart pivot). Checked in Blender by rebuilding
  4 objects from the JSON: max error 0.0001 studs.
- Place the whole set under one Model and move it with a single site CFrame (current colosseum site: (-700, ?, -790)).

## Import settings (Roblox Studio)
1. Import the FBX files (3D Importer or Open Cloud asset upload), keep units in studs; check one module:
   `KIT_R1_Storey1__CO_Stone` must come in about 10.8 wide. If it comes in scaled, apply the same factor to all.
2. Upload the textures; one SurfaceAppearance per material (ColorMap, NormalMap, RoughnessMap). CO_StoneWarm reuses the
   Travertine_Ashlar maps with SurfaceAppearance.Color = (1.0, 0.93, 0.84).
3. Build from the JSON (a server builder ModuleScript can read it): clone the MeshPart per placement, set CFrame and Size.
4. Collision: arch modules -> render MeshParts CanCollide false, COL_* parts CanCollide true + Transparency 1.
   Stairs, aisles, floors, seats, podium -> CanCollide true, CollisionFidelity PreciseConvexDecomposition.
   Vegetation, roots, banners, inscriptions -> CanCollide false, CanQuery false. Grass/banners DoubleSided true.
5. Performance: RenderFidelity Automatic (Roblox LOD), StreamingEnabled on, Anchored everything.
   Unique triangles 200,938; drawn when everything is in view 693,810 (the 104-bay kit repeats).

## Placements by group
- CO_Arena: 7
- CO_Cavea_Seating: 13
- CO_Entrances_Tunnels: 19
- CO_Foundation: 1
- CO_Galleries_Floors: 9
- CO_Ring1_Arcade: 753
- CO_Ring1_Attic: 222
- CO_Ring2_Arcade: 928
- CO_Ring3_Wall: 920
- CO_Ruins_Debris: 4
- CO_Stairs: 3
- Collision: 848
- DET_Banners: 6
- DET_DeadTrees: 5
- DET_Inscriptions_Reliefs: 11
- DET_Roots: 1
- DET_Statues: 43
- DET_Vegetation: 490
- Environment: 2
