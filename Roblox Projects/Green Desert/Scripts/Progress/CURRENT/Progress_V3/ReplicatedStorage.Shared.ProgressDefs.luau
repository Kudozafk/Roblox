-- ProgressDefs (2026-12-06, spec "Achievements, Titles & Daily Goals"): the data for the 23 achievements, their 23 titles,
-- the daily-goal pool and the restoration milestones. Pure data, read by the server (ServerScriptService.Water.Progress)
-- and the screen (ReplicatedStorage.Shared.UI.ProgressPanel). A new zone or spring is added here, nothing else changes.
--
-- Achievement kinds (Progress.measure): stat (a player Stat attribute), counter (trees, refills), set (springs found out
-- of a group), tools (every water tool not behind a pass used once), stage (an area stage earned: AreaReward_<id>),
-- stages (every area stage earned), land (StatCells against a share of the map's land cells), flag (oasis, storm),
-- meta (all the others), future (content that does not exist yet: shown, never unlocks; flip `future` off and give it a
-- kind when the content is made).
local Defs = {}

Defs.Version = 1

Defs.Rarity = {
	Common = { label = "Common", color = Color3.fromRGB(168, 200, 140) },
	Uncommon = { label = "Uncommon", color = Color3.fromRGB(86, 200, 100) },
	Rare = { label = "Rare", color = Color3.fromRGB(70, 175, 205) },
	Epic = { label = "Epic", color = Color3.fromRGB(176, 118, 235) },
	Legendary = { label = "Legendary", color = Color3.fromRGB(242, 192, 62) },
	Mythic = { label = "Mythic", color = Color3.fromRGB(255, 226, 160), glow = true },
}

-- The hidden springs (Springs: a spring's id is its AreaId). "basins" are the five in Map.Areas, "all" adds the three
-- in Map.Secrets (one for each named area).
Defs.SpringGroups = {
	basins = { "PondBasin", "LavenderDunes", "BirchHollow", "PineRidge", "SunflowerMeadow" },
	all = { "PondBasin", "LavenderDunes", "BirchHollow", "PineRidge", "SunflowerMeadow", "KingdomOfSolara", "RuinsOfSolara", "SunScarBasin" },
}


Defs.Achievements = {
	{ id = "A01", name = "A New Beginning", req = "Restore your first grass patch", title = "The Awakener", rarity = "Common", kind = "stat", stat = "StatCells", target = 1 },
	{ id = "A02", name = "A Touch of Green", req = "Restore 100 grass patches", title = "Greenfinger", rarity = "Common", kind = "stat", stat = "StatCells", target = 100 },
	{ id = "A03", name = "The First Drop", req = "Refill a water tool for the first time", title = "The Drifter", rarity = "Common", kind = "counter", key = "refills", target = 1 },
	{ id = "A04", name = "Roots of Hope", req = "Grow your first tree", title = "Seedkeeper", rarity = "Common", kind = "counter", key = "trees", target = 1 },
	{ id = "A05", name = "A Place to Call Home", req = "Visit the Ever Oasis", title = "Oasis Wanderer", rarity = "Uncommon", kind = "flag", key = "oasis" },
	{ id = "A06", name = "The Beginning of Change", req = "Restore 1,000 grass patches", title = "Desert's Hope", rarity = "Uncommon", kind = "stat", stat = "StatCells", target = 1000 },
	{ id = "A07", name = "Life Returns", req = "Restore 5,000 grass patches", title = "Verdant Keeper", rarity = "Uncommon", kind = "stat", stat = "StatCells", target = 5000 },
	{ id = "A08", name = "Beyond the Oasis", req = "Visit any zone outside the Ever Oasis", title = "Pathfinder", rarity = "Uncommon", kind = "flag", key = "zone" },
	{ id = "A09", name = "Hidden Waters", req = "Discover your first hidden spring", title = "The Seeker", rarity = "Rare", kind = "set", group = "all", target = 1 },
	{ id = "A10", name = "Master of the Flow", req = "Use every water tool at least once", title = "Waterweaver", rarity = "Rare", kind = "tools" },
	{ id = "A11", name = "A Thriving Haven", req = "Grow 50 trees", title = "Warden of Life", rarity = "Rare", kind = "counter", key = "trees", target = 50 },
	{ id = "A12", name = "Forgotten Memories", req = "Restore The Ruins of Solara to its first goal", title = "The Reviver", rarity = "Rare", kind = "stage", stage = "RuinsOfSolara" },
	{ id = "A13", name = "The World Awakens", req = "Restore 25,000 grass patches", title = "Dawnbringer", rarity = "Epic", kind = "stat", stat = "StatCells", target = 25000 },
	{ id = "A14", name = "Echoes of an Empire", req = "Enter the Colosseum in the Kingdom of Solara", title = "Heir of the Forgotten", rarity = "Epic", kind = "flag", key = "colosseum" },
	{ id = "A15", name = "Secrets Beneath the Sand", req = "Discover every hidden basin", title = "The Unveiler", rarity = "Epic", kind = "set", group = "basins" },
	{ id = "A16", name = "Against the Storm", req = "Be in the desert during a sandstorm", title = "Stormtouched", rarity = "Epic", kind = "flag", key = "storm" },
	{ id = "A17", name = "The Lost Paradise", req = "Fully restore The Ruins of Solara (100%)", title = "Paradise Reclaimer", rarity = "Epic", kind = "stage", stage = "RuinsOfSolara_3" },
	{ id = "A18", name = "A Land Reborn", req = "Restore half of all the land in the world", title = "Worldshaper", rarity = "Epic", kind = "land", pct = 0.5 },
	{ id = "A20", name = "Glory Restored", req = "Fully restore the Kingdom of Solara (100%)", title = "The Eternal", rarity = "Legendary", kind = "stage", stage = "KingdomOfSolara_3" },
	{ id = "A21", name = "Nature's Champion", req = "Restore 100,000 grass patches", title = "Nature's Chosen", rarity = "Legendary", kind = "stat", stat = "StatCells", target = 100000 },
	{ id = "A22", name = "Keeper of Every Spring", req = "Discover every hidden spring", title = "Eternal Wellspring", rarity = "Legendary", kind = "set", group = "all" },
	{ id = "A23", name = "The Great Restoration", req = "Complete every area goal (all stages)", title = "The Worldforger", rarity = "Mythic", kind = "stages" },
	{ id = "A24", name = "Legend of the Green Desert", req = "Unlock every other achievement", title = "The First Gardener", rarity = "Mythic", kind = "meta" },
}

Defs.ById = {}
Defs.Order = {}
for index, def in Defs.Achievements do
	def.n = index
	Defs.ById[def.id] = def
	table.insert(Defs.Order, def.id)
end

-- Daily goals. `count` reads a lifetime counter and takes the day's start away from it (cells = StatCells, plants =
-- StatPlants, pours = StatPours, trees, refills); `src` is something kept for the day (oasisSec, tools, areas, oasisVisit,
-- springVisit). `need` keeps a goal out of the pool until it is possible for the player (spring = found one, tools2 =
-- holds two water tools). `group` is the kind of action: three goals of one group are only picked when nothing else is
-- left. `future` goals never enter the pool.
Defs.Daily = {
	Bonus = 25, -- paid once, when all three are done (each goal pays its own reward as well)
	Pool = {
		{ id = "D01", name = "Little Sprout", desc = "Grow 3 plants", count = "plants", target = 3, reward = 25, group = "plant" },
		{ id = "D02", name = "Green Thumb", desc = "Restore 50 grass patches", count = "cells", target = 50, reward = 25, group = "cells" },
		{ id = "D03", name = "Water Carrier", desc = "Refill a water tool 2 times", count = "refills", target = 2, reward = 20, group = "refill" },
		{ id = "D04", name = "A Helping Hand", desc = "Restore 100 grass patches", count = "cells", target = 100, reward = 30, group = "cells" },
		{ id = "D05", name = "Tree Tender", desc = "Grow 5 trees", count = "trees", target = 5, reward = 30, group = "plant" },
		{ id = "D06", name = "Fresh Start", desc = "Visit the Ever Oasis", src = "oasisVisit", target = 1, reward = 15, group = "visit" },
		{ id = "D07", name = "Desert Explorer", desc = "Visit all 4 zones", src = "visited", target = 4, reward = 20, group = "visit" },
		{ id = "D08", name = "Hidden Waters", desc = "Visit a hidden spring you found", src = "springVisit", target = 1, reward = 20, group = "visit", need = "spring" },
		{ id = "D09", name = "Water Enthusiast", desc = "Use a water tool 5 times", count = "pours", target = 5, reward = 20, group = "pour" },
		{ id = "D10", name = "Blooming Land", desc = "Grow 10 plants", count = "plants", target = 10, reward = 30, group = "plant" },
		{ id = "D11", name = "A Quick Refresh", desc = "Restore 25 grass patches", count = "cells", target = 25, reward = 15, group = "cells" },
		{ id = "D12", name = "Oasis Visitor", desc = "Spend 2 minutes at the Ever Oasis", src = "oasisSec", target = 120, reward = 15, group = "visit" },
		{ id = "D13", name = "Nature's Touch", desc = "Restore grass in 3 different areas", src = "areas", target = 3, reward = 30, group = "areas" },
		{ id = "D14", name = "Steady Progress", desc = "Restore 200 grass patches", count = "cells", target = 200, reward = 40, group = "cells" },
		{ id = "D15", name = "The Long Journey", desc = "Refill a water tool 5 times", count = "refills", target = 5, reward = 35, group = "refill" },
		{ id = "D16", name = "Green Horizon", desc = "Restore 1,000 grass patches", count = "cells", target = 1000, reward = 50, group = "cells" },
		{ id = "D17", name = "Ancient Discoveries", desc = "Visit the Ruins of Solara", src = "zone", zone = "RuinsOfSolara", reward = 25, group = "visit", target = 1 },
		{ id = "D18", name = "Watering Time", desc = "Use 2 different water tools", src = "tools", target = 2, reward = 25, group = "pour", need = "tools2" },
		{ id = "D19", name = "Life Spreads", desc = "Grow 10 trees", count = "trees", target = 10, reward = 40, group = "plant" },
	},
}
Defs.Daily.ById = {}
for _, goal in Defs.Daily.Pool do
	Defs.Daily.ById[goal.id] = goal
end

-- Restoration milestones on the lifetime count of restored cells (StatCells). `coins` is paid once; the last one is a
-- cosmetic mark in the journey screen only.
Defs.Milestones = {
	{ at = 1000, coins = 25 },
	{ at = 5000, coins = 75 },
	{ at = 10000, coins = 150 },
	{ at = 25000, coins = 0, mark = "Dawnbringer's Mark" },
}

return Defs
