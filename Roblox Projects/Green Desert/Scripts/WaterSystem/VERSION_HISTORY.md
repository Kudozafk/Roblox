# WaterSystem — Version History

## WaterSystem_V27 — 2027-01-02 (CURRENT)
- Friends start fresh too: every world has an id, and a guest's progress in it is their own (`guestRuns[<world id>]`, the 40 played last). First visit is a new game with the intro; coming back continues it. This replaces "a guest plays with their own last slot" of V26.
- Worlds from before this keep the progress their guests had.
- `SaveFormat` (new): what a save looks like, used by PlayerData and the lobby.
- A desert loads no save for a player the lobby did not send (`Lobby.Party.refused`, PreLobby_V8). `GameMode.lobbyId` marks reserved lobby servers.
- Touch: one POUR / FIRE / CAST button for all tools (TouchButtons_V1). CAST counts the cooldown down. A second finger no longer ends a held charge. The aim passes see-through parts.
- Tested in Studio (saves in memory only): own old and new slots, a friend's new and old saves, each kept apart; each water tool poured by touch in the simulator. Not tested: a live server, the real DataStore, two players, a real phone.
- Approved: "approve" (2027-01-02, 03:43), to the report that said the mobile, lobby and fresh-save work all wait for it.
- Changed scripts match Studio by checksum.
- Previous version: WaterSystem_V26, kept in `ARCHIVE/WaterSystem_V26/`.

## WaterSystem_V26 — 2027-01-02 (archived)
- Every save slot is a game of its own (`worlds[slot].run`): coins, tools, upgrades, tool water, statistics, areas, codes, achievements and goals, wells and drones, artifacts, scarabs, milestone rewards, the intro and the tutorial step. An unused slot starts as a brand-new player.
- Kept in every slot: packs, boosts, Thunder Clouds, purchase receipts, game passes. The all-time boards add all slots together (`totals`).
- A guest in a friend's desert plays with, and saves to, their own last played slot (`lastSlot`).
- Old saves: every slot that exists keeps the progress the player had. The save as it was is copied once to `preslots_<UserId>`.
- Also saves `stormNext`, the next Thunder Cloud colour (ThunderCloud_V9).
- Needs GameUI_V17 (Tutorial) and PreLobby_V7. After publishing, restart old servers: an old one can still save a slot the old way.
- Tested in Studio with a made-up old save in memory: new slot, back, again, old slot 3, guest, totals, backup. Not tested: a live server, the real DataStore, two players.
- Approved: "approve everything" and "approved" (2027-01-02), to the save slots, the artifact chances sign, the Thunder Cloud turns, the Luck Boost odds and the admin panel.
- Changed scripts match Studio by checksum.
- Previous version: WaterSystem_V25, kept in `ARCHIVE/WaterSystem_V25/`.

## WaterSystem_V25 — 2027-01-02 (archived)
- The Restoration Boost: twice the ground with every splash (`Monetization.widen`). The aim rings show it.
- The save keeps the bought packs (`packs`), also through FreshStartRun.
- Tested in Studio with a brand-new test player and made-up receipts (nothing paid). Not tested: a real purchase, which Studio cannot do. Source: place version 562.
- Approved: "approve" (2027-01-02), to the report on the five new shop items.
- Changed scripts match Studio by length and checksum.
- Previous version: WaterSystem_V24, kept in `ARCHIVE/WaterSystem_V24/`.

## WaterSystem_V24 — 2027-01-01 (archived)
- The staff's thin light streams no longer run far across the desert.
- The "+coins" pop shows what is really paid (milestone bonus, drone share).
- Nothing can be bought or claimed before the save has loaded.
- Late joiners get every restored cell, also while others water. The global counter no longer counts two saves at once twice. `Restore.water` also returns the cells that may be paid.
- Staff: fixed in Studio. The rest: checked by reading, no errors in play tests.
- Approved: "yes should be linked do everything you haveto" (2027-01-01), to the list that asked about the pass icons, the Luck Boost, the unfinished bundles and saving everything to GitHub.
- Changed scripts match Studio by length and checksum.
- Previous version: WaterSystem_V23, kept in `ARCHIVE/WaterSystem_V23/`.

