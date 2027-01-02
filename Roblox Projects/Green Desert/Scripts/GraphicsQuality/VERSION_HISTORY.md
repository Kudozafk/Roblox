# GraphicsQuality — Version History

## GraphicsQuality_V1 — 2027-01-01 (CURRENT)
- Graphics quality, chosen in Settings: Auto, Performance, Balanced, Ultra. Player attributes `Graphics` (the choice, saved), `GraphicsTier` (what runs), `GraphicsAdvice` (what the device seems good for).
- Performance is the game as it looked before: every new thing off, and every value put back exactly.
- Balanced: new ground and rock textures at 1024 px, the enhanced light, some loose stones, light blowing sand. Ultra: 2048 px, more stones with shadows, full sand and dust, shadows from the three nearest lamps at night.
- Ground: seven dry terrain materials wear new textures on this screen only (`Terrain:SetMaterialSlot`): layers on the side of a cliff, worn smooth on its top. The land, its shape, what it counts as and the grass are never touched.
- Rocks: 164 rocks (tag `GfxRock`) wear the same stone in six shades; those at the waterfalls are darker.
- Light (in `WorldClient`, WorldAtmosphere_V12): sun lower (latitude 40, was 20), cooler shade, more haze and contrast by day. Storms and heatwaves go on top of it unchanged.
- Auto: computers and consoles start at Balanced, phones at Performance. Too slow for two stretches of 12 s: one tier down. A fast phone moves up to Balanced once. A choice made by hand is never changed.
- To add a later effect: one line in `GraphicsConfig.Features`, read with `Graphics.get(name)`. All numbers are there and are TBD.
- Tested in Studio: switching between all presets and back (no compared value differs from the original), stepping down when slowed on purpose, stones sinking on restored ground, sandstorm, heatwave, night, story scene. The owner's PC ran all three at 6.9 ms a frame (capped); Ultra used about 20 MB more texture memory.
- Not tested: a real phone, a console, a weak PC, the saved choice after leaving and rejoining, a published server.
- Roblox has no height maps, parallax or subsurface light; depth is painted into the textures. The engine's own ambient occlusion was already at full and is unchanged.
- `Textures/` holds the 1024 px pictures; `textures.py` makes the 2048 px ones again. Asset ids are in `Build_Materials.luau`, which also tags the rocks; it is put together from the steps used and was not run as one piece.
- Models in the place: `ReplicatedStorage.Assets.Models.DesertDebris` (model 140353462742064).
- The choice has its own DataStore `Graphics_V1`, apart from the game's save.
- Approved: "approve" (2027-01-01), to the report on the graphics overhaul with the Performance, Balanced and Ultra presets.
- Changed scripts match Studio by length and checksum.
- First approved version (no previous version).
