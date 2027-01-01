# AreaHud — SPEC (V5, CURRENT)

## Changed in V5 (2026-12-31)
The banner on entering an area stays away while the sky view is open (attribute `SkyStage`). The file has its full Studio name now: `StarterPlayer.StarterPlayerScripts.Features.AreaHud.luau` (before: `AreaHud_V4.luau`).

**Files changed (exact Studio source):** `StarterPlayer.StarterPlayerScripts.Features.AreaHud`.

## What changed in V4 (2026-12-06)
Changed from V3: the bottom-left area card is gone (moved into the GameUI journal's Here tab).
`AreaHud_V4.luau` is the exact Studio source of `StarterPlayer.StarterPlayerScripts.Features.AreaHud`.


File: `AreaHud_V3.luau` (exact Studio source, 7,754 bytes).

## Changes from V2 (new in V3)
- An area with `noRestore` (the living heart of the desert) shows a full bar and "Always alive" instead of a goal.
- One-line lobby guard at the top (lobby servers run none of it).

---
## Carried over from the previous SPEC (still accurate unless changed above)

**What it is:** the LocalScript `StarterPlayer.StarterPlayerScripts.Features.AreaHud`. File: `AreaHud_V2.luau` (exact Studio source, 7392 bytes).

- **Area card** (bottom left, just above the water card): the area the player stands in, its restoration bar and goal ("0.4% of 2%"), and a "[J] Stats" / "Tap: Stats" hint.
- **Entry banner:** walking into an area shows its name, unless the Settings switch `ShowAreaNames` (LocalPlayer attribute) is off.
- **J key or a click/tap on the card** opens the main HUD's Statistics panel by firing `PlayerGui.UIEvents.Open` with "Stats" (GameUI_V1 owns the panel).
- Reads only server attributes (`Area_<id>`, `AreaDone_<id>`); decides nothing.

## Changes from V1
- The Restoration Journal is removed; its contents (statistics, area progress and directions, hidden springs, whole map) moved into GameUI_V1's Statistics panel in the HUD style.
- Banners respect `ShowAreaNames`.

## Dependencies
- GameUI_V1 (Statistics panel, `UIEvents.Open`), WaterSystem_V6 (Config.Areas, AreaMap, area attributes).
