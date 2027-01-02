-- RidePoses (2027-01-01, owner: "fix the riding position for both the camel and scarab where the players legs will straddle them
-- like normal"): how a rider sits astride. Every number was fitted in Blender on the real models (GreenDesertRiding\RiderFit.blend:
-- the saddle's width at each height against the legs of a Roblox body), and the pose is worked out for each player's own body, so a
-- short, tall, slim or wide avatar sits on the saddle with a leg down either side and its hands on the saddle's handle.
-- Everything is in the seat's own frame: +X the rider's right, +Y up, -Z ahead. A mount (for the right side; the left is its mirror):
--   hip     where the middle of the hips goes     thigh, shin   which way they point      toe  degrees out, degrees up
--   grip    where the right hand holds            lean          degrees the body leans ahead: standing, and added at full speed
--   speed   studs/s that count as full speed      stride        studs for one bounce of its gait
local RidePoses = {}
local rad, V3, X, Y = math.rad, Vector3.new, Vector3.xAxis, Vector3.yAxis

local function aim(around, down) -- degrees out from straight ahead, degrees below level
	local a, d = rad(around), rad(down)
	return V3(math.sin(a) * math.cos(d), -math.sin(d), -math.cos(a) * math.cos(d))
end

RidePoses.Mounts = {
	Camel = { hip = V3(0, 0.02, 0), thigh = aim(46, 8), shin = V3(0.16, -1, -0.06), toe = { 20, 8 }, grip = V3(0.34, 0.2, -0.88), lean = { 10, 11 }, speed = 40, stride = 9, bounce = 0.12 },
	Scarab = { hip = V3(0, 0, 0), thigh = aim(50, 2), shin = V3(0.62, -1, -0.26), toe = { 24, 10 }, grip = V3(0.3, 0.62, -1.02), lean = { 7, 13 }, speed = 33, stride = 7, bounce = 0.05 },
}

-- ---------- a body's joints ----------
local NAMES = { "Root", "Waist", "Neck", "RightShoulder", "LeftShoulder", "RightElbow", "LeftElbow", "RightWrist", "LeftWrist", "RightHip", "LeftHip", "RightKnee", "LeftKnee", "RightAnkle", "LeftAnkle" }
-- { [name] = { joint, c0, c1 } } (older Motor6D and newer AnimationConstraint rigs), or nil while it is still loading (or an R6 body)
function RidePoses.body(character)
	local found, count = {}, 0
	for _, d in character:GetDescendants() do
		local c0, c1
		if d:IsA("Motor6D") then
			c0, c1 = d.C0, d.C1
		elseif d:IsA("AnimationConstraint") and d.Attachment0 and d.Attachment1 then
			c0, c1 = d.Attachment0.CFrame, d.Attachment1.CFrame
		end
		if c0 and not found[d.Name] and table.find(NAMES, d.Name) and not d:FindFirstAncestorWhichIsA("Tool") and not d:FindFirstAncestorWhichIsA("Accessory") then
			found[d.Name] = { joint = d, c0 = c0, c1 = c1 }
			count += 1
		end
	end
	return if count == #NAMES then found else nil
end

-- ---------- the pose ----------
-- a turned frame: its -Y... along `along`, its front (-Z) toward `front`
local function frame(along, front)
	local y = -along.Unit
	local z = -(front - y * front:Dot(y))
	z = if z.Magnitude > 1e-4 then z.Unit else Vector3.zAxis
	return CFrame.fromMatrix(Vector3.zero, y:Cross(z), y, z)
end
-- the turn of a limb part whose two joints lie `bone` apart, so that it points along `along` with its front toward `front`
local function limb(bone, along, front)
	return frame(along, front) * frame(bone, -Vector3.zAxis):Inverse()
end
local function across(v, n)
	local p = v - n * v:Dot(n)
	return if p.Magnitude > 1e-4 then p.Unit else nil
end

-- Fills `goals` ({ [joint name] = Transform }) for a rider on `mount`.
-- now: { root = the HumanoidRootPart in the seat's frame, pace = 0-1, turn = -1 to 1 (to the right), phase = turns of the gait,
--        clock, hover = 0-1, hands = true while they are free }
function RidePoses.solve(mount, body, now, goals)
	local pace, phase, clock = now.pace, now.phase * math.pi * 2, now.clock
	local hover = now.hover or 0
	local moving = math.clamp(pace * 4, 0, 1)
	local breath = math.sin(clock * 1.9)
	-- up with each bound and softly down again; hovering floats instead
	local bound = math.abs(math.sin(phase)) * mount.bounce * moving * (0.5 + pace) * (1 - hover)
	local lean = mount.lean[1] + mount.lean[2] * pace + 5 * hover + breath * 0.8 * (1 - moving) + math.sin(phase * 2 + 0.9) * 2.2 * moving * (1 - hover)
	local roll = -now.turn * (4 + 6 * hover)

	local function set(name, parent, turn) -- turn: the part's, in the seat's frame; returns the part
		local j = body[name]
		goals[name] = (parent * j.c0).Rotation:Inverse() * turn * j.c1.Rotation
		return parent * j.c0 * goals[name] * j.c1:Inverse()
	end

	-- the hips: on the saddle, whatever the body's size
	local root, hipR, hipL = body.Root, body.RightHip, body.LeftHip
	local middle = (hipR.c0.Position + hipL.c0.Position) / 2
	local turn = CFrame.Angles(-rad(lean * 0.25), 0, rad(roll * 0.4))
	local pelvis = CFrame.new(mount.hip + Y * bound) * turn * CFrame.new(-middle)
	goals.Root = root.c0:Inverse() * now.root:Inverse() * pelvis * root.c1
	-- back and head: the back leans, the head keeps looking ahead
	local chest = set("Waist", pelvis, CFrame.Angles(-rad(lean), 0, rad(roll)))
	set("Neck", chest, CFrame.Angles(-rad(lean * 0.3) + rad(breath * 0.6), -rad(now.turn * 9), rad(roll * 0.25)))

	for _, side in { 1, -1 } do
		local name = if side > 0 then "Right" else "Left"
		local function out(v)
			return V3(v.X * side, v.Y, v.Z)
		end
		-- the leg: thigh over the saddle, shin down its side, knee bent forward, foot level
		local hip, knee, ankle = body[name .. "Hip"], body[name .. "Knee"], body[name .. "Ankle"]
		local swing = math.sin(phase * 2 + (if side > 0 then 0 else 0.5)) * 0.07 * moving * (1 - hover)
		local d1 = out(mount.thigh + V3(0, -bound * 0.5, 0)).Unit
		local d2 = out(mount.shin + V3(0, 0, swing + 0.22 * hover * pace)).Unit
		local front = -(across(d2, d1) or -Y)
		local hinge = d1:Cross(front)
		local thigh = set(name .. "Hip", pelvis, limb(knee.c0.Position - hip.c1.Position, d1, front))
		local shin = set(name .. "Knee", thigh, limb(ankle.c0.Position - knee.c1.Position, d2, hinge:Cross(d2)))
		set(name .. "Ankle", shin, CFrame.Angles(0, -rad(mount.toe[1]) * side, 0) * CFrame.Angles(rad(mount.toe[2] - 22 * hover * pace), 0, 0))
		-- the arm: two bones from the shoulder to the handle, the elbow out and back
		if now.hands then
			local shoulder, elbow, wrist = body[name .. "Shoulder"], body[name .. "Elbow"], body[name .. "Wrist"]
			local b1, b2 = elbow.c0.Position - shoulder.c1.Position, wrist.c0.Position - elbow.c1.Position
			local l1, l2 = b1.Magnitude, b2.Magnitude
			local from = (chest * shoulder.c0).Position
			local hand = out(mount.grip) + V3(0, 0.16, 0.14)
			local way = hand - from
			local far = math.clamp(way.Magnitude, math.abs(l1 - l2) + 0.05, (l1 + l2) * 0.985)
			local n = way.Unit
			local bend = across(out(V3(0.75, -0.45, 0.5)), n) or X * side
			local c = math.clamp((l1 * l1 + far * far - l2 * l2) / (2 * l1 * far), -1, 1)
			local a1 = n * c + bend * math.sqrt(1 - c * c)
			local a2 = (n * far - a1 * l1).Unit
			local face = across(a2, a1) or -Vector3.zAxis
			local upper = set(name .. "Shoulder", chest, limb(b1, a1, face))
			local fore = set(name .. "Elbow", upper, limb(b2, a2, a1:Cross(face):Cross(a2)))
			set(name .. "Wrist", fore, fore.Rotation * CFrame.Angles(rad(14), 0, 0))
		end
	end
	return goals
end

return RidePoses
