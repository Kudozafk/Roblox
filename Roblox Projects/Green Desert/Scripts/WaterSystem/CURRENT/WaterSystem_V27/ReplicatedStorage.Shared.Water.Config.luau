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

local ReplicatedStorage = game:GetService("ReplicatedStorage")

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
--     "blast"     fires a water blast that lands at the aimed spot and waters one wide patch (the Terraformer).
--     "dual"      two guns firing in turn; each shot waters one patch `spread`/2 degrees to its gun's side (Dual Water Guns).
--     "oasis"     a cast from the staff's orb that lands at the aimed spot and turns one wide patch green (Magic Water Staff).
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
-- studs along the line), blast (one wide patch where the blast lands).
-- anim: how the tool moves in the hand on each use (tilt: pours forward; kick: recoils; plant: sets down).
-- Balance (TBD; area restored per second rises with price): bottle ~4, can ~12, bucket ~23, sprayer ~35, tank ~49,
-- blaster up to ~86 at full range (the blaster was replaced by the Dual Water Guns on 2026-12-07).
-- 2026-11-29 (owner): every capacity halved and every restore radius divided by 1.5 (smaller patches, more grind).
-- 2026-12-05 (owner: "make the early game fast"): the bottle holds 6 (was 3), so the first tool comes in about half
-- the refill trips.
-- (2026-12-05, owner: "make the coin fix on all tools") Water cost is set so a use restores about 2 coins per water
-- on fresh ground (cells restored per use, from each pattern and its base restore radius), and capacity holds at least
-- 5 uses. The Robux items (Oasis Staff, Camel) stay above every coin tool in capacity and coverage.
Config.Tools = {
	-- (2026-12-06, owner: "tweak tools restoration coverage / spray patterns") bottle 1.07 -> 1.2; the can's three
	-- circles sit side by side 6.5 studs apart (spacing) instead of fanning by angle (they overlapped up close)
	WaterBottle = { display = "Water Bottle", mode = "drop", anim = "tilt", capacity = 6, cost = 1, amount = 2, radius = 3, ahead = 3, range = 8, cooldown = 0.6, restore = 1.2, startFill = 0.5, item = "HalfWaterBottle",
		order = 1, blurb = "Pours a small puddle where you aim." },
	WateringCan = { display = "Watering Can", mode = "fan", anim = "tilt", capacity = 16, cost = 2, amount = 1, radius = 3, ahead = 6, range = 10, spread = 24, spacing = 6.5, cooldown = 0.55, restore = 2.2, startFill = 1,
		price = 60, order = 2, blurb = "Sprinkles a fan of three patches." },
	WaterBucket = { display = "Water Bucket", mode = "splash", anim = "tilt", capacity = 18, cost = 3, amount = 4, radius = 6, ahead = 5, range = 9, cooldown = 0.85, restore = 6.1, satellites = 5, satelliteRestore = 2.3, startFill = 1,
		price = 180, order = 3, blurb = "Dumps a huge splash that sprays around." },
	WaterSprayer = { display = "Water Sprayer", mode = "mist", anim = "kick", capacity = 25, cost = 1, amount = 1, radius = 3, range = 26, cooldown = 0.2, restore = 2.9, extra = 2, jitter = 2.5, startFill = 1,
		price = 450, order = 4, blurb = "A fast mist that scatters where you aim." },
	WaterTank = { display = "Large Water Tank", mode = "wide", anim = "kick", capacity = 52, cost = 2, amount = 2, radius = 5, range = 20, cooldown = 0.25, restore = 2.1, patches = 3, spacing = 4.2, startFill = 1,
		price = 1100, order = 5, blurb = "A wide spray of three patches, and a huge tank." },
	-- (2026-12-07, owner brief "Dual Water Guns") Two toy water guns, one in each hand, firing in turn: LEFT, RIGHT, LEFT,
	-- RIGHT while the button is held, never both at once. The server alone picks the side (Use). One shared reserve:
	-- `capacity` is the water of both guns together and every shot spends `cost` from it.
	-- Board stats -> fields: Capacity 60 -> capacity; Range 20 -> range; Spread 12 -> spread (degrees between the two
	-- guns' shot lines: each lands spread/2 to its own side of the aim); Power 10 -> restore 2.0 and amount 2 (the patch
	-- each shot turns green, and the water each plant gets). FireInterval -> cooldown (seconds between shots, so a left
	-- and a right are 2 x cooldown apart); WaterPerShot -> cost. All TBD balance numbers: tune here.
	-- (2026-12-07, owner: "replace the high-pressure tool with these dual guns") The guns replace the High-Pressure
	-- Blaster in its Shop slot and price. Old saves that own the Blaster get the guns, with its upgrades and water
	-- (PlayerData.migrate).
	DualWaterGuns = { display = "Dual Water Guns", mode = "dual", anim = "kick", capacity = 36, cost = 1, amount = 2, radius = 3, ahead = 8, range = 20, spread = 12, cooldown = 0.18, restore = 4.3, startFill = 1,
		price = 4000, upShare = 0.3, order = 6, blurb = "One in each hand! Press Q to dash and spray water all around." },
	-- (2026-12-05, owner: "replace the sprinkler with this", "change the name ingame and in scripts to Terraformer")
	-- The Terraformer replaces the Wide-Area Sprinkler in the same Shop slot. Old saves that own the Sprinkler get the
	-- Terraformer (PlayerData.migrate). It fires a water blast that lands at the aimed spot and turns a wide patch green.
	-- (2026-12-29, full game test) capacity 50 -> 120: a tank greened 322 cells against 492 of the fully upgraded Dual Water
	-- Guns, so the dearest tool was a step back.
	Terraformer = { display = "Terraformer", mode = "blast", anim = "kick", capacity = 120, cost = 5, amount = 3, radius = 7, ahead = 8, range = 45, cooldown = 0.62, restore = 11.3, startFill = 1,
		price = 72000, upShare = 0.15, order = 7, blurb = "A water cannon. Hold Q to charge its giant Hydro Beam!" },
	-- (2026-12-06, owner: "camel behind a Robux paywall, water base capacity 150, stud coverage 15") The camel's water
	-- skin. pass: only owners of that game pass (Shared.Monetization) have it; it is never sold for coins, never in the
	-- merchant's book and never upgraded. rideOnly: the rider gets it while sitting on the camel and loses it on getting
	-- off (ServerScriptService.CamelRide); the camel refills it when it stands at water.
	-- (2026-12-09, owner brief "Magic Water Staff", "make this for a robux item for the future") A Robux item: only owners
	-- of the game pass MagicStaff (Shared.Monetization, not created yet, so nobody has it) get it, kept like an owned tool
	-- (Tools); never sold for coins, never upgraded. One cast from the orb lands at the aimed spot (up to `range`), an
	-- ancient water seal and a small whirlpool form there (MagicStaffFX), and when the whirlpool bursts the server turns
	-- a patch of `restore` studs green (the flight time includes the whirlpool: WaterEmitterConfig profile Staff, hold).
	-- Brief stats -> fields: Capacity 120 -> capacity; Range 35 -> range; Power 15 -> restore 8 (above every coin tool's
	-- best, 7.5, below the camel's 15) and amount 4; Spread 20 -> how far the wave of water runs on screen (spread / 2
	-- studs; the green patch is `restore`); cast interval 0.75 s -> cooldown; water per cast -> cost. All TBD: tune here.
	MagicWaterStaff = { display = "Magic Water Staff", mode = "oasis", anim = "kick", capacity = 120, cost = 3, -- (2026-12-29) cost was 5: 40 casts a tank keep it above the new Terraformer
		 amount = 4, radius = 9, ahead = 10, range = 35, spread = 20, cooldown = 0.35, restore = 16.5, startFill = 1,
		pass = "MagicStaff", blurb = "An ancient staff: its water awakens an oasis wherever it lands.",
		-- (2026-12-26, owner brief "Verdant Oasis Seal") hold the cast for the staff's charged spell: every number of it is in
		-- Shared.Staff.StaffConfig (Spell). A tap is the normal cast above.
		charged = require(ReplicatedStorage.Shared.Staff.StaffConfig).Spell,
	},
	-- (2026-12-26, camel rework) the water the camel carries in its saddle canister and sprays from its mouth
	CamelWater = { display = "Camel Canister", mode = "spray", anim = "tilt", capacity = 150, cost = 5, amount = 2, radius = 15, ahead = 10, range = 30, cooldown = 0.25, restore = 25, startFill = 1,
		-- (2026-12-28, owner: "holding down the fire button and it keeps shooting water out until it runs out") one unbroken
		-- stream: a helping of 5 every 0.25 s (it was 10 every 0.5 s, so it uses and grows exactly as much a second)
		stream = true,
		pass = "Camel", rideOnly = true, blurb = "Hold to pour a stream over a huge circle of desert. Your camel drinks to refill." },
	-- (2026-12-25, owner brief "Water Jetpack") worn on the back: flying waters the ground under it (Shared.Jetpack,
	-- ServerScriptService.Jetpack), so the click-to-pour rules above do not apply to it. wearable: no hand, no aim ring, no
	-- pouring. hidden: not in the Shop, the upgrades, the tutorial or the "use every tool" achievement (no price yet).
	WaterJetpack = { display = "Water Jetpack", mode = "drop", anim = "none", capacity = require(ReplicatedStorage.Shared.Jetpack.JetpackConfig).MaxWaterCapacity, cost = 1, amount = 2, radius = 4, ahead = 3, range = 4, cooldown = 1, restore = 4, startFill = 1,
		pass = "Jetpack", wearable = true, hidden = true, blurb = "Fly over the desert and water it from the air." },
	-- (2027-01-01, owner's board "Aqua Exo-Suit") worn like the jetpack, but the player becomes the suit: free flight that never ends, a
	-- beam, bombs (Shared.Exo.ExoConfig has its numbers, ServerScriptService.Exo its rules)
	AquaExoSuit = { display = "Aqua Exo-Suit", mode = "drop", anim = "none", capacity = require(ReplicatedStorage.Shared.Exo.ExoConfig).Capacity, cost = 1, amount = 2, radius = 7, ahead = 3, range = 4, cooldown = 1, restore = 7, startFill = 1,
		pass = "ExoSuit", wearable = true, hidden = true, order = 61, blurb = "Become the suit. Fly forever, fire the Aqua Beam, drop water bombs." },
}

-- Coins (the gold coins of the HUD): what a player earns for each 4x4 cell of bare ground they restore (TBD).
-- Weather (2026-12-05, owner: "make weather matter a little"): while the Workspace attribute Weather is one of these,
-- coins: restored ground pays this many times the coins; water: each use spends this many times the water (rounded up).
-- text: the notice everyone gets when it starts.
Config.Economy = {
	CoinsPerCell = 3, -- (2026-12-29, owner: "change to 3 coins") was 2: there is 31% less ground since the rocks stay rock
	Weather = {
		Sandstorm = { coins = 2, text = "Sandstorm! Coins x2 for every patch you restore while it lasts." },
		-- drain, drainEvery (2027-01-01, owner): every tool loses this much water each so many seconds (Water.Tools)
		Heatwave = { water = 1.5, drain = 1, drainEvery = 6, text = "Heatwave! Your tools lose 1 water every 6 seconds." },
	},
}
-- the current weather's effects ({} in clear weather)
function Config.Economy.weather()
	return Config.Economy.Weather[workspace:GetAttribute("Weather")] or {}
end

-- Tool upgrades (Upgrades panel). Each owned tool has its own levels, 0 to MaxLevel, kept as player attributes
-- Up_<toolId>_<stat>. Each level adds `per` of the tool's base value: Capacity (water held), Power (the radius of
-- ground restored and of growth), Speed (shorter cooldown: per is taken off, at most down to MinCooldown of it).
-- Cost of the next level: price (or BasePrice for a tool that is not sold) x CostShare x CostGrowth ^ level, at least MinCost.
Config.Upgrades = {
	MaxLevel = 3, -- (2026-12-05, owner: "all tools will be capped at 3 upgrades per section")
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
		-- (2027-01-01, owner) the stone bridge over the lake: a strip along its middle, `wide` to each side, end to end
		{ path = "Map.Landmarks.Bridge", from = Vector2.new(71.7, 61.2), to = Vector2.new(294.3, 217.3), wide = 17 },
		-- The ruins (Workspace.Map.Landmarks) need no entry: since 2026-12-06 their Slate ground is land and grows grass up to
		-- the walls; the cells right under their walls and floors grow no grass parts (Restore bareCells).
	},
	-- (2026-12-29, owner's marked map: "whatever is highlighted in PINK should be changed to not grow grass, it's more
	-- rocks, mountains, and the colosseum") Ground that stays rock for good: it never turns green, pays no coins and does
	-- not count toward any percentage. The cells are in ServerScriptService.Water.NoGrowMap (made from the map itself by
	-- ServerStorage.ModelBuilders.NoGrowMap). false: that layer grows grass again.
	--   Rocks: the border mountains, the mesas and every rock. Colosseum: the building and its arena floor.
	--   EastRuins: the stone of the ruins in the north-east (the sand between them still grows).
	NoGrowLayers = { Rocks = true, Colosseum = true, EastRuins = true },
	-- Shore cells (water within ShoreReach studs of the cell's centre) turn green and count, but grow no grass parts or
	-- plants, so nothing stands in the water; the terrain's own grass stops at the waterline.
	ShoreReach = 2.2,
	-- (2026-12-16, owner: "do 1 and 2 on the area") The tutorial's starter patch: a circle of sand on the spawn island
	-- (Ever Oasis), on the north shore a few studs from the water the first refill uses. Since 2026-12-22 its cells
	-- count like the rest of the Oasis (coins, restoration percentage, the area's goal, saved worlds) but grow grass only
	-- (no bushes or trees). When a player in the tutorial needs bare ground and the patch is green, it dries back to
	-- sand (Restore.dryStarter, which takes its cells off the counts again). Remove this entry to turn the patch off.
	Starter = { centre = Vector2.new(20, -46), radius = 16 }, -- (2026-12-17, owner) moved to the north shore, a short walk from water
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
-- (2026-11-30, owner's zone map) The map is four zones, drawn by the owner on a picture of the map and turned into
-- world outlines (polygon: X/Z corners, in order). AreaMap.at finds the zone a spot is in.
--   Ever Oasis (the lake, its island and shores): mostly alive already (its grass stays), but since 2026-12-22 its sand
--   is restoration ground like the rest: it pays coins and counts toward the totals and its own goal (100%, no stages).
--   It stays storm-safe (alive).
--   The other three are restoration areas with a goal, a reward, a hidden spring (Map.Secrets) and their own growth.
-- center and radius are worked out from the outline at the end of this file (the journal's "which way" and the map).
local function v(x, z)
	return Vector2.new(x, z)
end
Config.Areas = {
	List = {
		{ id = "KingdomOfSolara", name = "The Kingdom of Solara", goal = 1.5, color = Color3.fromRGB(214, 92, 60),
			-- (2026-12-06, owner: "Kingdom of Solara 55% of the map, SunScar Basin 25%, Ruins of Solara 20%") the borders
			-- with the Ruins and the Basin moved east, measured on the restorable ground (sampled every 8 studs):
			-- Kingdom 54.7%, Basin 24.6%, Ruins 19.7% (0.9% off every outline goes to the nearest). The Ruins' spring stays in the Ruins.
			-- (2026-12-06) re-measured after sandstone and canyon ground became land: the Ruins border moved 125 studs east and
			-- the Basin border 50 studs east, so Kingdom 55.3%, Basin 25.0%, Ruins 19.8% again (sampled every 12 studs).
			polygon = { v(-1059, 992), v(-1100, -1150), v(-150, -1133), v(70, -1022), v(326, -905), v(296, -672), v(55, -395), v(-216, -322), v(-403, -270), v(-493, -232), v(-424, -150), v(-373, 37), v(-289, 174), v(-218, 262), v(-25, 503), v(-91, 744), v(-110, 982) },
			reward = { capacity = 1, text = "More water in every tool" },
			style = { ground = "Grass", grass = { 3, 1 }, flowerChance = 0.2, decorChance = 0.14, decor = { lavender = 1 }, treeChance = 0.003, trees = { "Olive" },
				flowers = { Color3.fromRGB(160, 110, 220), Color3.fromRGB(200, 160, 245), Color3.fromRGB(250, 250, 245) } } },
		{ id = "RuinsOfSolara", name = "The Ruins of Solara", goal = 1.5, color = Color3.fromRGB(240, 236, 220),
			polygon = { v(-493, -232), v(-403, -270), v(-216, -322), v(55, -395), v(296, -672), v(326, -905), v(70, -1022), v(-150, -1133), v(1067, -1164), v(1075, -122), v(902, -157), v(480, -140), v(378, -102), v(313, -222), v(185, -297), v(9, -339), v(-125, -347) },
			reward = { capacity = 1, text = "More water in every tool" },
			style = { ground = "LeafyGrass", grass = { 2 }, flowerChance = 0.08, decorChance = 0.1, decor = { fern = 1 }, treeChance = 0.014, trees = { "Acacia" },
				bushes = { "BerryBush" }, flowers = { Color3.fromRGB(250, 250, 245), Color3.fromRGB(240, 120, 170) } } },
		{ id = "SunScarBasin", name = "The SunScar Basin", goal = 1.5, color = Color3.fromRGB(70, 96, 210),
			polygon = { v(-110, 982), v(-91, 744), v(-25, 503), v(-218, 262), v(-47, 285), v(194, 278), v(320, 223), v(359, 43), v(378, -102), v(480, -140), v(902, -157), v(1075, -122), v(1081, 985) },
			reward = { capacity = 1, text = "More water in every tool" },
			style = { ground = "Grass", grass = { 1 }, flowerChance = 0.28, decorChance = 0.12, decor = { sunflower = 1 }, treeChance = 0.004, trees = { "PaloVerde" },
				flowers = { Color3.fromRGB(255, 214, 70), Color3.fromRGB(250, 140, 60), Color3.fromRGB(250, 250, 245) } } },
	},
	-- checked first, so the lake's shores belong to it rather than to the zones round it
	-- (2026-12-22, owner: "make the spawn area have to restore fully and gain coins like normal") the Oasis is restoration
	-- ground now: its sand (the starter patch, the shores) pays coins and counts toward the totals and the area's goal
	-- (restore all of it: goal 100). `alive`: it stays storm-safe, and the world's life there stays full. No stages or
	-- reward (noStages): the coins per cell are the reward.
	Oasis = { id = "EverOasis", name = "The Ever Oasis", alive = true, goal = 100, noStages = true, color = Color3.fromRGB(80, 190, 90),
		polygon = { v(-218, 262), v(-324, 153), v(-399, -56), v(-413, -198), v(-332, -272), v(-125, -347), v(9, -339), v(185, -297), v(313, -222), v(378, -102), v(359, 43), v(320, 223), v(194, 278), v(-47, 285) },
		style = {} },
	-- only off the map's edges (nothing inside the map falls outside the four outlines)
	Fallback = { id = "OpenDesert", name = "Open Desert", style = {} },
	-- (2026-12-05, owner: "give each area a second goal tier at 50% and 100% with bigger rewards") After its first goal
	-- (the area's own goal and reward, stage 1) every area has these stages. Each is claimed in the Journal like the
	-- first; reward.capacity adds to AreaBonus for good, reward.coins is paid when it is claimed.
	Stages = {
		{ goal = 50, reward = { capacity = 1, coins = 2500, text = "More water in every tool, 2,500 coins" } },
		{ goal = 100, reward = { capacity = 1, coins = 10000, text = "More water in every tool, 10,000 coins" } },
	},
}
-- An area's stages in order: { id, goal, reward, index, count }. Stage 1 keeps the area's own id (so old saves still
-- match); later stages are "<areaId>_<n>". The server (Areas) and the Journal both use this list.
function Config.Areas.stagesOf(area)
	local list = { { id = area.id, goal = area.goal, reward = area.reward, index = 1 } }
	if area.goal and not area.noStages then
		for n, stage in Config.Areas.Stages do
			table.insert(list, { id = `{area.id}_{n + 1}`, goal = stage.goal, reward = stage.reward, index = n + 1 })
		end
	end
	for _, stage in list do
		stage.count = #list
	end
	return list
end
-- each outline's centre (the average of its corners' area) and a radius of the same area
for _, area in { Config.Areas.Oasis, table.unpack(Config.Areas.List) } do
	local p = area.polygon
	local a, cx, cz = 0, 0, 0
	for i = 1, #p do
		local p1, p2 = p[i], p[i % #p + 1]
		local cross = p1.X * p2.Y - p2.X * p1.Y
		a += cross
		cx += (p1.X + p2.X) * cross
		cz += (p1.Y + p2.Y) * cross
	end
	a /= 2
	area.center = Vector2.new(cx / (6 * a), cz / (6 * a))
	area.radius = math.sqrt(math.abs(a) / math.pi)
end

-- Hidden springs: a player standing within DiscoverDistance studs of one finds it. It then shows and can be used to refill.
-- (2026-12-05, owner: "turn the hidden springs into a reward") Reward: coins paid to the finder, and capacity: water
-- every tool holds for good per spring found (from StatSprings, at most MaxBonus springs count).
Config.Springs = { DiscoverDistance = 14, CheckSeconds = 0.5, Reward = { coins = 150, capacity = 1, MaxBonus = 8 } }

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
