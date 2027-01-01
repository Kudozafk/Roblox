# NoGrowGround — SPEC (V1, archived)

**What it is:** ground that never grows grass, from the owner's marked map ("whatever is highlighted in PINK should be changed to not grow grass, it's more
rocks, mountains, and the colosseum"). It pays no coins and does not count toward any percentage. Files are in `NoGrowGround_V1/`.

## Layers (`Config.Restore.NoGrowLayers`; set one to false and it grows again)
| Layer | What | Cells that were land before |
|---|---|---|
| Rocks | border mountains, mesas, the spawn island's ring, every rock and boulder | 57,255 |
| Colosseum | the building and its arena floor | 7,039 |
| EastRuins | the stone of the north-east ruins (the sand between still grows) | 11,290 |

Restorable cells: 246,567 before, 170,760 now. Still growing: all sand, the west ruins and the canyon (grey and orange on the owner's map).

## How it works
- `ServerScriptService.Water.NoGrowMap`: one byte per 4x4 cell, 533 x 533, packed (Zstd + Base64). `Restore` reads it when a server starts.
- `ServerStorage.ModelBuilders.NoGrowMap` makes it from the map as it stands. Run it again in Edit mode after moving mountains, rocks or ruins:
  `require(game.ServerStorage.ModelBuilders.NoGrowMap:Clone())()`

## Depends on
The terrain and `Map` of the place, zone `GreenDesert3`, `Water.Restore` and `Water.Config` (edits in the version folder), PlayTestFixes_V1 (rock notice).

## Tested in Studio Play (2026-12-29)
The whole map watered: 100% in every area, no plants on rock. A little green shows at some rock edges, where terrain blends.
Not tested: a published server.
