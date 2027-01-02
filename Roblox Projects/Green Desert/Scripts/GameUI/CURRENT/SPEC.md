# GameUI — SPEC (V18, CURRENT)

## Changed in V18 (2027-01-02)
- The coin pill and the water card go back to their phone size after a pop. They stayed at full size, so after the first coins the coin pill lay over the water card.
- Long tool names and big water numbers shrink to fit the water card.
- "Back to the lobby..." closes again with a message when the trip fails.
- Tested in Studio: no overlaps on six phone and tablet sizes; the message. Not tested: a real phone, a real teleport.

**Files changed (exact Studio source):** `StarterPlayer.StarterPlayerScripts.UI.GameUI`.

## Changed in V17 (2027-01-02)
- The tutorial belongs to the save slot being played: its step is saved with the slot (WaterSystem_V26), so a new slot has its own tutorial. The old store `Tutorial_V1` is only read for slots from before this.
- Tested in Studio: a new save starts at step 1 and the step is saved with its slot. Not tested: coming back to a half-done tutorial on a new server.

**Files changed (exact Studio source):** `ServerScriptService.Tutorial`.

## Changed in V16 (2027-01-02)
- Icons for the messages of the new shop items; no sound when a purchase is not for this player.
- Tested in Studio with a brand-new test player and made-up receipts (nothing paid). Not tested: a real purchase, which Studio cannot do. Source: place version 562.

## Changed in V15 (2027-01-01)
- Top buttons: Progression in the place of Settings. Settings is in the Menu.
- The Menu has the key N (first person locks the mouse), with the letter on the button. Tutorial: X skips it (twice).
- The tutorial's long headlines get smaller instead of being cut off.
- The villager's book no longer opens the upgrade page for pass tools.
- Tested in Studio: keys, skip, headline, computer and phone layout.

## Changed in V14 (2027-01-01)
- Settings: new row Graphics with Auto, Performance, Balanced and Ultra, and what runs now or suits the device.
- Reduced effects and Area names share a row, without their description lines, so the panel keeps its height.

## Changed in V13 (2027-01-01)
- The merchant's book shows the Water Cloak last: "At 100%".
- The water card says Infinite during the minute of infinite water. Long area names get smaller instead of running out of the panel.
- Player attribute `PanelOpen` while a panel is open: the Aqua Exo-Suit lets the mouse go.

## Changed in V12 (2027-01-01)
- The merchant's book has an upgrade page for the Scout Goggles (two paths, up to four tiers).
- Settings: a row for the discovery scenes.

## Changed in V11 (2027-01-01)
- Settings: shorter notes for Music and Camera, which were cut off.
- Tutorial: the step bubble hides while a panel is open. In the merchant's book the "buy" step is one line above the book, so it no longer covers what is being bought.
- The tutorial's server script and settings are saved with it for the first time (`Tutorial` also writes nothing after a FreshStartRun).

Tested on an emulated small phone: the first tool was bought by tapping. Not seen on screen: the new Camera note.

**Files changed (exact Studio source):** `StarterPlayer.StarterPlayerScripts.UI.GameUI`, `StarterPlayer.StarterPlayerScripts.Features.TutorialClient`.
**Files added:** `ServerScriptService.Tutorial`, `ReplicatedStorage.Shared.TutorialConfig`.

## Changed in V10 (2026-12-31)
- **M and the Map button** open the sky view (SkyView_V1) instead of the World Map panel; M still closes the panel when it is open. New BindableEvent `PlayerGui.UIEvents.SkyView` ("next", "close").
- The World Map moved out of `GameUI` into `Shared.UI.WorldMap`. It is also the **mini map** in the bottom right corner while the sky view is over the player (attribute `SkyStage` 1; not on phones); a click on it opens the panel. The panel has a **Sky View** button.

**Files changed (exact Studio source):** `StarterPlayer.StarterPlayerScripts.UI.GameUI`.
**Files added:** `ReplicatedStorage.Shared.UI.WorldMap`.

## Changed in V9 (2026-12-30)
**The whole HUD script as it is in Studio on 2026-12-30.** V8 was from 2026-12-07; the approved work since then is inside.

- New look: HudIcons_V1, WaterMeter_V1, RestorersJournal_V1.
- The Robux shop moved to its own module (RobuxShop_V1): this script had reached Roblox's 200,000 character limit.
- The water card says "Infinite" with the Auto Refill pass; notices for boosts and the teleporter.
- `Features.TutorialClient` is saved with it for the first time (new icons and meter).
- The file is named by its Studio path now, inside `GameUI_V16/`.

**Files changed (exact Studio source):** `StarterPlayer.StarterPlayerScripts.UI.GameUI`.
**Files added:** `StarterPlayer.StarterPlayerScripts.Features.TutorialClient`.

