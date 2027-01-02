-- GearConfig: the things a player WEARS (2026-12-27, owner's boards "Scout Goggle Wrap" and "Desert Sand Boots"): every
-- number, colour and sound of them in one place. All balance values are TBD: tune here.
-- Sold for coins in the Desert Villager's book (Water.Shop), kept as the player attribute Owns_<id> and saved with it.
-- Worn by themselves once owned (ServerScriptService.Gear.GearServer); GearHidden_<id> = true hides the look only.
local function id(n)
	return "rbxassetid://" .. n
end
local rgb = Color3.fromRGB

local Gear = {}

-- blurb and use: the two lines in the merchant's book
Gear.Items = {
	OasisLantern = { display = "Oasis Lantern", price = 6000, blurb = "Lights the night and thins the sandstorm for you.", use = "Lights itself  |  L on / off" },
	ScoutGoggles = { display = "Scout Goggles", price = 10000, blurb = "Shows dry ground and buried artifacts.", use = "Press G to scan  |  two upgrades" },
	-- (2027-01-01, owner) the reward of 100%: no price, it cannot be bought (ServerScriptService.Milestones gives it, Features.CloakClient draws it)
	WaterCloak = { display = "Water Cloak", reward = true, blurb = "Legendary. Living water, never for sale.", use = "Restore 100% of the desert" },
	SandBoots = { display = "Desert Sand Boots", price = 18000, blurb = "Sandstorms slow you only half as much.", use = "Always on  |  no button" },
}

function Gear.owns(player, gearId)
	return Gear.Items[gearId] ~= nil and player:GetAttribute("Owns_" .. gearId) == true
end

-- ---------- the Legendary Water Cloak (2027-01-01, owner's board "Legendary Cloak") ----------
Gear.Cloak = {
	Icon = id("111611826893584"), Stream = id("116376408661381"), Drop = id("93212221821261"), Mist = id("109505729573449"),
	Light = rgb(190, 244, 255), Blue = rgb(44, 158, 255),
	Shine = { Water = 1.0, Cape = 0.9 }, -- how bright the water in it glows, in the middle of its slow pulse
}
-- seen on them? (Test_WaterCloak: lent by the DEV panel until they leave)
function Gear.wearsCloak(player)
	return (Gear.owns(player, "WaterCloak") or player:GetAttribute("Test_WaterCloak") == true) and player:GetAttribute("GearHidden_WaterCloak") ~= true
end

-- ---------- Desert Sand Boots ----------
Gear.Boots = {
	SlowCut = 0.6, -- the share of the sandstorm's slowdown they take away (never all of it)
	Fit = Vector3.new(0.72, 0.345, 0.86), -- the foot the model was made for
	Stride = 3.1, -- studs between two steps' effects
	PrintSeconds = 9, PrintFade = 3, MaxPrints = 40, -- boot prints on this screen, all wearers together
	DrawRange = 110, -- studs: wearers farther away leave no puffs or prints
	Print = id("111957921004813"),
	Sounds = { Crunch = { id("140457940232729"), id("129352273630798"), id("125274790533507") }, Leather = { id("84387568044935"), id("70376876568322") } },
	Volume = 0.32, StormVolume = 0.6, -- steps are louder in a storm, to be heard over the wind
}
-- how fast a walker is in a sandstorm: slow is the storm's own share (WorldConfig.Weather.Slow)
function Gear.stormShare(player, slow)
	return if Gear.owns(player, "SandBoots") then 1 - (1 - slow) * (1 - Gear.Boots.SlowCut) else slow
end

-- ---------- upgrades of worn gear (2027-01-01, owner's board "Scout Goggles") ----------
-- Bought from the Desert Villager with coins, kept as the player attributes Up_<gear>_<path> and saved with the tools' upgrades.
--   costs: the price of each tier. now: what the merchant's book says a tier does, [0] = none bought.
Gear.Upgrades = {
	ScoutGoggles = {
		Order = { "Core", "Storm" },
		Core = { label = "Ability", costs = { 4000, 9000, 20000, 40000 },
			now = { [0] = "scan every 30 s", "scan every 24 s", "18 s, sees farther", "stays on, sees farthest", "finds far artifacts" } },
		Storm = { label = "Storm sight", costs = { 3000, 7000, 15000 },
			now = { [0] = "a little clearer in storms", "35% clearer in storms", "50% clearer in storms", "60% clearer in storms" } },
	},
}
function Gear.level(player, gearId, path)
	local def = Gear.Upgrades[gearId] and Gear.Upgrades[gearId][path]
	local level = def and player:GetAttribute(`Up_{gearId}_{path}`)
	return if type(level) == "number" then math.clamp(math.floor(level), 0, #def.costs) else 0
end
-- coins for the next tier; nil: not owned, or all bought
function Gear.upgradeCost(player, gearId, path)
	local def = Gear.Upgrades[gearId] and Gear.Upgrades[gearId][path]
	return if def and Gear.owns(player, gearId) then def.costs[Gear.level(player, gearId, path) + 1] else nil
end

-- ---------- Scout Goggles ----------
Gear.Goggles = {
	Key = Enum.KeyCode.G,
	Pad = Enum.KeyCode.ButtonL3, -- a controller: press the left stick
	ShowSeconds = 4, -- how long the dry ground glows
	-- The ability, tier by tier ([0]: as bought). cooldown: seconds from one scan to the next (the server keeps it). radius: studs
	-- around the player. block: dry ground is gathered into patches this wide (broken-up ones are cut in half). markers: at
	-- most this many, nearest first. rings: of the scan pulse. toggle: G turns scan mode on and off.
	-- finds, most: (2027-01-01, owner: "they weren't detecting any artifacts when scanned") every scan also shows the buried artifacts
	-- within `finds` studs, the nearest `most` of them. Until now only the last tier could find one, by luck.
	Core = {
		[0] = { cooldown = 30, radius = 130, block = 24, markers = 60, rings = 1, finds = 280, most = 1 },
		{ cooldown = 24, radius = 130, block = 24, markers = 60, rings = 1, finds = 340, most = 2 },
		{ cooldown = 18, radius = 175, block = 32, markers = 70, rings = 2, finds = 430, most = 2 },
		{ cooldown = 18, radius = 225, block = 40, markers = 80, rings = 2, toggle = true, finds = 550, most = 3 },
		{ cooldown = 18, radius = 225, block = 40, markers = 80, rings = 2, toggle = true, finds = 900, most = 5 },
	},
	Sweep = 6, -- seconds between two looks in scan mode
	-- The beam over a buried artifact. Reach: how far its words can be read. After a single scan it stands for Seconds, in scan
	-- mode as long as the mound is there and within reach.
	Ping = { Reach = 900, Seconds = 16, Strike = 0.45, Height = 260 },
	-- The share of a sandstorm's haze each tier of Storm sight takes away (WorldClient). (2027-01-01, owner: "it feels the same, make it
	-- go out a bit further") It was 0.05, 0.10, 0.20: too little to notice. Seen before the Colosseum: without goggles its
	-- walls (200 studs away) are gone in the sand, with the first tier they show faintly, with the last they stand clear.
	StormCut = { [0] = 0.20, 0.35, 0.50, 0.60 },
	-- what each tier puts on the goggles (Assets.Models.ScoutGoggles), and how bright the lenses glow
	Parts = { Core = { { "Core1" }, { "Core2" }, { "Core3" }, { "Core4" } }, Storm = { { "Storm1" }, { "Storm2" }, { "Storm3", "Filter" } } },
	Shine = { Iris = { [0] = 1.1, 1.5, 2.1, 2.5, 3.4 }, Core1 = 0.9, Core2 = 1.0, Core3 = 1.0, Core4 = 1.3, Storm1 = 0.9, Storm2 = 1.0, Storm3 = 1.0 },
	Lens = { [0] = rgb(86, 200, 235), rgb(150, 190, 180), rgb(190, 185, 140), rgb(228, 180, 104) }, -- the coating turns the glass a little warmer
	Amber = rgb(255, 176, 70),
	FarSearch = 900, -- with nothing dry near: one pillar shows the nearest dry ground within this
	Target = id("76398448207686"), Spark = id("73587266126525"),
	PulseSpeed = 150, -- studs a second the scan ring runs outward
	Fit = 1.02, -- a touch bigger than the head
	HideHair = true, -- hair, hats and glasses would poke through the cloth
	Color = rgb(40, 220, 255), White = rgb(215, 250, 255),
	Marker = id("131582956375135"), Ring = id("86633944426057"), Rays = id("128840952601675"), Glow = id("85572975361478"),
	Sounds = { Click = id("108018204151089"), Ping = id("119953563299899"), Ready = id("134546766919899") },
}

-- everything about this player's goggles now: the ability's tier (level, cooldown, radius ...) and storm (0 to 3)
function Gear.goggles(player)
	local level = Gear.level(player, "ScoutGoggles", "Core")
	local state = table.clone(Gear.Goggles.Core[level])
	state.level, state.storm = level, Gear.level(player, "ScoutGoggles", "Storm")
	return state
end

-- ---------- Oasis Lantern (2026-12-27, owner's board "Oasis Lantern") ----------
Gear.Lantern = {
	Key = Enum.KeyCode.L,
	Night = { 18.2, 5.8 }, -- lights itself between these hours, and in a sandstorm
	Range = 24, Brightness = 1.5, Color = rgb(255, 190, 104), -- the light everyone sees
	StormCut = 0.4, -- the share of the storm's haze it takes away, on the wearer's own screen (WorldClient)
	DrawRange = 110, -- studs: farther lanterns only shine (no swing, glow, fireflies or sound)
	Side = 38, -- degrees from the right hip toward the back, where neither the hands nor the tools are
	Lean = 9, -- degrees it leans out, off the leg
	Drop = rgb(60, 205, 255), Flame = rgb(255, 160, 52), DropOff = rgb(44, 92, 112), FlameOff = rgb(116, 84, 48),
	Fireflies = 1.6, -- per second, at night in clear weather
	Glow = id("85572975361478"), Ring = id("86633944426057"),
	Sounds = { Click = id("93412403745553"), Chime = id("113703079889531"), Hum = id("120172252299955") },
	HumVolume = 0.12,
}
function Gear.isNight(hour)
	return hour >= Gear.Lantern.Night[1] or hour <= Gear.Lantern.Night[2]
end

-- sounds the game already plays, used while the gear's own are not allowed in this game yet (GearSound)
Gear.Spare = {
	[Gear.Lantern.Sounds.Click] = id("102417749845965"), [Gear.Lantern.Sounds.Chime] = id("128903139518858"),
	[Gear.Goggles.Sounds.Click] = id("102417749845965"), [Gear.Goggles.Sounds.Ping] = id("80787037878117"), [Gear.Goggles.Sounds.Ready] = id("128903139518858"),
	[Gear.Boots.Sounds.Crunch[1]] = id("132825833764861"), [Gear.Boots.Sounds.Crunch[2]] = id("134026735511812"), [Gear.Boots.Sounds.Crunch[3]] = id("132453381796693"),
	[Gear.Boots.Sounds.Leather[1]] = id("78299855397479"), [Gear.Boots.Sounds.Leather[2]] = id("78299855397479"),
}

return Gear
