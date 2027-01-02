# WaterSystem — SPEC (V27, CURRENT)

## Changed in V27 (2027-01-02)
- Friends start fresh too: every world has an id, and a guest's progress in it is their own (`guestRuns[<world id>]`, the 40 played last). First visit is a new game with the intro; coming back continues it. This replaces "a guest plays with their own last slot" of V26.
- Worlds from before this keep the progress their guests had.
- `SaveFormat` (new): what a save looks like, used by PlayerData and the lobby.
- A desert loads no save for a player the lobby did not send (`Lobby.Party.refused`, PreLobby_V8). `GameMode.lobbyId` marks reserved lobby servers.
- Touch: one POUR / FIRE / CAST button for all tools (TouchButtons_V1). CAST counts the cooldown down. A second finger no longer ends a held charge. The aim passes see-through parts.
- Tested in Studio (saves in memory only): own old and new slots, a friend's new and old saves, each kept apart; each water tool poured by touch in the simulator. Not tested: a live server, the real DataStore, two players, a real phone.

**Files changed (exact Studio source):** `ReplicatedStorage.Shared.GameMode`, `ServerScriptService.Water.PlayerData`, `StarterPlayer.StarterPlayerScripts.Features.WaterClient`.
**Files added:** `ServerScriptService.Water.SaveFormat`.

## Changed in V26 (2027-01-02)
- Every save slot is a game of its own (`worlds[slot].run`): coins, tools, upgrades, tool water, statistics, areas, codes, achievements and goals, wells and drones, artifacts, scarabs, milestone rewards, the intro and the tutorial step. An unused slot starts as a brand-new player.
- Kept in every slot: packs, boosts, Thunder Clouds, purchase receipts, game passes. The all-time boards add all slots together (`totals`).
- A guest in a friend's desert plays with, and saves to, their own last played slot (`lastSlot`).
- Old saves: every slot that exists keeps the progress the player had. The save as it was is copied once to `preslots_<UserId>`.
- Also saves `stormNext`, the next Thunder Cloud colour (ThunderCloud_V9).
- Needs GameUI_V17 (Tutorial) and PreLobby_V7. After publishing, restart old servers: an old one can still save a slot the old way.
- Tested in Studio with a made-up old save in memory: new slot, back, again, old slot 3, guest, totals, backup. Not tested: a live server, the real DataStore, two players.

**Files changed (exact Studio source):** `ServerScriptService.Water.PlayerData`.

## Changed in V25 (2027-01-02)
- The Restoration Boost: twice the ground with every splash (`Monetization.widen`). The aim rings show it.
- The save keeps the bought packs (`packs`), also through FreshStartRun.
- Tested in Studio with a brand-new test player and made-up receipts (nothing paid). Not tested: a real purchase, which Studio cannot do. Source: place version 562.

## Changed in V24 (2027-01-01)
- The staff's thin light streams no longer run far across the desert.
- The "+coins" pop shows what is really paid (milestone bonus, drone share).
- Nothing can be bought or claimed before the save has loaded.
- Late joiners get every restored cell, also while others water. The global counter no longer counts two saves at once twice. `Restore.water` also returns the cells that may be paid.
- Staff: fixed in Studio. The rest: checked by reading, no errors in play tests.

## Changed in V23 (2027-01-01)
- The Aqua Exo-Suit is a water tool (`Config.Tools.AquaExoSuit`, `ToolModels`).
- The milestones' rewards count here: infinite water, half the wait, 3x ground, 2x coins.
- Saved with a world: the last milestone it had and how much each guest restored in it; with a player: the seconds left of each reward, and the cloak.
- Things that are rewards are never sold.

## Changed in V22 (2027-01-01)
- Bug fixed: refilling with empty hands filled every tool. Only the tool in the hand is filled now.
- Heatwave: every tool loses 1 water each 6 seconds (not for Auto Refill owners, not on the title or in the story).
- Goggle upgrades in the shop and the save (up to four tiers).
- Nothing grows under the stone lake bridge (see NoGrowGround_V2).
- Hydro Beam and Water Dash join the water tools (see ToolAbility_V1).

## Changed in V21 (2027-01-01)
From the release test:
- `Water.PlayerData`: the saved water is put back after the area bonuses, so bigger tanks come back full instead of cut off. `Water.Areas` lends it `refreshBonus`.
- `Water.Shop`: the "First Tool" analytics step is logged now; the free bottle used to count as a bought tool.
- `Water.PlayerData.freshStart(player)` for the DEV panel's FreshStartRun (DevPanel_V5).

Tested in Studio: 24 of 24 water kept after joining again with a bonus of 8; First Tool logged once.

**Files changed (exact Studio source):** `ServerScriptService.Water.Areas`, `ServerScriptService.Water.Shop`, `ServerScriptService.Water.PlayerData`.

## Changed in V20 (2026-12-31)
- `WaterClient`: in the sky view the cursor aims from any height; a touch screen waters the way the player faces.
- `MagicStaffFX`, `WaterImpactController`: effects near the player still play while the camera is high up (`Shared.SkyView.Eye`).

**Files changed (exact Studio source):** `ReplicatedStorage.WaterVFX.Modules.MagicStaffFX`, `ReplicatedStorage.WaterVFX.Modules.WaterImpactController`, `StarterPlayer.StarterPlayerScripts.Features.WaterClient`.

