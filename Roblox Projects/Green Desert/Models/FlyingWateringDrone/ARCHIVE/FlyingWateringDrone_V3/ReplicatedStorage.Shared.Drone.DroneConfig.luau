-- DroneConfig: every number of the flying watering drone lives here. All balance values are TBD placeholders.
-- Units: studs, seconds, degrees. Water is only the drone's operating resource, never a currency.
local function id(n)
	return "rbxassetid://" .. n
end

return {
	-- ---------- how many, and whose ----------
	-- (2026-12-27, owner: drones are sold in the shop now) no free drone any more; Helpers.HelperServer launches the bought ones.
	-- An owner's upgrades (Shared.Helpers.HelperConfig) replace MaxWaterCapacity, SprayRadius and FlightSpeed below.
	WorldDrones = 0, -- drones the server flies by itself (0: none until DroneController.spawn is called, e.g. by a shop)
	MaxDrones = 12, -- most drones on one server (three for each of four players)
	PaysCoins = false, -- true: ground the drone restores pays full coins like any water tool. A bought drone pays its owner HelperConfig.DroneCoinShare of them.

	-- ---------- water ----------
	MaxWaterCapacity = 100,
	CurrentWater = 100, -- what a new drone starts with (a full tank)
	-- (2027-01-01, owner: "when it's low on water, it goes yellow, then red") it uses the whole tank now, so it does turn red: the
	-- old reserve of 28 was never sprayed. A patch costs a little more instead, so a tank still waters as many patches as before
	-- (4, 6, 7 and 9 with the Tank upgrades).
	LastPatchShare = 0.6, -- it sprays one more patch with at least this share of a patch's water, and leaves no less than this behind
	WaterConsumptionPerSecond = 0.55, -- per nozzle, while spraying (a heatwave multiplies it, Water.Config.Economy)
	NozzleCount = 8,
	SprayDuration = 5,
	RefillRate = 12, -- water per second (about 7 seconds for a normal refill)
	RefillHoverHeight = 11, -- above the water's surface
	NoWaterRetryDelay = 15,

	-- ---------- watering ----------
	SprayRadius = 15, -- the patch that turns green
	SprayHeight = 20, -- hover height over the patch
	WateringTurnDegrees = 70, -- slow turn while it sprays, so the boom covers the whole circle
	GrowthAmount = 3, -- water each bush or sapling in the patch gets
	SprayFallTime = 0.55, -- seconds the water falls before the ground starts to change

	-- ---------- flight ----------
	FlightHeight = 60, -- cruise height over the ground on long trips
	HopHeight = 24, -- height on short hops between neighbouring patches
	LongTrip = 260, -- a trip this long or longer uses the full FlightHeight
	FlightSpeed = 42,
	Acceleration = 26,
	ClimbSpeed = 20,
	TurnSpeed = 110, -- degrees a second
	ObstacleClearance = 12, -- kept above rocks, ruins and trees
	HomeHeight = 26, -- hover height over a DroneHome marker

	-- ---------- patrol ----------
	PatrolBoundary = { min = Vector2.new(-1010, -1100), max = Vector2.new(985, 890) }, -- X/Z
	TargetSearchRadius = 320, -- looked at first; the whole boundary only when this has nothing dry
	TargetScanInterval = 0.6, -- shortest time between two searches
	MinBareCells = 9, -- a patch worth flying to (4x4 stud cells of bare ground); smaller leftovers come last
	LeftoverCells = 3,
	RepeatCooldown = 120, -- seconds before the same patch may be chosen again
	IdleRetryDelay = 20, -- nothing dry anywhere: look again after this

	-- ---------- debug ----------
	DebugMode = false, -- true (or the Workspace attribute DroneDebug): prints each state and shows it over the drone

	-- ---------- tags ----------
	SourceTag = "DroneWaterSource", -- a part over open water. Attributes: Enabled, NeedsSpring (an area id: only once that hidden spring is found)
	HomeTag = "DroneHome",

	-- ---------- sound: original clips made for the drone; `spare` is used while one is not playable (still in review) ----------
	RefillCompletionChime = { id = id(79016691284241), volume = 0.55, spare = id(9125646918) },
	Sounds = {
		RotorFly = { id = id(101720980382441), volume = 0.34 },
		RotorHover = { id = id(74613504101746), volume = 0.24 },
		Spray = { id = id(83426665295591), volume = 0.4, spare = id(9120592189) },
		Refill = { id = id(90373451558209), volume = 0.45, spare = id(9126175714) },
		Splash1 = { id = id(118523908631344), volume = 0.3, spare = id(9125702803) },
		Splash2 = { id = id(83590786492706), volume = 0.3, spare = id(9125702687) },
		Beep = { id = id(102417749845965), volume = 0.16 },
	},
	SoundRange = { 14, 190 }, -- full volume within the first, silent past the second

	-- ---------- effects (each screen; scaled by the game's own water quality level) ----------
	Quality = {
		HIGH = { nozzles = 8, streaks = 95, spray = 14, mist = 6, beams = true, ground = 22, trails = 4 },
		MEDIUM = { nozzles = 8, streaks = 48, spray = 8, mist = 3, beams = true, ground = 14, trails = 3 },
		LOW = { nozzles = 4, streaks = 30, spray = 5, mist = 0, beams = true, ground = 6, trails = 2 },
	},
	EffectRange = 420, -- no particles past this
	DrawRange = 900, -- the drone is not animated past this
	PropSpeed = 1500, -- degrees a second
}
