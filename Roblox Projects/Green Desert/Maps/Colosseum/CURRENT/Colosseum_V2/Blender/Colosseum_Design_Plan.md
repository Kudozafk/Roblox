# Green Desert - Colosseum: Reference Study & Design Plan (Phase 1 blockout)

Units: 1 Blender unit = 1 Roblox stud. Player ~5 studs, camel ~9.

## Reference study (6 photos of the Roman Colosseum)
- Silhouette: one ellipse, 4 storeys. The outer ring survives on one side; on the other it has fallen away in a
  stepped "raking" edge, which exposes the inner ring as a lower second facade. This contrast is the signature look.
- Levels: 3 arcaded storeys + a solid attic. Attic has small square windows on alternate bays, pilasters, corbels,
  cornice.
- Arches: round arches on every bay (80 bays), keystones, deep reveals (you see the ambulatory vault behind).
- Columns: engaged half-columns on every pier (Tuscan / Ionic / Corinthian by storey), continuous entablatures
  (string courses) between storeys; upper arches have a low parapet (balcony) inside.
- Interior: tiered cavea in 3 bands (maeniana) split by vertical praecinctio walls with vomitoria openings, radial
  aisles; podium wall round the arena; hypogeum walls exposed under the arena, part covered by a deck.
- Thickness: 3-4 concentric walls with vaulted ambulatories between them.
- Damage: missing outer ring on one side, broken attic top, eroded upper cavea (vault ribs), putlog/clamp holes,
  rounded worn edges, fallen blocks at the foot.
- Materials: travertine - warm beige to grey-tan, dark grime in recesses and under cornices, pale weathered faces,
  visible block coursing.
Not used: modern fences, lights, tourist deck, the brick buttresses (kept as a later option).

## Dimensions (studs)
- Footprint: ellipse 300 x 250 (semi-axes 150 x 125), plinth 2 steps out to 7 beyond the wall.
- Height: storeys 17 / 18 / 18 + attic 20 = 73 above the plinth.
- 80 bays (~10.8 studs). Ground arches 7 wide x 12.5 tall; upper arches 7 x 13.
- Rings (inward offset): outer arcade 0-4, ambulatory 4-12, ring 2 12-15, ambulatory 15-22, ring 3 22-25.
- Cavea 25 -> 81 (56 deep): podium 12.5-14 high, 3 bands (7 / 9 / 8 rows), praecinctio walls with vomitoria,
  aisles every 4 bays, top row level with the 3rd-storey gallery floor (z 53) so players walk from the gallery
  onto the top seats.
- Arena ~138 x 88; hypogeum pit 104 x 48 x 9 deep, wooden deck over one end.
- Entrances: 4 axial gates with projecting portals (the west one ruined), passages cut through the cavea;
  2 tribunal boxes on the minor axis.
- Ruin state: collapse sector centred 205 deg (+-58): outer ring steps down 4 -> 0 storeys, ring 2/3 lose their
  top storey in the core, upper cavea eroded; ~12% of attic bays lowered; rubble mounds + fallen blocks.

## Compared with the colosseum now in the game (v5.3, parts)
Current: 280 x 232, ~59 high, 72 bays. This one: 300 x 250, 73 high, 80 bays - bigger and taller. Final scale can
change by one parameter (A, B, ZS in scripts/colosseum_blockout.py) before detailing.

## Roblox plan
- Modular kit (CO_Kit_Modules): one mesh per storey type, reused 80x as linked copies -> in Roblox one MeshId
  reused per bay (cheap memory, consistent look).
- Large single pieces (cavea, floors, arena, hypogeum) split into sectors under the 20k-tri limit per MeshPart.
- Simple box/hull collision for piers, floors and seat steps; detail meshes CanCollide off.
- Textures: tiling travertine set + one trim sheet (cornices, string courses, capitals) + damage/grime overlay.

## Phases
1 Blockout (this) -> 2 Architectural modelling -> 3 Ruin detailing -> 4 Materials -> 5 Secondary details ->
6 Presentation renders. Then Roblox export, test, and only on approval replace the current colosseum.

Note: after the generator script ran, three fixes were made by hand in the .blend: arena floor rebuilt with an
exact hypogeum opening, ground slab opened over the pit, rubble mounds regenerated with noise.


## v2 (2026-12-01) - widened, fully walkable, Phases 2 + 3
Owner: "make it wider and every floor should be able to get accessed so we can walk through it".
- Footprint 390 x 324 (semi-axes 195 x 162), 104 bays, storeys 18 / 19 / 19 + attic 22 = 78 high.
- Arena ~200 x 134; hypogeum 140 x 64 x 10 deep.
- Access (all verified with ray checks in Blender):
  - Ground: every outer arch opens into the outer ambulatory; ring-2 arches link the two ambulatories.
  - Stairs: 3 flights ground->L2, 2 flights L2->L3, 3 flights L3->gallery, in the outer ambulatory, 4 studs wide,
    risers <= 0.8, open stairwell above each flight with guard rails; headroom >= 16.8 on every flight.
  - Gallery (z 56) is flush with the top seat row; 26 aisles with risers <= 0.8 run down through all three seat
    bands to the podium walkway. Seat rows themselves are 1.2-1.3 tall (jump), aisles are the walking route.
  - 4 gate tunnels (7.6 wide, 10.5 high) under the seats link the outer ambulatory to the arena floor.
  - Floors present and headroom >= 6 at every level in every intact bay (0 misses).
