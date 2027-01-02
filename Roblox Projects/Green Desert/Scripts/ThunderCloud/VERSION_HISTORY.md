# ThunderCloud — Version History

## ThunderCloud_V9 — 2027-01-02 (CURRENT)
- Bottle colours are no longer random: blue and grey take turns for each player. The next colour is saved (`stormNext`, in WaterSystem_V26).
- A purchase that arrives while the save is still loading waits for it, up to 60 s, then is handed over.
- Tested in Studio: three bottles came blue, grey, blue; the turn survived a simulated rejoin; one bought with the real shop button (test purchase). Not tested: the wait for the save, a real purchase.
- Approved: "approve everything" and "approved" (2027-01-02), to the save slots, the artifact chances sign, the Thunder Cloud turns, the Luck Boost odds and the admin panel.
- Changed scripts match Studio by checksum.
- Previous version: ThunderCloud_V8, kept in `ARCHIVE/ThunderCloud_V8/`.

## ThunderCloud_V8 — 2027-01-02 (archived)
- ProcessReceipt (the only one in the game) also hands over the packs, once per purchase. Studio only: a test receipt.
- Tested in Studio with a brand-new test player and made-up receipts (nothing paid). Not tested: a real purchase, which Studio cannot do. Source: place version 562. The bottle still has one of two looks at random here; the later change (blue and grey take turns) is not in this version.
- Approved: "approve" (2027-01-02), to the report on the five new shop items.
- Changed scripts match Studio by length and checksum.
- Previous version: ThunderCloud_V7, kept in `ARCHIVE/ThunderCloud_V7/`.

## ThunderCloud_V7 — 2027-01-02 (archived)
- Cheaper boosts (Robux): 2x Gold 49 (was 129), 2x Water 29 (was 99), Luck Boost 29 (was 99), Thunder Cloud 25 (was 99). Set on Roblox as well. The passes are unchanged.
- Checked: the prices on Roblox and in the shop in Studio.
- Approved: "yes save them" (2027-01-02), to the lower boost prices.
- Changed scripts match Studio by length and checksum.
- Previous version: ThunderCloud_V6, kept in `ARCHIVE/ThunderCloud_V6/`.

## ThunderCloud_V6 — 2027-01-01 (archived)
- A receipt that Roblox repeats is confirmed only once the save really worked.
- Checked by reading; not tested with a real purchase.
- Approved: "yes should be linked do everything you haveto" (2027-01-01), to the list that asked about the pass icons, the Luck Boost, the unfinished bundles and saving everything to GitHub.
- Changed scripts match Studio by length and checksum.
- Previous version: ThunderCloud_V5, kept in `ARCHIVE/ThunderCloud_V5/`.

## ThunderCloud_V5 — 2026-12-30 (archived)
- Thunder Clouds can be stocked and used one every 15 minutes; the storm follows the player who opens the bottle. Owner: "make the thunder cloud like the boosts in the sense you can own multiple but you cannot use them all at once, make it have a 15 minute cooldown".
- Holding the bottle no longer drags the player under the map.
- Approved: "approved" (2026-12-30), to the question whether the new Thunder Cloud is approved.
- Previous version: ThunderCloud_V4, kept in `ARCHIVE/ThunderCloud_V4/`.

## ThunderCloud_V4 — 2026-12-30
- Behind the Thunder Cloud pass; new storm cloud model.
- Owner: "thunder cloud lets finally put it behind a paywall and intergrate the model we made".
- Approved: "approve, we'll work on pricing later" (2026-12-30), to the question whether all of this work is approved.
- Previous version: ThunderCloud_V3, kept in `ARCHIVE/ThunderCloud_V3/`.

## ThunderCloud_V3 — 2026-12-07
- Analytics: each bottle release is logged (Analytics_V1).
- Changed 1 script; the other 6 unchanged from V2.
- Approved: "delete a19 and approve it all" (2026-12-07), scope "Everything in Studio". Matches Studio by length and checksum.
- Previous version preserved in `ARCHIVE/ThunderCloud_V2/`.

## ThunderCloud_V2 — 2026-12-06 (archived)
- New: **Thunder Cloud in a Bottle**, a separate one-use Robux developer product (the pass is unchanged). Up to 3 saved per player; using one removes it. Exactly two looks, Original Storm (dark blue-gray) and Grey Storm (silver), chosen 50/50 by the server when the bottle is given and saved with the bottle (persists across equip, deploy and rejoin). Same gameplay, animation, VFX and SFX for both. Built from the Blender model `ThunderBottleAssets` (asset 99209275089934).
- Release: the bottle arcs to the ground, rattles, the cork pops, a cloud escapes and grows, and a 60 s storm of rain, wind, fog and seeded lightning runs at that spot. Cooldown 5 s. Server validates the held tool, cooldown and variant.
- Purchases: `ProcessReceipt` waits for the save to load, de-duplicates receipts and returns granted only if the save succeeds. A 4th bottle is refused at the cap. Product id is 0 (placeholder price 49): free in Studio, "coming soon" live.
- Pass storm: now also rains on the ground square under the owner; first storm after a buffer on each owner's own clock; the cloud no longer vanishes after 30 s (puff lifetime covers the whole storm); hidden on the main menu. Renderer takes a palette and exposes `PlayStorm` and `Strike` events.
- Acceptance test (Studio): 400 rolls gave 197 Original / 203 Grey; both looks released and ran a storm; 3 saved bottles restored after stop/start with real DataStores; console clean.
- Approved: "approved" (2026-12-06), scope chosen as "Everything in Studio" (streaming plus all other unsaved work). Each file matches Studio by byte length and checksum. Not verified: a real phone, two players at once.
- Previous version preserved in `ARCHIVE/ThunderCloud_V1/`.

## ThunderCloud_V1 — 2026-12-05 (archived)
- First approved version: the Thunder Cloud game pass (server gate, client effect, settings) and the `ThunderCloud` entry in `Shared.Monetization`.
- Look from the owner's concept sheet: blue particle cloud, branching white-core bolts with blue halos, crackling arcs, sparks, 0.2 s charge glow, idle float. Timing from the SVFX recipe `thunder-cloud-with-new-sound`.
- Owner requests: "how can it be scripted that it only works when bought in the robux shop", "make the cloud more like this use svfx". Approved: "approved" (2026-12-05).
- Open: pass id 0 (locked live), sound not uploaded, GameUI shop card not saved (GameUI still V5).
