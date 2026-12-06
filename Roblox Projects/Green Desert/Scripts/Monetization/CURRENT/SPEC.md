# Monetization — SPEC (V1, CURRENT)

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
