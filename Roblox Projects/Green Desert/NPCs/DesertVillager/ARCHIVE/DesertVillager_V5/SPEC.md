# DesertVillager — SPEC (V5, CURRENT)

**What it is:** the Desert Villager merchant. In Studio: `Workspace.Map.Market.DesertVillager`.

Files are in `DesertVillager_V5/`.

## Changes from V4 (new in V5)
- `Market.rbxm`: `MetalnessMap = rbxassetid://73273480123976` (plain black) on the old-stone, wood and cloth SurfaceAppearances, so they no longer show gray. The cause is explained in RuinTextures_V3.
- 15 SurfaceAppearances on the villager. Nothing else changed.

Verified in Play: he shows his full colours. Not verified: phone, published server.

---
## Carried over from the previous SPEC (still accurate unless changed above)

| File | What |
|---|---|
| `Market.rbxm` | The whole market folder with the villager, his staff and the new `Finery` (shawl, turban jewel, feather). The first native copy of the model |
| `Blender/` | `Villager_Gear.blend`, `vill.py` |
| `*.luau` | VillagerLife and VillagerVoice, unchanged from V3 |

V3's property list is not carried over: the native file replaces it. How he talks, moves and opens the shop: `ARCHIVE/DesertVillager_V3/SPEC.md`.
His shop now also sells wells and drones (WellsAndDrones_V1).

## Verified
The shop opens at him, before and after a respawn. Not verified: phone, two players.

**Fidelity:** `.rbxm` files are native exports from Studio (drag into Studio to restore); scripts are the exact Studio source.
