# TouchButtons — SPEC (V1, CURRENT)

**What it is:** every round button a phone or tablet player uses a tool with, in one ScreenGui (`ThumbPads`) on one grid. File: `TouchButtons_V1/ReplicatedStorage.Shared.UI.Thumbs.luau` (ModuleScript, exact Studio source).

- The grid is measured from Roblox's real jump button and the hotbar as drawn, so no button hides behind the hotbar or lies on another.
- `Thumbs.on()`: is this screen played with thumbs. `Thumbs.pad(spec)`: makes a button (name, text, color, col, row, scale, down, up). Use these for any new touch button.
- Sliding the finger on a held button turns the view.
- Hidden while a menu, the backpack, the title, a cutscene or a dig has the screen.

## Used by
AquaExoSuit_V4, WaterJetpack_V8, WaterSystem_V27 (POUR / FIRE / CAST), ToolAbility_V3, ScarabPets_V9. Needs `Shared.UILook`.

## Tested
Studio device simulator: buttons pressed with simulated touch on an iPhone 13, Galaxy S25 and iPad 9; no overlaps on iPhone 7, iPhone 16 Pro Max, Galaxy S25, Fire HD 10, iPad 9 and iPad Pro 13.
Not tested: a real phone, two fingers at once.
