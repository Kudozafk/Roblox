# WellsAndDrones — SPEC (V3, CURRENT)

## Changed in V3 (2027-01-01)
- X cancels placing a well.

## Changed in V2 (2026-12-29)
- A well cannot be built where more than half of the ground within 10 studs is rock ("Nothing grows on rock. Choose a sandy place.").
- On joining, a well waits until the saved world is back before it soaks, so old green ground is not paid again.
- With 3 coins a cell (ToolBalance_V2), drones pay 1.5. Needs `Restore.rockShare` and `Restore.isRebuilding` (PlayTestFixes_V1).

**What it is:** desert wells and watering drones for coins: up to 3 of each, rising prices, shared upgrades.

Files are in `WellsAndDrones_V3/`.

| File | What |
|---|---|
| `ReplicatedStorage.Shared.Helpers.HelperConfig.luau` | Every number and text |
| `ServerScriptService.Helpers.HelperServer.luau`, `Run` | Buying, upgrading, building, saving spots, launching drones |
| `StarterPlayer.StarterPlayerScripts.Features.WellBuilder.luau` | The green or red ghost and placing a well (V, or the "Build well" button) |
| `DesertWell_and_Tumbleweed.rbxm` | Two models; `DesertWell` belongs in `ReplicatedStorage.Assets.Models` |
| `EDITS_TO_GAME_SCRIPTS.md` | Exact edits to Shop, PlayerData, Restore, Refill, RefillPrompt and the villager's book in GameUI |

| | Prices | Upgrades (shared by all you own, 3 levels) | First level |
|---|---|---|---|
| Desert Well | 4,000 / 12,000 / 30,000 | Reach (14, 18, 22, 28 studs), Soak (greens 10, 16, 22, 30 studs round it), Flow (refill time 100, 75, 50, 20%) | 1,800, then x1.6 |
| Watering Drone | 8,000 / 16,000 / 32,000 | Tank (100, 130, 160, 200), Spray (15, 17, 19, 22), Motor (42, 50, 58, 68) | 3,000, then x1.6 |

All of it costs 176,304 coins. A well can never be moved, stands at least 45 studs from another, on flat dry ground. Anyone may refill at it. Both exist while their owner is on the server, and are saved with the player.

## Verified (Studio Play, fresh save)
Buying and upgrading by clicks; a fourth buy and level refused; coins add up; building by key; refill at a well (0 to 6); Soak; rejoin brings everything back; three maxed drones; no script errors.

## Not verified
Real phone and building by touch, two players, published server, a drone drinking at a well.

## Depends on
FlyingWateringDrone_V2, WornGear_V1, WaterSystem as in Studio on 2026-12-27 (newer than V16), DesertVillager_V5.

**Fidelity:** `.rbxm` files are native exports from Studio (drag into Studio to restore); scripts are the exact Studio source.
