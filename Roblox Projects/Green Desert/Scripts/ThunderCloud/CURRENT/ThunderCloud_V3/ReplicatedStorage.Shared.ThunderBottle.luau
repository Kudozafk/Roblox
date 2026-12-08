-- ThunderBottle (2026-12-06, owner spec "Thunder Cloud in a Bottle: two random visual variants"): settings for the
-- single-use Thunder Cloud bottle. A player buys a bottle (Robux developer product, Product below); the server rolls
-- its variant 50/50 (Original Storm or Grey Storm) and saves it with the bottle (up to MAX unopened bottles). Holding
-- it: the bottle shakes now and then, the little storm inside swirls and flickers, it hums. Using it: the player sets it
-- down, the cork pops, the cloud escapes and grows into a full storm over the bottle that rains and strikes the ground
-- for the same time as the Thunder Cloud pass storm, watering a RAIN.size square. Both variants work exactly the same;
-- only the colours below differ (Palettes). The Thunder Cloud game pass (Shared.ThunderCloud) is unchanged.
local rgb = Color3.fromRGB
local B = {}

B.MAX = 3 -- unopened bottles a player can keep (saved)
B.VARIANTS = { "Original", "Grey" } -- the server picks one at random, 50/50

-- Robux developer product. id 0 = not created yet: in Studio the buy button gives a bottle for free (to test); on a
-- live server the button says it is coming soon.
B.Product = { id = 0, price = 49, name = "Thunder Cloud in a Bottle", about = "A one-time storm: shake it, set it down, uncork it. Waters the desert for a minute." }
B.PREVIEW_IN_STUDIO = true

-- The only difference between the variants: colours (cloud, lightning, light).
-- Original = the pass storm's blue electric palette (Shared.ThunderCloud).
B.Palettes = {
	Original = {
		CLOUD_SHADOW = rgb(44, 66, 120), CLOUD_BODY = rgb(70, 104, 178), CLOUD_LIT = rgb(140, 182, 248),
		GLOW_COLOR = rgb(72, 185, 255), FLASH_COLOR = rgb(184, 233, 255), BOLT_CORE = rgb(240, 250, 255), BOLT_GLOW = rgb(70, 140, 255),
		INNER = rgb(36, 56, 110), -- the little cloud inside the bottle
		INNER_GLOW = rgb(80, 150, 255), -- the bottle's own light
		FOG = rgb(70, 95, 150),
	},
	Grey = {
		CLOUD_SHADOW = rgb(118, 124, 136), CLOUD_BODY = rgb(168, 174, 186), CLOUD_LIT = rgb(232, 236, 244),
		GLOW_COLOR = rgb(165, 205, 255), FLASH_COLOR = rgb(236, 244, 255), BOLT_CORE = rgb(255, 255, 255), BOLT_GLOW = rgb(150, 200, 255),
		INNER = rgb(176, 180, 190),
		INNER_GLOW = rgb(170, 205, 255),
		FOG = rgb(150, 156, 168),
	},
}

-- The release, in seconds from the moment the player uses the bottle (same for both variants).
B.Timing = {
	place = 0.45, -- the bottle is set down on the ground in front of the player
	rattle = 0.5, -- then it rattles harder and harder
	pop = 1.35, -- the cork flies off
	escape = 1.45, -- the cloud streams out of the neck ...
	grown = 3.6, -- ... and has grown into the storm above
	storm = 2.8, -- the storm renderer starts fading in (overlaps the escape)
}
B.HEIGHT = 30 -- studs above the ground under the bottle
B.LENGTH = 60 -- seconds of storm (the pass storm's LENGTH)
B.RAIN = { size = 60, every = 1, drops = 3, radius = 3, amount = 2 } -- watered like the pass storm (Shared.ThunderCloud)
B.STRIKES = { every = { 2.5, 5 }, radius = 22 } -- extra ground strikes at random spots under the storm
B.USE_COOLDOWN = 5 -- seconds between bottles from one player (a storm can still overlap the last)

-- Held bottle: a random shake every SHAKE.every seconds, the inner cloud's swirl speed, inner lightning flickers.
B.SHAKE = { every = { 1.6, 3.4 }, seconds = 0.45, angle = 9 }
B.INNER_FLICKER = { every = { 0.4, 1.6 } }

-- Sounds (all loaded and checked in Studio; Pro Sound Effects unless noted). Both variants use the same ones.
local function id(n)
	return "rbxassetid://" .. n
end
B.Sounds = {
	hum = { id = id(9114245063), volume = 0.12, speed = 0.8 }, -- Electric Hum 1 (loop, held)
	shake = { id = id(9114604723), volume = 0.35, speed = 1.3, seconds = 0.45 }, -- Glasses Rattle 7
	rumble = { id = id(9120018695), volume = 0.4, speed = 1 }, -- Thunder Distant Rumble 2 (rises while it rattles, storm bed)
	pop = { id = id(136137302295080), volume = 0.8, speed = 1 }, -- Glass Bottle Cork Popping (creator XNDUIW Group)
	whoosh = { id = id(9039922892), volume = 0.6, speed = 1.05, seconds = 2.5 }, -- Release The Beast Whooshes (APM)
	cracks = { id(9120016037), id(9120016021), id(9120016256), id(9120016241) }, -- Thunder Cracks Big Rumbling Blasts
	crackVolume = 0.75, crackSeconds = 3.5,
	zaps = { id(9116275998), id(9116276051) }, -- Lightning Flashes Quick Electrical Bursts
	zapVolume = 0.35,
	deep = { id = id(9126083517), volume = 0.55, speed = 0.8 }, -- Synth Thunder Cracks (deep boom on release)
	rain = { id = id(9116496316), volume = 0.45, speed = 1.15 }, -- Medium Size Waterfall 1 (showery noise = heavy rain)
	wind = { id = id(9114057128), volume = 0.35, speed = 1 }, -- Desert Wind Whistley Light Gusts 2
}

function B.palette(variant)
	return B.Palettes[variant] or B.Palettes.Original
end

function B.valid(variant)
	return variant == "Original" or variant == "Grey"
end

-- the saved list <-> the attribute string "Original,Grey"
function B.decode(text)
	local list = {}
	if type(text) == "string" then
		for name in string.gmatch(text, "[^,]+") do
			if B.valid(name) then
				table.insert(list, name)
			end
		end
	end
	return list
end
function B.encode(list)
	return table.concat(list, ",")
end

return B
