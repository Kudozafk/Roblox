# GraphicsQuality — SPEC (V1, CURRENT)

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

## Files in `GraphicsQuality_V1/` (scripts: exact Studio source, checked by length and checksum)
| File |
|---|
| `Build_Materials.luau` |
| `ReplicatedStorage.Shared.Graphics.Graphics.luau` |
| `ReplicatedStorage.Shared.Graphics.GraphicsConfig.luau` |
| `ServerScriptService.GraphicsStore.luau` |
| `StarterPlayer.StarterPlayerScripts.Features.GraphicsClient.luau` |
| `Textures/GDX_Clay_Color_1k.png` |
| `Textures/GDX_Clay_Normal_1k.png` |
| `Textures/GDX_Clay_Roughness_1k.png` |
| `Textures/GDX_Cliff_Color_1k.png` |
| `Textures/GDX_Cliff_Normal_1k.png` |
| `Textures/GDX_Cliff_Roughness_1k.png` |
| `Textures/GDX_Crust_Color_1k.png` |
| `Textures/GDX_Crust_Normal_1k.png` |
| `Textures/GDX_Crust_Roughness_1k.png` |
| `Textures/GDX_Earth_Color_1k.png` |
| `Textures/GDX_Earth_Normal_1k.png` |
| `Textures/GDX_Earth_Roughness_1k.png` |
| `Textures/GDX_PaleCliff_Color_1k.png` |
| `Textures/GDX_PaleCliff_Normal_1k.png` |
| `Textures/GDX_PaleCliff_Roughness_1k.png` |
| `Textures/GDX_Rock_Color_1k.png` |
| `Textures/GDX_Rock_Normal_1k.png` |
| `Textures/GDX_Rock_Roughness_1k.png` |
| `Textures/GDX_Sand_Color_1k.png` |
| `Textures/GDX_Sand_Normal_1k.png` |
| `Textures/GDX_Sand_Roughness_1k.png` |
| `Textures/GDX_Slickrock_Color_1k.png` |
| `Textures/GDX_Slickrock_Normal_1k.png` |
| `Textures/GDX_Slickrock_Roughness_1k.png` |
| `Textures/pack.py` |
| `Textures/sheet.py` |
| `Textures/textures.py` |
| `Blender/Stones.blend` |
| `Blender/Stones.glb` |
| `Blender/stones.py` |
| `Previews/Before_and_after.jpg` |
| `Previews/Performance_Canyon.jpg` |
| `Previews/Settings.jpg` |
| `Previews/Ultra_Canyon.jpg` |
| `Previews/Ultra_Cliff.jpg` |
| `Previews/Ultra_Night.jpg` |
| `Previews/Ultra_Rock_and_sand.jpg` |
| `Previews/Ultra_Sunset.jpg` |
| `Previews/Ultra_Waterfall.jpg` |
