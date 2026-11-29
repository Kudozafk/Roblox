-- Water system settings (roadmap Phase 1). The owner has not approved balance numbers yet, so every number
-- in this file is a TBD placeholder: tune it here and nowhere else.
--
-- How the world plugs in (CollectionService tags):
--   WaterSource  a Part or Model where players refill. It gets a "Refill" prompt, or reuses a ProximityPrompt it already has.
--                Optional attributes: SourceName (the prompt's label, "Water" by default) and RefillDistance (how close, in studs,
--                a player must be to its centre, 10 by default; a big source such as the pond needs more).
--   Waterable    a Part or Model that grows when watered. Needs the attribute GrowthKind = "Grass", "Plant" or "Tree".
--                Optional attributes: WaterNeeded (water for full growth), StartStage (0 = barren, the default).
--   A grown Plant or Tree is the model exactly as authored; stage 0 is the same model small and withered.
--   Optional attribute LushColor (a Color3) on a Plant or Tree: it turns toward that colour as it grows
--   instead of being tinted dry, for models that are authored dry (the DryShrubs).
--   A Grass patch is the ground part: it fades to green and grows grass tufts.

local Config = {}

Config.Tags = { Source = "WaterSource", Waterable = "Waterable" }

-- Water tools, by id (roadmap Phase 1 and Phase 4). Every number is a TBD placeholder.
-- Every tool aims where the cursor points (the screen centre in first person and on touch), at most `range` studs from
-- the player's feet; a ring on the ground shows the spot. Holding the button keeps watering.
--   mode (the spray pattern):
--     "drop"      pours a puddle at the aimed spot.
--     "spray"     waters a circle at the aimed spot.
--     "fan"       waters three patches: the aimed spot and one either side, `spread` degrees apart.
--     "jet"       waters a line from the player to the aimed spot, a patch every `step` studs.
--     "sprinkler" sets a sprinkler down at the aimed spot; it waters `pulses` times, `interval` seconds apart, each
--                 time a wider circle, out to `restore` studs, then it is packed up. One at a time per player.
--   capacity: the most water the tool holds.     cost: water one use spends.
--   amount: water each Waterable inside the circle gets per use.     radius: circle size in studs (growth).
--   restore: radius in studs of bare ground that turns green for good with each use (per patch).
--   range: how far away (studs) the tool can aim.     ahead: where it aims when no aim point comes (studs in front).
--   cooldown: seconds between uses.     startFill: share of capacity a new tool starts with.
--   item: an Items-kit item that IS this tool. The kit hands it out; this system adds the water to it.
--   price: coins in the Shop (nil: not sold; the bottle is everyone's from the start).
--   order: its place in the Shop.     blurb: one line about it for the Shop.
-- Patterns (mode): drop (one patch), fan (three in a fan, `spread` degrees apart), splash (a big patch and `satellites`
-- smaller ones of `satelliteRestore` around it), mist (one patch and `extra` smaller ones scattered within `jitter`
-- studs), wide (`patches` side by side across the aim, `spacing` apart), spray (one patch), jet (a patch every `step`
-- studs along the line), sprinkler (set down; `pulses` widening circles `interval` seconds apart).
-- anim: how the tool moves in the hand on each use (tilt: pours forward; kick: recoils; plant: sets down).
-- Balance (TBD; area restored per second rises with price): bottle ~4, can ~12, bucket ~23, sprayer ~35, tank ~49,
-- blaster up to ~86 at full range, sprinkler ~28 on its own while another tool is used.
-- 2026-11-29 (owner): every capacity halved and every restore radius divided by 1.5 (smaller patches, more grind).
Config.Tools = {
	WaterBottle = { display = "Water Bottle", mode = "drop", anim = "tilt", capacity = 3, cost = 1, amount = 2, radius = 3, ahead = 3, range = 8, cooldown = 0.6, restore = 1.07, startFill = 0.5, item = "HalfWaterBottle",
		order = 1, blurb = "Pours a small puddle where you aim." },
	WateringCan = { display = "Watering Can", mode = "fan", anim = "tilt", capacity = 8, cost = 1, amount = 1, radius = 3, ahead = 6, range = 10, spread = 24, cooldown = 0.55, restore = 1, startFill = 1,
		price = 60, order = 2, blurb = "Sprinkles a fan of three patches." },
	WaterBucket = { display = "Water Bucket", mode = "splash", anim = "tilt", capacity = 12, cost = 3, amount = 4, radius = 6, ahead = 5, range = 9, cooldown = 1.3, restore = 2.8, satellites = 5, satelliteRestore = 1.07, startFill = 1,
		price = 180, order = 3, blurb = "Dumps a huge splash that sprays around." },
	WaterSprayer = { display = "Water Sprayer", mode = "mist", anim = "kick", capacity = 20, cost = 1, amount = 1, radius = 3, range = 26, cooldown = 0.22, restore = 1.07, extra = 2, jitter = 2.5, startFill = 1,
		price = 450, order = 4, blurb = "A fast mist that scatters where you aim." },
	WaterTank = { display = "Large Water Tank", mode = "wide", anim = "kick", capacity = 75, cost = 1, amount = 2, radius = 5, range = 20, cooldown = 0.35, restore = 1.6, patches = 3, spacing = 4.2, startFill = 1,
		price = 1100, order = 5, blurb = "A wide spray of three patches, and a huge tank." },
	WaterBlaster = { display = "High-Pressure Blaster", mode = "jet", anim = "kick", capacity = 30, cost = 2, amount = 2, radius = 2, range = 40, step = 3, cooldown = 0.45, restore = 1.2, startFill = 1,
		price = 2600, order = 6, blurb = "Blasts a long line of water." },
	Sprinkler = { display = "Wide-Area Sprinkler", mode = "sprinkler", anim = "plant", capacity = 15, cost = 12, amount = 2, radius = 16, ahead = 4, range = 12, pulses = 6, interval = 1.4, cooldown = 9, restore = 10.7, startFill = 1,
		price = 6000, order = 7, blurb = "Set it down: it waters a wide circle by itself." },
}

-- Coins (the gold coins of the HUD): what a player earns for each 4x4 cell of bare ground they restore (TBD).
Config.Economy = { CoinsPerCell = 1 }

-- Tool upgrades (Upgrades panel). Each owned tool has its own levels, 0 to MaxLevel, kept as player attributes
-- Up_<toolId>_<stat>. Each level adds `per` of the tool's base value: Capacity (water held), Power (the radius of
-- ground restored and of growth), Speed (shorter cooldown: per is taken off, at most down to MinCooldown of it).
-- Cost of the next level: price (or BasePrice for a tool that is not sold) x CostShare x CostGrowth ^ level, at least MinCost.
Config.Upgrades = {
	MaxLevel = 5,
	Order = { "Capacity", "Power", "Speed" },
	Stats = {
		Capacity = { label = "Capacity", per = 0.25, about = "Holds more water" },
		Power = { label = "Power", per = 0.15, about = "Restores a wider patch" },
		Speed = { label = "Speed", per = 0.08, about = "Waters faster" },
	},
	MinCooldown = 0.5,
	BasePrice = 40,
	CostShare = 0.4,
	CostGrowth = 1.6,
	MinCost = 15,
}

