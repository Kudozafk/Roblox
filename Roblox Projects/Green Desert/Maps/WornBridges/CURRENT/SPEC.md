# WornBridges — SPEC (V2, CURRENT)

**What it is:** the wooden canyon bridge and the lake pier (worn planks, snapped rails, leaning posts) and the stone bridge in old stone.

Files are in `WornBridges_V2/`.

## Changes from V1 (new in V2)
- `Bridges.rbxm`: `MetalnessMap = rbxassetid://73273480123976` (plain black) on the old-stone, wood and cloth SurfaceAppearances, so they no longer show gray. The cause is explained in RuinTextures_V3.
- Stone bridge: its stone comes from `GD_AncientMaterials` (RuinTextures_V3), sandy again. Some paving slabs are turned half round so the stones repeat less.

Verified in Play: stone bridge is sandy on the title screen and when standing on it. Not verified: phone, published server.

---
## Carried over from the previous SPEC (still accurate unless changed above)

| File | What |
|---|---|
| `Bridges.rbxm` | `Landmarks.Bridge.StoneBridge`, `Landmarks.Canyon.WoodenBridge`, `Landmarks.Lake.Pier` |
| `Textures/` | WornWood colour, normal, roughness |

StoneBridge changed in material only; its parts keep `GD_OrigColor` and `GD_OrigMaterial`.

## Verified / not verified
Wooden bridge crossed on foot. Not verified: the camel over the bridges.

**Fidelity:** `.rbxm` files are native exports from Studio (drag into Studio to restore); scripts are the exact Studio source.
