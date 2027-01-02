-- ScarabConfig: the scarab pets (2026-12-28, owner's "Scarab Models" and "Scarab Shrine" sheets). Every number is here.
-- Each artifact rarity has its scarab. Finding Need different artifacts of a rarity opens that rarity's scarab for good
-- (selling them later changes nothing). One scarab walks with a player at a time and gives its bonus while it does.
-- The server decides what is open and which one is out (ServerScriptService.Scarabs): player attributes
--   Scarab = the one that is out ("Common" ... "OneOfAKind", nil for none)   ScarabOpen_<id> = true once open
--   ScarabFound_<id> = how many different artifacts of that rarity were ever found
local Config = {}
local rgb = Color3.fromRGB
local function id(n)
	return "rbxassetid://" .. n
end

Config.Need = 2
-- how much each bonus adds: 0.25 is a quarter more
Config.Bonus = { Radius = 0.20, Speed = 0.25, Water = 0.30, Coins = 0.25 }
-- (2026-12-31, owner: "nerf the stacks a bit per player so it's not overpowered, in solo leave it the same, but the higher the
-- player count the lower that percentage") The share of a bonus each player's scarab gives with 1, 2, 3, 4 and 5 or more players
-- on the server. Everyone can have the same scarab out, so together they still get more the more they are: with three
-- Golden Scarabs each player earns 16% more coins instead of 25%.
Config.Share = { 1, 0.8, 0.65, 0.55, 0.5 }
Config.Order = { "Common", "Uncommon", "Rare", "Legendary", "OneOfAKind" }
-- gives: its bonuses. scale: studs per model unit (a scarab is about 1.7 units long). beside, ahead: where it walks, in studs
-- to the player's left and ahead. line: its colour in words and edges. neon, deep: the shrine's lit colours. glow: its eyes, gems and light.
Config.List = {
	Common = { name = "Green Scarab", rarity = "Common", gives = { "Radius" }, says = "Your water turns a wider patch green", scale = 1.9, beside = 4.2, ahead = 5.5, neon = rgb(60, 255, 30), line = rgb(140, 255, 70), deep = rgb(24, 120, 14), glow = rgb(255, 176, 60) },
	Uncommon = { name = "Amber Scarab", rarity = "Uncommon", gives = { "Speed" }, says = "You run faster", scale = 2.2, beside = 4.6, ahead = 5.8, neon = rgb(255, 96, 16), line = rgb(255, 150, 50), deep = rgb(140, 32, 2), glow = rgb(255, 214, 150) },
	Rare = { name = "Sapphire Scarab", rarity = "Rare", gives = { "Water" }, says = "Your water tools hold more water", scale = 2.5, beside = 5, ahead = 6, neon = rgb(40, 150, 255), line = rgb(90, 200, 255), deep = rgb(12, 70, 190), glow = rgb(110, 214, 255) },
	Legendary = { name = "Golden Scarab", rarity = "Legendary", gives = { "Coins" }, says = "You earn more coins", scale = 2.9, beside = 5.6, ahead = 6.4, neon = rgb(255, 186, 20), line = rgb(255, 214, 80), deep = rgb(150, 78, 0), glow = rgb(255, 224, 120), sparkle = 3 },
	OneOfAKind = { name = "Nubi The Harald Of The Sun", short = "Nubi", rarity = "One of a Kind", gives = { "Radius", "Speed", "Water", "Coins" }, says = "All four bonuses at once, and you can ride it", scale = 5.6, beside = 10, ahead = 4, neon = rgb(158, 74, 255), line = rgb(226, 150, 255), deep = rgb(78, 14, 205), glow = rgb(206, 110, 255), sparkle = 9, light = 14, ride = true },
}
Config.BonusText = { Radius = "+%d%% water radius", Speed = "+%d%% run speed", Water = "+%d%% water held", Coins = "+%d%% coins" }

Config.MenuKey = Enum.KeyCode.K
Config.PetKey, Config.PetPad = Enum.KeyCode.P, Enum.KeyCode.DPadUp
Config.RideKey, Config.RidePad = Enum.KeyCode.H, Enum.KeyCode.DPadRight
Config.PetReach = 11 -- studs from the scarab's middle, on top of its own size
Config.PetWait = 1.6 -- seconds between two pats of one scarab
Config.DrawRange = 260

-- riding (One of a Kind only)
-- (2027-01-01, owner: "add a hover mode not too far off the ground while also keeping its ground moving ... it shouldn't be faster
-- than the camel and it can't be better than the jetpack") Camel 24 / 40, jetpack 34 / 54. On the ground it was 17 / 34.
-- Seat: where the rider sits, in studs from the scarab's zero (fitted to the saddle in Blender, RiderFit.blend)
Config.Ride = { Walk = 20, Run = 31, Back = 8, Turn = 115, Accel = 26, Brake = 44, Step = 3, Sink = 0.9, Seat = Vector3.new(0, 4.67, 1.16) }
-- Hover: Height = studs its belly floats over the ground or the water. It cannot climb, and it waters nothing: that is the
-- jetpack's. Lift = seconds to rise. Fall = how fast it sinks off a ledge. HoverKey, HoverPad turn it on and off (touch: the HOVER button).
Config.Hover = { Walk = 22, Run = 33, Back = 8, Turn = 100, Accel = 20, Brake = 24, Height = 4.5, Lift = 0.8, Fall = 16, Bob = 0.22 }
Config.HoverKey, Config.HoverPad = Enum.KeyCode.Q, Enum.KeyCode.ButtonY

-- model numbers from Blender, in model units (the ground is Rise under the model's zero)
Config.Rise = 0.115
Config.Images = { Heart = id("113823433597890") }
Config.Icons = { Common = id("104158331318345"), Uncommon = id("83397971374953"), Rare = id("115657615707287"), Legendary = id("86163980486817"), OneOfAKind = id("74762544793340") }
Config.Sounds = { Chirp = id("77697098444691"), Purr = id("128022189272307"), Wings = id("99923226225105") } -- Wings (2026-12-30): real wings fluttering, not a hum

-- how many players count: the server writes it on Workspace (ScarabServer), so every screen reckons with the same number
function Config.together()
	return math.max(1, math.floor(tonumber(workspace:GetAttribute("ScarabPlayers")) or 1))
end
-- what a bonus adds now, with everyone who is here
function Config.bonus(bonus)
	return Config.Bonus[bonus] * Config.Share[math.min(Config.together(), #Config.Share)]
end

-- 1.25 when this player's scarab gives that bonus, else 1. Read by the server (the real values) and by the screens.
function Config.times(player, bonus)
	local def = player and Config.List[player:GetAttribute("Scarab") or ""]
	if def and table.find(def.gives, bonus) then
		return 1 + Config.bonus(bonus)
	end
	return 1
end

-- "+20% water radius", one line for each bonus, with everyone who is here counted
function Config.bonusLines(scarabId)
	local lines = {}
	for _, bonus in Config.List[scarabId].gives do
		table.insert(lines, string.format(Config.BonusText[bonus], math.floor(Config.bonus(bonus) * 100 + 0.5)))
	end
	return lines
end

-- The water's surface over (x, y, z) when that place is under water, else nil (a ray that starts under water cannot see it).
local terrainOnly = RaycastParams.new()
terrainOnly.FilterType = Enum.RaycastFilterType.Include
terrainOnly.FilterDescendantsInstances = { workspace.Terrain }
terrainOnly.IgnoreWater = false
function Config.water(x, y, z)
	local hit = workspace:Raycast(Vector3.new(x, y + 60, z), Vector3.new(0, -60, 0), terrainOnly)
	return if hit and hit.Material == Enum.Material.Water then hit.Position.Y else nil
end

return Config
