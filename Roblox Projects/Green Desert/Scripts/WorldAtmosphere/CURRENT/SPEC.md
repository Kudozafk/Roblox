# WorldAtmosphere — SPEC (V14, CURRENT)

## Changed in V14 (2027-01-02)
- No sandstorms or heatwaves on lobby servers; day and night stay. Deserts are unchanged.
- Tested in Studio: a storm set by hand in the lobby is cleared.

**Files changed (exact Studio source):** `ServerScriptService.World.Atmosphere`.

## Changed in V13 (2027-01-01)
- Sandstorm sight by goggles tier.

## Changed in V12 (2027-01-01)
- Blends into the enhanced light of `GraphicsConfig.Light` by the graphics quality (GraphicsQuality_V1). On Performance every number is the old one.
- The story and ending scenes get the original sun height, sky light and shadow softness.

## Changed in V11 (2027-01-01)
- No storm starts over the fireworks of 50% and 100% nor the final film (`CalmUntil`).

## Changed in V10 (2027-01-01)
- The first weather of a server is a sandstorm, 150-210 s after the first player starts playing (+12 s warning). After it the old rhythm goes on.
- New `WeatherNews`: a banner with a count before any weather, and a wall of sand that rolls in before a sandstorm.
- Light in the air: a thin Atmosphere by day, sun rays, soft bloom, metal that mirrors the sky (`WorldConfig.Scatter`), and new `LightScatter`: glows round lamps and sun shafts through gaps. Roblox lights have no volumetric switch; this draws what it would do.
- The goggles' Storm sight thins the storm.

## Changed in V9 (2027-01-01)
**A sandstorm slows everything that moves a player.** One rule, `Shared.World.StormSlow`: `share(player, position)` is the share of normal speed in the weather there is now (0.375 in a storm, 0.75 with Desert Sand Boots, 1 in the Ever Oasis and in clear weather).
- Used by walking (`Atmosphere`), the camel (CamelRide_V11), the ridden and hovering scarab (ScarabPets_V5) and the jetpack (WaterJetpack_V4).
- A rider's own walking speed is slowed too, so getting off in a storm is no short sprint.
- The Watering Drone is not slowed: nobody rides it.

**Files changed (exact Studio source):** `ServerScriptService.World.Atmosphere`, `ReplicatedStorage.Shared.World.WorldConfig`.
**Files added:** `ReplicatedStorage.Shared.World.StormSlow`.

## Changed in V8 (2026-12-31)
`WorldClient`: from the sky view (attribute `SkyLift`) haze, clouds, storm tint and night are thinned, so the land stays in sight.

This version also takes in the edits to these scripts that were approved on 2026-12-29 and 2026-12-30 and were saved until now only as notes with other assets.

**Files changed (exact Studio source):** `ServerScriptService.World.Atmosphere`, `StarterPlayer.StarterPlayerScripts.Features.WorldClient`.

## Changed in V7 (2026-12-29)
- While a saved world comes back (`Workspace.WorldRebuilding`, PlayTestFixes_V1) the look follows at once and the "coming alive" notices stay silent.
- Tested in Studio: a world rebuilt to 60% gave no notices.

**What it is:** day, night, weather, sky and how the desert comes back to life.

Files are in `WorldAtmosphere_V13/`.

## Changes from V5 (new in V6)
- `World.Revival`: deeper water colours that mirror the sky (dead (40,86,88) to living (12,92,104), clear 0.34 to 0.46); the falls run at 62% from the start instead of 30%.
- `Features.Revival`: a tumbleweed is one mesh of tangled twigs (`Tumbleweed.rbxm`, parent `ReplicatedStorage.Assets.Models`; mesh 135779536706628, model 110855333065949) instead of see-through balls with planks.
- Everything else is V5's, unchanged.

---
## Carried over from the previous SPEC (still accurate unless changed above)

## What changed in V5 (2026-12-27)
Folder `WorldAtmosphere_V5/` holds the exact Studio source (file names are Studio paths). Changed from V4: `WorldConfig`, `Atmosphere`,
`WorldClient`, `Features.Revival`. New: `Build_DesertSky.luau`, `NightMoon/`.
- **Lighting.DesertSky is required.** Lighting had no Sky, and without one the Atmosphere drew nothing, so earlier density, haze and glare numbers
  never showed. By day they are now 0, which keeps the clear day as it looked.
