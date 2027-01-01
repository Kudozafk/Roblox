# AreaHud — Version History

## AreaHud_V5 — 2026-12-31 (CURRENT)
- No banner over the sky view.
- Approved: "approved" (2026-12-31), to the sky view, shared artifacts and scarab bonuses with friends.
- Previous version: AreaHud_V4, kept in `ARCHIVE/AreaHud_V4/`.

## AreaHud_V4 — 2026-12-06
- The bottom-left card that showed the area you are in and its completion is removed; that information is now the Here tab of the journal (GameUI_V7).
- Approved: "approved" (2026-12-06), scope chosen as "Everything in Studio" (streaming plus all other unsaved work). Each file matches Studio by byte length and checksum. Not verified: a real phone, two players at once.
- Previous version preserved in `ARCHIVE/AreaHud_V3/`.

## AreaHud_V3 — 2026-12-05 (archived)
- Areas marked `noRestore` show "Always alive"; lobby guard.
- Approved: "approved", then "save everything where it belongs" (2026-12-05). Matches Studio by git blob SHA-1.
- Previous version preserved in `ARCHIVE/AreaHud_V2/`.

## AreaHud_V2 — 2026-11-27 (archived)
- Phase 6: the Restoration Journal moved into the main HUD's Statistics panel (GameUI_V1); J and the card now open it through `UIEvents.Open`; entry banners respect the Settings switch Area names.
- Approved: "approved". Verified: a real J press opened Statistics with the areas, directions and springs; console clean. Source matches Studio byte for byte.
- Previous version preserved in `ARCHIVE/AreaHud_V1/`.

## AreaHud_V1 — 2026-11-27 (archived)
- First approved version: area card, entry banner and Restoration Journal (statistics, area progress, directions, hidden springs).
- Approved: "approve". Verified: journal opened with a real J key press and a real click on the card; directions matched the areas' real positions; card sits 8 px above the water card at two screen sizes; long notices wrap.
