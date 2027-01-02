# Monetization — SPEC (V8, CURRENT)

## Changed in V8 (2027-01-02)
- Five new items, made on Roblox as developer products and on sale: Starter Pack 3758641030 (49, one per player: 2x Gold and 2x Water for 15 minutes, 1 Thunder Cloud), Water Refill 3758641097 (15), Restoration Boost 3758641125 (35, 15 minutes), Explorer Bundle 3758641165 (149: 30 minutes each of 2x Restoration, 2x Water, 2x Gold), Ultimate Bundle 3758641198 (999: Magic Staff, Jetpack, Infinite Water, Camel, for good).
- New module `ServerScriptService.Packs`: says why a pack is not for a player now (owned, tools full, the rest is cheaper on its own), hands it over, and keeps the bought ones in the save. A bundle sets `Pass_<key>` at every join, as a real game pass cannot be given away.
- `Monetization.widen`: the radius that turns twice as much ground green, in whole cells of 4 studs; measured 1.8x to 2.1x for every tool.
- Product icons: `PackIcons/`.
- Tested in Studio with a brand-new test player and made-up receipts (nothing paid). Not tested: a real purchase, which Studio cannot do. Source: place version 562.

## Changed in V7 (2027-01-02)
- Cheaper boosts (Robux): 2x Gold 49 (was 129), 2x Water 29 (was 99), Luck Boost 29 (was 99), Thunder Cloud 25 (was 99). Set on Roblox as well. The passes are unchanged.
- Checked: the prices on Roblox and in the shop in Studio.

## Changed in V6 (2027-01-01)
- Passes linked: Aqua Exo-Suit 2136573305 (1,299), Magic Water Staff 2136799005 (499), Water Jetpack 2137016337 (399), Infinite Water 2137036339 (249).
- On sale since 2027-01-01: those four, Camel 149, Teleport 149, Sprint 99, and the products 2x Gold 129, 2x Water 99, Luck Boost 99, Thunder Cloud 99. The old passes Luck Boost, 2x Gold and Thunder Cloud are not used and stay off sale.
- Pass icons: `PassIcons/`.
- Ownership is asked up to ten times when Roblox does not answer. Boosts stand still on the title screen and during films (at most 15 minutes a visit).
- Luck Boost: the server asks PolicyService and refuses it where paid luck is restricted.
- Tested in Studio: the four new passes are recognised and give their items. Boost pause and retries: checked by reading. Not tested: a real purchase, a restricted country.

## Changed in V5 (2027-01-01)
- New pass `ExoSuit` (Aqua Exo-Suit): id 0, price 1,299 as a placeholder, free in Studio only.
- 2x rewards of 100% count with 2x Gold.
- ThunderCloud_V5 keeps the copy of `Monetization` it was approved with; the one here is the one in the game.

## Changed in V4 (2026-12-30)
- The pass `ThunderCloud` is taken out: the Thunder Cloud is a developer product now (ThunderCloud_V5). The Thunder Cloud row in the V3 table below is out of date.
- Prices are still placeholders.

**Files changed (exact Studio source):** `ReplicatedStorage.Shared.Monetization`.

## Changed in V3 (2026-12-30)
**Prices are not final.** Owner, 2026-12-30: "we'll work on pricing later". The numbers here are placeholders.

| Pass (permanent) | Key | Id | Price now |
|---|---|---|---|
| Camel Rider | Camel | 2108535393 | 149 |
| Thunder Cloud | ThunderCloud | 2107276017 | 99 |
| Teleport Pass | Teleport | 2135278056 | 149 |
| Sprint Boost, 15% faster | Sprint | 2135898265 | 99 |
| Auto Refill, water never runs out | AutoRefill | 0: not created | 249 |
| Water Jetpack | Jetpack | 0: not created | 399 |
| Magic Water Staff | MagicStaff | 0: not created | 499 |

| Boost (15 minutes, bought again each time) | Key | Developer product | Price now |
|---|---|---|---|
| 2x Gold | DoubleGold | 3756697101 | 129 |
| 2x Water | DoubleWater | 3756697167 | 99 |
| Luck, 10% better odds | Luck | 3756697180 | 99 |

- `ServerScriptService.Boosts` (new): starts, ends, saves and loads the boosts. The time only runs while the player is in the desert.
- `ServerScriptService.ThunderBottles` (ThunderCloud_V4) holds the game's only `ProcessReceipt` and grants the boosts.
- A pass with id 0 cannot be bought. The jetpack and the staff can be tried in Studio (`freeInStudio`).
- Nothing was put on sale; the owner does that on the Creator Dashboard.
- The old "2x Water" pass is gone: 2x Water is a boost now.

**Tested in Studio Play:** ownership of the four real passes, each effect, boosts surviving a rejoin, infinite water on the bucket, Terraformer, water guns, staff (and its charged spell), jetpack and camel. **Not tested: a finished purchase.**

**Files changed (exact Studio source):** `ReplicatedStorage.Shared.Monetization`, `ServerScriptService.Monetization`.
**Files added:** `ServerScriptService.Boosts`.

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
