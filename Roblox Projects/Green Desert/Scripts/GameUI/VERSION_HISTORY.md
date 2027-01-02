# GameUI — Version History

## GameUI_V18 — 2027-01-02 (CURRENT)
- The coin pill and the water card go back to their phone size after a pop. They stayed at full size, so after the first coins the coin pill lay over the water card.
- Long tool names and big water numbers shrink to fit the water card.
- "Back to the lobby..." closes again with a message when the trip fails.
- Tested in Studio: no overlaps on six phone and tablet sizes; the message. Not tested: a real phone, a real teleport.
- Approved: "approve" (2027-01-02, 03:43), to the report that said the mobile, lobby and fresh-save work all wait for it.
- Changed scripts match Studio by checksum.
- Previous version: GameUI_V17, kept in `ARCHIVE/GameUI_V17/`.

## GameUI_V17 — 2027-01-02 (archived)
- The tutorial belongs to the save slot being played: its step is saved with the slot (WaterSystem_V26), so a new slot has its own tutorial. The old store `Tutorial_V1` is only read for slots from before this.
- Tested in Studio: a new save starts at step 1 and the step is saved with its slot. Not tested: coming back to a half-done tutorial on a new server.
- Approved: "approve everything" and "approved" (2027-01-02), to the save slots, the artifact chances sign, the Thunder Cloud turns, the Luck Boost odds and the admin panel.
- Changed scripts match Studio by checksum.
- Previous version: GameUI_V16, kept in `ARCHIVE/GameUI_V16/`.

## GameUI_V16 — 2027-01-02 (archived)
- Icons for the messages of the new shop items; no sound when a purchase is not for this player.
- Tested in Studio with a brand-new test player and made-up receipts (nothing paid). Not tested: a real purchase, which Studio cannot do. Source: place version 562.
- Approved: "approve" (2027-01-02), to the report on the five new shop items.
- Changed scripts match Studio by length and checksum.
- Previous version: GameUI_V15, kept in `ARCHIVE/GameUI_V15/`.

## GameUI_V15 — 2027-01-01 (archived)
- Top buttons: Progression in the place of Settings. Settings is in the Menu.
- The Menu has the key N (first person locks the mouse), with the letter on the button. Tutorial: X skips it (twice).
- The tutorial's long headlines get smaller instead of being cut off.
- The villager's book no longer opens the upgrade page for pass tools.
- Tested in Studio: keys, skip, headline, computer and phone layout.
- Approved: "yes should be linked do everything you haveto" (2027-01-01), to the list that asked about the pass icons, the Luck Boost, the unfinished bundles and saving everything to GitHub.
- Changed scripts match Studio by length and checksum.
- Previous version: GameUI_V14, kept in `ARCHIVE/GameUI_V14/`.

## GameUI_V14 — 2027-01-01 (archived)
- Settings: new row Graphics with Auto, Performance, Balanced and Ultra, and what runs now or suits the device.
- Reduced effects and Area names share a row, without their description lines, so the panel keeps its height.
- Approved: "approve" (2027-01-01), to the report on the graphics overhaul with the Performance, Balanced and Ultra presets.
- Changed scripts match Studio by length and checksum.
- Previous version: GameUI_V13, kept in `ARCHIVE/GameUI_V13/`.

## GameUI_V13 — 2027-01-01 (archived)
- The merchant's book shows the Water Cloak last: "At 100%".
- The water card says Infinite during the minute of infinite water. Long area names get smaller instead of running out of the panel.
- Player attribute `PanelOpen` while a panel is open: the Aqua Exo-Suit lets the mouse go.
- Approved: "approved" (2027-01-01), to the report on the Aqua Exo-Suit with its charged bomb and steady beam, with which the milestone rewards and the Legendary Water Cloak were also waiting.
- Changed scripts match Studio by length and checksum.
- Previous version: GameUI_V12, kept in `ARCHIVE/GameUI_V12/`.

## GameUI_V12 — 2027-01-01 (archived)
- The merchant's book has an upgrade page for the Scout Goggles (two paths, up to four tiers).
- Settings: a row for the discovery scenes.
- Approved: "approved everything, if i make the items available for sale does the game need to be published?" (2027-01-01), to the report on the goggles, lighting, sandstorm, heat wave, bridge and shop pop-ups, and the earlier reports still waiting (drone, Hydro Beam and Water Dash; artifact discovery scenes; the dev tool for them).
- Changed scripts match Studio by length and checksum.
- Previous version: GameUI_V11, kept in `ARCHIVE/GameUI_V11/`.

## GameUI_V11 — 2027-01-01 (archived)
- The tutorial no longer covers the shop on phones; two shorter notes in Settings. From the release test of 2027-01-01.
- Approved: "this all approved so save to github" (2027-01-01).
- Previous version: GameUI_V10, kept in `ARCHIVE/GameUI_V10/`.

## GameUI_V10 — 2026-12-31
- M, the mini map and the Sky View button; the World Map in a module of its own.
- Approved: "approved" (2026-12-31), to the sky view, shared artifacts and scarab bonuses with friends.
- Previous version: GameUI_V9, kept in `ARCHIVE/GameUI_V9/`.

## GameUI_V9 — 2026-12-30
- The whole HUD as in Studio: new icons, water meter, journal, and the shop in its own module.
- Approved: "approve, we'll work on pricing later" (2026-12-30), to the question whether all of this work is approved.
- Previous version: GameUI_V8, kept in `ARCHIVE/GameUI_V8/`.

