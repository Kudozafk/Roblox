-- CamelAnim: plays the camel's Blender animations on its Bones.
-- (2026-12-26, camel rework) The clips are data modules in CamelAnim.Data, sampled from the Blender actions: Idle,
-- ChargedIdle, EmptyIdle, Walk, Trot, Run, Drink, StoreWater, Charge, SpitWater, Recovery, KneelDown, StandUp. A frame
-- holds each moving bone's turn about its own joint (in the camel's axes: head toward -Z, up +Y) and the body's shift in
-- metres, so poses mix cleanly, extra turns can be added on top (aiming the head, reaching for water), and the model can
-- be any scale. Used by Features.CamelAnimator (every screen draws the animation) and by CamelRide on the server (only
-- to move the rider's seat with the kneel).
--   pose = { [bone name] = CFrame (rotation only), move = Vector3 (metres) }
local CamelAnim = {}

local Data = script:WaitForChild("Data")

local JOINT, PARENT, ORDER = {}, {}, {}
for _, row in require(Data:WaitForChild("Rest")) do
	table.insert(ORDER, row[1])
	PARENT[row[1]] = row[2]
	JOINT[row[1]] = Vector3.new(row[3], row[4], row[5])
end
CamelAnim.Joint, CamelAnim.Parent, CamelAnim.Order = JOINT, PARENT, ORDER

-- points on the rest pose, in metres (the brief's VFX attachments)
CamelAnim.Points = {
	MouthWaterPoint = { "Head", Vector3.new(0, 2.085, -1.615) },
	ThroatPoint = { "Neck4", Vector3.new(0, 1.80, -1.13) },
	ReservoirGlowPoint = { "Saddle", Vector3.new(0, 2.205, 0.525) },
}
CamelAnim.WATER_AXIS = Vector3.new(0, 0.99255, 0.12187) -- up the tilted canister
CamelAnim.WATER_TRAVEL = 0.312 -- metres between empty and full

local LOOKUP = {}
do
	local s = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	for i = 1, 64 do
		LOOKUP[string.byte(s, i)] = i - 1
	end
	LOOKUP[string.byte("=")] = 0
end
local function decode(text)
	local n = #text
	local out = buffer.create(n // 4 * 3)
	local at = 0
	for i = 1, n, 4 do
		local a, b, c, d = string.byte(text, i, i + 3)
		local v = LOOKUP[a] * 262144 + LOOKUP[b] * 4096 + LOOKUP[c] * 64 + LOOKUP[d]
		buffer.writeu8(out, at, v // 65536)
		buffer.writeu8(out, at + 1, v // 256 % 256)
		buffer.writeu8(out, at + 2, v % 256)
		at += 3
	end
	return out
end

local CLIPS = {}
CamelAnim.Clips = CLIPS
local function turn(x, y, z)
	local v = Vector3.new(x, y, z)
	local a = v.Magnitude
	return if a < 1e-5 then CFrame.identity else CFrame.fromAxisAngle(v / a, a)
end
for _, module in Data:GetChildren() do
	if module.Name == "Rest" then
		continue
	end
	local raw = require(module)
	local bytes, count, at = decode(raw.data), #raw.bones, 0
	local frames, moves = table.create(raw.frames), table.create(raw.frames)
	local function read()
		local v = buffer.readi16(bytes, at) / 10000
		at += 2
		return v
	end
	for f = 1, raw.frames do
		local row = table.create(count)
		for b = 1, count do
			local x, y, z = read(), read(), read()
			row[b] = turn(x, y, z)
		end
		local x, y, z = read(), read(), read()
		frames[f], moves[f] = row, Vector3.new(x, y, z)
	end
	CLIPS[raw.name] = {
		name = raw.name, duration = raw.duration, loop = raw.loop, bones = raw.bones, frames = frames, moves = moves,
		speed = raw.speed, -- ground speed at 1x, metres per second (gaits only)
		events = raw.events, -- the Blender action's markers: name -> seconds
	}
end

-- the pose of `clip` at `t` seconds. Fills and returns `out`.
function CamelAnim.sample(clip, t, out)
	out = out or {}
	table.clear(out)
	local n = #clip.frames
	if clip.loop then
		t %= clip.duration
	else
		t = math.clamp(t, 0, clip.duration)
	end
	local x = t / clip.duration * (n - 1)
	local i = math.min(math.floor(x) + 1, n - 1)
	local alpha = x - (i - 1)
	local a, b = clip.frames[i], clip.frames[i + 1]
	for k, bone in clip.bones do
		out[bone] = a[k]:Lerp(b[k], alpha)
	end
	out.move = clip.moves[i]:Lerp(clip.moves[i + 1], alpha)
	return out
end

-- mix pose `b` over pose `a` by `w` (0 = all a, 1 = all b), into `a`. `upper`: optional weight for the bones in
-- CamelAnim.Upper (neck, head, jaw, ears...) so an action can play on the head while the legs keep walking.
local UPPER = {}
for _, bone in { "Neck1", "Neck2", "Neck3", "Neck4", "Neck5", "Head", "Jaw", "Ear_L", "Ear_R", "Lid_L", "Lid_R", "Eye_L", "Eye_R" } do
	UPPER[bone] = true
end
CamelAnim.Upper = UPPER
function CamelAnim.mix(a, b, w, upper)
	upper = upper or w
	if w <= 0 and upper <= 0 then
		return a
	end
	for bone, r in b do
		if bone == "move" then
			continue
		end
		local k = if UPPER[bone] then upper else w
		if k > 0 then
			a[bone] = (a[bone] or CFrame.identity):Lerp(r, math.min(k, 1))
		end
	end
	for bone, r in a do
		if bone ~= "move" and not b[bone] then
			local k = if UPPER[bone] then upper else w
			if k > 0 then
				a[bone] = r:Lerp(CFrame.identity, math.min(k, 1))
			end
		end
	end
	a.move = (a.move or Vector3.zero):Lerp(b.move or Vector3.zero, math.clamp(w, 0, 1))
	return a
end

-- adds a turn (camel axes) on top of a bone's pose
function CamelAnim.add(pose, bone, rotation)
	pose[bone] = rotation * (pose[bone] or CFrame.identity)
end

-- The kneel used when a rider gets on or off: KneelDown, a short rest, StandUp.
CamelAnim.KNEEL_RATE = 1.3
CamelAnim.KNEEL_HOLD = 0.3
function CamelAnim.kneelLength()
	return (CLIPS.KneelDown.duration + CLIPS.StandUp.duration) / CamelAnim.KNEEL_RATE + CamelAnim.KNEEL_HOLD
end
function CamelAnim.kneelPose(tk, out)
	local rate = CamelAnim.KNEEL_RATE
	local down = CLIPS.KneelDown.duration / rate
	if tk < down + CamelAnim.KNEEL_HOLD then
		return CamelAnim.sample(CLIPS.KneelDown, tk * rate, out)
	end
	return CamelAnim.sample(CLIPS.StandUp, (tk - CamelAnim.KNEEL_HOLD - down) * rate, out)
end

-- Binds a camel model (its PrimaryPart's pivot is at the feet, facing -Z). nil if the model has no rig yet.
function CamelAnim.rig(model)
	local bones = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Bone") and JOINT[d.Name] then
			bones[d.Name] = d
			d.Transform = CFrame.identity
		end
	end
	local holder = bones.Root and bones.Root:FindFirstAncestorWhichIsA("BasePart")
	if not (holder and bones.Head and bones.Saddle and bones.Foot_FL and bones.WaterLevel) then
		return nil
	end
	local base = model:GetPivot()
	local k = (bones.Head.WorldPosition - bones.Saddle.WorldPosition).Magnitude / (JOINT.Head - JOINT.Saddle).Magnitude
	local axes = {} -- bone -> its rest axes seen in the camel's frame
	for name, bone in bones do
		axes[name] = base.Rotation:Inverse() * bone.WorldCFrame.Rotation
	end
	return { model = model, holder = holder, bones = bones, axes = axes, k = k, level = 1 }
end

-- where a rest-pose point carried by `bone` is, in the camel's frame (metres), with `pose` (nil = rest)
local function carry(pose, bone, point)
	while bone do
		local r = pose and pose[bone]
		local j = JOINT[bone]
		if r then
			point = r * (point - j) + j
		end
		if bone == "Body" and pose and pose.move then
			point += pose.move
		end
		bone = PARENT[bone]
	end
	return point
end
CamelAnim.carry = carry
function CamelAnim.turnOf(pose, bone)
	local r = CFrame.identity
	while bone do
		if pose[bone] then
			r = pose[bone] * r
		end
		bone = PARENT[bone]
	end
	return r
end
-- the same, in the world, for a camel standing at `base`
function CamelAnim.world(rig, base, pose, bone, point)
	return base * (carry(pose, bone, point or JOINT[bone]) * rig.k)
end
function CamelAnim.point(rig, base, pose, name)
	local p = CamelAnim.Points[name]
	return base * (carry(pose, p[1], p[2]) * rig.k)
end

-- puts the rig's bones in `pose`; `level` 0..1 is how full the canister is
function CamelAnim.apply(rig, pose, level)
	for name, bone in rig.bones do
		local r = pose[name]
		local a = rig.axes[name]
		if name == "WaterLevel" then
			bone.Transform = CFrame.new(a:Inverse() * (CamelAnim.WATER_AXIS * -(1 - (level or 1)) * CamelAnim.WATER_TRAVEL * rig.k))
		elseif name == "Body" then
			bone.Transform = CFrame.new(a:Inverse() * ((pose.move or Vector3.zero) * rig.k)) * (if r then a:Inverse() * r * a else CFrame.identity)
		elseif r then
			bone.Transform = a:Inverse() * r * a
		else
			bone.Transform = CFrame.identity
		end
	end
end

return CamelAnim
