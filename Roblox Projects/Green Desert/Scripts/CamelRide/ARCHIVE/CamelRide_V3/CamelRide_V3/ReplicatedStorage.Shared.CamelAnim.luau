-- CamelAnim (2026-12-01): plays the camel's Blender animations on its Bones.
-- The clips are data modules in CamelAnim.Data, generated in Blender (Rest, Idle, Walk, Trot, Gallop, Sit, SitIdle,
-- StandUp): for each sampled frame, the pose of every moving bone in the rig's own frame (metres, head toward -Z,
-- up +Y). A bone is driven by its change from the rest pose, worked out in the camel's frame, so the axes the importer
-- gave each bone don't matter and the model can be any scale. Used by Features.CamelAnimator (every client draws the
-- animation) and by CamelRide on the server (only to move the rider's seat with the kneel).
local CamelAnim = {}

local Data = script:WaitForChild("Data")

local REST = {} -- bone name -> rest CFrame (metres, rig frame)
for _, row in require(Data:WaitForChild("Rest")) do
	REST[row[1]] = CFrame.new(row[3], row[4], row[5], row[6], row[7], row[8], row[9])
end
CamelAnim.Rest = REST

local CLIPS = {}
CamelAnim.Clips = CLIPS
for _, name in { "Idle", "Walk", "Trot", "Gallop", "Sit", "SitIdle", "StandUp" } do
	local raw = require(Data:WaitForChild(name))
	local frames = {}
	for f, row in raw.frames do
		local deltas = {}
		for b, bone in raw.bones do
			local i = (b - 1) * 7 + 1
			local posed = CFrame.new(row[i], row[i + 1], row[i + 2], row[i + 3], row[i + 4], row[i + 5], row[i + 6])
			deltas[b] = posed * REST[bone]:Inverse()
		end
		frames[f] = deltas
	end
	CLIPS[name] = {
		name = name,
		fps = raw.fps,
		duration = raw.duration,
		loop = raw.loop,
		speed = raw.speed, -- ground speed at 1x, metres per second (gaits only)
		bones = raw.bones,
		frames = frames,
	}
end

-- the pose of `clip` at time `t` (seconds): bone name -> change from rest (metres). Fills and returns `out`.
function CamelAnim.sample(clip, t, out)
	out = out or {}
	table.clear(out)
	local n = #clip.frames
	if clip.loop then
		t %= clip.duration
	else
		t = math.clamp(t, 0, clip.duration)
	end
	local step = 1 / clip.fps
	local i = math.floor(t / step) + 1
	local a, b, alpha = n, n, 0
	if i < n then
		local t0 = (i - 1) * step
		local t1 = if i + 1 == n then clip.duration else i * step
		a, b = i, i + 1
		alpha = math.clamp((t - t0) / math.max(t1 - t0, 1e-6), 0, 1)
	end
	local fa, fb = clip.frames[a], clip.frames[b]
	for k, bone in clip.bones do
		out[bone] = fa[k]:Lerp(fb[k], alpha)
	end
	return out
end

-- mix two poses (w = 0 is all `a`, 1 is all `b`) into `out`
function CamelAnim.blend(a, b, w, out)
	out = out or {}
	table.clear(out)
	for bone, d in a do
		out[bone] = d:Lerp(b[bone] or CFrame.identity, w)
	end
	for bone, d in b do
		if not a[bone] then
			out[bone] = CFrame.identity:Lerp(d, w)
		end
	end
	return out
end

-- The kneel used when a rider gets on or off: Sit (sped up), a short rest, StandUp.
CamelAnim.KNEEL_RATE = 2.6
CamelAnim.KNEEL_HOLD = 0.35
function CamelAnim.kneelLength()
	return CLIPS.Sit.duration / CamelAnim.KNEEL_RATE + CamelAnim.KNEEL_HOLD + CLIPS.StandUp.duration / CamelAnim.KNEEL_RATE
end
function CamelAnim.kneelPose(tk, out)
	local rate = CamelAnim.KNEEL_RATE
	local down = CLIPS.Sit.duration / rate
	if tk < down then
		return CamelAnim.sample(CLIPS.Sit, tk * rate, out)
	end
	tk -= down
	if tk < CamelAnim.KNEEL_HOLD then
		return CamelAnim.sample(CLIPS.SitIdle, tk, out)
	end
	return CamelAnim.sample(CLIPS.StandUp, (tk - CamelAnim.KNEEL_HOLD) * rate, out)
end

local function basis(root, head, left, right)
	local u1 = (head - root).Unit
	local v = left - right
	local u2 = (v - u1 * v:Dot(u1)).Unit
	return CFrame.fromMatrix(Vector3.zero, u1, u2, u1:Cross(u2))
end

-- Binds a camel model. Call while its bones are at rest (it resets them first). nil if the model has no rig.
function CamelAnim.rig(model)
	local bones = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Bone") and REST[d.Name] then
			bones[d.Name] = d
			d.Transform = CFrame.identity
		end
	end
	if not (bones.Root and bones.Head and bones.Ear_L and bones.Ear_R) then
		return nil
	end
	local holder = bones.Root:FindFirstAncestorWhichIsA("BasePart")
	if not holder then
		return nil
	end
	local function w(n)
		return bones[n].WorldPosition
	end
	local function r(n)
		return REST[n].Position
	end
	local turn = basis(w("Root"), w("Head"), w("Ear_L"), w("Ear_R")) * basis(r("Root"), r("Head"), r("Ear_L"), r("Ear_R")):Inverse()
	local A0 = CFrame.new(w("Root")) * turn.Rotation
	local k = (w("Head") - w("Root")).Magnitude / (r("Head") - r("Root")).Magnitude -- studs per metre
	local order, relA, depth = {}, {}, {}
	for _, bone in bones do
		local dpt, p = 0, bone.Parent
		while p and p:IsA("Bone") do
			dpt += 1
			p = p.Parent
		end
		depth[bone] = dpt
		relA[bone] = A0:Inverse() * bone.WorldCFrame
		table.insert(order, bone)
	end
	table.sort(order, function(a, b)
		return depth[a] < depth[b]
	end)
	return {
		model = model,
		holder = holder,
		bones = bones,
		order = order,
		relA = relA,
		Arel = holder.CFrame:Inverse() * A0,
		k = k,
		posed = {},
	}
end

-- where bone `name` would be in the world with `pose` (without moving anything)
function CamelAnim.boneWorld(rig, pose, name)
	local bone = rig.bones[name]
	local d = pose and pose[name]
	local A = rig.holder.CFrame * rig.Arel
	if d then
		return A * (d.Rotation + d.Position * rig.k) * rig.relA[bone]
	end
	return A * rig.relA[bone]
end

-- puts the rig's bones in `pose`
function CamelAnim.apply(rig, pose)
	local A = rig.holder.CFrame * rig.Arel
	local posed, k = rig.posed, rig.k
	for _, bone in rig.order do
		local d = pose[bone.Name]
		local world = if d then A * (d.Rotation + d.Position * k) * rig.relA[bone] else A * rig.relA[bone]
		local parent = bone.Parent
		local parentWorld = if parent:IsA("Bone") then posed[parent] or parent.WorldCFrame else parent.CFrame
		bone.Transform = (parentWorld * bone.CFrame):Inverse() * world
		posed[bone] = world
	end
end

-- back to the rest pose
function CamelAnim.reset(rig)
	for _, bone in rig.order do
		bone.Transform = CFrame.identity
	end
end

return CamelAnim
