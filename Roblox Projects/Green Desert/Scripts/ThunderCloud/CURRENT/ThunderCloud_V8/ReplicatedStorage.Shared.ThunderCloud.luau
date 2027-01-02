-- ThunderCloud (2026-12-05): settings for the look and timing of the Thunder Cloud storm. (2026-12-30) It was a game pass whose
-- storms came by themselves; now each storm comes out of a bottle (Shared.ThunderBottle), which also has the cooldown.
-- Timing comes from the SVFX recipe thunder-cloud-with-new-sound and the Blender ThunderCloud scene: same flash,
-- bolt and ring times, so the picture lines up with the uploaded sound. Times are seconds from the sound's start.
local Config = {}

-- rbxassetid of the uploaded thunder_cloud_sfx.wav. Empty = the storm plays silent.
Config.SOUND_ID = ""
Config.VOLUME = 0.9

Config.HEIGHT = 34 -- studs above the owner, unless the storm says otherwise
-- While it storms it rains on a RAIN.size x RAIN.size stud square centred under the owner: every RAIN.every seconds
-- RAIN.drops spots in it are watered (each restores a circle of RAIN.radius studs and waters growth like a tool). The
-- owner earns the coins for the ground it restores.
Config.RAIN = { size = 60, every = 1, drops = 3, radius = 3, amount = 2 }
-- Clients farther than this from the storm don't draw it.
Config.MAX_DISTANCE = 350
Config.FADE_IN = 0.8 -- cloud gathers before the sound starts
Config.CYCLE = 6.9 -- the sound; its flashes, bolts and ring repeat every CYCLE seconds for the storm's LENGTH
Config.LENGTH = 60 -- (2026-12-06) was one cycle (6.9 s)
Config.FADE_OUT = 0.9

-- In-cloud flashes: { time, strength 0..1 }, one per big sound hit.
Config.FLASHES = {
	{ 0.30, 0.85 }, { 1.20, 0.70 }, { 2.746, 0.60 }, { 2.898, 0.50 }, { 3.192, 0.60 }, { 3.905, 0.42 },
	{ 4.06, 0.42 }, { 4.256, 0.40 }, { 4.579, 0.45 }, { 4.917, 0.57 }, { 5.358, 1.00 }, { 5.891, 0.60 }, { 6.235, 0.42 },
}
-- Lightning bolts: time, sideways offset (studs), seed for the jagged shape, strength.
Config.BOLTS = {
	{ time = 0.30, x = -3, seed = 11, strength = 0.8 },
	{ time = 2.746, x = -9, seed = 37, strength = 0.6 },
	{ time = 5.358, x = 4, seed = 23, strength = 1.0 },
}
-- Shockwave ring on the first strike.
Config.RING = { time = 0.30, life = 0.6, from = 2, to = 30 }

-- Look (2026-12-05 v2): blue electric storm from the user's concept sheet. SVFX measured the sheet's hero cloud as
-- shadow 14,42,90 / body 40,86,169 / lit 87,141,230 / glow 153,196,249 / bolt core 226,242,252. Matte parts render
-- darker in game lighting, so the cloud colours below are lifted above those values.
Config.CLOUD_SHADOW = Color3.fromRGB(44, 66, 120) -- underside
Config.CLOUD_BODY = Color3.fromRGB(70, 104, 178)
Config.CLOUD_LIT = Color3.fromRGB(140, 182, 248) -- puff tops
Config.GLOW_COLOR = Color3.fromRGB(72, 185, 255) -- light inside the cloud, sparks, arcs
Config.FLASH_COLOR = Color3.fromRGB(184, 233, 255) -- what the cloud turns during a flash
Config.BOLT_CORE = Color3.fromRGB(240, 250, 255)
Config.BOLT_GLOW = Color3.fromRGB(70, 140, 255) -- halo around each bolt

-- Optional rbxassetid of a round soft puff texture for the cloud. Empty = Roblox's built-in smoke.
Config.PUFF_TEXTURE = ""

Config.CHARGE = 0.2 -- inner glow builds this long before each bolt
Config.ARCS = 8 -- small crackling arcs that crawl over the cloud between strikes

-- (2026-12-30) How the storm follows its owner: `where` is the ground point under it, drawn to the owner's feet. Every screen moves
-- the cloud, its rain and its sounds with this.
Config.CHASE = 2.4
function Config.chase(where, owner, dt)
	local root = owner and owner.Character and owner.Character:FindFirstChild("HumanoidRootPart")
	return if root then where:Lerp(root.Position - Vector3.new(0, 3, 0), 1 - math.exp(-dt * Config.CHASE)) else where
end

return Config
