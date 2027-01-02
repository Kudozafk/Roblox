# RestorersJournal — SPEC (V2, CURRENT)

## Changed in V2 (2027-01-01)
- One book with five chapters, as a page index. The Collection and Achievements tabs are gone; achievements, titles, daily goals and records are chapters here (`JournalRecords`, new). Keys J and Y.
- Fixed: an achievement that arrived while the book was being built caused an error and was lost.
- Tested in Studio: all five chapters with sample data, keys, wearing a title. The fix: no error in later play tests.

**What it is:** the Restorer's Journal as an old, weathered desert book: cracked leather, stained pages, a wax seal, torn scraps, sketches and page tabs. `Shared.UI.JournalPanel` builds it; GameUI opens it.

- `Textures/`: the uploaded pictures. `Source/`: the scripts that paint them.

## Depends on
GameUI_V9 (gives it its helpers), HudIcons_V1, the area data in `Water.Areas` and `Water.Config`.

## Tested in Studio Play
Opened, tabs and rewards seen on a PC window. Not tested: a real phone.

**Fidelity:** `.luau` files are the exact Studio source; `.rbxm` files are native Roblox exports (drag into Studio to restore).
