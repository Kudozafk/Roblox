-- ExoBody (2027-01-01): one worn Aqua Exo-Suit on this screen: its 30 plates hung on 27 joints, posed every frame. The moves come from
-- Blender (ExoAnims, played by ExoPose); this module chooses and mixes them from what the wearer does, leans and banks the whole body
-- into the flight, aims the right arm, folds fins and wings, and flies the plates in when the suit is put on.
-- The body follows the avatar's HumanoidRootPart; the avatar itself is hidden by Features.ExoClient.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local folder = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Exo")
local Config = require(folder:WaitForChild("ExoConfig"))
local Pose = require(folder:WaitForChild("ExoPose"))
local Rig = require(folder:WaitForChild("ExoRigData"))
local template = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Models"):WaitForChild("AquaExoSuit")

local Body = {}
Body.__index = Body
local rad, clamp, exp = math.rad, math.clamp, math.exp
local FLAT = Vector3.new(1, 0, 1)
local MIDDLE = 3 -- studs over the feet: the body leans and rolls about this point
Body.Middle = MIDDLE

-- joints, parents first
local ORDER, REST, PARENT = {}, {}, {}
do
	local done = {}
	local function add(name)
		if done[name] then
			return
		end
		done[name] = true
		local j = Rig.Joints[name]
		if j[1] then
			add(j[1])
			local p = Rig.Joints[j[1]]
			REST[name] = CFrame.new(j[2] - p[2], j[3] - p[3], j[4] - p[4])
			PARENT[name] = j[1]
		end
		table.insert(ORDER, name)
	end
	for name in Rig.Joints do
		add(name)
	end
