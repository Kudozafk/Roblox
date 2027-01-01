-- ScarabBody (screens): builds one scarab from its model (ReplicatedStorage.Assets.Models.Scarabs.<id>) and poses it every
-- frame: six legs that walk in two threes, head, wing shells and wings. Nothing here decides where it goes.
--   local scarab = ScarabBody.new(id, parent)      scarab:pose(base, now)      scarab:destroy()
-- base: a CFrame at the model's zero, facing where it looks (the ground is Config.Rise x scale under it).
-- now: { dt, velocity (world, studs/s), spin (rad/s), footY (function(position) -> height or nil), fly, open, crouch, wiggle,
--        headYaw, headPitch, tired, hover }  every one but dt may be left out
-- hover (2027-01-01): 0-1, floating under a rider. The shells only part a little (the rider's legs lie on them), and the wings beat
-- from behind the saddle, swept back clear of the rider.
-- A model's parts stand where they belong round the model's zero; Femur, Tibia, Foot and Wing point along +X from their joint.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(script.Parent.ScarabConfig)
local models = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Models"):WaitForChild("Scarabs")

local Body = {}
Body.__index = Body
local UP = Vector3.yAxis
local FEET = { Vector3.new(0.62, 0, -0.64), Vector3.new(0.78, 0, 0.02), Vector3.new(0.62, 0, 0.64) } -- where the feet rest
local NECK = Vector3.new(0, 0.44, -0.36)
local SHELL = Vector3.new(0.06, 0.66, -0.03)
local WING = Vector3.new(0.05, 0.63, 0.04)
local HOVER_WING = Vector3.new(0.09, 0.74, 0.40) -- behind the saddle
local STANCE = 0.56 -- the share of a step a foot is on the ground
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"

function Body.new(id, parent)
	local def = Config.List[id]
	local template = models:WaitForChild(id)
	local S = def.scale
	local self = setmetatable({ id = id, def = def, S = S, parts = {}, frames = {}, slots = {}, legs = {}, phase = math.random(), clock = math.random() * 10, wingShown = false }, Body)
	local model = Instance.new("Model")
	model.Name = "Scarab" .. id
	local pivot = template:GetPivot()
	local function add(name, slot)
		local source = template:FindFirstChild(name)
		if not source then
			return nil
		end
		local part = source:Clone()
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
		part.Parent = model
		table.insert(self.parts, part)
		local entry = { index = #self.parts, part = part, offset = pivot:ToObjectSpace(source.CFrame) }
		if slot then
			self.slots[slot] = entry
		end
		return entry
	end
	for _, name in { "Body", "Head", "Eyes", "GemsH", "Gems", "GemsL", "GemsR", "ShellL", "ShellR", "Saddle" } do
		add(name, name)
	end
	local l1, l2 = template:GetAttribute("L1") * S, template:GetAttribute("L2") * S
	self.l1, self.l2, self.ankle = l1, l2, 0.062 * template:GetAttribute("Thick") * S
	for i = 1, 3 do
		local hip = template:GetAttribute("Hip" .. i)
		for _, side in { -1, 1 } do
			table.insert(self.legs, {
				hip = Vector3.new(hip.X * side, hip.Y, hip.Z) * S, home = Vector3.new(FEET[i].X * side, 0, FEET[i].Z) * S,
				half = (i + (if side > 0 then 1 else 0)) % 2 * 0.5, -- three and three
				lift = 0, femur = add("Femur"), tibia = add("Tibia"), foot = add("Foot"),
			})
		end
	end
	self.wings = { add("Wing"), add("Wing") }
	for _, wing in self.wings do
		wing.part.Transparency = 1
	end
	self.model = model
	model.PrimaryPart = self.slots.Body.part
	if def.sparkle then
		local stars = Instance.new("ParticleEmitter")
		stars.Name = "Glints"
		stars.Texture, stars.LightEmission, stars.LightInfluence = SPARKLE, 1, 0
		stars.Color, stars.Rate = ColorSequence.new(Color3.new(1, 1, 1), def.glow), def.sparkle
		stars.Lifetime, stars.Speed, stars.SpreadAngle = NumberRange.new(0.7, 1.4), NumberRange.new(0.2, 1), Vector2.new(180, 180)
		stars.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 0.07 * S), NumberSequenceKeypoint.new(1, 0) })
		stars.Shape, stars.ShapeStyle = Enum.ParticleEmitterShape.Sphere, Enum.ParticleEmitterShapeStyle.Surface
		stars.Parent = self.slots.Body.part
		self.stars = stars
	end
	if def.light then
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = def.glow, def.light, 0.3, false
		light.Parent = self.slots.Head.part
	end
	model.Parent = parent
	return self
