# PlayTestFixes — SPEC (V1, CURRENT)

**What it is:** the fixes to shared scripts from the full game test of 2026-12-29. **A record of edits, not whole script files:**
[EDITS_TO_GAME_SCRIPTS.md](PlayTestFixes_V1/EDITS_TO_GAME_SCRIPTS.md).

| Problem | Fix |
|---|---|
| Area rewards and tool water could be saved empty when a player left during an autosave or a shutdown | the leaving save is written down at once; Areas and Tools forget a player 40 s later; a closing server waits for every running save |
| A stage an old world had already passed gave no reward | `Areas.giveDone` puts it in the journal when the saved world is back |
| Watering a saved world while it was still coming back paid again; wells too | saved cells count as green at once (`zone.saved`) |
| The tutorial patch paid coins for ever | each of its cells pays a player once a visit |
| "Grow plants / trees" goals stopped at 300 bushes and 150 trees | a planned plant counts even when no more are placed; worlds over 98% get no "grow" goals |
| Water was lost on rock with no word | no water is spent, and a notice says why (tools and the staff's seal) |

## Fixed in their own assets
CamelRide_V9, Artifacts_V2 (dig check), WellsAndDrones_V2, WorldAtmosphere_V7, ToolBalance_V2, WornGear_V2, ScoutGoggles_V2, OasisLantern_V2,
ScarabPets_V2, GamepadMenus_V1.

## Depends on
NoGrowGround_V1 and the water system as in Studio on 2026-12-29 (newer than WaterSystem_V16).

## Tested in Studio Play
Saved world, rewards, coins, goals, rock notice and a simulated rejoin. **Not tested: the leaving save itself, which needs a live server.**