end
-- places on the suit for its effects: joint, and the place from it (from the Blender file's VFX_ empties)
Body.Points = {
	Core = { "Chest", CFrame.new(0, 0.96, -0.72) },
	BackJetL = { "Chest", CFrame.new(-0.36, 0.45, 0.69) * CFrame.Angles(rad(-6), 0, rad(-9)) }, BackJetR = { "Chest", CFrame.new(0.36, 0.45, 0.69) * CFrame.Angles(rad(-6), 0, rad(9)) },
	FootJetL = { "BootL", CFrame.new(-0.01, -0.55, -0.07) }, FootJetR = { "BootR", CFrame.new(0.01, -0.55, -0.07) },
	PalmJetL = { "HandL", CFrame.new(0.17, -0.26, 0.01) * CFrame.Angles(0, 0, rad(90)) }, PalmJetR = { "HandR", CFrame.new(-0.17, -0.26, 0.01) * CFrame.Angles(0, 0, rad(-90)) },
	Muzzle = { "HandR", CFrame.new(-0.24, -0.26, 0.01) * CFrame.Angles(0, 0, rad(-90)) },
	BombL = { "HandL", CFrame.new(0.5, -0.28, 0.01) }, BombR = { "HandR", CFrame.new(-0.5, -0.28, 0.01) },
	FinTipL = { "FinL", CFrame.new(-0.26, 1.185, 0.58) }, FinTipR = { "FinR", CFrame.new(0.26, 1.185, 0.58) },
	WingL = { "WingL", CFrame.new(-0.62, -0.5, 0.3) }, WingR = { "WingR", CFrame.new(0.62, -0.5, 0.3) },
} -- a jet blows along its frame's -Y

-- when each plate locks on, in seconds of the SuitUp move (the sound has a latch at each)
Body.Snaps = {
	{ 0.34, "Boot" }, { 0.42, "Shin" }, { 0.54, "Knee", "Thigh" }, { 0.62, "Hips" }, { 0.74, "Chest", "Core" }, { 0.84, "BackUnit", "Wing" }, { 0.95, "UpperArm" }, { 1.05, "Forearm", "Vent" },
	{ 1.16, "Fist", "Palm" }, { 1.26, "Shoulder", "Hatch" }, { 1.38, "Helmet", "Visor" }, { 1.50, "Fin" },
}
local SNAP = {}
for _, entry in Body.Snaps do
	for i = 2, #entry do
		SNAP[entry[i]], SNAP[entry[i] .. "L"], SNAP[entry[i] .. "R"] = entry[1], entry[1], entry[1]
	end
end
Body.On = 2.64 -- the core and the visor light up
Body.Slam = 1.96

function Body.new(parent, character, root, humanoid, own)
	local self = setmetatable({
		character = character, root = root, humanoid = humanoid, own = own, model = template:Clone(), plates = {}, world = {}, pose = {}, shots = {}, moved = {}, places = {},
		time = math.random() * 10, phase = 0, w = { walk = 0, run = 0, air = 0, fly = 0, boost = 0, rise = 0, sink = 0, beam = 0, aim = 0, fill = 0, lift = 0, still = 1, open = 0, fast = 0 },
		tilt = 0, bank = 0, hipYaw = 0, spin = 0, velocity = Vector3.zero, yaw = nil, turning = 0, hold = 0, steps = 0, shown = true, lift = 0, flung = nil, palms = { L = false, R = false },
		flying = false, boosting = false, beam = nil, filling = false, aimAt = nil, aimNow = nil, lookAt = nil,
	}, Body)
	self.model.Name = "Suit"
	for _, part in self.model:GetChildren() do
		local joint = Rig.Parts[part.Name]
		if joint and part:IsA("BasePart") then
			local j = Rig.Joints[joint]
			local plate = { part = part, joint = joint, off = part.CFrame.Position - Vector3.new(j[2], j[3], j[4]), name = part.Name }
			plate.off = CFrame.new(plate.off)
			plate.seed = math.random()
			table.insert(self.plates, plate)
			table.insert(self.moved, part)
			self.plates[part.Name] = plate
		end
	end
	for _, name in { "PalmL", "PalmR" } do
		self.plates[name].part.Transparency = 1
	end
	self.model.Parent = parent
	return self
end

function Body:destroy()
	self.gone = true
	self.model:Destroy()
	if self.ghost then
		self.ghost:Destroy()
	end
end

-- ---------- looks ----------
-- one flat colour over the whole suit (impact frames), nil: itself again
function Body:fill(color)
	if not self.paint then
		if not color then
			return
		end
		self.paint = Instance.new("Highlight")
		self.paint.OutlineTransparency = 1
		self.paint.FillTransparency = 0
		self.paint.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		self.paint.Parent = self.model
	end
	self.paint.Enabled = color ~= nil
	if color then
		self.paint.FillColor = color
	end
end

-- how bright core and visor burn: 0 dark, 1 as always
function Body:light(amount)
	if self.lit == amount then
		return
	end
	self.lit = amount
	for _, name in { "Core", "Visor" } do
		local skin = self.plates[name].part:FindFirstChildOfClass("SurfaceAppearance")
		pcall(function()
			skin.EmissiveStrength = 2.2 * amount
			skin.Color = Color3.fromRGB(60, 70, 80):Lerp(Color3.new(1, 1, 1), math.min(1, amount))
		end)
	end
end

local function hand(self, side, open)
	if self.palms[side] ~= open then
		self.palms[side] = open
		self.plates["Palm" .. side].part.Transparency = if open then 0 else 1
		self.plates["Fist" .. side].part.Transparency = if open then 1 else 0
	end
end

-- ---------- single moves ----------
-- a move played once over the others. only: joints (Pose.Upper), nil: the whole body
function Body:play(name, options)
	options = options or {}
	local shot = { name = name, at = options.from or 0, speed = options.speed or 1, into = options.into or 0.08, out = options.out or 0.18, only = options.only, length = options.length or Pose.move(name).length }
	if not shot.only then
		for i = #self.shots, 1, -1 do
			if not self.shots[i].only then
				self.shots[i].ending = true -- it gives way to this one
			end
		end
	end
	table.insert(self.shots, shot)
	return shot
end
function Body:playing(name)
	for _, shot in self.shots do
		if shot.name == name and not shot.ending then
			return shot
		end
	end
	return nil
end
function Body:stop(name)
	for _, shot in self.shots do
		if shot.name == name then
			shot.ending = true
		end
	end
end

-- ---------- the suit-up ----------
function Body:suitUp(from)
	from = from or 0
	self:play("SuitUp", { from = from, into = 0, out = 0.2 })
	self.up = { at = from }
	self:light(0)
	-- what is under the plates while they come: a figure of glowing water
	local ghost = Instance.new("Model")
	ghost.Name = "Water"
	self.ghostParts = {}
	for _, plate in self.plates do
		if plate.name:sub(1, 4) ~= "Palm" and not self.ghostParts[plate.name] then
			local part = plate.part:Clone()
			part:ClearAllChildren()
			part.Material = Enum.Material.Neon
			part.Color = Config.Cyan
			part.Size = plate.part.Size * (if plate.name:sub(1, 3) == "Fin" then 0.6 else 0.9)
			part.CastShadow = false
			part.Transparency = 1
			part.Parent = ghost
			self.ghostParts[plate.name] = { part = part, plate = plate }
		end
	end
	ghost.Parent = self.model.Parent
	self.ghost = ghost
end
function Body:suitDown()
	self:play("SuitDown", { into = 0.05, out = 0.3 })
	self.down = { at = 0 }
end

local function side(name)
	return if name:sub(-1) == "L" then -1 elseif name:sub(-1) == "R" then 1 else 0
end

-- where a plate is while the suit comes on (or bursts off): its own place, or somewhere on its way
function Body:flown(plate, home, base)
	if self.up then
		local t = self.up.at
		local snap = SNAP[plate.name] or 1
		local open = plate.name:sub(1, 4) == "Palm"
		if t >= snap then
			if not plate.on and not open then
				plate.on = true
				plate.part.Transparency = 0
				if self.onSnap then
					self.onSnap(plate, home.Position, t)
				end
			end
			return home
		end
		local way = (snap - t) / 0.42 -- 1: just set out, 0: home
		if way > 1 or open then
			plate.part.Transparency = 1
			plate.on = false
			return home
		end
		plate.part.Transparency = 0
		-- it spirals in from a ring around the body, faster and faster, and turns into place
		local k = 1 - (1 - way) ^ 2.6
		local out = base:PointToObjectSpace(home.Position)
		local angle = math.atan2(out.X, out.Z) + side(plate.name) * 0.5 + (plate.seed - 0.5) + k * 2.6
		local reach = 7.5 * k
		local spot = base * Vector3.new(out.X * (1 - k) + math.sin(angle) * reach, out.Y + (plate.seed - 0.35) * 3.4 * k, out.Z * (1 - k) + math.cos(angle) * reach)
		return CFrame.new(spot) * home.Rotation * CFrame.Angles(k * 5 * (plate.seed + 0.5), k * 4, -k * 6 * plate.seed)
	elseif self.down then
		local t = self.down.at - 0.34
		if t <= 0 then
			return home
		end
		if not plate.away then
			local out = base:PointToObjectSpace(home.Position) * Vector3.new(1, 0.25, 1)
			out = if out.Magnitude > 0.1 then out.Unit else Vector3.zAxis
			plate.away = base:VectorToWorldSpace(out * (11 + plate.seed * 9) + Vector3.new(0, 7 + plate.seed * 7, 0))
			plate.from = home
		end
		local fade = clamp((t - 0.16) / 0.4, 0, 1)
		if plate.name:sub(1, 4) ~= "Palm" then
			plate.part.Transparency = fade
		end
		return CFrame.new(plate.from.Position + plate.away * t - Vector3.new(0, 20 * t * t, 0)) * plate.from.Rotation * CFrame.Angles(t * 9 * plate.seed, t * 7, t * 5 * (plate.seed - 0.5))
	end
	return home
end

-- ---------- every frame ----------
local function toward(value, goal, rate, dt)
	return value + (goal - value) * (1 - exp(-rate * dt))
end
local function turnBetween(a, b)
	local axis, dot = a:Cross(b), clamp(a:Dot(b), -1, 1)
	if axis.Magnitude < 1e-4 then
		return CFrame.identity, 0
	end
	local angle = math.acos(dot)
	return CFrame.fromAxisAngle(axis.Unit, angle), angle
end

function Body:at(name) -- a place on the suit, this frame
	local point = Body.Points[name]
	local cf = self.world[point[1]] * point[2]
	if name == "FootJetL" or name == "FootJetR" then
		-- the toes point back in flight: the jets follow the leg, not the sole
		local leg = self.world[if name == "FootJetL" then "ShinL" else "ShinR"]
		return CFrame.new(cf.Position) * cf.Rotation:Lerp(leg.Rotation, math.max(self.w.fly, self.w.air * 0.5))
	end
	return cf
end

-- feet: where the feet stand. facing: which way the body looks (radians). velocity: studs a second
function Body:update(dt, feet, facing, velocity)
	local now = os.clock()
	local rest = now < self.hold
	local tick_ = if rest then 0 else dt
	local w, out = self.w, self.pose
	self.time += tick_

	-- ---- what it is doing ----
	local flat = velocity * FLAT
	local speed, pace = velocity.Magnitude, flat.Magnitude
	local ahead = Vector3.new(-math.sin(facing), 0, -math.cos(facing))
	local forward = flat:Dot(ahead)
	local aside = flat:Dot(Vector3.new(-ahead.Z, 0, ahead.X))
	local air = self.flying
	local falling = not air and self.humanoid.FloorMaterial == Enum.Material.Air and math.abs(velocity.Y) > 6
	local swim = not air and self.humanoid:GetState() == Enum.HumanoidStateType.Swimming
	local up = air or falling or swim
	local beam = self.beam ~= nil
	local lift = self.lifting == true -- a bomb grows in the raised hand
	local fly = if not air then 0 elseif forward < -3 and speed < 60 then 0 else clamp(math.max(forward / 40, (speed - 50) / 22), 0, 1)
	w.air = toward(w.air, if up then 1 else 0, 9, tick_)
	w.fly = toward(w.fly, fly * (if beam then 0.45 elseif lift then 0.3 else 1), 5.5, tick_)
	w.boost = toward(w.boost, if self.boosting and fly > 0.5 and not beam and not lift then 1 else 0, 7, tick_)
	w.rise = toward(w.rise, if air then clamp(velocity.Y / 30, 0, 1) * (1 - fly) else 0, 7, tick_)
	w.sink = toward(w.sink, if (air or falling) then clamp(-velocity.Y / 26, 0, 1) * (1 - fly) else 0, 7, tick_)
	local running = clamp((pace - 9) / 9, 0, 1)
	w.walk = toward(w.walk, if not up and pace > 0.8 then clamp(pace / 7, 0, 1) else 0, 11, tick_)
	w.run = toward(w.run, if not up then running else 0, 9, tick_)
	w.still = toward(w.still, if pace < 1.5 and not up then 1 else 0, 9, tick_)
	w.fill = toward(w.fill, if self.filling and not beam and ((not up and pace < 2) or (air and speed < 10)) then 1 else 0, 5, tick_)
	w.beam = toward(w.beam, if beam then 1 else 0, if beam then 14 else 7, tick_)
	w.lift = toward(w.lift, if lift then 1 else 0, if lift then 12 else 22, tick_)
	w.fast = toward(w.fast, clamp(speed / Config.Flight.Boost, 0, 1) * (if air then 1 else 0.3), 6, tick_)
	w.open = toward(w.open, if air then 1 else 0, 7, tick_)

	-- walking sideways or backwards: the legs go where the body goes, the chest keeps facing ahead
	local way = if pace > 2 and not up then math.atan2(aside, forward) else 0
	local backward = math.abs(way) > rad(100)
	if backward then
		way -= math.sign(way) * math.pi
	end
	self.hipYaw = toward(self.hipYaw, -way * 0.85, 9, tick_)
	local before = self.phase
	self.phase += tick_ * (if backward then -1 else 1) * (if running > 0.5 then clamp(pace / 21, 0.75, 2.2) / 0.66 else clamp(pace / 9, 0.5, 1.5) / 1.02)
	if not up and pace > 2 and math.floor(before * 2) ~= math.floor(self.phase * 2) then
		self.steps += 1
		if self.onStep then
			self.onStep(if self.phase % 1 < 0.5 then "L" else "R", running)
		end
	end

	-- ---- the moves, one over the other ----
	Pose.mix(out, "Idle", self.time, 1)
	if w.walk > 0.01 then
		Pose.mix(out, "Walk", self.phase * 1.02, w.walk)
	end
	if w.run > 0.01 then
		Pose.mix(out, "Run", self.phase * 0.66, w.run)
	end
	if w.air > 0.01 then
		Pose.mix(out, "Hover", self.time, w.air)
		if w.rise > 0.01 then
			Pose.mix(out, "Rise", self.time, w.rise * w.air)
		end
		if w.sink > 0.01 then
			Pose.mix(out, "Sink", self.time, w.sink * w.air)
		end
		if w.fly > 0.01 then
			Pose.mix(out, "Fly", self.time, w.fly * w.air)
		end
		if w.boost > 0.01 then
			Pose.mix(out, "Boost", self.time, w.boost * w.air)
		end
	end
	if w.fill > 0.01 then
		Pose.mix(out, "Refill", self.time, w.fill, if air then Pose.Upper else nil)
	end
	if w.beam > 0.01 then
		if w.still > 0.05 then
			Pose.mix(out, "BeamFire", self.time, w.beam * w.still)
		end
		Pose.mix(out, "BeamFire", self.time, w.beam, Pose.Upper)
	end
	if w.lift > 0.01 then
		if w.still > 0.05 then
			Pose.mix(out, "BombHold", self.time, w.lift * w.still)
		end
		Pose.mix(out, "BombHold", self.time, w.lift, Pose.Upper)
	end
	local full = 0 -- how much a whole-body move has the say: the flight's lean gives way to it
	for i = #self.shots, 1, -1 do
		local shot = self.shots[i]
		if shot.at >= shot.length or (shot.ending and (shot.share or 1) <= 0.01) then
			table.remove(self.shots, i)
		end
	end
	for _, shot in self.shots do
		local share = math.min(1, if shot.into > 0 then (shot.at + 0.001) / shot.into else 1, (shot.length - shot.at) / shot.out)
		if shot.ending then
			shot.drop = (shot.drop or 1) - dt / 0.14
			share = math.min(share, math.max(0, shot.drop))
		end
		share = share * share * (3 - 2 * share)
		shot.share = share
		Pose.mix(out, shot.name, shot.at, share, shot.only)
		if not shot.only then
			full = math.max(full, share)
		end
		shot.at += tick_ * shot.speed
	end

	-- ---- the whole body: lean into the flight, bank into turns, roll ----
	local goal = 0
	if air then
		local climb = if speed > 4 then math.deg(math.asin(clamp(velocity.Y / speed, -1, 1))) else 0
		goal = (78 + w.boost * 4 - climb) * w.fly
		if forward < -3 then
			goal = math.max(-24, forward * 0.5)
		elseif w.fly < 0.5 then
			goal = math.max(goal, clamp(forward * 0.9, 0, 34) * (1 - w.fly * 2))
		end
		if beam then
			goal = math.min(goal, 40)
		elseif lift then
			goal = clamp(goal, -12, 22)
		end
	end
	self.tilt = toward(self.tilt, goal, 6.5, tick_)
	local last = self.yaw or facing
	local turned = (facing - last + math.pi) % (2 * math.pi) - math.pi
	self.yaw = facing
	self.turning = toward(self.turning, clamp(turned / math.max(dt, 1 / 240), -6, 6), 8, dt)
	local bank = if air then clamp(self.turning * 17 * (0.35 + w.fly) - aside * 0.62, -68, 68) else clamp(self.turning * 2.2, -9, 9) * w.run
	self.bank = toward(self.bank, bank, 6, tick_)
	if self.rolling then
		self.rolling.at += tick_
		local p = clamp(self.rolling.at / Config.Flight.RollSeconds, 0, 1)
		self.spin = -self.rolling.side * (1 - (1 - p) ^ 2.2) * 2 * math.pi
		if p >= 1 then
			self.rolling, self.spin = nil, 0
		end
	end
	local lift = 0
	if self.up then
		self.up.at += tick_
		local t = self.up.at
		lift = if t < 1.72 then 2.6 * (1 - (1 - clamp((t - 0.2) / 1.4, 0, 1)) ^ 2) elseif t < Body.Slam then 2.6 * (1 - ((t - 1.72) / (Body.Slam - 1.72)) ^ 2) else 0
		if t >= Config.SuitUp then
			self.up = nil
			self:light(1)
		elseif t > Body.On then
			self:light(1 + 2.2 * math.max(0, 1 - (t - Body.On) / 0.6))
		end
	elseif self.down then
		self.down.at += tick_
	end
	local base = CFrame.new(feet + Vector3.new(0, MIDDLE + lift, 0)) * CFrame.Angles(0, facing, 0)
	local body = base * CFrame.Angles(rad(-self.tilt) * (1 - full), 0, 0) * CFrame.Angles(0, self.spin, rad(self.bank) * (1 - full) * 0)
	-- banking: about the way it flies when it lies flat, about its own height when it stands
	if math.abs(self.bank) > 0.1 then
		body = base * CFrame.Angles(0, 0, rad(self.bank) * (1 - full) * (1 - w.fly * 0.15)) * CFrame.Angles(rad(-self.tilt) * (1 - full), 0, 0) * CFrame.Angles(0, self.spin + rad(self.bank) * w.fly * 0.25, 0)
	end
	self.base = base
	body *= CFrame.new(0, -MIDDLE, 0)
	self.frame = body

	-- ---- where it aims ----
	local aim = self.aimAt
	w.aim = toward(w.aim, if aim and beam then 1 else 0, if beam then 12 else 6, tick_)
	if aim then
		self.aimNow = if self.aimNow and not self.own then self.aimNow:Lerp(aim, 1 - exp(-14 * dt)) else aim
	end
	aim = self.aimNow

	-- ---- joint by joint ----
	local world, turns = self.world, out
	local breathe = math.sin(self.time * 2.1)
	local flutter = math.noise(self.time * 9, 3.3) * w.fast
	for _, name in ORDER do
		local parent = PARENT[name]
		local here
		if not parent then
			local j = Rig.Joints[name]
			here = body * CFrame.new(Vector3.new(j[2], j[3], j[4]) + out[1]) * CFrame.Angles(0, self.hipYaw * (1 - w.air), 0) * turns[name]
		else
			here = world[parent] * REST[name]
			local turn = turns[name]
			if turn then
				if name == "Chest" then
					here = here * CFrame.Angles(0, -self.hipYaw * (1 - w.air), 0)
				end
				here = here * turn
			elseif name == "KneeL" or name == "KneeR" then
				here = here * CFrame.identity:Lerp(turns[if name == "KneeL" then "ShinL" else "ShinR"], 0.5)
			elseif name == "ShoulderL" or name == "ShoulderR" then
				here = here * CFrame.identity:Lerp(turns[if name == "ShoulderL" then "UpperArmL" else "UpperArmR"], 0.42)
			else
				local s = side(name)
				if name:sub(1, 3) == "Fin" then
					here = here * CFrame.Angles(rad(4 + breathe * 1.2 + w.fast * 30 + flutter * 7), 0, rad(-s * (w.fast * 10 - self.turning * s * 2)))
				elseif name:sub(1, 4) == "Wing" then
					here = here * CFrame.Angles(0, rad(-s * 16 * w.open), rad(s * (w.open * 24 + w.boost * 14 + breathe * 2 * w.open + flutter * 5) + self.turning * 3 * w.open))
				elseif name:sub(1, 5) == "Hatch" then
					here = here * CFrame.Angles(0, 0, rad(s * 34 * (self.hatch or 0)))
				else -- vents
					here = here * CFrame.Angles(0, 0, rad(-s * (7 * w.beam + 5 * w.boost)))
				end
			end
		end
		if aim and w.aim > 0.01 then
			if name == "Chest" then
				local local_ = here:VectorToObjectSpace(aim - here.Position)
				if local_.Magnitude > 1 then
					local u = local_.Unit
					here = here * CFrame.Angles(clamp(math.asin(u.Y), -0.9, 0.9) * 0.4 * w.aim, clamp(math.atan2(-u.X, -u.Z) + 0.35, -1.1, 1.1) * 0.6 * w.aim, 0)
				end
			elseif name == "UpperArmR" then
				local elbow = here * REST.ForearmR * turns.ForearmR * REST.HandR * turns.HandR * Body.Points.Muzzle[2]
				local from, to = elbow.Position - here.Position, aim - here.Position
				if to.Magnitude > 2 then
					local turn = turnBetween(from.Unit, to.Unit)
					here = CFrame.new(here.Position) * CFrame.identity:Lerp(turn, w.aim) * here.Rotation
				end
			end
		end
		if name == "Head" and self.lookAt and full < 0.5 then
			local turn, angle = turnBetween(here.LookVector, self.lookAt)
			if angle > 0.02 then
				here = CFrame.new(here.Position) * CFrame.identity:Lerp(turn, math.min(1, rad(62) / angle) * 0.72 * (1 - full * 2) * (1 - w.fly * 0.5)) * here.Rotation
			end
		end
		world[name] = here
	end

	-- ---- the plates ----
	local busy = self.up or self.down
	if not busy then
		local two = self.bombHand
		hand(self, "L", w.open > 0.5 or w.fill > 0.5 or two == "L")
		hand(self, "R", w.open > 0.5 or w.fill > 0.5 or w.beam > 0.3 or w.lift > 0.2 or two == "R" or self:playing("BombThrow") ~= nil)
	else
		self.palms.L, self.palms.R = false, false
	end
	local places = self.places
	for i, plate in self.plates do
		if type(i) == "number" then
			local home = world[plate.joint] * plate.off
			places[i] = if busy then self:flown(plate, home, base * CFrame.new(0, -MIDDLE, 0)) else home
		end
	end
	workspace:BulkMoveTo(self.moved, places, Enum.BulkMoveMode.FireCFrameChanged)
	if self.ghost then
		local t = if self.up then self.up.at else 99
		if t > 1.56 then
			self.ghost:Destroy()
			self.ghost, self.ghostParts = nil, nil
		else
			for name, entry in self.ghostParts do
				entry.part.CFrame = world[entry.plate.joint] * entry.plate.off
				entry.part.Transparency = if t < 0.14 or t > (SNAP[name] or 1) + 0.05 then 1 else 0.12
			end
		end
	end
end

function Body:bomb(which)
	self.bombHand = which
	self.hatch = 1
	self:play("Bomb" .. which, { only = Pose.Upper, into = 0.06, out = 0.2 })
	if self.w.still > 0.6 then
		self:play("Bomb" .. which, { into = 0.06, out = 0.2 })
	end
	task.delay(0.62, function()
		if self.bombHand == which then
			self.bombHand = nil
			self.hatch = 0
		end
	end)
end
-- the charged one: up with the hand, hold it there, and throw with the whole body (it leaves the hand at Body.Release)
Body.Release = 0.19
function Body:raise()
	self.lifting = true
	self:play("BombCharge", { only = Pose.Upper, into = 0.06, out = 0.06 })
	if self.w.still > 0.6 then
		self:play("BombCharge", { into = 0.06, out = 0.06 })
	end
end
function Body:hurl(from)
	self:stop("BombCharge")
	self.lifting = false
	self:play("BombThrow", { only = Pose.Upper, into = 0.05, out = 0.3, from = from })
	if self.w.still > 0.6 then
		self:play("BombThrow", { into = 0.05, out = 0.3, from = from })
	end
end
function Body:lower()
	self:stop("BombCharge")
	self.lifting = false
end
-- where the middle of a ball of that size rests on the right palm
function Body:ball(radius)
	local palm = self:at("Muzzle")
	local way = (Vector3.yAxis * 0.8 - palm.UpVector).Unit -- (the palm faces along its frame's -Y)
	return palm.Position + way * (radius + 0.12), way
end
function Body:roll(way)
	self.rolling = { at = 0, side = way }
end

return Body