end

function Body:destroy()
	self.model:Destroy()
end

local function set(self, entry, frame)
	if entry then
		self.frames[entry.index] = frame * entry.offset
	end
end

-- a leg piece from `from`, pointing along `along`, its top side up
local function bone(from, along, side)
	local x = along.Unit
	return CFrame.fromMatrix(from, x, x:Cross(side), -side)
end

function Body:pose(base, now)
	local S, slots, dt = self.S, self.slots, now.dt
	local fly, open, crouch, wiggle = now.fly or 0, now.open or 0, now.crouch or 0, now.wiggle or 0
	local hover = now.hover or 0
	fly = math.max(fly, hover)
	self.clock += dt
	local clock = self.clock
	local moving = if now.velocity then base:VectorToObjectSpace(now.velocity) / S else Vector3.zero
	local spin = now.spin or 0

	-- how fast the feet must go, in model units a second; the legs quicken with it, then the strides get longer
	local pace = math.sqrt(moving.X ^ 2 + moving.Z ^ 2) + math.abs(spin) * 0.7
	local walk = math.clamp(pace / 0.35, 0, 1)
	local rate = math.clamp(pace / 1.0, 1.1, if S > 4 then 3.4 else 5)
	if walk > 0.02 then
		self.phase = (self.phase + dt * rate) % 1
	end
	local wave = self.phase * math.pi * 2
	local run = math.clamp(pace / 5, 0, 1)

	-- the body: a small bounce twice a step, a roll from side to side, breathing at rest
	local bob = math.sin(wave * 2) * 0.012 * walk * (1 + run) + math.sin(clock * 2.1) * 0.006 * (1 - walk)
	local body = base * CFrame.new(0, (bob - crouch * 0.095 - (now.tired or 0) * 0.05) * S, 0)
		* CFrame.Angles(math.sin(wave * 2 + 0.8) * 0.018 * walk + run * 0.03 + crouch * 0.05, wiggle * 0.12, math.sin(wave) * 0.028 * walk + wiggle * 0.10 - math.clamp(spin, -3, 3) * 0.02)
	set(self, slots.Body, body)
	set(self, slots.Saddle, body)
	set(self, slots.Gems, body)

	-- the head looks about, and nods with the steps
	local look = body * CFrame.new(NECK * S) * CFrame.Angles((now.headPitch or 0) + math.sin(wave * 2) * 0.03 * walk + math.sin(clock * 1.3) * 0.02, (now.headYaw or 0) + math.sin(clock * 0.7) * 0.05 * (1 - walk), wiggle * 0.12) * CFrame.new(-NECK * S)
	set(self, slots.Head, look)
	set(self, slots.Eyes, look)
	set(self, slots.GemsH, look)

	-- wing shells: they lift and swing out from their front corner
	local buzz = if open > 0.05 then math.sin(clock * 60) * 0.02 * open else 0
	for _, side in { -1, 1 } do
		local hinge = Vector3.new(SHELL.X * side, SHELL.Y, SHELL.Z) * S
		local shell = body * CFrame.new(hinge) * CFrame.Angles(-0.62 * open + buzz, side * (0.72 * open + 0.16 * hover), side * 0.30 * open) * CFrame.new(-hinge)
		set(self, if side < 0 then slots.ShellR else slots.ShellL, shell)
		set(self, if side < 0 then slots.GemsR else slots.GemsL, shell)
		local wing = self.wings[if side < 0 then 1 else 2]
		local flap = 0.42 + math.sin(clock * 74 + side) * 0.62
		local back = 0.42 + 0.9 * (1 - open)
		local root = WING
		if hover > 0 then
			flap = 0.62 + math.sin(clock * 74 + side) * 0.34
			back = 1.3 - 0.78 * hover
			root = HOVER_WING
		end
		local out = Vector3.new(side * math.cos(back) * math.cos(flap), math.sin(flap), math.sin(back) * math.cos(flap))
		local forward = (Vector3.new(0, 0, -1) - out * out:Dot(Vector3.new(0, 0, -1))).Unit
		set(self, wing, body * CFrame.fromMatrix(Vector3.new(root.X * side, root.Y, root.Z) * S, out, forward:Cross(out), forward))
	end
	local shown = open > 0.08 or hover > 0.12
	if shown ~= self.wingShown then
		self.wingShown = shown
		for _, wing in self.wings do
			wing.part.Transparency = if not shown then 1 elseif hover > 0 then 0.25 else 0.45
		end
	end

	-- the legs
	local floor = -Config.Rise * S
	local l1, l2 = self.l1, self.l2
	for _, leg in self.legs do
		local home = leg.home
		-- the ground runs backwards under a foot: straight on, and round the middle when it turns
		local along = Vector3.new(moving.X * S + spin * home.Z, 0, moving.Z * S - spin * home.X)
		local reach = along * (STANCE / rate / 2)
		local most = 0.36 * S
		if reach.Magnitude > most then
			reach = reach.Unit * most
		end
		local u = (self.phase + leg.half) % 1
		local place, lift
		if u < STANCE then
			place, lift = 1 - 2 * u / STANCE, 0
		else
			local t = (u - STANCE) / (1 - STANCE)
			place, lift = -1 + 2 * t * t * (3 - 2 * t), math.sin(math.pi * t) * (0.13 + 0.07 * run)
		end
		local foot = home * (1 - 0.07 * crouch) + reach * place * walk + Vector3.new(0, floor + lift * walk * S, 0)
		if now.footY and fly < 0.5 then
			local world = base:PointToWorldSpace(foot)
			local y = now.footY(world)
			local want = if y then math.clamp(y - base:PointToWorldSpace(Vector3.new(foot.X, floor, foot.Z)).Y, -0.24 * S, 0.24 * S) else 0
			leg.lift += (want - leg.lift) * math.min(1, dt * 18)
		else
			leg.lift *= math.max(0, 1 - dt * 10)
		end
		foot += Vector3.new(0, leg.lift, 0)
		if fly > 0.001 then
			local tucked = Vector3.new(home.X * 0.74, floor + (0.16 + 0.03 * math.sin(clock * 5 + leg.half * 6 + home.Z)) * S, home.Z * 1.02 + 0.10 * S)
			foot = foot:Lerp(tucked, fly)
		end
		-- two bones from the hip to the ankle, the knee up
		local hip = body * leg.hip
		local ankle = base:PointToWorldSpace(foot + Vector3.new(0, self.ankle, 0))
		local d = ankle - hip
		local flat = Vector3.new(d.X, 0, d.Z)
		local az = if flat.Magnitude > 1e-3 then flat.Unit else body.RightVector * math.sign(leg.hip.X)
		local far = math.clamp(d.Magnitude, math.abs(l1 - l2) + 0.02 * S, l1 + l2 - 0.004 * S)
		local bend = math.acos(math.clamp((l1 * l1 + far * far - l2 * l2) / (2 * l1 * far), -1, 1))
		local rise = math.atan2(d.Y, flat.Magnitude) + bend
		local knee = hip + (az * math.cos(rise) + UP * math.sin(rise)) * l1
		local shin = ankle - knee
		ankle = knee + shin.Unit * l2
		local side = UP:Cross(az)
		set(self, leg.femur, bone(hip, knee - hip, side))
		set(self, leg.tibia, bone(knee, shin, side))
		set(self, leg.foot, bone(ankle, az * 0.86 - UP * 0.50, side))
	end
	workspace:BulkMoveTo(self.parts, self.frames, Enum.BulkMoveMode.FireCFrameChanged)
end

return Body
