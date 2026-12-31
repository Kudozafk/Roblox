# AreaLandmarks — SPEC (V4, CURRENT)

## Changed in V4 (2026-12-30)
- The Old Well in the Sunflower Meadow works: tools and drones can refill there (part `RefillSpot`, 14 studs). `Areas.rbxm` is exported again.

**Files changed (exact Studio source):** none.
**Files added:** `Areas.rbxm`.

**What it is:** the five area landmarks with their hidden springs, and the three secret springs, in desert stone.

Files are in `AreaLandmarks_V4/`.

## Changes from V2 (new in V3)
- `Areas.rbxm` and `Secrets.rbxm`: `MetalnessMap = rbxassetid://73273480123976` (plain black) on the old-stone, wood and cloth SurfaceAppearances, so they no longer show gray. The cause is explained in RuinTextures_V3.
- Nothing else changed. Not looked at one by one after the fix; the packs load without errors.

---
## Carried over from the previous SPEC (still accurate unless changed above)

| File | What |
|---|---|
| `Areas.rbxm` | `Workspace.Map.Areas` |
| `Secrets.rbxm` | `Workspace.Map.Secrets` |
| `Terrain_Regions.rbxm` | Ground regions of this upgrade (each has the attribute `Corner`, in cells): the five and three spring basins, tent ground, fall pools, colosseum |
| `Blender/` | `GD_World_Kit.blend` / `.glb` (every new mesh of this upgrade), `GD_SpringRim_Fix.glb`, and the scripts that build them |

- New well in SunflowerMeadow. The five area springs have a stone `Rim` and pool; the three secret springs have `Dressing` (rim, boulders, lion spout, reeds).
- The PondBasin spring and its cairn moved to flat ground at (-195, 145).
- See-through rocks: 3 of the 15 stones in the ring mesh were inside out. The fixed mesh 110012630694042 (model 75666899814648) is on all 8 springs.
- Attributes, tags and refill rules are V1's (see `ARCHIVE/AreaLandmarks_V1/SPEC.md`).

## Verified
Refill at secret springs (0 to 7), a secret spring counted as found, ring solid at 24 of 24 points. Not verified: phone, two players.

**Fidelity:** `.rbxm` files are native exports from Studio (drag into Studio to restore); scripts are the exact Studio source.