## WaterSystem_V23 — 2027-01-01 (archived)
- The Aqua Exo-Suit is a water tool (`Config.Tools.AquaExoSuit`, `ToolModels`).
- The milestones' rewards count here: infinite water, half the wait, 3x ground, 2x coins.
- Saved with a world: the last milestone it had and how much each guest restored in it; with a player: the seconds left of each reward, and the cloak.
- Things that are rewards are never sold.
- Approved: "approved" (2027-01-01), to the report on the Aqua Exo-Suit with its charged bomb and steady beam, with which the milestone rewards and the Legendary Water Cloak were also waiting.
- Changed scripts match Studio by length and checksum.
- Previous version: WaterSystem_V22, kept in `ARCHIVE/WaterSystem_V22/`.

## WaterSystem_V22 — 2027-01-01 (archived)
- Bug fixed: refilling with empty hands filled every tool. Only the tool in the hand is filled now.
- Heatwave: every tool loses 1 water each 6 seconds (not for Auto Refill owners, not on the title or in the story).
- Goggle upgrades in the shop and the save (up to four tiers).
- Nothing grows under the stone lake bridge (see NoGrowGround_V2).
- Hydro Beam and Water Dash join the water tools (see ToolAbility_V1).
- Approved: "approved everything, if i make the items available for sale does the game need to be published?" (2027-01-01), to the report on the goggles, lighting, sandstorm, heat wave, bridge and shop pop-ups, and the earlier reports still waiting (drone, Hydro Beam and Water Dash; artifact discovery scenes; the dev tool for them).
- Changed scripts match Studio by length and checksum.
- Previous version: WaterSystem_V21, kept in `ARCHIVE/WaterSystem_V21/`.

## WaterSystem_V21 — 2027-01-01 (archived)
- Saved water comes back in full, First Tool is logged, and the save can be started over from the DEV panel. From the release test of 2027-01-01.
- Approved: "this all approved so save to github" (2027-01-01).
- Previous version: WaterSystem_V20, kept in `ARCHIVE/WaterSystem_V20/`.

## WaterSystem_V20 — 2026-12-31
- Watering from the sky view.
- Approved: "approved" (2026-12-31), to the sky view, shared artifacts and scarab bonuses with friends.
- Previous version: WaterSystem_V19, kept in `ARCHIVE/WaterSystem_V19/`.

## WaterSystem_V19 — 2026-12-30
- What the outro needs: "is everything green", the ending's flag per world, and no meadow under the new lake.
- Approved: "approved we'll work more on it tomorrow" (2026-12-30), to the question whether the outro is approved for GitHub.
- Previous version: WaterSystem_V18, kept in `ARCHIVE/WaterSystem_V18/`.

## WaterSystem_V18 — 2026-12-30
- The Thunder Cloud's wait is saved.
- Approved: "approved" (2026-12-30), to the question whether the new Thunder Cloud is approved.
- Previous version: WaterSystem_V17, kept in `ARCHIVE/WaterSystem_V17/`.

## WaterSystem_V17 — 2026-12-30
- The whole system as in Studio, with every approved edit since V16 inside.
- New: infinite water, 2x Water, 2x Gold, desert trees, the 100% signal, steady dual guns.
- Approved: "approve, we'll work on pricing later" (2026-12-30), to the question whether all of this work is approved.
- Previous version: WaterSystem_V16, kept in `ARCHIVE/WaterSystem_V16/`.

## WaterSystem_V16 — 2026-12-09
- Dual Water Guns replace the High-Pressure Blaster (alternating server-decided fire, save migration, two-handed pose); the
  six new Blender tool models wired in (guns, jug, backpack sprayer, bucket, watering can; bottle via ItemsKit); the Magic
  Water Staff as a future Robux item (OASIS AWAKENING effects, idle orb, hold pose, pass-tool giving, orb spin joint).
