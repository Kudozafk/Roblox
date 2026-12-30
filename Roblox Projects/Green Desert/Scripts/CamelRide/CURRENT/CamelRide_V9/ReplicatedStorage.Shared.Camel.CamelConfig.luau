-- CamelConfig: every setting of the water camel in one place (2026-12-26, camel rework).
-- The water numbers the game already balances live in Shared.Water.Config.Tools.CamelWater, so upgrades, the 2x Water
-- pass and heatwaves keep working. They are:
--   capacity  maximum stored water          range     spray range, studs        restore  restoration radius, studs
--   cost      water spent per spray         cooldown  seconds between sprays    amount   how strongly plants grow
local CamelConfig = {}

CamelConfig.ToolId = "CamelWater"
CamelConfig.SCALE = 4.5 -- studs per metre of the Blender model (owner: "increase camel size", then "1.5 times bigger")

-- ---------- drinking (server) ----------
CamelConfig.Drink = {
	settle = 0.45, -- seconds standing still at water before it lowers its head
	afterSpit = 1.4, -- and at least this long after its last spray
	firstTick = 1.25, -- seconds from lowering the head to the first gulp counted (the muzzle touches at 0.9)
	tickSeconds = 0.6, -- one gulp
	refillPerTick = 0.25, -- REFILL RATE: share of the canister filled by each gulp
	reach = { 0.45, 0.62, 0.80, 0.98 }, -- metres ahead of the chest where the muzzle can find water
	yaw = { 0, 18, -18, 36, -36, 54, -54, 70, -70 }, -- degrees it will turn its neck to find it
	above = 0.35, below = 1.0, -- metres the water may be above / below its feet
}

-- ---------- spraying ----------
CamelConfig.Spit = { -- (2026-12-28) one stream for as long as the button is held
	charge = 0.30, -- seconds of build-up before the stream starts
	repeatCharge = 0, -- while it pours, each further helping joins the stream at once
	chain = 0.9, -- a helping this soon after the last one belongs to the same stream
	keep = 0.6, -- on other players' screens: seconds without a helping before the stream is seen to end
	tap = 0.28, -- the shortest pour: a quick tap
	speed = 58, minFlight = 0.32, maxFlight = 0.80, -- jet speed (studs/s) and limits on its time in the air
	maxYaw = 100, -- degrees the head can turn to aim
}

-- ---------- looks ----------
CamelConfig.EFFECT_INTENSITY = 1 -- 0.5 = half the particles, 1.5 = more
CamelConfig.Effects = { -- each effect can be switched off on its own
	DrinkSplash = true, WaterIntake = true, ReservoirCharge = true, MouthCharge = true,
	WaterJet = true, GroundSplash = true, RestoreGrowth = true, ChargedIdle = true, FootDust = true,
}
CamelConfig.Colors = {
	water = Color3.fromRGB(24, 108, 235), waterEmpty = Color3.fromRGB(24, 62, 104),
	glow = Color3.fromRGB(60, 185, 255), glowEmpty = Color3.fromRGB(28, 52, 66),
	jet = ColorSequence.new(Color3.fromRGB(70, 165, 255), Color3.fromRGB(18, 105, 225)),
}
CamelConfig.FAR = 260 -- studs: camels farther than this are not animated on this screen
CamelConfig.EffectsFar = 200

-- ---------- sounds (original, synthesised for this camel) ----------
local function id(n)
	return "rbxassetid://" .. n
end
CamelConfig.SOUND_VOLUME = 1
CamelConfig.Sounds = { -- { ids, volume, pitch low, pitch high, hearing distance }
	CamelIdleBreath = { { id("121490870833875") }, 0.32, 0.92, 1.05, 55 },
	CamelIdleSnort = { { id("102743005975137") }, 0.50, 0.90, 1.08, 90 },
	CamelIdleGrumble = { { id("70402247515873") }, 0.55, 0.90, 1.08, 100 },
	CamelFootsteps = { { id("132825833764861"), id("134026735511812"), id("132453381796693"), id("78299855397479") }, 0.42, 0.90, 1.10, 85 },
	DrinkStart = { { id("83429470820402") }, 0.60, 0.96, 1.04, 70 },
	DrinkingLoop = { { id("136928407885209") }, 0.55, 1, 1, 70 },
	DrinkFinish = { { id("132060984398527") }, 0.60, 0.98, 1.03, 70 },
	WaterStore = { { id("91690492135062") }, 0.50, 0.98, 1.03, 75 },
	AbilityCharge = { { id("82007918322968") }, 0.60, 0.98, 1.05, 110 },
	WaterSpit = { { id("124643860577760") }, 0.95, 0.94, 1.06, 150 },
	WaterStream = { { id("94481272868715") }, 0.62, 1, 1, 140 }, -- loops while the stream pours (2026-12-28)
	WaterImpact = { { id("134300628676335") }, 0.85, 0.94, 1.06, 140 },
	PlantGrowth = { { id("121722069399907") }, 0.45, 0.96, 1.06, 90 },
	AbilityEmpty = { { id("105999403393129") }, 0.55, 0.96, 1.04, 60 },
}

return CamelConfig
