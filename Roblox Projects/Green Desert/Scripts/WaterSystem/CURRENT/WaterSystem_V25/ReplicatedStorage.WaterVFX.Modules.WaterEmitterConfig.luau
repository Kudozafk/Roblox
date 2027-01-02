-- WaterEmitterConfig (2026-12-06, owner brief "Universal Water VFX & SFX System"): the one place every water number
-- lives. Six source profiles (the brief's Bottle, Bucket, Sprayer, Jug, Water Gun, Sprinkler, plus the Terraformer's
-- Blast) share ONE impact system (WaterImpactController) and ONE audio controller (WaterAudioController); a profile
-- only changes how water leaves the tool and how hard it lands. Change values here, not in the effects.
--
-- Game tool -> profile (the game's tools are not named like the brief's):
--   WaterBottle -> Bottle      WaterBucket -> Bucket     CamelWater -> Camel (from its mouth)
--   WaterSprayer -> Sprayer    WateringCan -> Jug        (WaterGun: unused since the Blaster was replaced by the Dual Water Guns, profile DualGun)
--   WaterTank -> Sprinkler     Terraformer -> Blast
--
-- Profile fields:
--   flight         seconds in the air: { fixed = s } or { speed = studs/s, min = s, max = s } (server and screens agree;
--                  the server turns ground green only when this time is up, so growth never starts before contact)
--   hold           extra seconds after the water lands before the ground turns green (the Magic Water Staff's seal and
--                  whirlpool play in that time; 0 for every other tool)
--   streamWidth    width of the water rope (RealWater beam), studs; 0 = droplets only
--   dropletCount   droplets thrown out on impact (scaled by quality)
--   dropletSize    { min, max } studs
--   splash         splash meshes to pick from (SplashAssets: Small, Medium, Large, Wide, Narrow)
--   splashRadius   splash width multiplier;  splashHeight  splash height multiplier
--   mistDensity    0-1 mist on impact;        impactStrength 0-1.5 (bigger crown, faster droplets, more tendrils)
--   waterVolume    wet patch size and how many ripples spread;  soundIntensity 0-1 (impact volume)
--   impactBank     which splash sounds: light, medium or heavy
--   emission       { ids = {...}, pitch, volume, seconds }: the source sound (variations picked at random)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local C = {}

local function id(n)
	return "rbxassetid://" .. n
end