## GameUI_V8 — 2026-12-07
- Achievements screen: a four-tab panel (Achievements, Titles, Daily, Journey) from the nav button and the Y key (ProgressPanel, Progress_V1).
- Collection is the only "coming soon" tab.
- Changed 1 script; FirstSteps unchanged.
- Approved: "delete a19 and approve it all" (2026-12-07), scope "Everything in Studio". Matches Studio by length and checksum.
- Not verified: the panel on a phone; unlock flow with two players.
- Previous version preserved in `ARCHIVE/GameUI_V7/`.

## GameUI_V7 — 2026-12-06 (archived)
- Shop: gold shine sweep, card punch, rim pulse, star bursts and a three-note coin chime on purchase.
- Coins roll up over 0.5-1.4 s with ticking sounds; music/volume buttons step by 5%.
- Journal has two tabs, Here (the area you stand in and its progress, the card removed from the HUD) and Journal; rewards loaded from the save on joining only light the badge.
- World map drawn at 120 x 120 (was 64 x 64) and, with streaming, read from the server's ground (`World.MapGround`), falling back to its own reading.
- Title screen: sets `OnTitle`, turns proximity prompts off while it shows.
- `FirstSteps` (kept in this folder) is unchanged.
- Approved: "approved" (2026-12-06), scope chosen as "Everything in Studio" (streaming plus all other unsaved work). Each file matches Studio by byte length and checksum. Not verified: a real phone, two players at once.
- Previous version preserved in `ARCHIVE/GameUI_V6/`.

## GameUI_V6 — 2026-12-05 (archived)
- World map from the terrain, area stages and rewards, weather notices, Music volume, Terraformer and 3-level cap in the
  Shop, LoadingScreen, lobby guard; new FirstSteps card (first goal, arrow to the Villager).
- Approved: "approved", then "save everything where it belongs" (2026-12-05). Both files match Studio by git blob SHA-1. Not verified this save: phones; FirstSteps on a fresh save.
- Previous version preserved in `ARCHIVE/GameUI_V5/`.

## GameUI_V5 — 2026-11-28 (archived)
- Flashy-but-subtle HUD after the reference recordings: coin pop with flying coins, shine sweeps, hover hop and glow, wiggling icons; Restorer's Journal book with claimable area rewards and a "!" badge; glass water drop for the water card; cracked-sand restoration bar that greens as the desert does; quest card hidden; brighter sound EQ (less bass).
- Approved: "approved" (with WaterSystem_V10 and DesertVillager_V2). Playtests: journal opens, claim flow end to end, coin pop and flying coins, desert bar, hover glow, water drop seen in play; console clean. Source matches Studio byte for byte (160,698 bytes). Not verified: the full-water drop texture's moderation result, phones.
- Previous version preserved in `ARCHIVE/GameUI_V4/`.

## GameUI_V4 — 2026-11-28 (archived)
- Tool shop and upgrades moved to the Desert Villager's merchant book (old, semi-damaged book look); Water Tools and Upgrades panels removed; Robux shop rebuilt with prices, outlines, hover icon jump, pop-in animation, sparkles and a codes box at the bottom (purchases still "coming soon").
- Approved: "approved" (with WaterSystem_V9 and DesertVillager_V1). Playtests: book opens from the villager, buys and upgrades near him, closes on walking away; R opens the Robux shop; codes redeemed and refused correctly; console clean. Source matches Studio byte for byte.
- Previous version preserved in `ARCHIVE/GameUI_V3/`.

## GameUI_V3 — 2026-11-27 (archived)
- Phase 8: capacity refresh on the player's own area reward (AreaBonus); "your progress could not load" notice; all-time restored total in Statistics and on the title screen.
- Approved: "approved" (with WaterSystem_V8). Source matches Studio byte for byte.
- Previous version preserved in `ARCHIVE/GameUI_V2/`.

## GameUI_V2 — 2026-11-27 (archived)
- Phase 7: the Water Tools shop names the new patterns (Splash, Mist, Wide spray).
- Approved: "approve". Source matches Studio byte for byte.
- Previous version preserved in `ARCHIVE/GameUI_V1/`.

## GameUI_V1 — 2026-11-27 (archived)
- First save of the complete main HUD script (earlier HUD changes were saved as patches: WaterHudCard_V1, WaterToolsPanels_V1).
- Phase 6: title screen with flyover and a new logo; in-game Menu; Settings; Statistics; World map; Robux shop screen (coming soon); Shop My Tools tab; panel pop-ins, purchase bursts and sounds; coin roll-up and "+N"; water card tool name and low warning; HUD notices that fade; Area Restored popup; mouse freed and other layers hidden while panels are open; panel scale fix for screens other than 1080 px.
- Owner follow-up before approval: coin counter moved under Roblox's top bar with the "+" inside it; four smaller top-right buttons in one row; compact right-side blocks; title logo inspired by the reference, themed for the game; simpler cartoon cactus.
- Approved: "approved". Verified with real clicks and keys: title Play/Settings and return from the Menu; every panel and tab; buying the can (500 -> 440) and a Capacity upgrade (300 -> 284) with notices; M and J keys; Settings switches take effect; empty warning; area popup. Console clean. Source matches Studio byte for byte.
