-- ExoConfig (2027-01-01, owner's board "Aqua Exo-Suit"): every number of the suit. All balance values are TBD: tune here.
-- Putting the suit on makes the player BE the suit: the avatar is hidden and the suit's own body (Assets.Models.AquaExoSuit, made in
-- Blender) is drawn and animated in its place, the same size for everybody.
local function id(n)
	return "rbxassetid://" .. n
end
local rgb = Color3.fromRGB
local BOMBS = id("107695883239141") -- the charged bomb's sounds, a second file

local Config = {
	ToolId = "AquaExoSuit", Pass = "ExoSuit",
	Capacity = 400, -- water
	-- Flight: studs a second. It never costs water and never ends.
	Flight = {
		Cruise = 64, Boost = 130, Vertical = 40, Ceiling = 300, -- Ceiling: the highest Y
		Steer = 3.4, BoostSteer = 2.5, Brake = 4.2, -- how quickly the speed follows the stick
		MapBounds = { min = Vector2.new(-1040, -1135), max = Vector2.new(1005, 940) }, -- just inside the cloud wall
		RollSpeed = 105, RollSeconds = 0.5, RollCooldown = 0.9,
		HardLanding = 52, -- falling faster than this is a slam
	},
	-- What grows. Cost: water (a second, or a throw); the trail also pays for what it restores: 1 water for so many Cells (4x4 studs). Radius: studs of ground. Growth: water for bushes and trees in it.
	Trail = { Cost = 0.6, Cells = 10, Radius = 6, Height = 46, Step = 6, Growth = 2 }, -- under a flying suit, no higher than Height over the ground
	Beam = { Cost = 11, Radius = 8, Range = 260, Charge = 0.5, Growth = 4 },
	-- (2027-01-01, owner: "the bomb needs to be bigger ... a charge ability making it bigger in your hand and then launching it") a click throws
	-- a small one (Cost, Radius); held longer than Hold it grows overhead for Charge seconds, up to BigCost and BigRadius. Orb: how big the
	-- ball itself is, in studs, small and full.
	Bomb = { Cost = 12, BigCost = 45, Radius = 24, BigRadius = 46, Hold = 0.18, Charge = 1.5, Orb = { 1.1, 3.7 }, Cooldown = 0.7, Speed = 150, Gravity = 72, Life = 3.4, Growth = 12 },
	Slam = { Cost = 8, Radius = 14, Growth = 6 },
	Refill = { Rate = 130, Height = 9 }, -- a second; over or at water, no higher than Height

	SuitUp = 3.7, QuickFrom = 1.28, FullAgain = 90, -- seconds; put on again within FullAgain it starts at QuickFrom
	DrawRange = 420, FxRange = 260,
	Blue = rgb(40, 170, 255), Cyan = rgb(110, 226, 255), White = rgb(226, 250, 255),

	Textures = {
		Glow = id("100558654107831"), Flare = id("104443766896050"), Foam = id("75242242513825"), Streak = id("84225260201926"), Ring = id("91113292546159"), Cracks = id("119429940842442"),
		BeamSkin = id("93189481064554"), BeamCore = id("89558555601564"), Flow = id("111130911952789"), SplashUp = id("87005642855774"), SplashOut = id("74137945905272"),
		Ink1 = id("80083904600960"), Ink2 = id("122635142446809"), InkStar = id("124205413124890"), Icon = id("140557506683424"),
	},
	Loops = { Beam = id("90163776600061"), Hit = id("94370404717123"), Jet = id("120769010075960"), Wind = id("119749208124623"), Fill = id("78352047175559"), Hold = id("103695080125821") },
	Hits = id("75140808273882"), -- one file with every single sound: { start, seconds }
	Clips = { SuitUp = { 0.15, 4.9 }, SuitDown = { 5.3, 1.6 }, BeamCharge = { 7.15, 0.62 }, BeamFire = { 8.02, 1.75 }, BeamEnd = { 10.02, 1.3 }, BombThrow = { 11.57, 0.87 }, Bomb1 = { 12.69, 2.9 }, Bomb2 = { 15.84, 2.9 }, TakeOff = { 18.99, 1.65 }, Boost = { 20.89, 1.85 }, LandHard = { 22.99, 1.9 }, Land = { 25.14, 0.5 }, Step1 = { 25.89, 0.3 }, Step2 = { 26.44, 0.3 }, Step3 = { 26.99, 0.3 }, Full = { 27.54, 0.8 }, Empty = { 28.59, 0.8 }, Servo = { 29.64, 0.25 },
		BombCharge = { 0.15, 2.15, BOMBS }, BombReady = { 2.55, 1.7, BOMBS }, BombHurl = { 4.5, 1.4, BOMBS }, BombBlast = { 6.15, 5.6, BOMBS }, BombDrop = { 12.0, 0.8, BOMBS } },
	Volume = { SuitUp = 1, SuitDown = 0.8, BeamCharge = 0.75, BeamFire = 1, BeamEnd = 0.6, BombThrow = 0.7, BombCharge = 0.8, BombReady = 0.65, BombHurl = 0.9, BombBlast = 1.25, BombDrop = 0.5, Bomb1 = 1.1, Bomb2 = 1.1, TakeOff = 0.9, Boost = 0.95, LandHard = 1, Land = 0.6, Step1 = 0.28, Step2 = 0.28, Step3 = 0.28, Full = 0.5, Empty = 0.5, Servo = 0.35 },
	-- shown once a visit, when the suit is first put on
	Words = { "Water has given you strength...", "Now, it's up to you to keep the desert alive.", "Wear this suit as a symbol of your journey,", "and let the waters guide your path." },
}
return Config
