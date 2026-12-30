# GamepadMenus — SPEC (V1, CURRENT)

**What it is:** the game's menus with a controller. Files are in `GamepadMenus_V1/`.

- The cursor starts on the first button of the title screen and of every open panel; A presses it.
- B closes the open panel. D-pad left opens the Menu (its picture shows on the Menu button while a controller is used).
- `GameUI` tags its open panel `OpenPanel` and listens to `PlayerGui.UIEvents` (`Open`, `Close`).

## Depends on
GameUI as in Studio on 2026-12-29 (newer than GameUI_V8), ScarabPets_V2 (its menu), PreLobby (`Shared.GameMode`).

## Tested
In Studio with simulated buttons: B closes, D-pad left opens the Menu; the first-button choice was checked on six screens.
Not tested: a real controller, so the cursor itself has not been seen moving.