- **Night:** darker (brightness 2 to 1.3, exposure 0.4 to 0.05, ambient about half). **Moon:** own picture (image 72422186711333), size 34, 5,000 stars.
- **Sandstorm:** density 0.83 with gusts, tan by day and dark at night, new streaks and sand clouds. Walk speed share 0.375 (6 of 16); boots give 12.
- **Heatwave:** orange haze, bigger sun, bloom, sun rays, a burning screen edge that throbs, hot air wisps and embers. ReducedEffects drops most of it.
- **Oasis Lantern:** its light takes 40% of the storm haze away on the wearer's screen.
- The storm's sound is now the desert wind (the old one was not allowed to play). The clock stops while the Workspace attribute `ClockFrozen` is set (DEV panel).
- `area.noRestore` became `area.alive`, the name `Water.Config` uses in Studio since 2026-12-22 (that Config is not saved in the repo yet).

**Depends on:** WornGear_V1 (`Shared.Gear.GearConfig`), OasisLantern_V1, DesertSandBoots_V1, `Water.Config` as in Studio on 2026-12-27.
**Verified (Studio Play):** speeds 16 / 6 / 12, all looks seen in captures, effects off again in clear weather, 60 fps on the owner's PC in the heatwave.
**Not verified:** a phone, two players, ReducedEffects by eye, a weather starting on its own.
Numbers in the older sections below are V4's or earlier where they differ from this list.

---
## Previous SPEC (V4)

## What changed in V4 (2026-12-06)
Changed from V3: day/night lengths, storm timing with buffer, sandstorm slow, streaming-safe night lights.
Folder `WorldAtmosphere_V4/` holds the exact Studio source (file names are Studio paths).


Native Luau source of every script in `WorldAtmosphere_V4/`; each file name is its Studio path. V3 = V2's four
scripts (unchanged) plus three that belong with them and had never been saved:

| File | Studio location | Type |
|---|---|---|
| ServerScriptService.World.Revival.luau | `ServerScriptService.World.Revival` | Script (new to the repo) |
| StarterPlayer.StarterPlayerScripts.Features.Revival.luau | `StarterPlayer.StarterPlayerScripts.Features.Revival` | LocalScript (new to the repo) |
| StarterPlayer.StarterPlayerScripts.Features.Music.luau | `StarterPlayer.StarterPlayerScripts.Features.Music` | LocalScript (new to the repo) |

- **Revival** (owner: "create a changing map, from dead to alive"): the world comes back to life as it is restored.
  Server sets Workspace attributes `Revival` (0..1, whole server) and `AreaLife_<id>`; the client shows tumbleweeds on
  dead ground and more life as areas recover.
- **Music:** calm tracks (`WorldConfig.Music.Calm`) shuffled with a quiet gap; a tense track during a sandstorm;
  volume from the LocalPlayer attribute MusicVolume (GameUI Settings).

---
## Carried over from the previous SPEC (still accurate unless changed above)

Roadmap Phase 7 (world atmosphere and polish). Native Luau source of every script in `WorldAtmosphere_V2/`; each file name is its Studio path.

| File | Studio location | Type |
|---|---|---|
| ReplicatedStorage.Shared.World.WorldConfig.luau | `ReplicatedStorage.Shared.World.WorldConfig` | ModuleScript (Folder `World` in Shared) |
| ServerScriptService.World.Atmosphere.luau | `ServerScriptService.World.Atmosphere` | Script (Folder `World`) |
| StarterPlayer.StarterPlayerScripts.Features.WorldClient.luau | `StarterPlayer.StarterPlayerScripts.Features.WorldClient` | LocalScript |
| StarterPlayer.StarterPlayerScripts.GrassWind.luau | `StarterPlayer.StarterPlayerScripts.GrassWind` | LocalScript (existed before; first save, changed for storms) |

