# ToolBalance — SPEC (V2, CURRENT)

## Changed in V2 (2026-12-29)
| | V1 | V2 |
|---|---|---|
| Coins per restored cell | 2 | 3 |
| Terraformer capacity | 50 | 120 |
| Magic Water Staff water per cast | 5 | 3 |

- 3 coins: owner, "yes change to 3 coins". There is 31% less ground (NoGrowGround_V1); a simulation puts the Terraformer at about 63% restored (target 65%).
- Measured in Studio while walking, cells per tank: maxed Dual Water Guns 417, Terraformer without upgrades 760, Magic Water Staff 896.
- The table under "Measured in Studio Play" is V1's: its Terraformer and staff rows are out of date, and maxed V2 numbers were not measured.
- The staff's charged seal costs less too (3 times the quick cast).

Phase 1 of the owner's economy plan: every coin tool beats the one before it, the Robux items stay above every coin tool, the Terraformer is
the last and best coin tool, and every tool ends at exactly 0 water, also in a heatwave. Numbers and code:
[EDITS_TO_GAME_SCRIPTS.md](ToolBalance_V2/EDITS_TO_GAME_SCRIPTS.md). **This is a record of edits, not whole script files.**

## Measured in Studio Play, all upgrades maxed
| Tool | Cells per tank | Cells per second |
|---|---|---|
| Watering Can | 279 | 48 |
| Water Bucket | 375 | 58 |
| Water Sprayer | 393 | 59 |
| Large Water Tank | 630 | 74 |
| Dual Water Guns | 989 | 115 |
| Terraformer | about 1,112 (worked out from 10 shots) | 139 |
| Magic Water Staff | 1,703 | 203 |

## Depends on
WaterSystem as it is in Studio on 2026-12-27, newer than WaterSystem_V16.

## Not verified
The camel's numbers (theory only: about 2,228 a tank, 297 a second), and how long the whole game takes with these prices.
