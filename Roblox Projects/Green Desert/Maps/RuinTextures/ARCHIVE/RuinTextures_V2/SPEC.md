# RuinTextures — SPEC (V2, CURRENT)

**What it is:** the old-stone look of every ruin on the map, and the rubble round them.

Files are in `RuinTextures_V2/`.

| File | What |
|---|---|
| `GD_AncientMaterials.rbxm` | The new MaterialVariants. Parent: `MaterialService` |
| `EastCity_WestCity.rbxm` | Both ruined cities with tilted and fallen pieces |
| `RuinDebris.rbxm` | `Landmarks.RuinDebris` |
| `Textures/` | Source textures (AncientBlocks, AncientBlocksShade, AncientStone); `tex.py` makes them in Blender |
| `*.luau` | V1's module and material rebuild script, unchanged. V1's four materials are still used by some parts |

10,327 parts moved from V1's materials to the old-stone set. Each keeps its old one in the attribute `GD_OrigVariant`.

## Verified / not verified
Seen in Studio Play, no script errors. Not verified: phone texture quality, published server (some textures gave a load warning on first load and still showed).

**Fidelity:** `.rbxm` files are native exports from Studio (drag into Studio to restore); scripts are the exact Studio source.