## What changed in V8 (2026-12-07)
Changed from V7 (1 file): Collection is the only "coming soon" tab; Achievements is live. An Achievements hook opens `ProgressPanel` (four tabs: Achievements, Titles, Daily, Journey) from the nav button and the Y key.
**Dependency added:** `ReplicatedStorage.Shared.UI.ProgressPanel` (Progress_V1). `FirstSteps` (kept in this folder) is unchanged.
`GameUI_V8.luau` is the exact Studio source of `StarterPlayer.StarterPlayerScripts.UI.GameUI` (185,257 bytes).

## What changed in V7 (2026-12-06)
Changed from V6: shop/coin animation and sound, 5% volume steps, Here/Journal tabs, HD world map using `MapGround`, title-screen `OnTitle`. **Dependency:** `ServerScriptService.World.MapGround` (MapStreaming_V1), optional (falls back).
`GameUI_V7.luau` is the exact Studio source of `StarterPlayer.StarterPlayerScripts.UI.GameUI`.

**What it is:** the main HUD LocalScript `StarterPlayer.StarterPlayerScripts.UI.GameUI`. File: `GameUI_V8.luau` (exact Studio source, 185,257 bytes). Also in this folder: `StarterPlayer.StarterPlayerScripts.Features.FirstSteps.luau` (LocalScript, unchanged).

## Changes from V5 (new in V6)
- World map drawn from the terrain on the screen, laid out like the owner's zone map (west at the top, south on the left).
- Areas show their stages (own goal, then 50% and 100%; `Config.Areas.stagesOf`) and rewards in the journal.
- Weather notices say what the weather does to water and coins (`Config.Economy.Weather`).
- Settings: Music volume row (LocalPlayer attribute MusicVolume, read by Features.Music); rows sized to fit a phone.
- Shop and Upgrades show the Terraformer, the 3-level cap and whole-shot capacities (from ToolStats).
- Uses `Shared.UI.LoadingScreen` (PreLobby_V1) for the desert's loading screen; one-line lobby guard.
- **FirstSteps (new):** a small card for a new player's first goal, one step at a time: pour on the sand, refill at the
  water, earn the Watering Can's price, buy it from the Desert Villager (a gold line to him and a marker over his head).
  Owner: "add one clear arrow: pour here, refill there, visit the Villager at 60 coins".

---
## Carried over from the previous SPEC (still accurate unless changed above)

**What it is:** the main HUD LocalScript `StarterPlayer.StarterPlayerScripts.UI.GameUI`. File: `GameUI_V5.luau` (exact Studio source of the whole script, 160,698 bytes). Roadmap Phase 6 (player experience and interface).

Earlier HUD work was saved as patches on this script (WaterHudCard_V1, WaterToolsPanels_V1); this is the first save of the complete script and supersedes those patches (they stay as they are, as history).

## Changes from V4 (new in V5)
- **Flair (`buildFlair`):** `fx.shine`, `fx.coinPop` (big gold "+N" beside the counter, coins flying from above the player into the coin icon, at most every 0.5 s), icon wiggle on hover (nav, stats, settings, coin "+"), a bobbing shop cart, a shine loop every 6 s, the sprout dancing and the bar shining when DesertGreen rises, a shine and pop on a refill. Skipped with ReducedEffects (the "+N" stays).
- **Hover:** `pressable` grows 1.08 with a Back-ease hop and a glow outline that stays while the pointer is over the button.
- **Restorer's Journal (`buildStats`, replaces Statistics):** a leather book docked on the right (560x700, slides in) with stats and every area's progress, direction, hidden spring and reward; a Claim button fires `Claim:FireServer("area", id)`; a red "!" badge on the Stats button while a reward waits; "Reward claimed" notice. The area-restored popup now says "Open Journal".
- **Quest card hidden** (`questCard.Visible = false`).
- **Water drop (`buildWaterDrop`):** the bottom-left water card is a glass drop (rbxassetid://99524376445850) filled by a water image (86584289910243) to the tool's water level, bobbing surface, bubbles, squash on use, swell on refill, red pulse at 25% or less.
- **Desert bar (`buildDesertBar`):** the restoration bar sits in a cracked sand frame with dunes; grass tufts and flowers appear along it on a log scale of DesertGreen and the sand greens.
- **Sound:** `EqualizerSoundEffect` "Brighter" on the Effects group (LowGain -10, HighGain 2) and on Ambience (-6, 1): less bass.
- Area goals are shown as the Config value (`tostring(area.goal)`).

## Changes from V3 (in V4)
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
- WaterSystem_V10 (Config, ToolStats, AreaMap, WaterEvents incl. Code and Claim, WaterToolModels, WaterFX), DesertVillager_V2 (opens the merchant book), AreaHud_V2, FirstPerson_V2, SoundService.Sfx (SfxKit and sounds).

## Not verified
- V5: the water-drop fill image (86584289910243) was still in Roblox moderation review at the last check; the journal logs "text too small" style warnings in a small Studio window (layout scales; not shrunk); not tried on a real phone.
- V4: the tool sketch previews in the merchant book may render blank (Studio viewport issues during testing); not tried on a real phone.
- Sounds were triggered in code but not heard; bursts and "+N" were confirmed created, not seen on screen; not tried on a real phone; tested in a small Studio window (layout scales).
