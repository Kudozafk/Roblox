# WorldAtmosphere — Version History

## WorldAtmosphere_V14 — 2027-01-02 (CURRENT)
- No sandstorms or heatwaves on lobby servers; day and night stay. Deserts are unchanged.
- Tested in Studio: a storm set by hand in the lobby is cleared.
- Approved: "approve" (2027-01-02, 03:43), to the report that said the mobile, lobby and fresh-save work all wait for it.
- Changed scripts match Studio by checksum.
- Previous version: WorldAtmosphere_V13, kept in `ARCHIVE/WorldAtmosphere_V13/`.

## WorldAtmosphere_V13 — 2027-01-01 (archived)
- Sandstorm sight by goggles tier.
- Approved: "yes should be linked do everything you haveto" (2027-01-01), to the list that asked about the pass icons, the Luck Boost, the unfinished bundles and saving everything to GitHub.
- Changed scripts match Studio by length and checksum.
- Previous version: WorldAtmosphere_V12, kept in `ARCHIVE/WorldAtmosphere_V12/`.

## WorldAtmosphere_V12 — 2027-01-01 (archived)
- Blends into the enhanced light of `GraphicsConfig.Light` by the graphics quality (GraphicsQuality_V1). On Performance every number is the old one.
- The story and ending scenes get the original sun height, sky light and shadow softness.
- Approved: "approve" (2027-01-01), to the report on the graphics overhaul with the Performance, Balanced and Ultra presets.
- Changed scripts match Studio by length and checksum.
- Previous version: WorldAtmosphere_V11, kept in `ARCHIVE/WorldAtmosphere_V11/`.

## WorldAtmosphere_V11 — 2027-01-01 (archived)
- No storm starts over the fireworks of 50% and 100% nor the final film (`CalmUntil`).
- Approved: "approved" (2027-01-01), to the report on the Aqua Exo-Suit with its charged bomb and steady beam, with which the milestone rewards and the Legendary Water Cloak were also waiting.
- Changed scripts match Studio by length and checksum.
- Previous version: WorldAtmosphere_V10, kept in `ARCHIVE/WorldAtmosphere_V10/`.

## WorldAtmosphere_V10 — 2027-01-01 (archived)
- The first weather of a server is a sandstorm, 150-210 s after the first player starts playing (+12 s warning). After it the old rhythm goes on.
- New `WeatherNews`: a banner with a count before any weather, and a wall of sand that rolls in before a sandstorm.
- Light in the air: a thin Atmosphere by day, sun rays, soft bloom, metal that mirrors the sky (`WorldConfig.Scatter`), and new `LightScatter`: glows round lamps and sun shafts through gaps. Roblox lights have no volumetric switch; this draws what it would do.
- The goggles' Storm sight thins the storm.
- Approved: "approved everything, if i make the items available for sale does the game need to be published?" (2027-01-01), to the report on the goggles, lighting, sandstorm, heat wave, bridge and shop pop-ups, and the earlier reports still waiting (drone, Hydro Beam and Water Dash; artifact discovery scenes; the dev tool for them).
- Changed scripts match Studio by length and checksum.
- Previous version: WorldAtmosphere_V9, kept in `ARCHIVE/WorldAtmosphere_V9/`.

## WorldAtmosphere_V9 — 2027-01-01 (archived)
- Sandstorms slow riding and flying too, by one shared rule. Owner: "for the sandstorm it needs to affect everything even if you're riding something".
- Approved: "this all approved so save to github" (2027-01-01).
- Previous version: WorldAtmosphere_V8, kept in `ARCHIVE/WorldAtmosphere_V8/`.

## WorldAtmosphere_V8 — 2026-12-31
- Light for the sky view.
- Approved: "approved" (2026-12-31), to the sky view, shared artifacts and scarab bonuses with friends.
- Previous version: WorldAtmosphere_V7, kept in `ARCHIVE/WorldAtmosphere_V7/`.

