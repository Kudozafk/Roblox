# AreaCelebration — SPEC (V2, CURRENT)

## Changed in V2 (2027-01-01)
- The very last land does not celebrate by itself: the minute of fireworks is the milestones'.

**What it is:** when an area reaches 100%, fireworks go up over it for 24 seconds and a banner says that Soalar grows stronger, with one sun for every land.

- `Water.Areas` (WaterSystem_V17) sends `WaterEvents.Feedback` "areaFull" once per area.
- With ReducedEffects on: a few soft shells and no finale.
- The DEV panel (DevPanel_V2) can play it for any area without restoring anything.

## Tested in Studio Play
Played from the DEV panel for the areas. Not tested: a phone.

**Fidelity:** `.luau` files are the exact Studio source; `.rbxm` files are native Roblox exports (drag into Studio to restore).