- Changed 9 scripts, added 3 (DualGunsPose, MagicStaffIdle, MagicStaffFX); the other 26 are unchanged from V15.
- Approved: "approved" (2026-12-07, the six tool models) and "make this for a robux item for the future than approve everything and upload to github" (2026-12-09, the staff and everything else).
- All 38 files match Studio by git blob checksum. Not verified: a real phone, two players at once.
- Previous version preserved in `ARCHIVE/WaterSystem_V15/`.

## WaterSystem_V15 — 2026-12-07 (archived)
- Goals and analytics: trees, refills, tool use, pours, areas, springs, restore coins, tool purchases and codes now report to Progress (Progress_V1) and Analytics (Analytics_V1).
- Changed 10 scripts: Restore, PlayerData, Use, Tools, Areas, Codes, Sources, Shop, Springs, Run. The other 25 are unchanged from V14.
- Approved: "delete a19 and approve it all" (2026-12-07), scope "Everything in Studio". The 10 changed files match Studio by length and checksum. The 25 unchanged files were not re-read from Studio this round.
- Not verified: a real phone, two players at once, the storm, hidden-spring and Ruins goal paths.
- Previous version preserved in `ARCHIVE/WaterSystem_V14/`.

## WaterSystem_V14 — 2026-12-06 (archived)
- Streaming: `Restore` marks every planted bush/tree `Atomic` and stamps `PlantedAt`; `GrowthJuice` pops only plants younger than 3 s, so plants that stream in as a player walks up do not replay the grow animation.
- `PlayerData` now saves and loads the Thunder Cloud bottles (`thunderBottles`, `thunderReceipts`), merges them with any bought while the save loaded, and has `PlayerData.isLoaded(player)`. It requires `ReplicatedStorage.Shared.ThunderBottle` (saved in ThunderCloud_V2).
- Changed 3 scripts; the other 32 are unchanged from V13.
- Approved: "approved" (2026-12-06), scope chosen as "Everything in Studio" (streaming plus all other unsaved work). Each file matches Studio by byte length and checksum. Not verified: a real phone, two players at once.
- Previous version preserved in `ARCHIVE/WaterSystem_V13/`.

## WaterSystem_V13 — 2026-12-06 (archived)
- Universal water impact (one shared layered splash for every tool, five audio layers, quality levels) and growth only
  after the water lands (new `Impact` remote, WaterGrowthBridge); the Blender wildflower meadow (Vegetation, six
  presets, five-beat growth, sway, ambience); and the day's earlier fixes (painted cells, edge-only fill, land
  materials, quiet rebuild on joining, re-measured areas, camel water skin, hidden-spring refill).
- Changed: Config, Decor, Refill, ToolStats, Areas, Restore, Run, ToolModels, Use, GroundDecor, GrowthJuice, ToolEffects,
  WaterClient. New: Vegetation, WaterGrowthBridge, WaterVFX.Modules.WaterEmitterConfig, WaterImpactController,
  WaterAudioController. Unchanged: the other 17 scripts.
- Approved: "approver and work on this" (2026-12-06). Playtests: every tool's Impact arrived after its flight time, one
  per impact id, green-ground updates only after it; pieces alive at peak 32-57 per burst, back to 0 within 6 s; console
  clean. All 35 files match Studio by length and checksum. Not verified: phones, two players at once.
- Previous version preserved in `ARCHIVE/WaterSystem_V12/`.

## WaterSystem_V12 — 2026-12-05 (archived)
- All unsaved water work since V11: Terraformer replaces the Sprinkler (Blender model, blast mode, save migration); balance
  retuned (capacities, costs, prices Blaster 5,000 and Terraformer 12,000, 2 coins per cell); upgrades capped at 3 per
  stat; capacity is always a whole number of shots so the last shot empties the tool (heatwave included); aim footprint
  equals what turns green (`ToolStats.patches`); refill only at water (new Refill and RefillPrompt); areas from the
  zone map with 50% and 100% tiers; hidden springs give coins and capacity; weather changes coins and water cost;
  2x Water pass; one water tool in hand at a time.
