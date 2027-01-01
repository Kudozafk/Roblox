-- WorldConfig: the numbers of the world's atmosphere (roadmap Phase 7). Every value is TBD: tune here.
-- The server (ServerScriptService.World.Atmosphere) runs the clock and the weather; every screen
-- (StarterPlayerScripts.Features.WorldClient) blends the lighting, particles and sounds from them.
local rgb = Color3.fromRGB

local WorldConfig = {}

-- One full day and night lasts DayLength seconds; the night (18:00 to 06:00) takes NightShare of it.
-- (2026-12-06, owner: "day cycle 7 minutes, night cycle 5 minutes") 12 minutes in all, 5 of them night (was 20 / a third)
WorldConfig.DayLength = 720
WorldConfig.NightShare = 5 / 12
WorldConfig.StartClock = 9

-- Sandstorms: every CheckEvery seconds (a random value in the range) one starts with chance Chance and lasts Duration
-- seconds. Screens blend in and out over BlendSeconds. The Workspace attribute Weather is "Clear" or "Sandstorm"
-- (setting it by hand starts or ends one).
-- (2026-12-05, owner: "re-add the day and night cycle, the sand storm and the super hot haze to randomly happen")
-- Weather is checked more often (was 300-480 s; then 150-300; owner: "a bit more often" -> 90-180), and a third kind, "Heatwave" (a super hot haze), can start by day
-- (Heatwave.Hours): it is tried first, with its own chance, then a sandstorm.
-- (2026-12-06, owner: "storms are rng every 15-23 minutes with 10 minute buffer") No weather for the first Buffer
-- seconds of a server; after that one comes Every seconds (a random value in the range) after the last one ended. Each
-- one is a heatwave (by day, with Heatwave.Chance) or else a sandstorm. Chance and CheckEvery are no longer used.
-- Slow: walk speed share during a sandstorm, everywhere but the Ever Oasis (the spawn): on foot, riding and
-- flying alike (2027-01-01; World.StormSlow).
-- (2027-01-01, owner: "a sandstorm in the first 5 minutes of the game so keep players hooked") First: the first weather of a
-- server is always a sandstorm, this many seconds after the first player is really playing (past the title and the
-- story). After it the old rhythm goes on. Warn: seconds the screens say "it is coming" before it blows. Buffer: the first
-- weather comes by then at the latest, even if nobody has left the title yet.
WorldConfig.Weather = { Buffer = 600, First = { 150, 210 }, Warn = 12, Every = { 900, 1380 }, Duration = { 70, 110 }, BlendSeconds = 10, Slow = 0.375, -- (2026-12-27, owner) 6 of 16; the boots make it 12
	Heatwave = { Chance = 0.45, Duration = { 80, 130 }, Hours = { 10, 16.5 }, BlendSeconds = 14 } }

-- The lighting through the day: keyframes by ClockTime (0-24), blended in between.
-- bright: Lighting.Brightness; ambient / outdoor: Ambient / OutdoorAmbient; shift: ColorShift_Top; exposure;
-- density, haze, glare, color, decay: the Atmosphere; tint, saturation: the colour grade.
-- The sun sets at about 18:00 and rises at about 06:00, so sunset is at 17.6, dusk at 18.3 and night from 19.
-- (2026-12-27) The Atmosphere only draws when Lighting holds a Sky (Lighting.DesertSky, added today for the moon). Before
-- that its numbers never showed, so by day density / haze / glare were 0 here. (2027-01-01) Now the day has its own thin, sunlit air.
-- (2026-12-27, owner: "make the night time darker") bright was 2, ambient 95,105,150, outdoor 128,142,196, exposure 0.4
local NIGHT = { bright = 1.3, ambient = rgb(44, 53, 94), outdoor = rgb(60, 74, 124), shift = rgb(120, 145, 220), exposure = 0.05,
	density = 0.3, haze = 1.2, glare = 0, color = rgb(30, 42, 84), decay = rgb(18, 24, 56), tint = rgb(208, 220, 255), saturation = -0.05 }
