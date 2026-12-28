# Colosseum — SPEC (V2, CURRENT)

**What it is:** the ruined colosseum, now older, with furnished rooms, real sand under it and gates into the arena. In Studio: `Workspace.Map.Landmarks.Colosseum`.

Files are in `Colosseum_V2/`.

| File | What |
|---|---|
| `Colosseum.rbxm` | The whole building as it stands in Studio |
| `Terrain_Regions.rbxm` | `ColosseumGround`: the ground under and round it. Paste with `Terrain:PasteRegion(region, Vector3int16.new(-252,-2,-274), true)` |
| `Blender/`, `ServerStorage.ModelBuilders.MapFill.luau` | Carried over unchanged from V1 (the generator of the original building) |

## New in V2
- Old-stone textures (RuinTextures_V2), broken top, fallen masonry (`FallenMasonry`). 1,699 wall pieces that could be walked through are solid.
- `Halls`: Armory, HallOfStatues, HoldingCells (11), Barracks.
- `ArenaGates`: arch or pillars, red banners, two fire bowls and a slab path at all four ways into the arena.
- Ground raised to the walls (6,321 terrain columns); arena floor and outer drifts are terrain sand, so the arena can turn green.
- 1,348 loose pieces checked: 24 dropped to the ground, 129 lifted out of the new sand. Stone has a sand-coloured fallback instead of gray.

## Verified (Studio Play)
Walked from outside into the arena through all four gates; armory, statues, a cell and the barracks reached on foot; 60 fps in the halls; no script errors.

## Not verified
Real phone, two players, published server, frame rate with the new gate fires. The gray sand in the owner's screenshot was never reproduced; the change removes its likely cause.

## Depends on
RuinTextures_V2 (materials), TerrainLook_V1.

Site, placement formula and the original texture ids: see `ARCHIVE/Colosseum_V1/SPEC.md`.

**Fidelity:** `.rbxm` files are native exports from Studio (drag into Studio to restore); scripts are the exact Studio source.
