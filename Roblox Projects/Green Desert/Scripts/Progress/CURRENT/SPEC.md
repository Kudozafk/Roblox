# Progress — SPEC (V4, CURRENT)

## Changed in V4 (2027-01-01)
- `Shared.UI.ProgressPanel` is retired: its screens moved into the journal (RestorersJournal). It is kept in the archived version and in Studio (ServerStorage.Archive). The server and the data are unchanged.

## Changed in V3 (2027-01-01)
- Its news waits while a discovery scene plays.

## Changed in V2 (2026-12-30)
- Rewards are doubled by the 2x Gold boost.
- The panel uses the new icons (HudIcons_V1).
- Also holds the approved fixes of 2026-12-29 (goals, saving), which were saved as notes in PlayTestFixes_V1.

**Files changed (exact Studio source):** `ReplicatedStorage.Shared.UI.ProgressPanel`, `ServerScriptService.Water.Progress`.

**What it is:** achievements, titles and daily goals for Green Desert (spec "Achievements, Titles & Daily Goals", 2026-12-06). Folder `Progress_V4/` holds the exact Studio source.

| File | Studio path | Role |
|---|---|---|
| `ServerScriptService.Water.Progress.luau` | `ServerScriptService.Water.Progress` | Server: counters, unlocks, titles, daily goals, rewards (paid once), Equip remote. Studio-only test hook `ServerStorage.ProgressDebug`. |
| `ReplicatedStorage.Shared.ProgressDefs.luau` | `ReplicatedStorage.Shared.ProgressDefs` | Data: 23 achievements and titles, daily pool D01–D19, restoration milestones. |
| `ReplicatedStorage.Shared.UI.ProgressPanel.luau` | `ReplicatedStorage.Shared.UI.ProgressPanel` | Screen: four tabs (Achievements, Titles, Daily, Journey). Built from GameUI's kit. |

## Rules
- Achievements: 23 (A01–A18 and A20–A24; A19 removed). A24 "Legend of the Green Desert" needs the other 22.
- Zone goals: A08 visit any zone outside the Ever Oasis; A14 enter the Colosseum in the Kingdom of Solara; A20 restore the Kingdom of Solara 100%; D07 visit all 4 zones; D17 visit the Ruins of Solara.
- Daily: 3 goals a day, reset 00:00 UTC; bonus 25 when all three are done.
- Save: `data.progress` inside `GreenDesertPlayers_v1`.

## Dependencies
- Called by WaterSystem_V15: Restore, Sources, Use, Run, PlayerData, Tools, Areas, Springs, Shop, Codes.
- Opened by GameUI_V8 (ProgressPanel).

## Verified / not verified
- Verified in Studio: checksums of all three files; play test with a real DataStore save; A08 and A14 unlock; A20 via a set attribute; D07 pays once.
- Not verified: storm (A16), spring visit (D08), D17, batched unlocks (achMany), two players, phone layout.

## Open
- A18 vs A21 thresholds need a decision (suggested: A21 to 150,000).
- A05 unlocks at spawn; returning players get unlocks retroactively (both as built).
- Creator Hub IDs for the passes and the bottle product are still open.
- Remove DevPanel and the Studio test hook before release.