-- Tools every player gets besides the Items-kit ones (the bottle comes from Items Config Start): kept through death, with the water left in them.
Config.StartTools = {}

-- Seconds a player holds a refill prompt.
Config.RefillSeconds = 0.5

-- What the game tags by itself, so nothing is tagged by hand. Each rule: a Model under Workspace.Map whose name
-- matches `pattern` gets `tag`, and `attributes` where it has none yet (an attribute set by hand wins).
-- Models that appear later (the palms are placed when the game starts) are tagged as they appear.
Config.Tagging = {
	{ pattern = "^DryShrub%d+$", tag = "Waterable", attributes = { GrowthKind = "Plant", LushColor = Color3.fromRGB(88, 140, 62) } },
	{ pattern = "^Palm%d+$", tag = "Waterable", attributes = { GrowthKind = "Tree" } },

}

-- Restoration. The whole map is one restoration zone: water that lands on bare ground turns it green at once
-- (grass terrain, full-grown grass, flowers and small plants, with no growth stages). Bushes and trees sprout as
-- saplings and grow in stages as they are watered (Config.Growth).
--   Zones: a rectangle of the map each (min/max are X and Z, multiples of 4, the terrain's voxel size).
--     Terrain water, ground that is already grass and the NoGrow spots are not counted. Add a zone to make another area its own total.
--   Milestones: percentages of the map that pop a notice for everyone.
--   Chances are per restored 4x4 stud cell. MaxBushes and MaxTrees keep the number of saplings on a server bounded.
--   Decor: each screen builds the grass, flowers and small plants of restored cells near its camera (GroundDecor):
--     chunks of ChunkCells x ChunkCells cells within LoadRadius studs are built (nearest first, at most FrameBudget
--     seconds a frame) and taken down beyond UnloadRadius; at most MaxCells cells stand at once; ReducedRadius with
--     the Reduced effects setting. PlanSeconds: how often it checks.
Config.Restore = {
	Zones = {
		-- 2026-11-29: the map is 1.5x bigger (was -720..700 x -780..640, id "GreenDesert"); later the same day the whole
		-- map was rebuilt from the owner's reference picture (id "GreenDesert2" -> "GreenDesert3"). A new id starts every
		-- saved world fresh, since the old ground does not line up with the new one.
		{ id = "GreenDesert3", name = "Green Desert", min = Vector2.new(-1080, -1172), max = Vector2.new(1052, 960) },
	},
	TopY = 300, -- height the ground search starts from
	MinFlat = 0.6, -- ground steeper than this (surface normal Y) turns green but grows no decoration
	Milestones = { 1, 5, 10, 25, 50, 75, 100 },
	-- No-grow spots: a cell whose centre lies inside one of these is not land: it never turns green, grows nothing and
	-- does not count toward the restoration percentage or an area's goal. path: from Workspace to a Model, Part or Folder
	-- (each Model and Part directly in a Folder counts on its own); named: instead, every instance with this name under
	-- path. shape: "ellipse" (inside the footprint) or "box"; pad: studs added all round.
	-- (The main pond needs no entry: its water is terrain water, which never counts; its sandy shore grows and counts.)
	NoGrow = {
		{ path = "Map.Areas", named = "HiddenSpring", shape = "ellipse", pad = 1.5 }, -- each area's spring basin
		{ path = "Map.Placed.MedievalMarketTent", shape = "box", pad = 0 }, -- the market tent and its rug
		-- The ruins (Workspace.Map.Landmarks) need no entry: the ground under them is Slate, which is not land.
	},
	-- Shore cells (water within ShoreReach studs of the cell's centre) turn green and count, but grow no grass parts or
	-- plants, so nothing stands in the water; the terrain's own grass stops at the waterline.
	ShoreReach = 2.2,
	Decor = { ChunkCells = 8, LoadRadius = 130, UnloadRadius = 180, ReducedRadius = 70, MaxCells = 2500, FrameBudget = 0.003, PlanSeconds = 0.3 },
	MaxBushes = 300,
	MaxTrees = 150,
	FlowerChance = 0.14,
	DecorChance = 0.04, -- ferns and lavender
	BushChance = 0.025,
	TreeChance = 0.006,
	Grass = {
		{ name = "Meadow", color = Color3.fromRGB(98, 158, 66), height = { 0.7, 1.2 }, width = 0.55, tufts = 2 },
		{ name = "Tall", color = Color3.fromRGB(72, 134, 52), height = { 1.5, 2.3 }, width = 0.5, tufts = 1 },
		{ name = "Wild", color = Color3.fromRGB(140, 170, 72), height = { 0.8, 1.5 }, width = 0.7, tufts = 2 },
	},
	FlowerColors = {
		Color3.fromRGB(255, 214, 70), Color3.fromRGB(250, 250, 245), Color3.fromRGB(240, 120, 170),
		Color3.fromRGB(160, 110, 220), Color3.fromRGB(250, 140, 60), Color3.fromRGB(230, 70, 70),
		Color3.fromRGB(120, 180, 255), Color3.fromRGB(255, 130, 110),
	},
}

-- Areas (roadmap Phase 3). The map has named explorable areas inside the one restoration zone. An area is a circle
-- (centre X/Z, radius); the first one that contains a spot wins, and everything else is the Fallback ("Open Desert").
--   goal: share of the area's bare ground (percent) to restore to complete it (TBD). Measured in playtests: a bottle pour
--     restores 0.7 to 1.3 new cells, depending on how much the pours overlap. The areas were made bigger on 2026-11-28
--     (Pond Basin 130 -> 185 studs, the others 170 -> 235) and the goals lowered so the first area stays about as quick
--     (Pond Basin 4% -> 1.5%: about 79 of its ~5,240 bare cells, as before) while the outer ones ask for more ground than
--     before (2% -> 1.5% of ~10,800: about 162 cells, was about 114). Measured 2026-11-28 by sampling every third cell.
--   reward.capacity: studs of extra water every water tool holds for good once the area is complete (TBD; nothing is saved between sessions until Phase 8).
--   style: what grows when ground in the area is restored. Every key is optional and falls back to Config.Restore.
--     ground (terrain material name), grass (indexes into Restore.Grass), flowers (colours), flowerChance, trees,
--     treeChance, bushes, bushChance, decor (weights of "fern", "lavender", "sunflower") and decorChance.
--   Hidden springs are world parts: a Part tagged WaterSource with Hidden = true and AreaId = the area's id.
Config.Areas = {
	List = {
		-- 2026-11-29 (reference-picture map): Pond Basin is the lake and the hub, Lavender Dunes the amphitheatre (north-west),
		-- Birch Hollow the east city, Pine Ridge the west city, Sunflower Meadow the canyon and quarry (south-east).
		{ id = "PondBasin", name = "Pond Basin", center = Vector2.new(60, -40), radius = 340, goal = 1.5,
			reward = { capacity = 2, text = "+2 water capacity" },
			style = { ground = "Grass", grass = { 1, 2, 3 }, trees = { "Oak", "Birch" } } },
		{ id = "LavenderDunes", name = "Lavender Dunes", center = Vector2.new(-640, -700), radius = 352, goal = 1.5,
			reward = { capacity = 2, text = "+2 water capacity" },
			style = { ground = "Grass", grass = { 3, 1 }, flowerChance = 0.2, decorChance = 0.14, decor = { lavender = 1 }, treeChance = 0.003, trees = { "Oak" },
				flowers = { Color3.fromRGB(160, 110, 220), Color3.fromRGB(200, 160, 245), Color3.fromRGB(250, 250, 245) } } },
		{ id = "BirchHollow", name = "Birch Hollow", center = Vector2.new(600, -480), radius = 380, goal = 1.5,
			reward = { capacity = 2, text = "+2 water capacity" },
			style = { ground = "LeafyGrass", grass = { 2 }, flowerChance = 0.08, decorChance = 0.1, decor = { fern = 1 }, treeChance = 0.014, trees = { "Birch" },
				bushes = { "BerryBush" }, flowers = { Color3.fromRGB(250, 250, 245), Color3.fromRGB(240, 120, 170) } } },
		{ id = "PineRidge", name = "Pine Ridge", center = Vector2.new(-720, 120), radius = 360, goal = 1.5,
			reward = { capacity = 2, text = "+2 water capacity" },
			style = { ground = "Ground", grass = { 2 }, flowerChance = 0.03, decorChance = 0.1, decor = { fern = 1 }, treeChance = 0.016, trees = { "Pine" }, bushChance = 0.01 } },
		{ id = "SunflowerMeadow", name = "Sunflower Meadow", center = Vector2.new(560, 560), radius = 380, goal = 1.5,
			reward = { capacity = 2, text = "+2 water capacity" },
			style = { ground = "Grass", grass = { 1 }, flowerChance = 0.28, decorChance = 0.12, decor = { sunflower = 1 }, treeChance = 0.004, trees = { "Oak" },
				flowers = { Color3.fromRGB(255, 214, 70), Color3.fromRGB(250, 140, 60), Color3.fromRGB(250, 250, 245) } } },
	},
	Fallback = { id = "OpenDesert", name = "Open Desert", style = {} },
}

-- Hidden springs: a player standing within DiscoverDistance studs of one finds it. It then shows and can be used to refill.
Config.Springs = { DiscoverDistance = 14, CheckSeconds = 0.5 }

-- The journal's lines (player attributes the server keeps): the player's own restoration statistics.
Config.Stats = {
	{ key = "StatCells", label = "Ground restored (cells)" },
	{ key = "StatPours", label = "Pours and sprays" },
	{ key = "StatWater", label = "Water used" },
	{ key = "StatPlants", label = "Bushes and trees started" },
	{ key = "StatSprings", label = "Hidden springs found" },
	{ key = "StatAreas", label = "Areas completed while here" },
}

Config.Growth = {
	-- stages: growth steps after barren. needed: water for full growth.
	Kinds = {
		Grass = { stages = 3, needed = 3 },
		Plant = { stages = 3, needed = 6 },
		Tree = { stages = 4, needed = 12 },
	},
	TreeGrowSeconds = 180, -- a Tree grows from sapling to full size in this many seconds with no water at all (TBD); watering still speeds it up
	TreeTick = 3, -- seconds between growth ticks
	MinScale = 0.3, -- a barren Plant or Tree is this share of its full size
	DryColor = Color3.fromRGB(190, 160, 105), -- a barren Plant or Tree is tinted toward this
	DryBlend = 0.6, -- how far (0 to 1)
	LushBlend = 0.85, -- how far a Plant or Tree with a LushColor turns toward it when fully grown (0 to 1)
	GrassColor = Color3.fromRGB(98, 158, 66), -- a fully grown patch's ground colour, and its tufts
	GrassDensity = 0.2, -- tufts per square stud at full growth
	GrassMaxTufts = 150, -- most tufts one patch grows
	MaxHeightGap = 10, -- studs of slack: water reaches things up to this far above or below an object's height range
}

return Config