## WorldAtmosphere_V7 — 2026-12-29
- The "coming alive" notices are not repeated on every join.
- Changed `World.Revival`.
- Approved: "yes approved" (2026-12-29), to the question whether the no-grass areas and these fixes are approved.
- Previous version: WorldAtmosphere_V6, kept in `ARCHIVE/WorldAtmosphere_V6/`.

## WorldAtmosphere_V6 — 2026-12-27
- Water colours and falls match OasisWater_V1; tumbleweeds are real twig meshes.
- Approved: "approve" (2026-12-27), answering a report that said it would save this work and the older fixes with it.
- Previous version: WorldAtmosphere_V5, kept in `ARCHIVE/WorldAtmosphere_V5/`.

## WorldAtmosphere_V5 — 2026-12-27
- Darker night, new moon and stars, a sandstorm that really hides the view, a hotter heatwave, stronger storm slowdown (6, or 12 with boots).
- Cause fixed: Lighting had no Sky, so the Atmosphere never drew. Adds `Lighting.DesertSky`.
- Approved: "approve", then "Everything" when asked which work it covered (2026-12-27). All 7 scripts match Studio by length and checksum.
- Previous version preserved in `ARCHIVE/WorldAtmosphere_V4/`.

## WorldAtmosphere_V4 — 2026-12-06 (archived)
- Day 7 minutes, night 5 minutes (12 in all); storms are random every 15-23 minutes after a 10-minute calm buffer; walking players are slowed in a sandstorm.
- Streaming: the market tent's night light is re-added whenever the tent streams in; the pond light finds `PondWaterSource` inside the persistent `WaterSources` model.
- Approved: "approved" (2026-12-06), scope chosen as "Everything in Studio" (streaming plus all other unsaved work). Each file matches Studio by byte length and checksum. Not verified: a real phone, two players at once.
- Previous version preserved in `ARCHIVE/WorldAtmosphere_V3/`.

## WorldAtmosphere_V3 — 2026-12-05 (archived)
- Adds Revival (server and client) and Music, which belong to the world's atmosphere and were never saved. V2's four
  scripts unchanged.
- Approved: "approved", then "save everything where it belongs" (2026-12-05). All 7 files match Studio by git blob SHA-1.
- Previous version preserved in `ARCHIVE/WorldAtmosphere_V2/`.

## WorldAtmosphere_V2 — 2026-12-05 (archived)
- Day and night, sandstorms and a new super-hot-haze Heatwave now happen at random and more often: weather checked every 90 to 180 s (V1: 300 to 480 s); by day 45% chance of a heatwave, else 50% sandstorm; each lasts 1 to 2 minutes.
- Heatwave look: bleached glaring haze, slight blur, strong shimmer over all dry ground (WorldConfig.Heat, WorldClient, Atmosphere).
- Owner asks: "re-add the day and night cycle, the sand storm and the super hot haze to randomly happen", then "a bit more often". Approved: "approved".
- Playtests: heatwave, sandstorm and night shown on screen, clock moves, console clean; a weather starting by itself was not watched. 3 changed scripts match Studio by length (6881, 3044, 14903 bytes); GrassWind unchanged.
- Archived: ARCHIVE/WorldAtmosphere_V1/.

## WorldAtmosphere_V1 — 2026-11-27
- First approved version: 20-minute day and night with blended lighting and a cosy night; sandstorms; heat haze and clouds; dust and fireflies; wind, birds, crickets, storm and water sounds; night lights at the market and pond; GrassWind blows harder in storms (first save of GrassWind).
- Owner choices: 20 min with a cosy night; weather: sandstorms, heat haze and clouds.
- Approved: "approve". Playtests: clock ran at the right speed (0.03 h per 2 s) and followed a ClockTime set from the server; morning, sunset, night (tuned after a first pass was too dark) and a sandstorm checked on screen; storm sound 0.8, haze 0.6; birds 0.45 by the green pond by day, crickets at night; pond water sound playing, springs silent until found; market and pond lights on at night; console clean. All 4 scripts match Studio byte for byte.
