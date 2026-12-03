# RuinTextures — SPEC (V1, CURRENT)

**What it is:** the colosseum's Blender textures (colour, normal, roughness) on the other ruins of the map, as MaterialVariants on the existing Parts (no mesh swap; layout and collisions unchanged). The Colosseum is never touched.

## Files in `RuinTextures_V1/`
| File | What |
|---|---|
| `ServerStorage.ModelBuilders.RuinTextures.luau` | ModuleScript: `apply()` textures the ruins (re-run after rebuilding them with DesertRuins / DesertMap), `revert()` undoes it |
| `MaterialService.GD_RuinMaterials.rebuild.luau` | Rebuild script for the 4 MaterialVariants (they are instances, not scripts) |

## MaterialVariants (`MaterialService.GD_RuinMaterials`)
| Name | Base material | Texture set | Studs per tile | Used for |
|---|---|---|---|---|
| GD_Travertine | Limestone | Travertine_Ashlar | 16 | walls, blocks, floors, stairs, arches |
| GD_TravertineTrim | Limestone | Travertine_Trim | 12 | anything under a Column / Colonnade / Architrave / Capital / Drum |
| GD_TravertineShade | Sandstone | Travertine_Ashlar_Shade | 16 | canyon ruins (sandstone) |
| GD_DesertSand | Sand | Desert_Sand | 24 | sand drifts on the canyon stairs |
Same texture asset IDs and tile sizes as Colosseum_V1.

## Scope and rules
- Roots: `Map.Landmarks.EastCity`, `WestCity`, `Canyon`, and `Map.Areas.LavenderDunes.Landmark` (its Plastic gateway parts are set to Limestone, original kept in attribute `GD_OrigMaterial`). Wood, fabric and every other material are left alone. Not included: the stone bridge, Lake, OasisLife.
- Part colour is lerped 80% toward white so the tint doesn't darken the texture; the original colour is kept in attribute `GD_OrigColor`. Every changed part is tagged `GD_RuinTextured`.
- Result on 2026-12-03: 10,348 parts (Travertine 5,816, Trim 4,079, Shade 432, Sand 21); 0 colosseum parts changed.

## Verified / not verified
- Verified: Studio screenshots (West City arch, East City temple, canyon stairs, dunes gateway); play test - the client sees all 4 variants and all 10,348 tagged parts; no script errors.
- Not verified: low-end / phone texture quality.

## Fidelity
- The module matches Studio by length and git blob SHA-1. The MaterialVariants are saved as a rebuild script with their exact property values.
