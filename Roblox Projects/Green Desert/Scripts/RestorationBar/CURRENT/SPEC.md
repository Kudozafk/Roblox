# RestorationBar — SPEC (V1, CURRENT)

**What it is:** the "Desert Restoration" bar at the top of the screen, in the look of the hotbar.

Files are in `RestorationBar_V1/`.

| File | What |
|---|---|
| `RestorationBar.excerpt.luau` | Two parts of `StarterPlayer.StarterPlayerScripts.UI.GameUI`: lines 695 to 725 (the bar's pieces) and 3792 to 3878 (`buildDesertBar`), on 2026-12-27. An excerpt: it uses GameUI's own helpers. The full file also holds work that is not approved yet |

- Dark leaf panel with a vine on the right and the cactus in a glowing slot on the left. Caption inside the panel.
- The track is cracked sand that turns green from the left, with small marks at 25, 50 and 75%. Cracks fade; grass and flowers grow along the top edge (log scale, so the first tenths of a percent already show).
- Names and the 700 x 130 size are the old ones (`DesertGreenBar`, `Sprout`, `Track`, `Fill`, `Percent`, `Caption`): the layout, HUD edit and tutorial use them.

**Depends on work that is not approved or saved yet:** `Shared.Kits.Items.HotbarTheme` (panel look and vine pictures) from the HUD redesign.

## Verified
Studio Play, fresh save: 0%, 7.58%, 42%, 100% and half size; the tutorial box sits under it; no script errors.

## Not verified
Real phone, moving the bar in HUD edit, published server.

The bar before this: `ServerStorage.Archive["RestorationBar_2026-12-27_Before"]` in the place file.
