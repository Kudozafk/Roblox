# Monetization — SPEC (V2, CURRENT)

## What changed in V2 (2026-12-09)
- `ReplicatedStorage.Shared.Monetization`: new pass `MagicStaff` (id 0, price 499 R$ TBD, not free until created), the Magic
  Water Staff (Models/MagicWaterStaff). Nobody has it until the pass is created on the Creator Hub and its id is set; it is
  not in the Shop's pass list yet. `ServerScriptService.Monetization` is unchanged from V1.
- Verified: both files match Studio byte for byte; a Studio play test with the pass locked gives the staff to nobody.

**What it is:** the game passes. Native Luau source in `Monetization_V1/`; each file name is its Studio path.

| File | Studio location | Bytes |
|---|---|---|
| ReplicatedStorage.Shared.Monetization.luau | `ReplicatedStorage.Shared.Monetization` | 1,113 |
| ServerScriptService.Monetization.luau | `ServerScriptService.Monetization` | 2,557 |

- `Shared.Monetization` lists the passes (Camel Rider, 2x Water Capacity, Thundercloud) and `owns(player, key)`, which
  reads the player attribute `Pass_<key>`. A pass whose id is 0 is not created yet: free for everyone if
  `freeUntilCreated`, otherwise locked.
- `ServerScriptService.Monetization` checks ownership on join and after a purchase (no rejoin needed); clients ask to
  buy through `GameEvents.BuyPass`, and the server opens Roblox's purchase prompt.
- The same `Shared.Monetization` file is also saved in ThunderCloud_V1 (identical content).
- Used by: WaterSystem_V12 (ToolStats, 2x capacity), CamelRide_V3, ThunderCloud_V1, GameUI_V6.
- Verified: both files match Studio by git blob SHA-1. Not verified: real purchases on a live server.
