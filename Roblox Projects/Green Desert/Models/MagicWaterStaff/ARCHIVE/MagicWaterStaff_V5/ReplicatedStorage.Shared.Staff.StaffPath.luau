-- StaffPath: where each orb of the Verdant Oasis Seal is at any moment. Pure sums, no instances: the server times the
-- impacts with it and every screen flies its orbs with it, so they agree.
-- Times are seconds after the player lets go.
local StaffConfig = require(script.Parent.StaffConfig)
local S = StaffConfig.Spell
local TAU = math.pi * 2

local StaffPath = {}

-- orbs for a charge of 0-1: all of them at full charge, fewer when let go early
function StaffPath.count(charge)
	if charge >= 0.999 then
		return S.projectileCount
	end
	return math.clamp(math.floor(S.minimumProjectiles + (S.projectileCount - S.minimumProjectiles) * charge), 1, math.max(S.projectileCount - 1, 1))
end

function StaffPath.radius(charge)
	return S.weakRadius + (S.restorationRadius - S.weakRadius) * charge
end

-- the spots round the aimed one where the orbs come down (flat: put them on the ground yourself). `look`: level facing
function StaffPath.spots(center, look, count)
	local list = {}
	if count == 1 then
		return { center }
	end
	local start = math.atan2(look.Z, look.X)
	local spread = if count == 2 then S.spreadRadius * 0.7 else S.spreadRadius
	for i = 1, count do
		-- the nearest ones first, then round the ring from side to side
		local a = start + math.pi + (if i % 2 == 0 then 1 else -1) * math.floor(i / 2) * TAU / count
		list[i] = center + Vector3.new(math.cos(a), 0, math.sin(a)) * spread
	end
	return list
end

-- everything a flight needs. cast = { origin, center, look, targets }
function StaffPath.plan(cast)
	local n = #cast.targets
	local away = (cast.center - cast.origin):Dot(cast.look) -- how far off the target area is
	local ahead = math.max(S.launchAhead, S.gatherDistance - away)
	local gather = cast.center + cast.look * ahead + Vector3.new(0, S.launchHeight, 0)
	local side = Vector3.yAxis:Cross(cast.look)
	local plan = { gather = gather, orbs = {} }
	local seconds = 0 -- one length of fall for all of them (their average), so the impacts come in an even beat
	local hoverEnd = S.castDelay + (n - 1) * S.launchInterval + S.riseTime + S.hoverDuration
	for i, target in cast.targets do
		local a = (i - 1) / n * TAU + 0.6
		local launch = S.castDelay + (i - 1) * S.launchInterval
		local fall = hoverEnd + (i - 1) * S.impactSpacing
		local orb = { index = i, target = target, angle = a, launch = launch, risen = launch + S.riseTime, fall = fall, height = ((i * 7) % 5 - 2) * 0.7 }
		-- each climbs on its own curve: out to its side, then in
		orb.bend = side * math.cos(a) * 9 + cast.look * math.sin(a) * 5 + Vector3.new(0, S.launchHeight * 0.25, 0)
		local from = StaffPath.floatAt(plan, orb, fall)
		orb.from = from
		seconds += math.max(2.2 * (from - target).Magnitude / S.fallingSpeed, 0.35) / n
		plan.orbs[i] = orb
	end
	for _, orb in plan.orbs do
		orb.impact = orb.fall + seconds
	end
	plan.done = plan.orbs[n].impact
	plan.hoverEnd = hoverEnd
	return plan
end

-- the slow ring the orbs float in, each bobbing on its own beat
function StaffPath.floatAt(plan, orb, t)
	local a = orb.angle + t * 0.75
	return plan.gather + Vector3.new(math.cos(a) * S.hoverRadius, orb.height + math.sin(t * 3.1 + orb.index * 1.7) * 0.55, math.sin(a) * S.hoverRadius)
end

-- position, stage ("Wait" | "Launch" | "Hover" | "Fall" | "Done") and how far through it (0-1)
function StaffPath.at(plan, orb, origin, t)
	if t < orb.launch then
		return origin, "Wait", 0
	elseif t < orb.risen then
		local u = (t - orb.launch) / S.riseTime
		local e = 1 - (1 - u) ^ 2.6 -- fast off the staff, slowing to a stop
		local top = StaffPath.floatAt(plan, orb, t)
		return origin:Lerp(top, e) + orb.bend * math.sin(math.pi * e) * 0.8, "Launch", u
	elseif t < orb.fall then
		return StaffPath.floatAt(plan, orb, t), "Hover", (t - orb.risen) / math.max(orb.fall - orb.risen, 0.01)
	elseif t < orb.impact then
		local u = (t - orb.fall) / (orb.impact - orb.fall)
		return orb.from:Lerp(orb.target, u ^ 2.2), "Fall", u
	end
	return orb.target, "Done", 1
end

return StaffPath