WorldConfig.Light = {
	{ t = 0, look = NIGHT },
	{ t = 5, look = NIGHT },
	{ t = 6, look = { bright = 2.2, ambient = rgb(170, 130, 115), outdoor = rgb(205, 155, 130), shift = rgb(255, 170, 120), exposure = 0.15,
		density = 0.27, haze = 1.7, glare = 0.5, color = rgb(255, 190, 150), decay = rgb(255, 140, 90), tint = rgb(255, 226, 206), saturation = 0.05 } },
	{ t = 7.5, look = { bright = 3, ambient = rgb(150, 125, 95), outdoor = rgb(175, 145, 110), shift = rgb(255, 236, 205), exposure = 0,
		density = 0.21, haze = 0.9, glare = 0.3, color = rgb(214, 222, 240), decay = rgb(255, 220, 170), tint = rgb(255, 252, 245), saturation = 0.05 } },
	{ t = 13, look = { bright = 3.4, ambient = rgb(150, 125, 95), outdoor = rgb(180, 150, 115), shift = rgb(255, 246, 228), exposure = 0,
		density = 0.19, haze = 0.7, glare = 0.25, color = rgb(226, 226, 236), decay = rgb(255, 226, 172), tint = rgb(255, 250, 240), saturation = 0.08 } },
	{ t = 16, look = { bright = 3.2, ambient = rgb(150, 125, 95), outdoor = rgb(175, 145, 110), shift = rgb(255, 230, 195), exposure = 0,
		density = 0.21, haze = 1, glare = 0.35, color = rgb(226, 220, 226), decay = rgb(255, 210, 160), tint = rgb(255, 248, 238), saturation = 0.06 } },
	{ t = 17.6, look = { bright = 2.4, ambient = rgb(185, 130, 110), outdoor = rgb(220, 155, 125), shift = rgb(255, 150, 90), exposure = 0.15,
		density = 0.28, haze = 1.9, glare = 0.7, color = rgb(255, 170, 120), decay = rgb(255, 110, 60), tint = rgb(255, 218, 192), saturation = 0.1 } },
	{ t = 18.3, look = { bright = 1.6, ambient = rgb(125, 110, 150), outdoor = rgb(150, 135, 190), shift = rgb(170, 130, 200), exposure = 0.3,
		density = 0.29, haze = 1.5, glare = 0.1, color = rgb(150, 120, 180), decay = rgb(140, 90, 150), tint = rgb(225, 212, 250), saturation = 0 } },
	{ t = 19, look = NIGHT },
	{ t = 24, look = NIGHT },
}