## Changed in V19 (2026-12-30)
For the outro (OutroCutscene_V1):
- `Water.Areas`: `allFull()` says whether every land is 100% green, `onAllFull(hook)` tells when the last one gets there.
- `Water.PlayerData`: each world keeps whether its ending was seen (`worlds[slot].outro`, attribute `OutroSeen`); `ownsWorld(player)`.
- `Water.Restore`: `bareLand(x0, x1, z0, z1)` lists land that is still bare (DEV replay).
- `Features.GroundDecor`: nothing grows under the canyon's river and lake once they run; the film can say where the meadow must stand and keep small glades free.

`GroundDecor` needs `Shared.Outro.OutroLake` (OutroCutscene_V1).

**Files changed (exact Studio source):** `ServerScriptService.Water.Areas`, `ServerScriptService.Water.PlayerData`, `ServerScriptService.Water.Restore`, `StarterPlayer.StarterPlayerScripts.Features.GroundDecor`.

## Changed in V18 (2026-12-30)
- `Water.PlayerData` saves when the next Thunder Cloud can be used (`stormReadyAt`). Nothing else changed.

**Files changed (exact Studio source):** `ServerScriptService.Water.PlayerData`.

## Changed in V17 (2026-12-30)
**The whole system as it is in Studio on 2026-12-30.** The newest whole copy here was V16 (2026-12-09); the approved edits since then were saved as notes with other assets (`EDITS_TO_GAME_SCRIPTS.md` of NoGrowGround, PlayTestFixes, GamepadMenus, ScarabPets, CamelRide, ToolBalance and others). They are all inside these files now.

New since the last approval:
- **Auto Refill** (`Tools`, `Sources`): the tools of a pass owner are full again the moment they spend water. It rests during a refill step of the tutorial, and each tankful counts as one refill for the goals.
- **2x Water** (`ToolStats`) and **2x Gold** (`Areas`, `Springs`) boosts; boosts are saved (`PlayerData`).
- The jetpack is a pass tool (`Config`, `ToolStats`).
- **Desert trees and bushes** (`Decor`, `Restore`): DesertTrees_V1.
- **100% of an area** tells every screen (`Areas`): AreaCelebration_V1.
- **Dual Water Guns** no longer stutter while standing still (`DualGunsPose`).

`Features.MagicStaffIdle` is no longer in the game (MagicWaterStaff replaced it) and is left out. `Water.SecretGround`, which `Water` uses, is saved here for the first time.

**Files changed (exact Studio source):** `ReplicatedStorage.Shared.Water.Config`, `ReplicatedStorage.Shared.Water.Decor`, `ReplicatedStorage.Shared.Water.Refill`, `ReplicatedStorage.Shared.Water.ToolStats`, `ReplicatedStorage.WaterVFX.Modules.WaterEmitterConfig`, `ServerScriptService.Water.Areas`, `ServerScriptService.Water.PlayerData`, `ServerScriptService.Water.Restore`, `ServerScriptService.Water.Run`, `ServerScriptService.Water.Shop`, `ServerScriptService.Water.Sources`, `ServerScriptService.Water.Springs`, `ServerScriptService.Water.ToolModels`, `ServerScriptService.Water.Tools`, `ServerScriptService.Water.Use`, `StarterPlayer.StarterPlayerScripts.Features.DualGunsPose`, `StarterPlayer.StarterPlayerScripts.Features.GroundDecor`, `StarterPlayer.StarterPlayerScripts.Features.RefillPrompt`, `StarterPlayer.StarterPlayerScripts.Features.ToolEffects`, `StarterPlayer.StarterPlayerScripts.Features.WaterClient`.
**Files added:** `ServerScriptService.Water.SecretGround`.
**Files removed:** `StarterPlayer.StarterPlayerScripts.Features.MagicStaffIdle.luau`.

## What changed in V16 (2026-12-09)
New tool models in game and the Magic Water Staff (future Robux item).
- **Dual Water Guns** replace the High-Pressure Blaster (Shop slot, price 5,000; saves that own the Blaster get the guns with its
  upgrades and water, `PlayerData.migrate`). Mode `dual`: left, right, left, right while held, the server picks the gun
  (`Use`, tool attribute DualNext); one shared reserve; `ToolStats.patches` lands each shot spread/2 to its gun's side;
  `WaterClient` one firing loop per tool and a FIRE button on touch; `ToolEffects` per-gun burst, sound and kick;
  `WaterEmitterConfig` profile DualGun. New `Features.DualGunsPose` mirrors the right arm for two-handed tools.