- Changed: AreaMap, Config, RealWater, ToolStats, Areas, PlayerData, Restore, Run, Sources, Springs, ToolModels, Use,
  GroundDecor, GrowthJuice, RestorationLook, ToolEffects, WaterClient. New: Refill, RefillPrompt, HalfBottlePickup,
  DesertGreen. Unchanged: GameMode, Decor, WaterFX, Codes, Growth, Leaderboard, Shop, Tagging, Tools.
- Approved: "approved", then "save everything where it belongs" (2026-12-05). Verified: whole-shot capacity for every tool
  at bonus 0-12 and levels 0-3; all 30 files match Studio by git blob SHA-1. Not verified: a tool fired to 0 live,
  real DataStores, phones.
- Previous version preserved in `ARCHIVE/WaterSystem_V11/`.

## WaterSystem_V11 — 2026-11-29 (archived)
- Map v5 support and the day's owner requests: refill from anywhere along the oasis shore (a source with `RefillPoint` attachments gets a prompt at each, the nearest shows); restoration skips the dried canyon, bare rock and the deep lake bed, and walled-in bare patches of up to 100 cells fill in when water lands next to them; the "TOP RESTORERS" board stands at the map's `Map.LeaderboardSpot` with a desert look; every tool's capacity is halved and its restore radius divided by 1.5; tool water looks real (new RealWater module).
- Changed: Config, Restore, Sources, Leaderboard, ToolEffects. New: RealWater, GameMode. Unchanged: the other 19 scripts (V10 content).
- Held back on purpose: the live place's Run, PlayerData, GroundDecor, GrowthJuice, RestorationLook and WaterClient carry the pre-lobby work (save slots, party servers, lobby guard), which was not part of this approval; V11 keeps their V10 content. ToolEffects contains the one-line lobby guard, so GameMode is included (on a live public server it reports "Lobby" and guarded scripts return early).
- Approved: "approved" (2026-11-29, after the map v5 review). Verified: oasis refill from the far shore (a held client prompt filled a tool 0 to 3, only the nearest prompt shown); the 5 changed and 2 new scripts match Studio by length and checksum at save time; the console shows only the Studio DataStore notices. Not re-tested for this save: pocket fill, the capacity and radius change, the RealWater visuals (made earlier the same day).
- Previous version preserved in `ARCHIVE/WaterSystem_V10/`.

## WaterSystem_V10 — 2026-11-28 (archived)
- Water VFX module (WaterFX) used by tools and the villager's staff; claimable area rewards through the new `Claim` remote (saved as pending); bigger zones; no grass or counting in the spring basin and market tent, shore of the pond counts; gaps between restored patches fill in; trees and bushes sit on the ground; new grass sprigs, clovers, leafy plants, mushrooms and four flower kinds; aim ring follows the terrain.
- Changed: Config, Decor, Restore, Growth, Areas, Run, PlayerData, ToolEffects, WaterClient, GrowthJuice. New: WaterFX. Unchanged: the other 13 scripts.
- Approved: "approved" (with GameUI_V5 and DesertVillager_V2). Playtests: gap fill (a row `ssssss` became `sGGGGG`, coins paid); claim flow (ready then claimed, capacity 6 to 8, fake claims refused, survived a simulated rejoin with the in-memory store); tree gap measured -0.3 studs; console clean in two runs. Not verified: the new plants on screen (Studio 3D view went black), real DataStores, phones. All 24 scripts match Studio byte for byte at save time.
- Previous version preserved in `ARCHIVE/WaterSystem_V9/`.

## WaterSystem_V9 — 2026-11-28 (archived)
- Merchant trading: buying and upgrading require being near the Desert Villager (server-checked, 18 studs); codes (GREENDESERT +250, OASIS +100) redeemed once per player and saved; PlayerData test hook made Studio-only; grass, flowers and small plants now built on each screen near its camera instead of on the server (fixes lost grass beyond 2,500 cells, lowers server parts).
- Changed: Config, PlayerData, Restore, Run, Shop, GrowthJuice. New: Codes, Decor, GroundDecor. Unchanged: the other 14 scripts.
- Approved: "approved". Playtests: buy refused far from the villager and accepted near it; upgrades near; GREENDESERT +250 coins, a repeat refused, fake and oversized codes refused, OASIS +100; console clean apart from DataStore notices. Not tested: codes after a real rejoin, real DataStores. All 23 scripts match Studio byte for byte at save time.
- Previous version preserved in `ARCHIVE/WaterSystem_V8/`.