-- What a sandstorm does to the look at full strength (blended in by the storm's strength).
-- (2026-12-27, owner: "make the sandstorm harder to see in") density was 0.6. gust: how much the density swings as gusts
-- roll by; nightDim: how dark the sand is at night; streaks / puffs: particles per second.
-- exposure: added by day, so the sand glows with the hidden sun.
WorldConfig.Storm = { density = 0.83, gust = 0.05, haze = 2.5, glare = 0.25, color = rgb(255, 152, 100), decay = rgb(255, 166, 110), brightScale = 0.75, exposure = 0.35,
	nightDim = 0.22, saturation = 0, streaks = 420, puffs = 60,
	tint = rgb(255, 226, 196), cloudCover = 0.85, cloudColor = rgb(214, 170, 120), wind = Vector3.new(26, 0, 12) }
-- (wind: the direction the storm's sand blows; the grass wind itself is GrassWind's, stronger in a storm.)
-- What a heatwave does at full strength: bleached, glaring, warm haze, a slight blur and strong shimmer over all dry
-- ground (not only sand). blur: BlurEffect size; shimmerRate: shimmer particles per second.
-- (2026-12-27, owner: "make the heat wave feel hotter with visuals") sunSize: the sun swells (degrees); bloom / rays: the
-- glare; edge: how strong the burning screen edge is (0 to 1); pulse: seconds for one slow throb of the heat; wisps /
-- embers: hot air and glowing motes rising from dry ground, per second.
WorldConfig.Heat = { density = 0.27, haze = 2.4, glare = 1.5, color = rgb(255, 214, 160), decay = rgb(255, 150, 84), brightScale = 0.92,
	exposure = -0.12, tint = rgb(255, 226, 190), saturation = 0.1, contrast = 0.12, blur = 2, cloudCover = 0.05, shimmerRate = 45,
	sunSize = 30, bloom = 0.4, rays = 0.16, edge = 0.45, pulse = 5, wisps = 26, embers = 16 }
-- (2027-01-01, owner: "emissive lighting, volumetric scattering ... make everything come more to life")
-- Bloom: what glows (emissive masks, neon, lamps, the sun on metal) spills a little light around it: {day, night}. Rays: the sun's
-- rays, {high sun, low sun}. Specular: how much of the sky metal and wet things mirror (Lighting.EnvironmentSpecularScale).
-- Halo, Shaft: Features.LightScatter: glows in the air round lamps (least: the smallest light range that gets one; width: share
-- of the range; day, night, storm: strength) and sun beams through gaps (gap: studs from light to shade; strength: 1 = solid).
WorldConfig.Scatter = {
	Bloom = { intensity = { 0.26, 0.4 }, threshold = { 1.6, 1.3 }, size = 30 }, Rays = { strength = { 0.035, 0.14 }, spread = 0.55 }, Specular = 0.4,
	Glow = "rbxassetid://85572975361478", Mote = "rbxasset://textures/particles/sparkles_main.dds",
	Halo = { most = 14, reach = 190, least = 20, width = 0.36, day = 0.1, night = 0.62, storm = 0.8 },
	Shaft = { most = 7, reach = 70, search = 90, gap = 5, strength = 0.2, noon = rgb(255, 246, 222), low = rgb(255, 200, 140) },
}
WorldConfig.Clouds = { cover = 0.45, density = 0.55, color = rgb(255, 255, 255) }

-- Sounds (Creator Store, Pro Sound Effects unless noted).
-- (2026-11-30) Background music (Features.Music): the calm tracks play shuffled with a quiet gap between them; when a
-- sandstorm rolls in the calm track fades out (it resumes where it stopped afterwards) and a tense track fades in.
-- All Creator Store music licensed for Roblox (DistroKid / APM).
WorldConfig.Music = {
	Calm = {
		"rbxassetid://84679952712764", -- Soft Sands Of Serenity
		"rbxassetid://95789234925843", -- Sand Stone Echoes of Peace
		"rbxassetid://103198544664262", -- Arabian Sands Reverie
		"rbxassetid://136073645723367", -- Stars above the caravan
		"rbxassetid://138183693923881", -- Mystic Sunset in the Arabian Desert
	},
	Storm = {
		"rbxassetid://9043173954", -- Battle Divine (percussion only, APM)
		"rbxassetid://9048541013", -- Battleground (APM)
	},
	CalmVolume = 0.35,
	StormVolume = 0.45,
	Gap = { 15, 35 }, -- seconds of quiet between calm tracks
	FadeSeconds = 3,
	DefaultVolume = 0.6, -- the Settings slider (LocalPlayer attribute MusicVolume) before it is touched
}

WorldConfig.Sounds = {
	-- (2026-11-30) grass springing up where water lands (ToolEffects), the camel (CamelRider)
	GrassGrow = "rbxassetid://102870135066164",
	GrassGrowSoft = "rbxassetid://100303349931924",
	CamelStep = "rbxassetid://98912102275037",
	CamelSnort = "rbxassetid://9113630351",
	CamelBells = "rbxassetid://124115971854780",
	DesertWind = "rbxassetid://9114057128",
	Crickets = "rbxassetid://9112764040",
	Birds = "rbxassetid://9112835068",
	Stream = "rbxassetid://9119646409",
	-- (2026-12-25) the old storm wind (rbxassetid://81404060588532, "Howling Wind") was "not approved for the requester" and never played; the storm now loops the desert wind, which WorldClient plays louder as the storm grows
	Sandstorm = "rbxassetid://9114057128",
	BottlePour = "rbxassetid://9113555949",
	CanTrickle = "rbxassetid://9126175714",
	HoseSpray = "rbxassetid://9120592189",
	BucketSplash = "rbxassetid://9114081514",
}

-- Ground materials that count as green (restored) for the ambience and fireflies.
WorldConfig.GreenMaterials = { Grass = true, LeafyGrass = true, Ground = true }

return WorldConfig
