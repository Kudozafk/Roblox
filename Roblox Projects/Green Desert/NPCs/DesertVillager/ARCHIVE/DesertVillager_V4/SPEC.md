# DesertVillager — SPEC (V4, CURRENT)

**What it is:** the Desert Villager merchant, better dressed. In Studio: `Workspace.Map.Market.DesertVillager`.

Files are in `DesertVillager_V4/`.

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
