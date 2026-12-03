# Colosseum — SPEC (V1, CURRENT)

**What it is:** the massive ruined colosseum (Amphitheatrvm Solarae) modelled and textured in Blender and imported as MeshParts. It replaces the part-built colosseum that DesertRuins (DesertMap_V1) used to build. In Studio: `Workspace.Map.Landmarks.Colosseum` (Model, 3,437 MeshParts).

## Files in `Colosseum_V1/`
| File | What |
|---|---|
| `Blender/colosseum_v2.py` | Generator: rebuilds the whole colosseum in Blender (ellipse 390 x 324, 104 bays, storeys 18/19/19 + attic 22 = 78 high, stairs, galleries, jagged ruined cavea, aisles, gate tunnels, arena floor, ruins, sand) |
| `Blender/colosseum_materials.py` | UVs (box-mapped at stud scale), recess shading, PBR materials |
| `Blender/colosseum_textures.py` | Generates the seamless 1024 texture sets (Travertine_Ashlar, _Shade, _Trim, Rubble_Core, Desert_Sand) |
| `Blender/colosseum_details.py` | Statues, inscriptions, wreaths, banners, dead trees, shrubs, grass, roots; 512 sets DeadWood, DryPlant, Cloth |
| `Blender/colosseum_export_roblox.py` | FBX export (per material, under 18k tris), collision meshes, placements JSON |
| `Blender/colosseum_export_glb.py` | The 6 GLB upload packs (one per texture set) and the compact placements JSON used by the Studio import |
| `Blender/Colosseum_Design_Plan.md` | Reference study, dimensions, phases 1-6 and version log |
| `Blender/README_Roblox.md` | Export package notes (written before the import; the import itself is described below) |
| `ServerStorage.ModelBuilders.MapFill.luau` | MapFill with the colosseum clearance widened 175 -> 240 for the new footprint (only change) |
Rebuild order in Blender: `colosseum_v2.py` -> `colosseum_materials.py` -> `colosseum_details.py` -> the export scripts (the textures script any time before materials). Line endings normalised to LF in this save.

## In Studio
- Site: centre (-700, 26, -790), turned 48 deg so the main gate (AMPHITHEATRVM SOLARAE) faces the oasis; the collapsed side faces away. Arena floor y 26, plateau ground y 24.
- Placement = SITE * jsonCFrame * CFrame.Angles(0, pi, 0) (the glTF importer turns every mesh 180 deg about its own Y; attribute `ImportFix` on the model).
- Templates: `ServerStorage.ColosseumKit` (143 MeshParts from 6 Model assets, each with SurfaceAppearance): Stone 75717351437225, Trim 118101425755657, Shade 106902761226824, Dark 110507388739466, Sand 113479172511466, Nature 80475860342961.
- Texture asset IDs (ColorMap / NormalMap / RoughnessMap): Stone 90631162282935 / 99804098080615 / 86257910779441; StoneShade 92509812948248 / 99804098080615 / 86257910779441; StoneTrim 74190708803393 / 79296523079160 / 119743811010251; StoneDark 122855462933136 / 98639336583924 / 95942670740318; Sand 91708425041716 / 94614169416177 / 123677381869203; Cloth 103783078567334 / 106627360009126 / 137788153064866; DeadWood 74172406590076 / 107553105135602 / 99686219571161; DryPlant 106386401136147 / 87876879070838 / 93846752127396.
- Collision: PreciseConvexDecomposition on structure; vegetation, roots, banners, inscriptions, sand drifts non-collide. Large / thin meshes RenderFidelity Precise.
- Terrain: levelled to y 24 inside 1.1x the footprint, ramped to the old rock out to 1.35x; lowered to y 20 under the arena. DesertRock39 lowered onto the ground.
- Backups in the place: old colosseum `ServerStorage.Archive.Colosseum_v5_3_Parts`; displaced decorations `Archive.Colosseum_SiteClearance`; terrain before the change `Archive.Colosseum_TerrainBackup` (restore: `Terrain:PasteRegion(backup, Vector3int16.new(-248,-5,-270), true)`).

## Not in this save (binary / large; kept on the owner's PC and on Roblox)
`Roblox Projects/Green Desert/Colosseum/`: Colosseum_Source.blend (4.3 MB), Textures/ (PNG sets), Export_Roblox/ (143 mesh FBX, 8 collision FBX, 6 GLB packs, colosseum_placements.json 1.4 MB, colosseum_placements_compact.json 509 KB), _previews/ renders, render scripts (previews only).

## Dependencies
- DesertMap_V1 (terrain and the other builders), RuinTextures_V1 uses the same texture IDs on the other ruins.

## Verified / not verified
- Verified 2026-12-03 in Studio (server-side character walks): outside -> main gate tunnel -> arena centre; arena -> out through the north gate; stairs ground -> L2 -> L3 -> top gallery; top gallery -> aisle -> front walkway on two aisles; no script errors.
- Known: the aisle bottoms end about 1.5 studs above the front walkway (walkable); pathfinding can route through ring-3 doorways into the empty space under the seats (harmless).
- Not verified: a live player walking every route, phones, performance on low-end devices.

## Fidelity
- Blender scripts and docs are the exact source files (CRLF -> LF). MapFill matches Studio by length and git blob SHA-1. The colosseum itself is not a script: it lives in the place file; this save holds the generator and the import recipe.
