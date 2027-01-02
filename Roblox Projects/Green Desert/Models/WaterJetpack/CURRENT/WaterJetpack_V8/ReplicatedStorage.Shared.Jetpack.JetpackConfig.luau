-- JetpackConfig: every number of the Water Jetpack lives here. All balance values are TBD placeholders.
-- Units: studs, seconds, degrees. Water is only the jetpack's operating resource, never a currency.
local function id(n)
	return "rbxassetid://" .. n
end

return {
	ToolId = "WaterJetpack", -- its id in Shared.Water.Config.Tools (inventory, saving, the water card and the Refill prompt)

	-- ---------- who gets one ----------
	-- "Studio": everyone in Studio tests and the game's owner in live servers. "Everyone": every player. "Owners": only
	-- players whose attribute Owns_WaterJetpack is true (what a shop or a game pass would set; it is saved).
	-- (2026-12-30, owner: "add the jetpack to the shop for people to buy") owners of the Jetpack pass (Shared.Monetization) have it;
	-- was "Studio", which gave it to the game's owner in live servers for nothing.
	GiveTo = "Owners",

	-- ---------- water ----------
	MaxWaterCapacity = 120, -- area rewards and the 2x Water pass add to it, like every tool
	CurrentWater = 120, -- what a new jetpack starts with
	WaterConsumptionPerSecond = 1.6, -- while the jets run (about 75 seconds a tank)
	BoostWaterMultiplier = 2,
	LowWaterThreshold = 0.25, -- share of the tank
	MinimumWaterToTakeoff = 4,
	RefillRate = 34, -- water a second
	RefillInteractionDistance = 4, -- extra reach the server allows on the game's own refill distance (lag)

	-- ---------- watering ----------
	WateringRadius = 4, -- of each of the two patches under the jets
	WateringSpread = 1.5, -- extra radius at the top of the flight range (the cones widen)
	ConeAngle = 10, -- how far each jet leans outward
	WateringLead = 0.16, -- seconds of flight the patches lie ahead of where the server sees the player, so the grass rises where the jets
	-- touch on screen (it makes up for the network and the check interval)
	GroundCheckInterval = 0.2, -- how often the server waters the ground under a flying player
	GrowthAmount = 2, -- water each bush or sapling under the jets gets, every GrowthInterval
	GrowthInterval = 0.6,
	FeedbackInterval = 0.7, -- the coins are paid, and the coins and the growth sound told to screens, this often, not for every patch
	AnalyticsInterval = 20, -- the coins earned in flight are reported to analytics in one sum this often

	-- ---------- flight ----------
	FlightSpeed = 34,
	BoostSpeed = 54,
	VerticalSpeed = 17,
	DescendSpeed = 15,
	EmergencySpeed = 9, -- how fast an empty jetpack sinks
	HoverHeight = 9, -- takeoff climbs to this (feet over the ground)
	MinimumClearance = 5, -- cruising never drops the feet lower than this over rising ground
	MaxFlightHeight = 46,
	Acceleration = 48,
	Deceleration = 40,
	VerticalAcceleration = 46,
	TurnResponsiveness = 7,
	ActivateTime = 0.22, -- valve click and brace before the burst
	MapBounds = { min = Vector2.new(-1040, -1135), max = Vector2.new(1005, 940) }, -- X/Z, just inside the cloud wall
	BoostFieldOfView = 8,
	FlightCamera = { zoom = 24, pitch = 34 }, -- the view a flight starts with: far and high enough to see the ground turn green
	ThirdPersonOnly = true, -- (2026-12-27, owner) third person as long as it is worn; the player's own view returns when it comes off

	-- ---------- effects (each screen; scaled by the game's own water quality level) ----------
	SprayIntensity = 1,
	SprayParticleRate = 1,
	Quality = {
		HIGH = { drops = 130, spray = 30, mist = 9, ground = 18, trail = 16, beams = 2 },
		MEDIUM = { drops = 75, spray = 17, mist = 5, ground = 11, trail = 9, beams = 2 },
		LOW = { drops = 36, spray = 8, mist = 0, ground = 6, trail = 0, beams = 1 },
	},
	EffectRange = 320,
	PoseRange = 420,

	-- ---------- sound: original clips made for the jetpack; `spare` is a clip of the game used while one cannot play ----------
	SoundRange = { 12, 150 },
	Sounds = {
		Activate = { id = id(106670954499490), volume = 0.5 },
		Takeoff = { id = id(110702065542946), volume = 0.75, spare = id(9125702803) },
		Thrust = { id = id(115605535813298), volume = 0.5, spare = id(9120592189) },
		Wind = { id = id(125018577046867), volume = 0.4 },
		Impact1 = { id = id(127416026859738), volume = 0.3, spare = id(9125702803) },
		Impact2 = { id = id(73280211043836), volume = 0.3, spare = id(9125702687) },
		LowWater = { id = id(97144724624215), volume = 0.4 },
		Empty = { id = id(121001458701917), volume = 0.6 },
		Landing = { id = id(93711835653933), volume = 0.55 },
		Refill = { id = id(131596044264554), volume = 0.5, spare = id(9126175714) },
		RefillDone = { id = id(114232824549765), volume = 0.5, spare = id(9125646918) },
	},

	-- true (or the Workspace attribute JetpackDebug): prints each state and shows the watered patches
	DebugMode = false,
}
