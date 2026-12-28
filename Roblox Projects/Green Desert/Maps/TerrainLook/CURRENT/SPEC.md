# TerrainLook — SPEC (V2, CURRENT)

**What it is:** the terrain textures made in Blender to match the owner's reference photos.

Files are in `TerrainLook_V2/`.

## Changes from V1 (new in V2)
- `GDT_Ground` has `MetalnessMap = rbxassetid://73273480123976` (plain black), so it no longer uses a broken texture pack. The cause is explained in RuinTextures_V3.
- New file `GD_TerrainMaterials.rbxm`: native copy of the 5 variants. Parent: `MaterialService`.
- `ServerStorage.ModelBuilders.TerrainLook.luau` is V1's and does not set the MetalnessMap. If `apply()` is run again, set it on GDT_Ground again.

Not verified: phone, published server.

---
## Carried over from the previous SPEC (still accurate unless changed above)

**What it is:** new terrain textures made in Blender to match the owner's reference photos (layered salmon/cream sandstone, pale peach sand with wind ripples, orange cracked granite, red Bayanzag clay with runnels, dry ground with pebbles). They go on the terrain as MaterialService base-material overrides, so the terrain shape is unchanged.

## Files in `TerrainLook_V2/`
| File | What |
|---|---|
| `ServerStorage.ModelBuilders.TerrainLook.luau` | ModuleScript: `apply()` makes the 5 MaterialVariants, sets the overrides and terrain colours; `revert()` puts the old colours and overrides back. Also rebuilds `MaterialService.GD_TerrainMaterials` (the variants are made by `apply()`). |
| `Blender/terrain_textures.py` | Texture generator (numpy, tileable FFT noise, 1024 px colour / normal / roughness). Run inside Blender: `exec(open(path).read()); build_all(out_dir, bpy)`. |

## MaterialVariants (`MaterialService.GD_TerrainMaterials`, set as base-material overrides)
| Name | Base material | Studs/tile | Colour / Normal / Roughness asset IDs |
|---|---|---|---|
| GDT_Sand | Sand | 22 | 110052414921486 / 139872987305773 / 118747993782886 |
| GDT_Sandstone | Sandstone | 48 | 79649214658055 / 129276751863612 / 83503428746112 (v2, softer bands) |
| GDT_Rock | Rock | 26 | 80627225426194 / 130800305637761 / 87578105486658 |
| GDT_Badlands | Slate | 30 | 77838700191701 / 139585788069087 / 99948234967859 |
| GDT_Ground | Ground | 20 | 136173047019638 / 126802781813950 / 117555719182869 |
Uploaded as Image assets by user 1376127518. Unused: the first Sandstone colour 104668086406231 (bands too strong).

## Rules
- Terrain colours of those 5 materials are set near white so the texture shows its own colour. Limestone terrain gets colour only (cream 222,192,156), no override, because the ruin parts are Limestone.
- Old colours and overrides are kept as attributes on the `GD_TerrainMaterials` folder (`Orig_<Material>_Color`, `Orig_<Material>_Override`).
- The purple Slate patches become red clay.
- Side effect: Parts that use Sand / Sandstone / Rock / Slate / Ground with no MaterialVariant of their own also get the new look (for example the stone bridge). Ruins (RuinTextures_V1) and the colosseum keep their own textures.

## Verified / not verified
- Verified: Studio screenshots (colosseum plain, canyon, hub, rock formations); play test: the client sees the 5 variants and the overrides; no script errors.
- Not verified: low-end / phone texture quality.

## Not on GitHub
The PNG textures (`Green Desert/Terrain/Textures/` on the owner's PC; also on Roblox under the IDs above).

## Fidelity
The module matches Studio by length and checksum. The Blender script matches the PC copy by SHA-1.
