# GameUI — SPEC (V4, CURRENT)

**What it is:** the main HUD LocalScript `StarterPlayer.StarterPlayerScripts.UI.GameUI`. File: `GameUI_V4.luau` (exact Studio source of the whole script, 130,091 bytes). Roadmap Phase 6 (player experience and interface).

Earlier HUD work was saved as patches on this script (WaterHudCard_V1, WaterToolsPanels_V1); this is the first save of the complete script and supersedes those patches (they stay as they are, as history).

## Changes from V3
- **Merchant book (new):** the tool shop and upgrades moved from HUD panels to the Desert Villager. Talking to him (his "Shop" prompt, DesertVillager_V1) opens an old, semi-damaged book: cover, worn pages (clipped CanvasGroup "Wear" layers), a ribbon close button; left page "Wares" (each tool with a stamp button Buy / Equip / In hand), right page "Improvements" (Capacity, Power, Speed with level pips) and the purse. It closes when the player walks away. `fx.merchant` = { open, book, hint }.
- **Removed:** the Water Tools and Upgrades panels and their right-side blocks and Menu entries. The T key now shows a hint to visit the villager. Feedback "far" shows "Come closer to the Desert Villager to trade."
- **Robux shop rebuilt (still no purchases):** a 1100x560 scrolling panel themed for the game: hero Gardener's Starter Pack; Game Passes (VIP 299, Double Water 149, Fast Refill 99, Auto Refill 249, Premium Tools 399, Exclusive Sprayers 199); Boosts (Water Refill 15, Double Water Boost 25, Restoration Boost 35); Cosmetics (Tool Skins 79, Golden/Diamond/Rainbow 149, Splash Effects 59); Bundles (Explorer 199, Ultimate 999). Cards have a black outer outline, a category rim and gloss; icons float and jump on hover; cards pop in when the shop opens; sparkles, sun rays, sticker tags; Gift and Buy buttons (Buy with a shine sweep). Buy and Gift show "coming soon" (Phase 5 not wired: no pass or product IDs). The R key and the coin counter's "+" open it.
- **Codes box** at the bottom of the Robux shop: a text box and Redeem button calling `WaterEvents.Code` (WaterSystem_V9); a success clears the box and celebrates, a refusal shows the server's message.

## Changes from V2 (in V3)
- Phase 8: tool capacities refresh when the player's own area reward (`AreaBonus`) changes; a notice for 10 s when a save could not load ("nosave"); Statistics shows "Restored by all players, all time" and the title screen shows the all-time total (Workspace `GlobalRestored`).

## Changes from V1 (in V2)
- The shop names the new tool patterns of WaterSystem_V7 (Splash, Mist, Wide spray). Settings' sound volume also sets the Ambience group (WorldAtmosphere_V1 reads SfxVolume).

## Layout
- **Top left:** coin counter (the green "+" inside it opens the Robux shop) and the Quests card, placed just under Roblox's top bar on every screen (`GuiService.TopbarInset`).
- **Top centre:** Desert Restoration bar (tweened; two decimals under 10%) with the cartoon cactus.
- **Top right, one row of 64 px buttons:** Menu, Map, Statistics, Settings (spaced for the phone tap-size minimum). Touch screens add a Camera button below.
- **Right side:** compact Robux Shop (R), Collection, Achievements blocks (250x80).
- **Bottom left:** water card: tool name, water count and bar; red pulsing rim when 25% or less, "Empty! Refill" at 0.

## Screens
- **Title screen** (on join; Menu > Title Screen): "MAKE THE DESERT" on a tilted sand banner, a bouncing multicolour "GREEN" with a 3D underside, the cactus; PLAY and SETTINGS; the camera circles the desert. Controls (PlayerModule), the HUD and other screens wait until PLAY.
- **Menu:** Resume, Map, Statistics, Settings, Robux Shop, Title Screen.
- **Settings:** sound effects volume (SoundGroup `Effects`, attribute `SfxVolume`), camera (`ThirdPerson`), reduced effects (`ReducedEffects`), area names (`ShowAreaNames`).
- **Statistics** (J via AreaHud, the stats button): player stats, every area's progress, direction and hidden spring, Open Desert, whole map.
- **World map** (M, the map button): areas coloured by progress, names under the circles, the pond and found springs, the spawn, the player's arrow (camera heading); click an area for details.
- **Robux shop:** see Changes from V3 (prices shown, purchases not wired).
- **Merchant book:** see Changes from V3.
- **Area Restored popup** with a reward line, sound and star burst.

## Feel
- Panels pop open with the ShopOpen sound; purchases and upgrades flash, pop and burst stars (UpgradePurchase sound).
- Coins roll up, the counter pops, "+N" floats beside it (CoinCountUp sound).
- Every server notice (`WaterEvents.Feedback`) is a HUD notice that pops in, fades after 2-5 s, and replaces a repeat of itself; milestone, spring, refill and purchase sounds.
- While a panel or the title screen is open: the mouse is free (also in first person) and the hotbar, area card, refill arrow and crosshair step aside.

## Fix in the shared panel code
- Panels sit in the ScreenGui outside the scaled canvas, but were sized and placed in design units: on a screen shorter than 1080 px they sat too low and could be cut off, on a taller one they were too small. `fitPanel` now applies the canvas scale.

## Interfaces
- `PlayerGui.UIEvents.Open` (BindableEvent): `Open:Fire(name)` toggles "Stats", "Map", "Settings", "Menu", "Robux"; "Merchant" opens the merchant book (fired by VillagerLife); "Shop" opens the Robux shop; "Upgrades" shows the villager hint.
- `PlayerGui.FxLayer` (ScreenGui) for bursts and floating text.

## Dependencies
- WaterSystem_V9 (Config, ToolStats, AreaMap, WaterEvents incl. Code, WaterToolModels), DesertVillager_V1 (opens the merchant book), AreaHud_V2, FirstPerson_V2, SoundService.Sfx (SfxKit and sounds).

## Not verified
- V4: the tool sketch previews in the merchant book may render blank (Studio viewport issues during testing); not tried on a real phone.
- Sounds were triggered in code but not heard; bursts and "+N" were confirmed created, not seen on screen; not tried on a real phone; tested in a small Studio window (layout scales).
