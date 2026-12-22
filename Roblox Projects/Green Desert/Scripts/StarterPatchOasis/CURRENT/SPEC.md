# StarterPatchOasis — SPEC (V1, CURRENT)

**What it is:** the tutorial's starter patch on the north shore of the spawn island, and the change that makes the Ever Oasis restore like every other area (owner, 2026-12-22: "make the spawn area have to restore fully and gain coins also like normal"). Folder `StarterPatchOasis_V1/` holds the exact Studio source of the 9 scripts below, read from the open Studio place on 2026-12-22.

| File | Studio path | Role |
|---|---|---|
| `ReplicatedStorage.Shared.Water.Config.luau` | `ReplicatedStorage.Shared.Water.Config` | `Restore.Starter` = centre (20, -46), radius 16. The Oasis is restoration ground: `goal = 100`, `noStages = true`, `alive = true`, no `noRestore`. `stagesOf` adds the 50% and 100% stages only when `noStages` is not set. |
| `ServerScriptService.Water.Restore.luau` | `ServerScriptService.Water.Restore` | Scan counts the starter patch and all Oasis sand as land. Starter cells count, pay and grow grass only. `dryStarter()` takes its cells off the counts. `restoreSaved` no longer skips starter cells. |
| `ServerScriptService.Water.PlayerData.luau` | `ServerScriptService.Water.PlayerData` | The `onRestored` hook no longer skips starter cells (they are saved and counted for area progress). |
| `ServerScriptService.Tutorial.luau` | `ServerScriptService.Tutorial` | Tutorial server: steps, starter patch, first refill leads to the water nearest the patch, waits for the map scan (`LandCells`) in `onJoin`. |
| `ReplicatedStorage.Shared.TutorialConfig.luau` | `ReplicatedStorage.Shared.TutorialConfig` | Tutorial steps and look. |
| `StarterPlayer.StarterPlayerScripts.Features.TutorialClient.luau` | `StarterPlayer.StarterPlayerScripts.Features.TutorialClient` | Tutorial screen: bubble, card, path, outline, banner. |
| `StarterPlayer.StarterPlayerScripts.Features.Revival.luau` | `StarterPlayer.StarterPlayerScripts.Features.Revival` | `lifeAt` uses `area.alive` (was `noRestore`). |
| `StarterPlayer.StarterPlayerScripts.Features.GroundDecor.luau` | `StarterPlayer.StarterPlayerScripts.Features.GroundDecor` | Grass and flowers of restored cells (starter patch included). |
| `ServerScriptService.World.Atmosphere.luau` | `ServerScriptService.World.Atmosphere` | Sandstorm slow check uses `.alive` (spawn stays storm-safe). |

## Rules
- Oasis sand pays `CoinsPerCell` (2) per cell, counts in the map percentage and in the Oasis goal (100%, no stages, no reward).
- The starter patch dries back to sand for a new tutorial player (`Restore.dryStarter`), which lowers the counts again.
- Oasis stays storm-safe and always "alive" for Revival.

## Not in this asset (still only in the Studio place)
- `StarterPlayer.StarterPlayerScripts.UI.GameUI`: map label offset uses `area.alive`, blank "Hidden spring" line when the area has no spring, "remove" ignore, chime fix. GameUI is 208 KB and two lines changed, so it was left out. The GameUI_V8 copy in the repo is therefore out of date for these lines.
- Terrain edits: starter patch sand at (20, -46) r16, old patch at (40, -5) reset to grass.
- The Studio place itself was saved to Roblox cloud (version 271).

## Overlap
These files have the same Studio paths as files inside `WaterSystem_V16` (Config, Restore, PlayerData, GroundDecor). This asset is newer and supersedes those copies. Tutorial, TutorialConfig, TutorialClient, Revival and Atmosphere were not in the repo before.

## Verified / not verified
- Verified in Studio (FreshTestRun): land cells 240,049 -> 244,175; tutorial steps 1 to 4 ran; patch pours raised the Oasis 0% -> 0.53% (22 cells, 59 coins); pond-shore pours paid +2 coins per cell; drying the patch lowered the counts again; console clean apart from analytics/APM lines.
- Verified on GitHub: file sizes of the 9 scripts match the Studio source lengths (see VERSION_HISTORY).
- Not verified: journal Here tab, map and banner by eye; a full 100% Oasis completion; saved-world rebuild of the patch on rejoin; two players at once (drying the patch affects everyone on the server); real phone or console.

## Open
- Pours on ground that cannot restore pay 0 with no message.
- Skip button 47x16 px; shop shows "dual" in lowercase; code GREENDESERT +250; Magic Water Staff pass id 0 and Thunder Cloud product id 0; APM admin kit has three copies; remove DevPanel, ProgressDebug and the APM kit before release.