- Phase 2: Doric / Ionic / Corinthian half-columns per storey, archivolts, imposts, keystones, broken-forward
  entablatures, balustrades in the upper arches, attic pilasters, consoles, framed windows, pedimented gate portals,
  tribunal boxes with columns, podium wall.
- Phase 3: half-collapsed bay variants along the raking edge, jagged broken attic tops (5 variants), stubs of the
  fallen inner storeys, a ruined west gate, fallen column drums / cornice blocks / ashlar, rubble mounds, sand drifts;
  gate paths kept clear of debris.
- Generator: scripts/colosseum_v2.py (rebuilds everything); previews: scripts/colosseum_render.py.

## v2.1 (2026-12-01) - owner: "cover the middle hole up and make the seats inside the area more ruined"
- Hypogeum pit and wooden deck removed; the arena is one solid sand floor (z 0) with a broken stone paving border.
- Seats: noise-driven ruin over the whole cavea (worse higher up) - slumped and dug-out patches, chipped rows,
  exposed radial vault walls in the damaged patches, ~fallen seat stones and sand pockets.
- Aisles stay intact as the walking routes (re-checked: max riser 0.8, nothing blocking them; the two minor-axis
  aisles end under the tribunal canopies). Gate paths clear, top seat still flush with the gallery (z 56).

## v2.2 (2026-12-01) - owner: "make the interior more jagged ruins instead of smooth waves"
- Smooth noise slump replaced by block damage: each seat sector is cut into 2.4-5 stud blocks; every block of every
  row drops by whole rows (1.25) or breaks out to the substructure, giving sharp vertical breaks and stepped holes.
  The collapse-sector erosion is quantised the same way. 264 blocks; exposed radial walls and fallen seat stones follow
  the new damage. Aisles unchanged (max riser 0.8), gates clear.

## Phase 4 - materials (2026-12-01)
Seamless 1024 x 1024 sets in Textures/ (Color with AO baked in, Normal OpenGL/Y+, Roughness, Height, AO), generated by
scripts/colosseum_textures.py (FFT noise and modular layouts, so every map tiles with no seam):
| Blender material | Texture set | Tile (studs) | Used for |
|---|---|---|---|
| CO_Stone | Travertine_Ashlar | 16 | walls, piers, seats, floors (8 courses of 2-stud blocks, per-block tint, pits, cracks, chipped arrises, rain streaks) |
| CO_StoneShade | Travertine_Ashlar_Shade | 16 | arch reveals, soffits, undersides (darker, greyer: recess grime) |
| CO_StoneTrim | Travertine_Trim | 12 | columns, capitals, cornices, string courses, keystones, rails |
| CO_StoneWarm | Travertine_Ashlar x (1.0, 0.93, 0.84) | 16 | gate portals, tribunal boxes |
| CO_StoneDark | Rubble_Core | 8 | exposed radial walls in the ruined seating (concrete-and-rubble core) |
| CO_Sand | Desert_Sand | 24 (ground 72) | arena, drifts, mounds |
- UVs: box-mapped at stud scale on every mesh (kit modules in their own space, so all 104 repeats share one UV layout).
- Roblox: one SurfaceAppearance per material (ColorMap / NormalMap / RoughnessMap; no metalness); the warm set uses the
  same maps with SurfaceAppearance.Color tint. Meshes will be split by material on export.
- Preview lighting: scripts/colosseum_render_lit.py (EEVEE, low warm sun, sky); renders _previews/p4_*.png.

## Phase 5 - secondary details (2026-12-01)
- 36 statues in storey-2/3 arches on the standing side (intact, headless, armless, empty broken plinths), 2 large gate
  statues on pedestals at the main gate, a toppled statue + fallen head + fallen inscribed plaque by the ruined west gate.
- Inscriptions in raised Roman capitals (Times New Roman): main gate "AMPHITHEATRVM / SOLARAE" (Kingdom of Solara),
  "PORTA II", "PORTA IV"; laurel-wreath reliefs either side of each gate plaque.
- 3 tattered faded-crimson banners on rods on the attic above the main gate.
- 5 dead trees, 170 dry shrubs, 320 dry grass tufts (instanced variants; kept off aisles, stairs and corridors),
  34 dead roots hanging down the facade from the broken top, hugging the wall surface.
- New 512 texture sets: DeadWood, DryPlant, Cloth. Script: scripts/colosseum_details.py.
- Fix: no floor slab left floating over a half-collapsed top storey.

## Phase 6 - presentation (2026-12-01)
Golden-hour EEVEE renders, 1920x1080, in _previews/final_*.png: Hero, ThreeQuarter, Front, Collapse, Interior, Arena,
RuinedSeats, Gallery, StatueNiche, GateInscription, FacadeRoots. Script: scripts/colosseum_render_final.py.

## Validation + Roblox export (2026-12-01)
- All 74 meshes have UVs and materials; no degenerate faces, no NaNs; loose verts in banners removed.
- Export package in Export_Roblox/ (see README_Roblox.md): 143 mesh FBX, 8 collision FBX, textures, 4,285 placements.
- Rebuild order: colosseum_v2.py -> colosseum_materials.py -> colosseum_details.py -> render / export scripts.
- Not imported into Studio; the current in-game colosseum stays until the owner approves a replacement.
