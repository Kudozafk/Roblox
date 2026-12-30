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
	ScoutGoggles = { display = "Scout Goggle Wrap", price = 10000, blurb = "Shows the dry ground around you for a moment.", use = "Press G  |  4 s glow  |  30 s rest" },
	SandBoots = { display = "Desert Sand Boots", price = 18000, blurb = "Sandstorms slow you only half as much.", use = "Always on  |  no button" },
}

function Gear.owns(player, gearId)
	return Gear.Items[gearId] ~= nil and player:GetAttribute("Owns_" .. gearId) == true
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

-- ---------- Scout Goggle Wrap ----------
Gear.Goggles = {
	Key = Enum.KeyCode.G,
	ShowSeconds = 4, -- how long the dry ground glows
	Cooldown = 30, -- seconds from one scan to the next (the server keeps it)
	Radius = 130, -- studs around the player
	Block = 24, -- dry ground is gathered into patches this wide; broken-up ones are cut in half
	MaxMarkers = 60, -- nearest first
	FarSearch = 900, -- with nothing dry near: one pillar shows the nearest dry ground within this
	PulseSpeed = 150, -- studs a second the scan ring runs outward
	Fit = 1.02, -- a touch bigger than the head
	HideHair = true, -- hair, hats and glasses would poke through the cloth
	Color = rgb(40, 220, 255), White = rgb(215, 250, 255),
	Marker = id("131582956375135"), Ring = id("86633944426057"), Rays = id("128840952601675"), Glow = id("85572975361478"),
	Sounds = { Click = id("108018204151089"), Ping = id("119953563299899"), Ready = id("134546766919899") },
}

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
