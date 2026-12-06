# RefillIndicator — SPEC (V3, CURRENT)

## What changed in V3 (2026-12-06)
Changed from V2: smaller indicator; hidden while the title screen shows.
`RefillIndicator_V3.luau` is the exact Studio source of `StarterPlayer.StarterPlayerScripts.Features.RefillIndicator`.


**What it is:** the LocalScript `StarterPlayer.StarterPlayerScripts.Features.RefillIndicator`. File: `RefillIndicator_V2.luau` (exact Studio source, 4758 bytes). Roadmap Phase 6, "Water refill indicator".

- When the water tool in hand is at a quarter or less (player attributes `Water` / `WaterCapacity`), a blue marker floats over the nearest usable water source ("Low water" or "Out of water!", and the distance in studs).
- Usable sources: everything tagged `WaterSource`, except hidden springs not yet found (`Hidden` true and `Discovered` not true).
- **New in V2:** a source that has `RefillPoint` attachments (the oasis has 242 round its shore) is as near as its nearest point, and the marker sits over that point, so the marker and arrow lead to the closest bit of shore, not to the middle of the lake.
- When the source is off screen, an arrow at the screen edge points the way (ScreenGui `RefillArrow`).
- Updates ten times a second; hides when water is above a quarter or no water tool is held.
- Starts with the one-line lobby guard `if GameMode.isLobby() then return end` (lobby servers run none of it).

## Dependencies
- WaterSystem_V11 (tool water attributes, WaterSource tags, springs, RefillPoint prompts in Sources, `ReplicatedStorage.Shared.GameMode`), GameUI_V1 (hides the arrow while panels are open).