-- ---------- source profiles ----------
C.Profiles = {
	Bottle = {
		flight = { fixed = 0.32 }, streamWidth = 0.16, dropletCount = 8, dropletSize = { 0.1, 0.2 },
		splash = { "Small", "Medium" }, splashRadius = 0.85, splashHeight = 0.9, mistDensity = 0.15,
		impactStrength = 0.6, waterVolume = 0.8, soundIntensity = 0.75, impactBank = "medium",
		emission = { ids = { id(9113555949), id(9126176065), id(9126175899) }, pitch = 1.15, volume = 0.6, seconds = 0.55 },
	},
	Bucket = {
		flight = { fixed = 0.42 }, streamWidth = 2.4, dropletCount = 18, dropletSize = { 0.18, 0.35 },
		splash = { "Large", "Wide" }, splashRadius = 1.15, splashHeight = 1.05, mistDensity = 0.6,
		impactStrength = 1.3, waterVolume = 1.6, soundIntensity = 1, impactBank = "heavy",
		emission = { ids = { id(9114081514), id(9117822127) }, pitch = 1.12, volume = 0.9, seconds = 1.4 },
	},
	Sprayer = {
		flight = { speed = 40, min = 0.2, max = 0.6 }, streamWidth = 0, dropletCount = 4, dropletSize = { 0.05, 0.1 },
		splash = { "Small" }, splashRadius = 0.45, splashHeight = 0.4, mistDensity = 1,
		impactStrength = 0.3, waterVolume = 0.6, soundIntensity = 0.45, impactBank = "light",
		emission = { ids = { id(9119525847) }, pitch = 1.25, volume = 0.55, seconds = 0.3 },
	},
	Jug = {
		flight = { fixed = 0.42 }, streamWidth = 0.22, dropletCount = 9, dropletSize = { 0.12, 0.24 },
		splash = { "Medium", "Small" }, splashRadius = 0.8, splashHeight = 0.85, mistDensity = 0.3,
		impactStrength = 0.8, waterVolume = 1, soundIntensity = 0.7, impactBank = "medium",
		emission = { ids = { id(9126175714), id(9126176065), id(9126175899) }, pitch = 1.05, volume = 0.75, seconds = 0.5 },
	},
	WaterGun = {
		flight = { speed = 55, min = 0.18, max = 0.75 }, streamWidth = 0.42, dropletCount = 14, dropletSize = { 0.1, 0.22 },
		splash = { "Narrow" }, splashRadius = 0.95, splashHeight = 1.15, mistDensity = 0.6,
		impactStrength = 1.1, waterVolume = 0.9, soundIntensity = 0.9, impactBank = "medium",
		emission = { ids = { id(9119991930) }, pitch = 1.15, volume = 0.6, seconds = 0.4 },
	},
	Sprinkler = {
		flight = { speed = 30, min = 0.3, max = 0.7 }, streamWidth = 0.22, dropletCount = 6, dropletSize = { 0.08, 0.16 },
		splash = { "Small" }, splashRadius = 0.75, splashHeight = 0.65, mistDensity = 0.7,
		impactStrength = 0.45, waterVolume = 0.9, soundIntensity = 0.55, impactBank = "light",
		emission = { ids = { id(9120592189) }, pitch = 1, volume = 0.55, seconds = 0.4 },
	},
	-- (2026-12-07) Dual Water Guns: short bursts, a medium splash (between the bottle's trickle and a bucket dump)
	DualGun = {
		flight = { speed = 50, min = 0.15, max = 0.5 }, streamWidth = 0.3, dropletCount = 10, dropletSize = { 0.1, 0.2 },
		splash = { "Medium", "Narrow" }, splashRadius = 0.9, splashHeight = 0.95, mistDensity = 0.4,
		impactStrength = 0.85, waterVolume = 0.85, soundIntensity = 0.75, impactBank = "medium",
		emission = { ids = { id(9119525847) }, pitch = 1.3, volume = 0.55, seconds = 0.22 },
	},
	-- (2026-12-09) Magic Water Staff: a fast water conduit, then the seal and whirlpool (`hold`) before the oasis wave
	-- turns the ground green. Its look and sound are MagicStaffFX's; these numbers set the timing.
	Staff = {
		flight = { speed = 70, min = 0.2, max = 0.55 }, hold = 0.65, streamWidth = 0.32, dropletCount = 12, dropletSize = { 0.1, 0.2 },
		splash = { "Medium", "Wide" }, splashRadius = 1, splashHeight = 1, mistDensity = 0.5,
		impactStrength = 1, waterVolume = 1.2, soundIntensity = 0.8, impactBank = "medium",
		emission = { ids = { id(9119991930) }, pitch = 1.6, volume = 0.35, seconds = 0.5 },
	},
	-- (2026-12-26, camel rework) the camel's own jet (Shared.Camel.CamelVFX draws it; CamelConfig.Spit has the same speed)
	Camel = {
		flight = { speed = 58, min = 0.32, max = 0.8 }, streamWidth = 1.2, dropletCount = 18, dropletSize = { 0.18, 0.35 },
		splash = { "Large", "Wide" }, splashRadius = 1.15, splashHeight = 1.05, mistDensity = 0.6,
		impactStrength = 1.3, waterVolume = 1.6, soundIntensity = 1, impactBank = "heavy",
		emission = { ids = { id(9114081514) }, pitch = 1, volume = 0.9, seconds = 1.2 },
	},
	Blast = {
		flight = { speed = 60, min = 0.2, max = 0.75 }, streamWidth = 0.5, dropletCount = 20, dropletSize = { 0.18, 0.34 },
		splash = { "Large", "Wide" }, splashRadius = 1.3, splashHeight = 1.2, mistDensity = 0.7,
		impactStrength = 1.4, waterVolume = 1.8, soundIntensity = 1, impactBank = "heavy",
		emission = { ids = { id(9120592189) }, pitch = 0.7, volume = 0.9, seconds = 0.45 },
	},
}

-- the game's tools -> a profile (and an optional size multiplier for that tool)
C.ToolProfile = {
	WaterBottle = { "Bottle" },
	WaterBucket = { "Bucket" },
	CamelWater = { "Camel", 1.35 },
	WaterSprayer = { "Sprayer" },
	WateringCan = { "Jug" },
	WaterTank = { "Sprinkler" },
	Terraformer = { "Blast" },
	DualWaterGuns = { "DualGun" },
	MagicWaterStaff = { "Staff" },
}

function C.profileFor(toolId)
	local entry = C.ToolProfile[toolId or ""] or { "Jug" }
	return C.Profiles[entry[1]], entry[1], entry[2] or 1
end

-- Seconds the water is in the air from `distance` studs away. The server waits this long before the ground turns
-- green; the screens fly the stream for the same time (the server sends it with the effect).
function C.flightTime(toolId, distance)
	local profile = C.profileFor(toolId)
	local f = profile.flight
	local hold = profile.hold or 0
	if f.fixed then
		return f.fixed + hold
	end
	return math.clamp((distance or 0) / f.speed, f.min, f.max) + hold
end

-- ---------- timing of one impact (seconds after contact; time-based, any frame rate) ----------
C.Timing = {
	crownRise = 0.11, -- central splash reaches full height
	crownFall = 0.38, -- then sinks, spreads and clears
	tendrilLife = 0.42,
	ringLife = 0.55, -- outward ring
	wetGrow = 0.35, wetHold = 2.2, wetFade = 1.6, -- ground moisture
	rippleGap = 0.16, rippleLife = 0.9, -- final spread
	dropletLife = { 0.35, 0.7 },
}

-- ---------- quality levels ----------
-- maxImpacts: splashes alive at once on this screen (more fall back to a cheap particle splash)
-- maxParts: splash meshes alive at once (past 70% of it, new splashes skip tendrils and mesh droplets)
-- Satellite splashes (the bucket's side splashes, the can's extra streams, the jet's second hit) are always light:
-- crown, damp patch, one ripple and particles only.
C.Quality = {
	LOW = { maxImpacts = 4, maxParts = 24, mesh = true, tendrils = 0, meshDroplets = 0, droplets = 0.4, mist = 0, ripples = 1, wet = true, glints = 0 },
	MEDIUM = { maxImpacts = 8, maxParts = 45, mesh = true, tendrils = 2, meshDroplets = 2, droplets = 0.7, mist = 0.6, ripples = 2, wet = true, glints = 2 },
	HIGH = { maxImpacts = 14, maxParts = 70, mesh = true, tendrils = 4, meshDroplets = 4, droplets = 1, mist = 1, ripples = 3, wet = true, glints = 4 },
}

-- LOW with the Settings switch ReducedEffects, MEDIUM on phones and tablets (HIGH if their graphics are set high),
-- otherwise from the player's graphics level. A WaterQuality attribute on the player (LOW / MEDIUM / HIGH) wins.
function C.quality()
	if not RunService:IsClient() then
		return "MEDIUM", C.Quality.MEDIUM
	end
	local player = Players.LocalPlayer
	local forced = player and player:GetAttribute("WaterQuality")
	if forced and C.Quality[forced] then
		return forced, C.Quality[forced]
	end
	if player and player:GetAttribute("ReducedEffects") == true then
		return "LOW", C.Quality.LOW
	end
	local ok, level = pcall(function()
		return UserSettings().GameSettings.SavedQualityLevel.Value
	end)
	level = if ok then level else 0
	local handheld = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local name
	if handheld then
		name = if level >= 8 then "MEDIUM" else "LOW"
	elseif level == 0 then
		name = "HIGH" -- automatic
	elseif level <= 3 then
		name = "LOW"
	elseif level <= 7 then
		name = "MEDIUM"
	else
		name = "HIGH"
	end
	return name, C.Quality[name]
end

-- ---------- look ----------
C.Look = {
	waterColor = Color3.fromRGB(175, 222, 255), -- splash meshes (Glass); a touch of blue so it reads on pale sand
	waterTransparency = 0.24,
	wetColor = Color3.fromRGB(92, 66, 42), -- damp sand
	wetTransparency = 0.38,
	ringColor = Color3.fromRGB(225, 245, 255),
}

-- Textures (uploaded assets). WetPatch and RippleRing come from WaterImpactProject/ExportAssets/Textures (uploaded
-- 2026-12-06; decals 80370999523063 / 82171110852448, their images below). An empty entry uses a plain stand-in.
C.Textures = {
	WetPatch = "rbxassetid://71090478860094",
	RippleRing = "rbxassetid://122404973703891",
	Streak = "rbxassetid://86045147520991", -- RealWater droplet streak
	Spray = "rbxassetid://76481125380229",
	Mist = "rbxassetid://123191954724263",
	Glint = "rbxassetid://118483406354703",
}

-- ---------- audio (WaterAudioController) ----------
-- Five independent layers. volume / pitch / pitchRandom / rolloff {min, max} / cooldown (seconds between plays of the
-- layer from one source) / duck (each play within duckWindow seconds lowers the next by this much, to duckFloor).
C.Audio = {
	Layers = {
		Emission = { volume = 1, pitchRandom = 0.05, rolloff = { 8, 90 }, cooldown = 0.12, duck = 0.18, duckFloor = 0.45 },
		Travel = { volume = 0.12, pitchRandom = 0.08, rolloff = { 6, 50 }, cooldown = 0.35, duck = 0.25, duckFloor = 0.3 },
		Impact = { volume = 1, pitchRandom = 0.08, rolloff = { 8, 80 }, cooldown = 0.06, duck = 0.22, duckFloor = 0.35 },
		Settle = { volume = 0.2, pitchRandom = 0.1, rolloff = { 5, 45 }, cooldown = 0.8, duck = 0.3, duckFloor = 0.3 },
		Growth = { volume = 1, pitchRandom = 0.12, rolloff = { 6, 70 }, cooldown = 0.22, duck = 0.2, duckFloor = 0.4 },
	},
	duckWindow = 1.2,
	-- banks: { ids, volume, pitch, seconds (cut after; nil plays it all) }
	Banks = {
		travel = { ids = { id(9118859146), id(9118859144) }, volume = 1, pitch = 1.25, seconds = 0.6 },
		light = { ids = { id(9125703168), id(9125702803), id(9125702687), id(9126181980) }, volume = 0.32, pitch = 1.25 },
		medium = { ids = { id(9125703162), id(9125702439), id(9125702697), id(9125702687) }, volume = 0.55, pitch = 1 },
		heavy = { ids = { id(9117823374), id(9117822127), id(9125703162) }, volume = 0.75, pitch = 0.92, seconds = 1.6 },
		settle = { ids = { id(9120608131), id(9120548576) }, volume = 1, pitch = 1, seconds = 1.6 },
		growth = { ids = { id(102870135066164), id(100303349931924) }, volume = 0.45, pitch = 1 },
		growthChime = { ids = { id(9125646918) }, volume = 0.08, pitch = 1.1 },
	},
}

return C