- **New Blender models** used by `ToolModels`: Dual Water Guns, the 5-gallon jug (Large Water Tank, held with both arms,
  ToolEffects `jug`), backpack Water Sprayer (tank worn on the back by `Tools.rigBackpack`, hose beam), galvanized Water Bucket,
  galvanized Watering Can (the Half Cut Water Bottle model is the Items kit's). Every builder reads its model's markers and
  keeps a part-built stand-in; one failing builder never stops the others (pcall).
- **Magic Water Staff** (Config `MagicWaterStaff`, mode `oasis`, pass `MagicStaff`): `Tools` gives pass tools to their owners
  and joins a part with attribute SpinAbout by a Motor6D `OrbSpin`; `Use` casts from the orb; `WaterEmitterConfig` profile
  Staff with `hold` (flightTime adds it); new `WaterVFX.Modules.MagicStaffFX` (OASIS AWAKENING) and `Features.MagicStaffIdle`
  (orb alive, hold pose); `ToolEffects` stream `oasis` and the staff's Impact (wave and bloom). Details: Models/MagicWaterStaff.
- Changed from V15 (9 files): Tools, Use, PlayerData, ToolModels, Config, ToolStats, WaterClient, ToolEffects,
  WaterEmitterConfig. New (3): Features.DualGunsPose, Features.MagicStaffIdle, WaterVFX.Modules.MagicStaffFX. The other 26 are
  unchanged from V15. Folder `WaterSystem_V25/` holds all 38 files.
- **Dependencies:** `Shared.Monetization` (Monetization_V2, pass MagicStaff); the models in `ReplicatedStorage.Assets.Models`
  (Models/DualWaterGuns, WaterJug, WaterSprayer, WaterBucket, WateringCan, MagicWaterStaff, each V1).
- Verified (Studio, 2026-12-07 and 2026-12-09): all 38 files match Studio byte for byte (git blob checksums computed in
  Studio); play tests listed in each model's SPEC; console clean apart from UI size notices.
- Not verified: a real phone, two players at once; balance numbers are still TBD (concept-board stats not applied).

## What changed in V15 (2026-12-07)
Changed from V14 (10 files): `Restore`, `PlayerData`, `Use`, `Tools`, `Areas`, `Codes`, `Sources`, `Shop`, `Springs`, `Run`. They now report to Progress (goals, achievements, titles) and Analytics (events and economy).
**Dependencies added:** `ServerScriptService.Water.Progress` and `ReplicatedStorage.Shared.ProgressDefs` (Progress_V1); `ServerScriptService.Analytics` (Analytics_V1). `PlayerData` still requires `ReplicatedStorage.Shared.ThunderBottle` (ThunderCloud_V3, module unchanged).
Folder `WaterSystem_V15/` holds all 35 files: the 10 above are exact Studio source; the other 25 are the V14 copies, unchanged.
Verified (2026-12-07, Studio): the 10 changed files match Studio by length and checksum. The 25 unchanged files were not re-read from Studio this round.
Not verified: a real phone, two players at once, the storm, hidden-spring and Ruins goal paths (see Progress_V1).

## What changed in V14 (2026-12-06)
Changed from V13: `Restore` (Atomic + `PlantedAt` on plants), `GrowthJuice` (no pop for streamed-in plants), `PlayerData` (Thunder bottle inventory and receipts saved with the player; `isLoaded`). **Dependency:** `PlayerData` requires `ReplicatedStorage.Shared.ThunderBottle` (ThunderCloud_V2).

## Changes from V12 (new in V13)
Saved on the owner's "approved" (2026-12-06), after the meadow and water-impact report. Like V12 it brings in all the
water work done in Studio since the last save, which includes the day's earlier water fixes.

**Water impact system (new: WaterEmitterConfig, WaterImpactController, WaterAudioController, WaterGrowthBridge;
changed: Use, Run, ToolEffects, WaterClient)** (owner brief "Universal Water VFX & SFX System")
- One shared ground impact for every tool, in five time-based layers: a clear Glass splash crown (Blender mesh) with
  tendrils and droplets, an outward ring and skim spray, mixed droplets, a damp patch that lingers and dries (nearby
  hits refresh it instead of stacking), ripples, settling drops and glints.
- Tool to profile: Bottle -> Bottle, Bucket and CamelWater (x1.35) -> Bucket, Sprayer -> Sprayer, WateringCan -> Jug,
  WaterBlaster -> WaterGun, WaterTank -> Sprinkler, Terraformer -> Blast. All numbers live in `WaterEmitterConfig`.
- **Growth only after contact:** `Use` works out each landing spot and flight time (`WaterEmitterConfig.flightTime`) and
  sends `Effect` at once (with the flight time and an impact id); `WaterGrowthBridge` waters the ground once when the
  flight time is up and then fires the new remote `WaterEvents.Impact` (spot, cells, UserId, tool id, impact id).
  Coins (WaterClient), the green ring and the growth sound (ToolEffects) follow `Impact`. `Use.handle` no longer returns
  the restored count.
- Five audio layers (emission, travel, impact light/medium/heavy, settle, growth), spatial, no back-to-back repeats,
  pitch jitter, cooldowns and ducking while a tool is held. All 25 sound ids were loaded in Studio.
- Quality LOW / MEDIUM / HIGH (ReducedEffects, device, graphics level; player attribute `WaterQuality` overrides);
  splash meshes are pooled and capped (maxImpacts 4/8/14, maxParts 24/45/70); side splashes are light.
- Assets (outside this folder): `ReplicatedStorage.WaterVFX` holds SplashAssets (Splash_Small/Medium/Large/Wide/Narrow,
  Tendril_A/B), DropletAssets, RippleAssets from model asset 110236161695482; textures WetPatch (image 71090478860094)
  and RippleRing (image 122404973703891). Source: `Roblox Projects/WaterImpactProject/WaterImpact.blend` on the owner's PC.

**Wildflower meadow (new: Vegetation; changed: Decor, GroundDecor, GrowthJuice)** (owner brief "Advanced grass &
wildflower growth")
- Six presets of Blender grass, flowers and leaves (8 grass, 8 flowers, 4 leaves, 12 baked patches) chosen per cell by
  smooth noise and the area's style; growth in five beats with shared bursts, particles, sounds, a breeze sway and an
  ambient loop. Decor builds the old part grass until `ReplicatedStorage.VegetationLibrary` (model asset
  100456013020054) is present. Phones and tablets use the reduced decor radius.
- Source: `Roblox Projects/GrassGrowthProject/GrassGrowthProject.blend` on the owner's PC.

**Earlier fixes from the same day (Restore, Areas, Config, ToolStats, ToolModels, Refill, WaterClient)**
- Restore: every desert material in a cell's top voxels is painted (no sand strips left in watered ground); the
  fill only closes thin gaps and small pockets right at the water's edge (FILL_REACH 2, FILL_EDGE 1, POCKET_MAX 20,
  CROWD_MIN 6); sandstone, canyon ground and mud are land where flat; the ruins' Slate is land with no grass under
  their walls; rebuilding a saved world on joining is quiet (no milestone notices).
- Areas: quiet stage completion on joining (no repeated accomplishments, no extra StatAreas).
- Config: area borders re-measured (Kingdom 55.3%, Basin 25.0%, Ruins 19.8%); bottle restore 1.2; can spacing 6.5;
  Camel Water Skin (Robux pass, ride only). ToolStats: can circles side by side; pass items never upgraded or sold.
  ToolModels: Camel Water Skin model. Refill: found hidden springs refill. WaterClient: aim through see-through parts.

Not part of this version: the GameUI join-notice fix (its own asset, still unsaved).

## Earlier: changes from V11 (V12)
Saved on the owner's "approved" / "save everything where it belongs" (2026-12-05). It brings in all the water work done
in Studio since V11 (2026-11-30 and 2026-12-05), which had not been saved before.

**Tools and balance (Config, ToolStats, Use, ToolModels, ToolEffects, PlayerData)**
| Tool | Capacity | Water per shot | Price |
|---|---|---|---|
| Water Bottle | 6 | 1 | start tool |
| Watering Can | 15 (14 usable, see below) | 2 | 60 |
| Water Bucket | 15 | 3 | 180 |
| Water Sprayer | 20 | 1 | 450 |
| Large Water Tank | 48 | 2 | 1,100 |
| High-Pressure Blaster | 30 (28 usable) | 4 | 5,000 |
| Terraformer | 30 | 5 | 12,000 |
- **Terraformer replaces the Wide-Area Sprinkler** (same Shop slot, order 7). Mode `blast`: a glowing water orb flies to
  the aimed spot and turns a wide patch green. Model: `ReplicatedStorage.Assets.Models.Terraformer` (Blender mesh,
  see `Models/Terraformer`); stand-in parts if the model is missing. Old saves: `Owns_Sprinkler`, `Up_Sprinkler_*`,
  its water and "Sprinkler" in hand all move to Terraformer (`PlayerData.migrate`). The sprinkler code is gone.
- **Whole shots only:** `ToolStats.capacity` (and `valueAt`) round the capacity down to a multiple of the tool's water
  cost (at least one shot), after area bonus, upgrades and the 2x Water pass. A shot never costs more than the water
  left (`Use`), so during a heatwave the last shot also empties the tool to 0.
- **Upgrades capped at 3 levels** per stat (`Config.Upgrades.MaxLevel = 3`; owner: "all tools will be capped at 3
  upgrades per section"). Capacity +25%, Power +15%, Speed -8% per level.
- **Coins:** 2 per restored cell (`Economy.CoinsPerCell`); Sandstorm pays x2; Heatwave makes each shot cost 1.5x
  (rounded up, never more than the tool holds).
- **Aim footprint = what turns green:** `ToolStats.patches` gives the fixed patch layout of each mode (no random scatter);
  the server waters exactly those and WaterClient draws them. `ToolStats.cells` counts the 4x4 cells they cover.
- **2x Water Capacity game pass** doubles capacity (`Shared.Monetization`, see the Monetization asset).
- One water tool in hand at a time (`Use`, review fix); the screen sends its own feet position, used when within 4 studs.
- WaterClient: quick "+cells" popup and a short sound on each pour; ToolEffects: Terraformer blast look, grass growth sounds.

**Areas and rewards (Config, AreaMap, Areas, Springs, Restore)**
- Areas follow the owner's zone map: The Kingdom of Solara, The Ruins of Solara, The SunScar Basin (goal 1.5%,
  +1 capacity each), each with two more tiers: 50% (+1 capacity, 2,500 coins) and 100% (+1 capacity, 10,000 coins).
- Hidden springs are a reward: 150 coins and +1 capacity each (spring bonus capped at 8).

**Refill (new Refill, RefillPrompt; Sources)**
- Refill only in or near water (any terrain water, the ponds above the falls, plunge pools, or a WaterSource part),
  not through the ground or walls. One "Refill" prompt follows the player at water while a tool is not full; the
  server checks the same rule (`Shared.Water.Refill`, remote `WaterEvents.Refill`).

**Also in this save (scripts that existed but were never saved)**
- `ServerScriptService.DesertGreen` (Script): starts the Workspace attribute DesertGreen at 0.
- `StarterPlayer.StarterPlayerScripts.Features.HalfBottlePickup` (LocalScript): sound for picking up the half bottle.

**Not in this save:** `ServerScriptService.DevPanel` (test tool, to be deleted before release).

## Dependencies
- `Shared.Monetization` (Monetization_V1; also in ThunderCloud_V1), `Shared.World.WorldConfig` (WorldAtmosphere_V3;
  weather), `ReplicatedStorage.Assets.Models.Terraformer` (Terraformer_V1), GameUI_V6 (Shop, Upgrades, journal).

## Verified / not verified (2026-12-05)
- Verified in Studio: capacity is a whole number of shots for every tool, area bonus 0-12, Capacity level 0-3 (0 failures);
  Terraformer bought, upgraded and fired (3 shots) earlier the same day; payout and prices measured on bare sand.
- Not verified: firing a tool all the way to 0 in a live play test, real DataStores, phones.

---
## Detail carried over from the V11 SPEC
Still accurate except where the changes above say otherwise (for example the Sprinkler and the area list).


Roadmap Phase 1 (water tools and growth), Phase 2 (restoration), Phase 3 (areas, without unlockable regions) and
Phase 4 (water tools and upgrades) the water side of Phase 6 (aiming, coin pops) and the tool and growth side of Phase 7 (each tool unique, splashes, growth animations) and Phase 8 (saving, leaderboard, all-time total). Native Luau source of every script in `WaterSystem_V11/`; each file name is its Studio path.

## Scripts and where they go in Studio
| File | Studio location | Type |
|---|---|---|
| ReplicatedStorage.Shared.Water.Config.luau | `ReplicatedStorage.Shared.Water.Config` | ModuleScript |
| ReplicatedStorage.Shared.Water.WaterFX.luau | `ReplicatedStorage.Shared.Water.WaterFX` | ModuleScript (new in V10) |
| ReplicatedStorage.Shared.Water.RealWater.luau | `ReplicatedStorage.Shared.Water.RealWater` | ModuleScript (new in V11) |
| ReplicatedStorage.Shared.GameMode.luau | `ReplicatedStorage.Shared.GameMode` | ModuleScript (new in V11) |
| ReplicatedStorage.Shared.Water.AreaMap.luau | `ReplicatedStorage.Shared.Water.AreaMap` | ModuleScript |
| ReplicatedStorage.Shared.Water.ToolStats.luau | `ReplicatedStorage.Shared.Water.ToolStats` | ModuleScript |
| ServerScriptService.Water.Run.luau | `ServerScriptService.Water.Run` | Script |
| ServerScriptService.Water.Growth.luau | `ServerScriptService.Water.Growth` | ModuleScript |
| ServerScriptService.Water.Restore.luau | `ServerScriptService.Water.Restore` | ModuleScript |
| ServerScriptService.Water.Areas.luau | `ServerScriptService.Water.Areas` | ModuleScript |
| ServerScriptService.Water.Springs.luau | `ServerScriptService.Water.Springs` | ModuleScript |
| ServerScriptService.Water.Tools.luau | `ServerScriptService.Water.Tools` | ModuleScript |
| ServerScriptService.Water.ToolModels.luau | `ServerScriptService.Water.ToolModels` | ModuleScript |
| ServerScriptService.Water.Use.luau | `ServerScriptService.Water.Use` | ModuleScript |
| ServerScriptService.Water.Shop.luau | `ServerScriptService.Water.Shop` | ModuleScript |
| ServerScriptService.Water.Sources.luau | `ServerScriptService.Water.Sources` | ModuleScript |
| ServerScriptService.Water.Tagging.luau | `ServerScriptService.Water.Tagging` | ModuleScript |
| ServerScriptService.Water.PlayerData.luau | `ServerScriptService.Water.PlayerData` | ModuleScript (new in V8) |
| ServerScriptService.Water.Leaderboard.luau | `ServerScriptService.Water.Leaderboard` | ModuleScript (new in V8) |
| StarterPlayer.StarterPlayerScripts.Features.WaterClient.luau | `StarterPlayer.StarterPlayerScripts.Features.WaterClient` | LocalScript |
| StarterPlayer.StarterPlayerScripts.Features.RestorationLook.luau | `StarterPlayer.StarterPlayerScripts.Features.RestorationLook` | LocalScript |
| StarterPlayer.StarterPlayerScripts.Features.ToolEffects.luau | `StarterPlayer.StarterPlayerScripts.Features.ToolEffects` | LocalScript (new in V7) |
| StarterPlayer.StarterPlayerScripts.Features.GrowthJuice.luau | `StarterPlayer.StarterPlayerScripts.Features.GrowthJuice` | LocalScript (new in V7) |
| ServerScriptService.Water.Codes.luau | `ServerScriptService.Water.Codes` | ModuleScript (new in V9) |
| ReplicatedStorage.Shared.Water.Decor.luau | `ReplicatedStorage.Shared.Water.Decor` | ModuleScript (new in V9) |
| StarterPlayer.StarterPlayerScripts.Features.GroundDecor.luau | `StarterPlayer.StarterPlayerScripts.Features.GroundDecor` | LocalScript (new in V9) |

`ServerScriptService.Water` is a Folder. Run creates `ReplicatedStorage.WaterEvents` (remotes `Use`, `Feedback`, `Effect`, `Shop`, `Cells`, `Claim`, and the RemoteFunction `Code`), the tool templates `ReplicatedStorage.WaterToolModels`, through Restore the runtime folder `Workspace.Restored`, and through Leaderboard the board model `Workspace.RestorersBoard`.

## Water tools (Phase 4, rebalanced in V7; every number TBD, tune in Config)
| Tool | Pattern (`mode`) | Capacity | Water per use | Restore radius | Cooldown | Range | Price |
|---|---|---|---|---|---|---|---|
| Water Bottle (start, Items-kit HalfWaterBottle) | drop: one puddle | 6 | 1 | 1.6 | 0.6 | 8 | — |
| Watering Can | fan: 3 patches, 24° apart | 15 | 1 | 1.5 each | 0.55 | 10 | 60 |
| Water Bucket | splash: big patch and 5 smaller around it | 24 | 3 | 4.2 (+5 x 1.6) | 1.3 | 9 | 180 |
| Water Sprayer | mist: a patch and 2 smaller scattered within 2.5 studs | 40 | 1 | 1.6 (+2 x 1.1) | 0.22 | 26 | 450 |
| Large Water Tank | wide: 3 patches side by side, 4.2 apart | 150 | 1 | 2.4 each | 0.35 | 20 | 1,100 |
| High-Pressure Blaster | jet: a patch every 3 studs along the line | 60 | 2 | 1.8 each | 0.45 | 40 | 2,600 |
| Wide-Area Sprinkler | sprinkler: set down; 6 pulses 1.4 s apart widening to 16 studs; one at a time | 30 | 12 | up to 16 | 9 | 12 | 6,000 |

Area restored per second (radius² units) rises with price: bottle ~4, can ~12, bucket ~23, sprayer ~35, tank ~49, blaster up to ~86 at full range, sprinkler ~28 on its own while another tool is used.

- **Models:** stud-style part models built by `ToolModels` (templates face -Z, up +Y, handle at the origin; grip measured: identity). A placed sprinkler is the template at twice the size, set on the ground, its arm turning each pulse.
- **Coins:** restoring ground pays `Config.Economy.CoinsPerCell` (1) coin per 4x4 cell to the player who restored it (player attribute `Coins`, shown by the HUD's coin counter).
- **Shop** (server module; HUD panels in GameUI_V1): `WaterEvents.Shop` ("buy" / "equip" / "upgrade"). Bought tools: player attribute `Owns_<toolId>`, kept through death with their water. Rate limit 0.2 s; every request checked.
- **Upgrades:** per tool, `Capacity` (+25% per level), `Power` (+15% patch radius), `Speed` (-8% cooldown, at most to 50%), levels 0-5 (`Up_<toolId>_<stat>`). Cost = (price or 40) x 0.4 x 1.6^level, at least 15. `ToolStats` computes every value for the server and the screen alike.
- **Effects:** jet shots draw a droplet stream and an end ring; sprinkler pulses throw drops out to the circle with rings; notices for bought, upgraded, not enough coins, top level, sprinkler still running.
- Replaced: the old `ServerScriptService.WateringUpgrade` (one unused watering-can level), removed; its source is kept in WaterToolsPanels_V1.

## V11 changes (new in V11)
- **Sources**: a source with `RefillPoint` attachments gets one ProximityPrompt per attachment (Exclusivity OnePerButton, so only the nearest shows), all wired to `Sources.refill`. The oasis uses it: 242 points round its shore, so players can refill anywhere along it.
- **Restore**: a `NOT_LAND` table (Water, Grass, LeafyGrass, Rock, Sandstone, Slate, Basalt, Ground, Salt, Limestone, Mud) decides which ground can be restored, so the dried canyon, the mountains, the ridges and the deep lake bed stay dry. `fillPockets` turns a walled-in bare patch of at most `POCKET_MAX` (100) cells green when water lands next to it; `FILL_REACH` 2 -> 3.
- **Leaderboard**: stands at `workspace.Map.LeaderboardSpot` (facing along its LookVector) when the map has one, otherwise by the spawn as before; desert look (Sandstone base and header, Metal frame, Wood panels, no studs).
- **Config**: every tool's capacity halved and its restore radius divided by 1.5 (2026-11-29, owner).
- **ToolEffects + RealWater** (new module): tool water drawn as real-looking water (droplet streaks on ballistic arcs, a water rope, spray, mist, a splash crown, flung droplets, a foam ripple and wet sand); a little water drips from a tool when it is taken in hand.
- **GameMode** (new): says whether this server is "Lobby" or "Desert". In Studio it is "Desert" unless the Workspace attribute StudioMode is "Lobby"; on a live server it is "Desert" only for a reserved party server made by the lobby, otherwise "Lobby". ToolEffects (and CamelRide_V1, RefillIndicator_V2) start with the one-line guard `if GameMode.isLobby() then return end`.
- The other 19 scripts keep their V10 content. The live place also has newer Run, PlayerData, GroundDecor, GrowthJuice, RestorationLook and WaterClient (the pre-lobby work: save slots, party servers, lobby guard); they are not part of V11.

## V10 changes (from V10)
- **Water VFX (new WaterFX, ToolEffects, VillagerLife):** `WaterFX` module with seven uploaded textures (Ribbon 117829316333288, Swirl 75547067072231, Ring 86931219471895, Blob 98694348697830, Droplet 99101404166016, Bubble 83367825234119, Sparkle 118483406354703; sources in `VFX/WaterTextures`). `aura` (flowing ribbons, swirls, bubbles, drips, glints round a part: used for the villager's staff orb), `flourish` (spiral when a water tool is equipped), `swirlBurst` (at the nozzle) and `splash` (ring, blobs, drips, bubbles where water lands). ToolEffects uses them (splash, nozzle swirl at most every 0.15 s per player, equip flourish within 80 studs) and raises the pitch of bucket, tank and sprinkler sounds. All off with ReducedEffects.
- **Claimable area rewards (Areas, Run, PlayerData):** a finished area is "ready" until the player claims it in the Restorer's Journal (new remote `WaterEvents.Claim`, 0.5 s cooldown, id length checked, server-side state "ready"/"claimed"). Only claimed areas count for `AreaBonus` (+2 capacity each). The save gains `pending` (waiting rewards); older saves' `areas` load as claimed.
- **Bigger zones, no grass where it does not belong (Config, Restore):** Pond Basin radius 185, the other four 235; goals 1.5% each. `Restore.NoGrow` (the hidden-spring basin ellipse and the market tent box) stays bare and does not count; the main pond is not excluded, its shore (`ShoreReach` 2.2 studs) turns green and counts but grows no decor. Upright models use their yaw footprint, lying models their world-axis reach.
- **No sand gaps (Restore):** after water lands, bare cells closed in by green on both sides within 2 cells (rows, columns, diagonals; up to 3 passes; map's starting grass counts as green) are restored too, and count and pay like any restored cell.
- **Trees and bushes stand on the ground (Restore, Growth, GrowthJuice):** planted at the ground under their own spot minus 0.35 studs; Growth measures their bounding box on world axes; GrowthJuice grows saplings from their base. Measured gap fell from about 1.5 studs to -0.3.
- **New plants (Decor, Config):** the dark crossed planks are gone. Grass sprigs (3 to 4 slim blades, five greens), clovers (with a tiny bloom sometimes), broad-leaf rosettes, rare mushrooms, and four flower kinds (daisy, tulip, bell cluster, poppy); FlowerColors gained blue and coral.
- **Aim ring (WaterClient):** its rim is 24 segments each placed on the terrain; the middle and dot tilt to the ground normal.
- Changed: Config, Decor, Restore, Growth, Areas, Run, PlayerData, ToolEffects, WaterClient, GrowthJuice. New: WaterFX. Unchanged: the other 13 scripts.

## V9 changes (in V9)
- **Merchant trading (Shop):** buying a tool and upgrading now require the player to be within 18 studs of the Desert Villager (`MERCHANT_REACH`); otherwise the server refuses and sends Feedback "far". Equipping an owned tool works anywhere. The shop moved from HUD panels to the villager's merchant book (GameUI_V4, DesertVillager_V1).
- **Codes (new Codes):** RemoteFunction `WaterEvents.Code`; codes `GREENDESERT` (+250 coins) and `OASIS` (+100 coins); one use per player (attribute `Code_<CODE>`), 1 s cooldown, at most 24 characters, only after the player's data has loaded. Run starts it.
- **Codes saved (PlayerData):** the save gains `codes` (schema field, empty for new players); `Code_*` attributes are saved, restored on join and cleared by the rejoin wipe. The `PlayerDataDebug` test hook is now made only in Studio.
- **Grass on each screen (Decor, GroundDecor, Restore, Config, GrowthJuice):** the server no longer builds grass, flower and small-plant parts. It paints the terrain, plants saplings and bushes, and sends restored cells to every screen (remote `WaterEvents.Cells`: "add" as cells restore, "sync" once per screen, in batches of 3,000). Each screen builds the decoration of cells near its camera in chunks (Config `Decor`: 8x8-cell chunks within 130 studs, removed beyond 180, at most 2,500 cells, 3 ms a frame, 70 studs with Reduced effects). GrowthJuice now listens to GroundDecor's `DecorPop` event. A saved world is rebuilt nearest-first within 4 ms a frame.
- Changed: Config, PlayerData, Restore, Run, Shop, GrowthJuice. New: Codes, Decor, GroundDecor. Unchanged: the other 14 scripts.

## Phase 8 changes (from V8)
- **Saving (PlayerData):** DataStore `GreenDesertPlayers_v1`, key `player_<UserId>`, schema 1. Saved: coins; owned tools (`Owns_<id>`); upgrade levels (`Up_<id>_<stat>`); each tool's water and the tool in hand; every statistic (Config.Stats); completed areas (each keeps its +2 capacity, player attribute `AreaBonus`); hidden springs found; the player's own world: every 4x4 cell they restored, a bitset per zone in base64.
- **Your own world:** when a player joins any server, their saved cells turn green again there (no coins or stats for them twice), so a server's world is everyone present combined. Area rewards now belong to each player present when an area completes (`Areas.giveArea`), not to the server.
- **Error handling:** every call retried 5 times with backoff (1, 2, 4, 8 s), waiting for request budget; a session lock in the save (another server waits up to 6 x 5 s; a lock older than 600 s is taken over); autosave every 120 s, on leaving and at shutdown (BindToClose, up to 25 s); if a save cannot load, the player plays on, nothing is written for them (`DataLoaded` = false) and a notice says so. In Studio without API access the stores fall back to memory for the session, with a warning.
- **Leaderboard (Leaderboard):** a stud-style "TOP RESTORERS" board 24 studs right of the spawn, the top 10 of all time from the OrderedDataStore `GreenDesertRestorers_v1` (cells restored), refreshed every 60 s.
- **All-time total:** DataStore `GreenDesertGlobal_v1` key `cells`, every cell any player ever restored; Workspace attribute `GlobalRestored`, refreshed every 60 s; shown in Statistics and on the title screen (GameUI_V3).
- Hooks added: `Restore.onRestored`, `Restore.restoreSaved`, `Springs.onFound`, `Springs.revealSaved`, `Tools.waterOf`, `Tools.heldId`, `Tools.setWater`. ToolStats reads `AreaBonus` per player (the workspace `AreaCapacityBonus` is gone).
- Test hook: `ServerStorage.PlayerDataDebug` (BindableFunction, server only: "status", "save", "rejoin"). Studio only since V9.
- Changed: ToolStats, Areas, Restore, Run, Springs, Tools. New: PlayerData, Leaderboard. Unchanged: the other 12 scripts.

## Phase 7 changes (from V7)
- **Each tool unique (ToolEffects):** its own sound at its nozzle (bottle pour, can trickle, bucket splash, hose hiss pitched per tool: sprayer high, tank mid, blaster highest and loudest, sprinkler low), its own water: the bottle pours a thin arc, the can sprinkles from its rose, the bucket dumps a wave, the sprayer mists, the tank sprays wide, the blaster fires a straight jet, the sprinkler throws drops to its circle. Where water lands: a ring and a burst of spray; restored ground adds a green ring and sparkles; the player's own restoring plays a soft chime (QuestClaim pitched up, at most every 0.6 s). Droplets come from a pool (at most 320 flying). `WaterEvents.Effect` now also carries the tool id (8th argument).
- **Use animations (Use):** the tool moves in the hand on each use (Config `anim`): tilt (pours forward), kick (recoils), plant (dips); Grip changes on the server, so everyone sees them.
- **New patterns (Use):** splash (bucket), mist (sprayer), wide (tank); balance retuned (table above).
- **Growth ripple (Restore):** restored cells count and pay at once; their look appears 0.035 s per stud from where the water landed (at most 0.6 s), so the green ripples outward.
- **Growth pop (GrowthJuice):** new grass and flowers spring up from the ground with a bounce, new saplings and bushes grow in from a tenth of their size, plants that grow a stage give off sparkles. Near the camera only; skipped with ReducedEffects; always ends at the server's sizes.
- WaterClient keeps aiming, the aim ring and coin pops (its old droplet effects moved to ToolEffects).
- Changed: Config, Use, Restore, WaterClient. New: ToolEffects, GrowthJuice. Unchanged: the other 12 scripts.

## Phase 6 changes (from V6)
- **Aim within range:** every tool lands its water where the player points (the cursor; the screen centre in first person and on touch screens), pulled in to the tool's `range` (Config; bottle 8, can 10 with `ahead` 6, bucket 9, sprinkler 12, sprayer 26, tank 20, blaster 50). `ToolStats.clampAim(def, feet, aim, look)` gives the spot, used by the server (Use) and the screen (WaterClient) alike; Use drops each spot onto the terrain.
- **Aim ring (WaterClient):** while a water tool is held, a white-rimmed blue disc marks the landing spot, sized to the restore patch; on grass it sits at the top of the blades (tall terrain grass hides anything on the ground, even a Highlight or an always-on-top SurfaceGui).
- **Coin pops:** `WaterEvents.Effect` carries a 7th argument, the UserId of the player who poured; that player's screen shows "+N" with the coin icon rising where their water restored ground.
- **Reduced effects:** with the LocalPlayer attribute `ReducedEffects` (Settings), pours show one ring instead of droplets and sparkles.
- **Notices moved:** WaterClient no longer has its own notice box; GameUI_V1 shows every `Feedback` notice (with sounds) in the HUD style.
- Changed: Config, ToolStats, Use, WaterClient. Unchanged: the other 12 scripts.

## Earlier systems (V1 to V5)
- **Restoration (Phase 2):** the whole map is one zone of 4x4 cells (121,814 counted); water turns bare ground green at once with grass, flowers and decoration; bushes and trees grow from saplings; trees also grow with time; `DesertGreen` drives the top bar; milestone notices; RestorationLook colour shift.
- **Areas (Phase 3):** five named areas with their own styles, goals (Pond Basin 4%, others 2%), +2 capacity rewards, hidden springs, player statistics; see AreaHud_V1 and AreaLandmarks_V1.
- **Refill:** "Refill" prompt on each `WaterSource` (the pond and found springs).

## Dependencies
- GameUI_V5 (HUD, Restorer's Journal that sends `Claim`, merchant book, Robux shop, codes box, notices), DesertVillager_V2 (the merchant the Shop measures distance to), WorldAtmosphere_V1 (sounds config WorldConfig.Sounds, used by ToolEffects), AreaHud_V2, RefillIndicator_V1, FirstPerson_V2, AreaLandmarks_V1, MapPolish_V1, PondWaterSource_V1, ItemsConfig_V1.

## Known limits (not verified / not done)
- The jet and sprinkler effects were not watched in motion; tools other than the can were viewed as models, not in the hand.
- Balance: at these numbers the bucket restores fewer cells per water than the other tools.
- Panels and the aim ring not checked on a real phone (touch aims at the screen centre by design).
- Phase 8 was tested with the in-memory store only (Studio API access off): a save, wipe and reload brought everything back exactly. Not tested: real DataStores across a restart, two players at once, a quick server hop (the lock).
- Known issues found after V8 approval: the decoration limit losing the oldest cells' grass is addressed in V9 (grass is built per screen near the camera). Still open: leaving during an autosave skips the last save and leaves the lock; stores that fail to open on a live server are not retried.
- V9: codes saving across a real rejoin was not tested (Studio API access off); the merchant reach was tested with real purchases near and far.
- V10 visuals: the new plants (Decor) were not seen on screen (the Studio 3D view went black at the end of testing); the gap fill, claim flow, no-grow areas and tree grounding were tested in play. Water textures other than the HUD drop were seen in play. Real DataStores (a waiting claim across a real rejoin) and phones not tested.
- V11 limits: pocket fill, the Config change and the RealWater visuals were made earlier on 2026-11-29 and not re-tested for this save. On a live public server GameMode reports "Lobby", so the guarded scripts (ToolEffects, CamelRide, RefillIndicator and others in the live place) return early there; only Studio and reserved party servers run the desert.
- Fidelity: native script source. The 5 changed and 2 new V11 scripts match Studio at save time (length and checksum); the other 19 are the V10 copies. The place file itself is not part of this save.
