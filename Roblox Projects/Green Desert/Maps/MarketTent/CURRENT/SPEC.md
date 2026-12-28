# MarketTent — SPEC (V2, CURRENT)

**What it is:** the Desert Villager's market tent: 46 x 31 studs, two peaks, patterned cloth and rugs.

Files are in `MarketTent_V2/`.

## Changes from V1 (new in V2)
- `MedievalMarketTent.rbxm`: `MetalnessMap = rbxassetid://73273480123976` (plain black) on the old-stone, wood and cloth SurfaceAppearances, so they no longer show gray. The cause is explained in RuinTextures_V3.
- Roof, rugs, poles and pegs. Nothing else changed.

Verified in Play: roof and rugs show their pattern. Not verified: phone, published server.

---
## Carried over from the previous SPEC (still accurate unless changed above)

| File | What |
|---|---|
| `MedievalMarketTent.rbxm` | The template the game places (tent mark at (-3.757, 8.5, 18.479), yaw 55) |
| `Textures/` | Roof, wall and kilim cloth; `cloth.py` makes them |

Meshes: `GD_World_Kit` in `Maps/AreaLandmarks/CURRENT/AreaLandmarks_V3/Blender/`. Placed by `ServerScriptService.PlaceTemplates` (MapRuntime_V1).

## Verified / not verified
The shop opens at the villager inside. Not verified: camel past the tent, grass at the tent's edge, phone.

**Fidelity:** `.rbxm` files are native exports from Studio (drag into Studio to restore); scripts are the exact Studio source.