## WaterSystem_V8 — 2026-11-27 (archived)
- Phase 8 (saving and multiplayer): each player's coins, tools, upgrades, tool water and tool in hand, statistics, completed areas (with their reward), found springs and their own restored world are saved and come back on any server; retries, session lock, autosave, shutdown save, versioned data, no overwrite of a save that failed to load; "TOP RESTORERS" board by the spawn; all-time total of restored cells.
- Changed: ToolStats, Areas, Restore, Run, Springs, Tools. New: PlayerData, Leaderboard. Unchanged: the other 12 scripts.
- Approved: "approved". Playtests with the in-memory store (Studio API access off): save, wipe and reload restored 11,480 coins, 4 tools, 2 upgrade levels, 121 cells, 22 pours, 2 springs, the bucket in hand at 12/30; Pond Basin completed with 16 blaster shots and its +2 capacity came back on every tool; board showed "1. Kudoz 121", global total 121; console clean. Real DataStores not tested. All 20 scripts match Studio byte for byte.
- Previous version preserved in `ARCHIVE/WaterSystem_V7/`.

## WaterSystem_V7 — 2026-11-27 (archived)
- Phase 7 (tools and growth): every tool has its own sound, water stream, splash and use animation; new patterns for the bucket (splash), sprayer (mist) and tank (wide); balance retuned so area per second rises with price; the green ripples outward from where water lands; grass, flowers and saplings pop up; plants sparkle on a stage; a soft chime on the player's own restoring.
- Changed: Config, Use, Restore, WaterClient. New: ToolEffects, GrowthJuice. Unchanged: the other 12 scripts.
- Approved: "approve". Playtests: all 7 tools fired on fresh sand: water spent matched (1, 1, 3, 1, 1, 2, 12), every one earned coins, droplets in flight (10 to 28); pouring tools tip forward (measured); 12 of 12 fresh cells grew from small to full, appearing 0.16 to 0.21 s after the shot; no part left shrunk; no measurable frame cost; console clean. All 18 scripts match Studio byte for byte.
- Previous version preserved in `ARCHIVE/WaterSystem_V6/`.

## WaterSystem_V6 — 2026-11-27 (archived)
- Phase 6 (water side): every tool aims at the cursor within its own range (`ToolStats.clampAim`, shared by server and screen); an aim ring shows where the water lands (visible above tall grass); "+N" coin pops where the player's own water restored ground (Effect now sends the pourer's UserId); Reduced effects setting; notices moved to GameUI.
- Changed: Config (ranges), ToolStats (clampAim), Use (aim-clamped targets for every pattern, terrain drop), WaterClient (aim ring, touch aim, coin pops, reduced effects, notice box removed). Unchanged: the other 12 scripts.
- Approved: "approved". Playtests: ring at the clamped 10 studs for the can, on grass and on sand; real held clicks used water; pours on sand paid coins (440 -> 444, 444 -> 461) with 8 coin pops seen; empty tool showed the warning and refill marker; console clean. All 16 scripts match Studio byte for byte.
- Previous version preserved in `ARCHIVE/WaterSystem_V5/`.

## WaterSystem_V5 — 2026-11-27 (archived)
- Phase 4: six new water tools bought with coins (Watering Can, Water Bucket brought back, Water Sprayer, Large Water Tank, High-Pressure Blaster, Wide-Area Sprinkler), stud-style part models, five spray patterns (drop, fan, spray, jet, sprinkler), different capacities.
- Coins: 1 per restored cell. Shop (buy / equip) and per-tool upgrades (Capacity, Power, Speed, levels 0-5); bought tools and upgrades kept through death.
- New scripts: ToolStats, ToolModels, Shop. Changed: Config, Run, Tools, Use, Restore, WaterClient. Unchanged: AreaMap, Growth, Areas, Springs, Sources, Tagging, RestorationLook. Removed: the old WateringUpgrade script.
- Approved: "approve". Playtests: real R key + click bought the can (held correctly); all 6 tools bought (coins down by exactly the prices); every pattern restored ground with coins equal to cells; real T key + clicks upgraded Capacity 30 -> 38 and Speed; all 7 tools survived death with water and upgrades; junk and unaffordable requests rejected; sprinkler lands on the ground; console clean. All 16 scripts match Studio byte for byte.
- Previous version preserved in `ARCHIVE/WaterSystem_V4/`.

