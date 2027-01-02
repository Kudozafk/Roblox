# SupportScripts — SPEC (V2, CURRENT)

## Changed in V2 (2027-01-01)
- The HUD editor knows the Progression button.

- Four scripts that were in the game and had never been saved here: the player's own HUD layout (`HudLayout`, `HudLayoutStore`), the fresh test run switch (`TestMode`) and the sound helper (`SfxKit`).
- Workspace attribute `FreshTestRun` is false now: Play in Studio uses the real save, and only the DEV panel's FreshStartRun button (two presses) resets it.

## Files in `SupportScripts_V2/` (scripts: exact Studio source, checked by length and checksum)
| File |
|---|
| `ServerScriptService.HudLayoutStore.luau` |
| `ServerScriptService.TestMode.luau` |
| `SoundService.Sfx.SfxKit.luau` |
| `StarterPlayer.StarterPlayerScripts.Features.HudLayout.luau` |
