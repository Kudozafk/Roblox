# RobuxShop — SPEC (V7, CURRENT)

## Changed in V7 (2027-01-02)
- The boost chips move under the restoration bar where it reaches over them (tablets, phones).
- Checked on an iPhone 7 and an iPad 9 screen in the simulator.

**Files changed (exact Studio source):** `StarterPlayer.StarterPlayerScripts.Features.BoostHud`.

## Changed in V6 (2027-01-02)
- The Luck Boost card shows the chance of every rarity per dig with the boost on, before buying. The numbers come from the sign by the Treasure Tent (Artifacts_V7).
- The Thunder Cloud card and the Starter Pack say which storm comes next, blue or grey.
- Tested in Studio: both cards seen, with the right numbers. Not tested: a phone, a real purchase.

**Files changed (exact Studio source):** `ReplicatedStorage.Shared.UI.RobuxShop`.

## Changed in V5 (2027-01-02)
- The Starter Pack, Water Refill, Restoration Boost and the two bundles are shown again and can be bought. The Starter Pack card goes once it is bought; bundle tiles say which passes are owned.
- The Restoration Boost has its clock beside the coins.
- Tested in Studio with a brand-new test player and made-up receipts (nothing paid). Not tested: a real purchase, which Studio cannot do. Source: place version 562.

## Changed in V4 (2027-01-01)
- The Aqua Exo-Suit has its own stage in the middle of the page, with a film of the real game (15 picture sheets; a tap on a line plays that scene).
- Hidden until the game can deliver them (`UNFINISHED`): Starter Pack, Water Refill, Restoration Boost, Explorer Bundle, Ultimate Bundle.
- Auto Refill is called Infinite Water, as on the Creator Hub.
- The Luck Boost shows only where Roblox allows paid luck (player attribute `LuckAllowed`).
- Tested in Studio: the page, the film, the hidden cards, the Luck card on and off. Not tested: a real purchase.

## Changed in V3 (2027-01-01)
- The Aqua Exo-Suit is the first pass in the shop.
- The milestones' rewards have their clocks beside the coins, with a gold edge.

## Changed in V2 (2026-12-30)
- Thunder Cloud moved from Game Passes to Boosts. Its card says how many the player has and when the next can be used. The V1 table below still lists it as a pass.
- The Luck Boost's "+10%" no longer runs into its description.

**Files changed (exact Studio source):** `ReplicatedStorage.Shared.UI.RobuxShop`.
**Files added:** `Previews/Shop_Thunder_Cloud.jpg`.

**What it is:** the Robux shop page (`Shared.UI.RobuxShop`, moved out of GameUI, which had reached Roblox's script length limit) and `Features.BoostHud`, the timers beside the coins while a 15 minute boost runs.

**Prices are not final.** Owner, 2026-12-30: "we'll work on pricing later". The numbers here are placeholders.

## What is for sale
| Part | Real (opens Roblox's prompt) | Pass not created yet: says "coming soon" | Not built: says "coming soon" |
|---|---|---|---|
| Game Passes | Camel Rider, Teleport Pass, Sprint Boost, Thunder Cloud | Auto Refill, Water Jetpack, Magic Water Staff | |
| Boosts | 2x Gold, 2x Water, Luck Boost | | Water Refill, Restoration Boost |
| Bundles | | | Starter Pack, Explorer Bundle, Ultimate Bundle |

- The Gift buttons are not built either.
- Taken out at the owner's request: the Cosmetics part, VIP, Fast Refill, Exclusive Sprayers. "Premium Tools" became the jetpack and the staff.
- A card with a `key` is real as soon as its id is set in `Shared.Monetization`; it then shows Roblox's own price, and "Owned" once bought.
- `Pass Pictures/`: 512 x 512 pictures for the Creator Dashboard.

## Depends on
GameUI_V9 (gives it its helpers), Monetization_V3, HudIcons_V1.

## Tested in Studio Play
Every card seen, locked and owned; Buy opens Roblox's prompt for the real passes. Not tested: a finished purchase, a phone.

**Fidelity:** `.luau` files are the exact Studio source; `.rbxm` files are native Roblox exports (drag into Studio to restore).