## Day and night (Atmosphere, server)
- One full day lasts `DayLength` 1200 s (20 min); the night (18:00 to 06:00) takes `NightShare` 1/3 of it. Starts at 09:00. Lighting.ClockTime is updated 10 times a second.
- Setting ClockTime from elsewhere (the admin panel's time command) moves the clock there; it carries on from that hour.

## Weather (Atmosphere, server)
- Workspace attribute `Weather`: "Clear", "Sandstorm" or "Heatwave" (V2 adds Heatwave). Every 90 to 180 s (random) the server checks: by day (10:00 to 16:30) a heatwave starts with chance 0.45 and lasts 80 to 130 s; otherwise a sandstorm starts with chance 0.5 and lasts 70 to 110 s (any hour). One weather at a time. A heatwave also ends when the clock passes 17:30. Setting the attribute by hand starts or ends one.
- Roughly one weather every 2 to 5 minutes; V1 checked every 300 to 480 s.

## On each screen (WorldClient)
- **Lighting:** keyframes by hour in `WorldConfig.Light` (night, dawn 06:00, morning 07:30, hazy noon 13:00, afternoon 16:00, golden sunset 17:36, dusk 18:18, night from 19:00), smoothly blended: Brightness, Ambient, OutdoorAmbient, ColorShift_Top, ExposureCompensation, the Atmosphere (density, haze, glare, colours) and a colour grade (ColorCorrection "WorldGrade"). The night is a cosy, playable blue under stars and moon.
- **Sandstorm:** blends in and out over 10 s: dense orange haze, blowing sand streaks and dust clouds streaming downwind past the camera, thicker tan clouds, the storm's howl; the grass wind blows up to 2.8 times harder (WorldClient sets the LocalPlayer attribute `StormStrength`, GrassWind reads it).
- **Heatwave (V2):** blends in over 14 s: bleached glaring warm haze (Atmosphere density 0.34, haze 3.4, glare 2.2), brighter light, +0.25 exposure, warm tint, more saturation and contrast, a slight blur (BlurEffect "HeatBlur", size 2; none in ReducedEffects), clouds thin out, and a strong shimmer (45 per second) over all dry ground, not over green or water. Numbers in `WorldConfig.Heat`.
- **Heat haze and clouds:** a faint shimmer rises over sand around midday (clear weather); Terrain clouds drift (cover 0.45).
- **Particles:** dust motes by day; fireflies over green ground at night (green = Grass, LeafyGrass or Ground under the player, probed twice a second).
- **Sounds** (SoundGroup "Ambience", volume = Settings' SfxVolume): desert wind over sand, birds over green ground by day, crickets at night (louder where green), the storm's howl; running water at the pond, and at each hidden spring once it is found (3D).
- **Night lights:** a warm PointLight in the market and a soft blue one over the pond, brightening as night falls (made on each screen; the map itself is unchanged).
- ReducedEffects thins the particles and drops the shimmer.

## GrassWind
- Gusting grass wind (Workspace.GlobalWind) as before, multiplied by 1 + 1.8 x StormStrength.

## Sounds (WorldConfig.Sounds; Creator Store)
DesertWind 9114057128, Crickets 9112764040, Birds 9112835068, Stream 9119646409 (Pro Sound Effects); Sandstorm 81404060588532 ("Howling Wind", DistroKid); tool sounds BottlePour 9113555949, CanTrickle 9126175714, HoseSpray 9120592189, BucketSplash 9114081514 (Pro Sound Effects; used by WaterSystem_V7 ToolEffects). All checked to load.

## Dependencies
- WaterSystem_V7 (WaterSource tags and spring attributes), GameUI_V2 (SfxVolume, ReducedEffects settings), the map's Market and PondWaterSource.

## Not verified
- The sounds were checked to load, not listened to. Studio caps frame rate at ~15 fps when unfocused, so performance was compared with and without these scripts (no difference), not measured absolutely.

## V2 notes
- WorldConfig now also holds the Music and extra Sounds entries (grass growth, camel) that were added in Studio after V1; they belong to other features (Features.Music, ToolEffects, CamelRider), saved here only because they live in the same file.
- Not verified: a weather starting on its own was not seen; heatwave, sandstorm and night were each shown by forcing the Weather attribute / clock and checked on screen. Studio frame rate limits mean performance was not measured.
