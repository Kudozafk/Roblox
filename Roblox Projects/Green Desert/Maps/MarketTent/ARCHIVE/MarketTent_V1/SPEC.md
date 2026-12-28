# MarketTent — SPEC (V1, CURRENT)

**What it is:** the Desert Villager's market tent: 46 x 31 studs, two peaks, patterned cloth and rugs.

Files are in `MarketTent_V1/`.

| File | What |
|---|---|
| `MedievalMarketTent.rbxm` | The template the game places (tent mark at (-3.757, 8.5, 18.479), yaw 55) |
| `Textures/` | Roof, wall and kilim cloth; `cloth.py` makes them |

Meshes: `GD_World_Kit` in `Maps/AreaLandmarks/CURRENT/AreaLandmarks_V2/Blender/`. Placed by `ServerScriptService.PlaceTemplates` (MapRuntime_V1).

## Verified / not verified
The shop opens at the villager inside. Not verified: camel past the tent, grass at the tent's edge, phone.

**Fidelity:** `.rbxm` files are native exports from Studio (drag into Studio to restore); scripts are the exact Studio source.
