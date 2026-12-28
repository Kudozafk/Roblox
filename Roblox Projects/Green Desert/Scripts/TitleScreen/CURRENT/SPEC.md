# TitleScreen — SPEC (V1, CURRENT)

**What it is:** the main menu in the look of the game's HUD: green leaf panels with vines, sand sign, green letters, no studs.

Files are in `TitleScreen_V1/`.

| File | What |
|---|---|
| `TitleScreen.excerpt.luau` | `buildTitle` from `StarterPlayer.StarterPlayerScripts.UI.GameUI` (lines 3146 to 3423 on 2026-12-27). An excerpt: it uses GameUI's own helpers |
| `EDITS_TO_GAME_SCRIPTS.md` | The exact change, and the fix that keeps `UIEvents` alive after a respawn |

**Depends on work that is not approved or saved yet:** `Shared.Kits.Items.HotbarTheme` (panel look and vine pictures) from the HUD redesign.

Verified in Play. Not verified: phone screen sizes.

## Bug fixed here
After a death the villager could not open his book and J did not open the journal: `UIEvents` was a Folder and a respawn cleared it. It is an empty ScreenGui with `ResetOnSpawn` false now.
