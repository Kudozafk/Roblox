# RuinTextures — SPEC (V3, CURRENT)

**What it is:** the old-stone look of every ruin on the map, and the rubble round them.

Files are in `RuinTextures_V3/`.

## Changes from V2 (new in V3)
Fix for the gray stone (owner: "fix the bridge being gray in the loading screen and game").

Roblox joins the pictures of a material into one hidden "TexturePack". Packs made while the pictures were still being processed are broken for good, and the material shows plain gray. The same pictures always give the same broken pack; one changed picture gives a new, good one. So `MetalnessMap` is now a plain black picture (`rbxassetid://73273480123976`), which does not change the look.

- `GD_AncientMaterials.rbxm`: the black picture on all 6 variants.
- `RuinDebris.rbxm`: the same on its SurfaceAppearances.
- `EastCity_WestCity.rbxm`: V2's file, unchanged (its parts use the variants by name).

**If a material turns gray again:** wait until new pictures are processed before using them, then change one picture id.

Seen in Studio Play on a fresh save: no script errors, no failed picture pack in the log. Not verified: phone, published server.

---
## Carried over from the previous SPEC (still accurate unless changed above)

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
