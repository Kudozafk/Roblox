# Monetization — Version History

## Monetization_V8 — 2027-01-02 (CURRENT)
- Five new items, made on Roblox as developer products and on sale: Starter Pack 3758641030 (49, one per player: 2x Gold and 2x Water for 15 minutes, 1 Thunder Cloud), Water Refill 3758641097 (15), Restoration Boost 3758641125 (35, 15 minutes), Explorer Bundle 3758641165 (149: 30 minutes each of 2x Restoration, 2x Water, 2x Gold), Ultimate Bundle 3758641198 (999: Magic Staff, Jetpack, Infinite Water, Camel, for good).
- New module `ServerScriptService.Packs`: says why a pack is not for a player now (owned, tools full, the rest is cheaper on its own), hands it over, and keeps the bought ones in the save. A bundle sets `Pass_<key>` at every join, as a real game pass cannot be given away.
- `Monetization.widen`: the radius that turns twice as much ground green, in whole cells of 4 studs; measured 1.8x to 2.1x for every tool.
- Product icons: `PackIcons/`.
- Tested in Studio with a brand-new test player and made-up receipts (nothing paid). Not tested: a real purchase, which Studio cannot do. Source: place version 562.
- Approved: "approve" (2027-01-02), to the report on the five new shop items.
- Changed scripts match Studio by length and checksum.
- Previous version: Monetization_V7, kept in `ARCHIVE/Monetization_V7/`.

## Monetization_V7 — 2027-01-02 (archived)
- Cheaper boosts (Robux): 2x Gold 49 (was 129), 2x Water 29 (was 99), Luck Boost 29 (was 99), Thunder Cloud 25 (was 99). Set on Roblox as well. The passes are unchanged.
- Checked: the prices on Roblox and in the shop in Studio.
- Approved: "yes save them" (2027-01-02), to the lower boost prices.
- Changed scripts match Studio by length and checksum.
- Previous version: Monetization_V6, kept in `ARCHIVE/Monetization_V6/`.

## Monetization_V6 — 2027-01-01 (archived)
- Passes linked: Aqua Exo-Suit 2136573305 (1,299), Magic Water Staff 2136799005 (499), Water Jetpack 2137016337 (399), Infinite Water 2137036339 (249).
- On sale since 2027-01-01: those four, Camel 149, Teleport 149, Sprint 99, and the products 2x Gold 129, 2x Water 99, Luck Boost 99, Thunder Cloud 99. The old passes Luck Boost, 2x Gold and Thunder Cloud are not used and stay off sale.
- Pass icons: `PassIcons/`.
- Ownership is asked up to ten times when Roblox does not answer. Boosts stand still on the title screen and during films (at most 15 minutes a visit).
- Luck Boost: the server asks PolicyService and refuses it where paid luck is restricted.
- Tested in Studio: the four new passes are recognised and give their items. Boost pause and retries: checked by reading. Not tested: a real purchase, a restricted country.
- Approved: "yes should be linked do everything you haveto" (2027-01-01), to the list that asked about the pass icons, the Luck Boost, the unfinished bundles and saving everything to GitHub.
- Changed scripts match Studio by length and checksum.
- Previous version: Monetization_V5, kept in `ARCHIVE/Monetization_V5/`.

## Monetization_V5 — 2027-01-01 (archived)
- New pass `ExoSuit` (Aqua Exo-Suit): id 0, price 1,299 as a placeholder, free in Studio only.
- 2x rewards of 100% count with 2x Gold.
- ThunderCloud_V5 keeps the copy of `Monetization` it was approved with; the one here is the one in the game.
- Approved: "approved" (2027-01-01), to the report on the Aqua Exo-Suit with its charged bomb and steady beam, with which the milestone rewards and the Legendary Water Cloak were also waiting.
- Changed scripts match Studio by length and checksum.
- Previous version: Monetization_V4, kept in `ARCHIVE/Monetization_V4/`.

## Monetization_V4 — 2026-12-30 (archived)
- Thunder Cloud is no pass any more.
- Approved: "approved" (2026-12-30), to the question whether the new Thunder Cloud is approved.
- Previous version: Monetization_V3, kept in `ARCHIVE/Monetization_V3/`.

## Monetization_V3 — 2026-12-30
- Four real passes, three 15 minute boosts, and Auto Refill, the jetpack and the staff ready for their pass ids.
- Prices are placeholders: the owner will set them later.
- Approved: "approve, we'll work on pricing later" (2026-12-30), to the question whether all of this work is approved.
- Previous version: Monetization_V2, kept in `ARCHIVE/Monetization_V2/`.

## Monetization_V2 — 2026-12-09
- Pass `MagicStaff` added (Magic Water Staff, future Robux item; id 0, not on sale). The server script is unchanged.
- Approved: "approved" (2026-12-07, the six tool models) and "make this for a robux item for the future than approve everything and upload to github" (2026-12-09, the staff and everything else).
- Previous version preserved in `ARCHIVE/Monetization_V1/`.

## Monetization_V1 — 2026-12-05 (archived)
- First save of the game-pass scripts (both 2026-11-30).
- Approved: "approved", then "save everything where it belongs" (2026-12-05).
- First approved version (no previous version).
