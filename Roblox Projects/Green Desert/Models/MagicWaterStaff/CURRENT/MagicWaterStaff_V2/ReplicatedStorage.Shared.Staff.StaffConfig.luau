-- StaffConfig: every setting of the Magic Water Staff's charged spell, the VERDANT OASIS SEAL, in one place
-- (2026-12-26, owner brief). The staff's quick cast (a tap), its water and its range are in Shared.Water.Config
-- (Tools.MagicWaterStaff), like every water tool.
local function id(n)
	return "rbxassetid://" .. n
end

local StaffConfig = {}
StaffConfig.ToolId = "MagicWaterStaff"

-- ---------- the spell (the server uses these; the screens draw the same numbers) ----------
StaffConfig.Spell = {
	chargeTime = 1.3, -- CHARGE DURATION: seconds of holding until the staff is fully charged
	minimumChargeTime = 0.22, -- a shorter press is the quick cast
	projectileCount = 5, -- PROJECTILE COUNT at full charge
	minimumProjectiles = 2, -- let go early: at least this many
	castDelay = 0.2, -- seconds from letting go to the first orb leaving (the staff is thrust up)
	launchInterval = 0.075, -- seconds between orbs leaving
	riseTime = 0.68, -- seconds an orb climbs, slowing down
	launchHeight = 18, -- LAUNCH HEIGHT: studs above the target area
	launchAhead = 9, -- the orbs gather this far beyond the target area,
	gatherDistance = 52, -- and at least this far from the caster, so they stay in view in first person too
	hoverRadius = 7.5, -- size of the ring they float in
	hoverDuration = 0.6, -- HOVER DURATION: seconds the last orb floats before the first one falls
	fallingSpeed = 108, -- FALLING SPEED: studs a second when an orb hits the ground (it speeds up from nothing)
	impactSpacing = 0.22, -- IMPACT SPACING: seconds between the impacts
	spreadRadius = 13, -- how far from the aimed spot the orbs land
	restorationRadius = 11, -- RESTORATION RADIUS of each impact, studs (at full charge)
	weakRadius = 8.5, -- and of an orb let go early
	waveSteps = 3, waveSeconds = 0.75, -- the green spreads outward in this many steps over this long
	cooldown = 3, -- COOLDOWN: seconds after a full cast (an early one waits less)
	fullChargeWaterCost = 3, -- water, times the quick cast's
	powerMultiplier = 2, -- how strongly bushes and trees in the patch are watered
	maxHold = 15, -- a charge held longer than this is dropped
}

-- ---------- looks ----------
StaffConfig.EFFECT_INTENSITY = 1 -- 0.5 = half the particles
StaffConfig.Effects = { -- each effect system can be switched off on its own
	Charging = true, FullCharge = true, Launching = true, Hovering = true, Falling = true,
	GroundImpact = true, MagicalSeal = true, VegetationGrowth = true,
}
StaffConfig.DRAW_RANGE = 260 -- studs: spells farther away are not drawn on this screen
local rgb = Color3.fromRGB
StaffConfig.Colors = {
	water = rgb(92, 222, 255), waterHeart = rgb(24, 165, 205), vein = rgb(190, 248, 255), gemGlow = rgb(150, 240, 255), -- the staff at rest
	glow = rgb(24, 235, 60), bright = rgb(104, 255, 112), white = rgb(214, 255, 196), deep = rgb(10, 150, 40), -- the spell
	leaf = rgb(96, 226, 70), leafDark = rgb(26, 128, 38), gold = rgb(222, 170, 72),
}
StaffConfig.Textures = {
	EnergyOrb = id("123362533691192"), EnergyTrail = id("76190318797126"), LeafA = id("100066755596915"), LeafB = id("132409129050210"),
	LightColumn = id("104031356469793"), LightCrown = id("105800742049739"), MagicRibbon = id("135885722633116"), RayBurst = id("128840952601675"),
	ShockRing = id("86633944426057"), SoftGlow = id("85572975361478"), Spark = id("73587266126525"),
}

-- ---------- sounds (original, made for this staff) ----------
StaffConfig.SOUND_VOLUME = 1
StaffConfig.Sounds = { -- { ids, volume, pitch low, pitch high, heard from, up to (studs) }
	IdleHum = { { id("88932475323695") }, 0.10, 1, 1, 4, 24 }, -- crystal resonance, loop
	ChargeRise = { { id("126112286697957") }, 0.62, 1, 1, 8, 90 }, -- magical humming that climbs for 1.3 s
	ChargeHold = { { id("94456843053639") }, 0.34, 1, 1, 8, 80 }, -- loop while fully charged
	FullCharge = { { id("117218466845965") }, 0.6, 1, 1, 10, 130 },
	Cancel = { { id("109837741332056") }, 0.35, 1, 1, 6, 50 },
	Cast = { { id("77276621115346") }, 0.75, 0.98, 1.03, 10, 130 },
	Launch = { { id("94154408722329"), id("107109324310036") }, 0.55, 0.92, 1.12, 12, 150 },
	Hover = { { id("86821123758644") }, 0.30, 1, 1, 20, 120 }, -- loop
	Fall = { { id("91769716668967"), id("134937815580159") }, 0.55, 0.94, 1.08, 16, 150 },
	Impact = { { id("86294242045568"), id("129218037517930"), id("129422363835997") }, 0.95, 0.94, 1.06, 22, 190 },
	SealAwaken = { { id("80787037878117") }, 0.42, 0.95, 1.05, 10, 110 },
	LeafBurst = { { id("80553499975650") }, 0.40, 0.92, 1.1, 8, 80 },
	Growth = { { id("88510075982095"), id("128833970442168") }, 0.50, 0.94, 1.06, 10, 110 },
	Recovery = { { id("128903139518858") }, 0.30, 1, 1, 6, 50 },
}

return StaffConfig