## WaterSystem_V4 — 2026-11-27 (archived)
- Phase 3 (without unlockable regions): five named explorable areas (Pond Basin, Lavender Dunes, Birch Hollow, Pine Ridge, Sunflower Meadow) plus the Open Desert, each restoring in its own style (ground material, grass, flowers, trees, decoration; sunflowers are new).
- Area restoration goals (Pond Basin 4%, others 2%, TBD) and completion rewards (+2 water capacity on every water tool for good, server-wide, kept through respawn).
- Hidden springs: one per area, found by walking within 14 studs; then they show, become solid and work as refill points.
- Player restoration statistics (cells restored, pours, water used, plants started, springs found, areas completed).
- Nothing grows inside landmarks, cairns or springs; long notices wrap instead of covering side panels.
- New scripts: AreaMap, Areas, Springs. Changed: Config, Run, Restore, Tools, Use, Sources, WaterClient. Unchanged: Growth, Tagging, RestorationLook.
- Approved: "approve" (after an Opus review-and-fix pass). Playtests: spring discovery and reveal; Lavender Dunes and Pond Basin completed with real pours (137 and 107), reward 6 -> 8 capacity, kept after death; Birch Hollow, Sunflower Meadow, Pine Ridge and Lavender Dunes each restored in their own style; zero restored parts inside any landmark; console clean. All 13 scripts match Studio byte for byte.
- Previous version preserved in `ARCHIVE/WaterSystem_V3/`.

## WaterSystem_V3 — 2026-11-26 (archived)
- Phase 2: the whole map is one restoration zone; water turns bare ground green at once (grass terrain, 3 grass types, flowers, ferns, lavender, bushes, trees), with no growth stages for grass. Bushes and trees sprout as saplings and grow in stages when watered.
- Trees (and the existing palms) now grow over time with no water needed (180 s, TBD).
- Restoration percentage tracking (`DesertGreen`, `RestorationPercent`, per-zone), milestone notices, splash/sparkle effects, RestorationLook colour shift.
- Water HUD (bottom-left card) follows the water tool in hand; the extra bar above the hotbar was removed.
- Bottle restore radius 1.5 studs (15% of the first draft's 10).
- Approved: "approved". Playtests: spawn with the bottle only, pours restored 2 to 4 cells each, 72-pour run reached the 1% milestone, oak sapling grew stage 0 to 4 with water, palms grew with time alone, bottle survives death, console clean. All 10 scripts match Studio byte for byte.
- Previous version preserved in `ARCHIVE/WaterSystem_V2/`.

## WaterSystem_V2 — 2026-11-26 (archived)
- Removed the Water Bucket completely (Config entry and its model builder in Tools).
- The half water bottle is the model and item used in game and at the start; `Config.StartTools` is now empty, so the Watering Can is no longer given at the start (still defined, unused).
- Approved: "approve". Playtest: spawn with only the HalfWaterBottle (3/6), survives death, a pour spends water, no console errors. Config and Tools match Studio byte for byte.
- Previous version preserved in `ARCHIVE/WaterSystem_V1/`.

## WaterSystem_V1 — 2026-11-26 (archived)
- First approved version: water tools (can, bottle, bucket), refill at sources, spray/drop, server-side growth of grass/plants/trees, water consumption, self-tagging (DryShrubs as Plants, Palms as Trees), water bar and notices.
- Approved: "approved". Tested in Studio playtests: spraying, pouring, refill via real prompts, empty/cooldown/range/junk-input checks, growth of all kinds, DesertGreen update, tools surviving death, no console errors.
