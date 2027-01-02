-- CloakRig (2027-01-01, owner's board "Legendary Cloak"): one worn water cloak on this screen. The model (Assets.Models.WaterCloak, made
-- in Blender) is skinned to a grid of bones: C<column>_<row> over the back (9 x 7) and F<side><column>_<row> down the two front
-- panels (2 x 6 each). Every step each bone falls, is blown, is left behind by the running body, is held by its neighbours and
-- kept out of the torso, arms, legs and ground, so the cloth hangs still, trails, lifts and settles by itself: there is no
-- recorded animation. Streams of water run down it, drops fall off the hem. Who wears one: Features.CloakClient.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Gear = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gear"):WaitForChild("GearConfig"))
local LOOK = Gear.Cloak

local Rig = {}
Rig.__index = Rig

local STEP = 1 / 60
local COLS, ROWS, FRONT = 9, 7, 6
local LENGTH = 4.35 -- studs from the shoulders to the lowest tip of the hem, as modelled: it is hung to just clear this body's feet
-- how firmly each row is held to its place at the body, a step: the shoulders are fixed, the hem is almost free
local HOLD = { 1, 0.42, 0.12, 0.05, 0.03, 0.021, 0.016 }
local HOLD_FRONT = { 1, 0.4, 0.14, 0.08, 0.06, 0.05 }
local GRAVITY = 30

local function curve(...)
	local points = {}
	for _, p in { ... } do
		table.insert(points, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0))
	end
	return NumberSequence.new(points)
end

-- the parts of the body the cloth must stay out of
local LIMBS = { "LeftUpperLeg", "LeftLowerLeg", "RightUpperLeg", "RightLowerLeg", "Left Leg", "Right Leg" }
local ARMS = { "LeftUpperArm", "LeftLowerArm", "RightUpperArm", "RightLowerArm", "Left Arm", "Right Arm" }

-- one sheet of cloth: its points, where they rest at the body, and the bones that follow them
local function sheetOf(bones, name, cols, rows, hold, back, long)
	local sheet = { cols = cols, rows = rows, hold = hold, back = back, rest = {}, pos = {}, prev = {}, bones = {}, turn = {}, across = {}, down = {} }
	for c = 0, cols - 1 do
		for r = 0, rows - 1 do
			local i = c * rows + r + 1
			local bone = bones:FindFirstChild(name(c, r), true)
			if not bone then
				return nil
			end
			local at = bone.CFrame
			local up = bone.Parent
			while up and up:IsA("Bone") do
				at = up.CFrame * at
				up = up.Parent
			end
			sheet.rest[i] = at.Position
			sheet.bones[i] = { bone = bone, back = at:Inverse(), turn = at.Rotation }
		end
	end
	-- as long as this body is tall: every column is pulled out from its first point
	for c = 0, cols - 1 do
		local top = sheet.rest[c * rows + 1]
		for r = 1, rows - 1 do
			local i = c * rows + r + 1
			local p = sheet.rest[i]
			sheet.rest[i] = Vector3.new(p.X, top.Y + (p.Y - top.Y) * long, p.Z)
		end
	end
	for c = 0, cols - 1 do
		for r = 0, rows - 1 do
			local i = c * rows + r + 1
			sheet.down[i] = if r > 0 then (sheet.rest[i] - sheet.rest[i - 1]).Magnitude else 0
			sheet.across[i] = if c > 0 then (sheet.rest[i] - sheet.rest[i - rows]).Magnitude else 0
		end
	end
	return sheet
end

-- the frame of the cloth at a point, from its neighbours
local function frameAt(p, c, r, cols, rows)
	local i = c * rows + r + 1
	local side = p[if c < cols - 1 then i + rows else i] - p[if c > 0 then i - rows else i]
	local fall = p[if r < rows - 1 then i + 1 else i] - p[if r > 0 then i - 1 else i]
	if side.Magnitude < 1e-3 or fall.Magnitude < 1e-3 then
		return nil
	end
	local z = side:Cross(fall)
	if z.Magnitude < 1e-4 then
		return nil
	end
	return CFrame.fromMatrix(Vector3.zero, side.Unit, z:Cross(side).Unit, z.Unit)
end

function Rig.new(template, character, torso, effects)
	local r6 = torso.Name == "Torso"
	local model = template:Clone()
	model.Name = "WaterCloakWorn"
	local size = torso.Size
	-- wide bodies stretch it, short ones shorten it
	local scale = math.clamp((size.X / 2) * 0.6 + (size.Y / (if r6 then 2 else 1.6)) * 0.4, 0.55, 2.2)
	model:ScaleTo(model:GetScale() * scale)
	-- the model's pivot is the middle of the upper torso it was made for: the shoulders meet whatever the height
	local offset = CFrame.new(0, size.Y / 2 - 0.8 * scale, 0)
	local self = setmetatable({
		model = model, character = character, torso = torso, offset = offset, scale = scale, sheets = {}, limbs = {}, arms = {}, clock = math.random() * 20, rest = 0, last = nil, parts = {}, shown = 1, want = 1, flow = {}, drops = {}, mist = {}, velocity = Vector3.zero, ground = -1e5, groundAt = 0, looks = {},
	}, Rig)
	-- one invisible part carries the bones; the cloth and the gold are joined to it, and it to the body
	local core = model.PrimaryPart
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.Massless = false, false, false, false, true
			if part ~= core then
				self.parts[part] = true
				self.looks[part.Name] = part:FindFirstChildOfClass("SurfaceAppearance")
			end
		end
	end
	model:PivotTo(torso.CFrame * offset)
	local weld = Instance.new("Weld")
	weld.Name = "Worn"
	weld.Part0, weld.Part1, weld.C0 = torso, core, offset
	weld.Parent = core
	local humanoid, root = character:FindFirstChildOfClass("Humanoid"), character:FindFirstChild("HumanoidRootPart")
	local tall = if r6 then size.Y + 2 elseif humanoid and root then humanoid.HipHeight + root.Size.Y / 2 + size.Y / 2 + 0.2 else LENGTH * scale
	local long = math.clamp(tall / (LENGTH * scale), 0.75, 1.4)
	self.sheets.back = sheetOf(core, function(c, r)
		return `C{c}_{r}`
	end, COLS, ROWS, HOLD, true, long)
	for side = 1, 2 do
		self.sheets["front" .. side] = sheetOf(core, function(c, r)
			return `F{side}{c}_{r}`
		end, 2, FRONT, HOLD_FRONT, false, math.min(long, 1.15))
	end
	for _, name in LIMBS do
		table.insert(self.limbs, character:FindFirstChild(name))
	end
	for _, name in ARMS do
		table.insert(self.arms, character:FindFirstChild(name))
	end
	if effects then
		self:water(core)
	end
	model.Parent = character
	return self
end

-- the running streams, the drops off the hem and the mist behind a runner
function Rig:water(core)
	local k = self.scale
	for _, c in { 1, 3, 4, 5, 7 } do
		for _, span in { { 1, 3 }, { 3, 5 }, { 5, 6 } } do
			local a, b = core:FindFirstChild(`C{c}_{span[1]}`, true), core:FindFirstChild(`C{c}_{span[2]}`, true)
			if a and b then
				local first, last = span[1] == 1, span[2] == 6
				local beam = Instance.new("Beam")
				beam.Name = "Stream"
				beam.Texture, beam.TextureMode, beam.TextureLength, beam.TextureSpeed = LOOK.Stream, Enum.TextureMode.Wrap, 2.6 * k, 0.55 + (c % 3) * 0.12
				beam.Color = ColorSequence.new(LOOK.Light, LOOK.Blue)
				beam.LightEmission, beam.LightInfluence, beam.Brightness = 0.75, 0.15, 1.6
				beam.Transparency = curve({ 0, if first then 1 else 0.6 }, { 0.5, 0.6 }, { 1, if last then 1 else 0.6 })
				local width = (0.42 + 0.13 * span[1]) * k
				beam.Width0, beam.Width1, beam.Segments, beam.CurveSize0, beam.CurveSize1 = width, width + 0.2 * k, 4, 0, 0
				beam.ZOffset = 0.08
				beam.Attachment0, beam.Attachment1 = a, b
				beam.Parent = core
				table.insert(self.flow, beam)
			end
		end
	end
	for _, c in { 0, 2, 4, 6, 8 } do
		local hem = core:FindFirstChild(`C{c}_6`, true)
		if hem then
			local drop = Instance.new("ParticleEmitter")
			drop.Name = "Drops"
			drop.Texture, drop.Rate = LOOK.Drop, 0
			drop.Color = ColorSequence.new(LOOK.Light, LOOK.Blue)
			drop.LightEmission, drop.LightInfluence, drop.Brightness = 0.5, 0.2, 1.5
			drop.Speed, drop.SpreadAngle, drop.Acceleration = NumberRange.new(1, 3.4), Vector2.new(180, 180), Vector3.new(0, -15, 0)
			drop.Lifetime, drop.Rotation = NumberRange.new(0.5, 1), NumberRange.new(0, 360)
			drop.Size = curve({ 0, 0 }, { 0.1, 0.17 * k, 0.07 * k }, { 1, 0.04 })
			drop.Parent = hem
			table.insert(self.drops, drop)
			local mist = Instance.new("ParticleEmitter")
			mist.Name = "Mist"
			mist.Texture, mist.Rate = LOOK.Mist, 0
			mist.Color = ColorSequence.new(LOOK.Light, LOOK.Blue)
			mist.LightEmission, mist.LightInfluence = 0.5, 0.2
			mist.Speed, mist.SpreadAngle, mist.Drag = NumberRange.new(0.5, 1.6), Vector2.new(180, 180), 1
			mist.Lifetime, mist.Rotation, mist.RotSpeed = NumberRange.new(0.6, 1.1), NumberRange.new(0, 360), NumberRange.new(-40, 40)
			mist.Size, mist.Transparency = curve({ 0, 0.5 * k }, { 1, 1.7 * k }), curve({ 0, 1 }, { 0.25, 0.8 }, { 1, 1 })
			mist.Parent = hem
			table.insert(self.mist, mist)
		end
	end
end

local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude
ray.RespectCanCollide = true

local function settle(self, body)
	for _, sheet in self.sheets do
		for i, p in sheet.rest do
			local at = body:PointToWorldSpace(p)
			sheet.pos[i], sheet.prev[i] = at, at
		end
	end
end

-- keeps a point outside a limb's box: cloth of the back goes behind it, cloth of the front before it
local function outOf(p, part, gap, back)
	local at = part.CFrame:PointToObjectSpace(p)
	local half = part.Size / 2
	if math.abs(at.X) < half.X + gap and math.abs(at.Y) < half.Y and at.Z > -half.Z - gap and at.Z < half.Z + gap then
		return part.CFrame:PointToWorldSpace(Vector3.new(at.X, at.Y, if back then half.Z + gap else -half.Z - gap))
	end
	return p
end

local function stepSheet(self, sheet, body, carried, wind, h)
	local k, t = self.scale, self.clock
	local pos, prev, rest, rows, cols, hold = sheet.pos, sheet.prev, sheet.rest, sheet.rows, sheet.cols, sheet.hold
	local pull = Vector3.new(0, -GRAVITY * k, 0) * h * h
	local out = (if sheet.back then -1 else 1) * body.LookVector
	for c = 0, cols - 1 do
		for r = 0, rows - 1 do
			local i = c * rows + r + 1
			local free = r / (rows - 1)
			local goal = body:PointToWorldSpace(rest[i])
			if r == 0 then
				pos[i], prev[i] = goal, goal
			else
				-- a slow wave runs down the cloth, like water
				local wave = math.sin(t * 2.1 - r * 1.05 + c * 0.8) * 0.13 + math.sin(t * 3.4 - r * 1.7 - c * 1.3) * 0.05
				goal += out * (wave * free * k)
				local p = pos[i] + carried
				local v = (p - prev[i] - carried) * 0.955
				prev[i] = p
				local gust = 0.75 + 0.25 * math.sin(t * 5 + c * 1.9 + r)
				p += v + pull + wind * (free * gust * h * h)
				pos[i] = p:Lerp(goal, hold[r + 1])
			end
		end
	end
	local floor = self.ground + 0.1 * k
	local gap = 0.13 * k
	local wide, deep = 1.06 * k, 0.60 * k
	for pass = 1, 3 do
		for c = 0, cols - 1 do
			for r = 1, rows - 1 do
				local i = c * rows + r + 1
				-- the thread it hangs on
				local d = pos[i] - pos[i - 1]
				local long = d.Magnitude
				if long > 1e-4 then
					local off = d * ((long - sheet.down[i]) / long)
					local lift = if r == 1 then 0 else 0.15
					pos[i] -= off * (1 - lift)
					pos[i - 1] += off * lift
				end
				-- the cloth does not bend sharply: it never rolls up in a fall
				if r > 1 then
					local b = pos[i] - pos[i - 2]
					local least = (sheet.down[i] + sheet.down[i - 1]) * 0.86
					local now = b.Magnitude
					if now < least and now > 1e-4 then
						pos[i] += b * ((least - now) / now * 0.55)
					end
				end
				-- its neighbour: never far apart, never all in one fold
				if c > 0 then
					local j = i - rows
					local e = pos[i] - pos[j]
					local apart, usual = e.Magnitude, sheet.across[i]
					local wanted = math.clamp(apart, usual * 0.62, usual * 1.1)
					if apart > 1e-4 and wanted ~= apart then
						local off = e * ((apart - wanted) / apart * 0.5)
						pos[i] -= off
						pos[j] += off
					end
				end
			end
		end
		if pass >= 2 then
			for c = 0, cols - 1 do
				local edge = sheet.back and (c < 2 or c > cols - 3)
				for r = 1, rows - 1 do
					local i = c * rows + r + 1
					local p = pos[i]
					local at = body:PointToObjectSpace(p)
					if at.Y > -1.35 * k then
						local e = (at.X / wide) ^ 2 + (at.Z / deep) ^ 2
						if e < 1 then
							if sheet.back then
								at = Vector3.new(at.X, at.Y, deep * math.sqrt(math.max(0, 1 - (at.X / wide) ^ 2)))
							else
								at = Vector3.new(at.X, at.Y, -deep)
							end
							p = body:PointToWorldSpace(at)
						end
					end
					if r >= 2 then
						for _, limb in self.limbs do
							p = outOf(p, limb, gap, sheet.back)
						end
					end
					if edge and r <= 4 then
						for _, arm in self.arms do
							p = outOf(p, arm, gap, true)
						end
					end
					if p.Y < floor then
						p = Vector3.new(p.X, floor, p.Z)
						prev[i] = prev[i]:Lerp(p, 0.3) -- it drags over the ground
					end
					pos[i] = p
				end
			end
		end
	end
end

-- seated: what the cloth lies on is the saddle
local function groundUnder(self, root, humanoid)
	if humanoid and humanoid.SeatPart then
		return self.torso.Position.Y - 1.5 * self.scale
	end
	ray.FilterDescendantsInstances = { self.character }
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -9, 0), ray)
	return if hit then hit.Position.Y else -1e5
end

-- dt: since the last one. near: with its drops and streams
function Rig:update(dt, near)
	local torso = self.torso
	if not torso.Parent or not self.model.Parent then
		return false
	end
	local root = self.character:FindFirstChild("HumanoidRootPart") or torso
	local body = torso.CFrame * self.offset
	self.velocity = self.velocity:Lerp(root.AssemblyLinearVelocity, math.min(1, dt * 9))
	local moved = if self.last then body.Position - self.last else Vector3.zero
	if not self.last or moved.Magnitude > 14 then -- it has just been put on, or the wearer was teleported
		settle(self, body)
		moved = Vector3.zero
	end
	self.last = body.Position
	self.groundAt -= dt
	if self.groundAt <= 0 then
		self.groundAt = 0.12
		self.ground = groundUnder(self, root, self.character:FindFirstChildOfClass("Humanoid"))
	end
	-- the air: what the body runs through, and the weather
	local storm = workspace:GetAttribute("Weather") == "Sandstorm"
	local v = self.velocity
	local against = Vector3.new(-v.X, 0, -v.Z) * 0.95
	if against.Magnitude > 34 then
		against = against.Unit * 34
	end
	-- a fall fills it from below and blows it out behind
	local fall = math.clamp(-v.Y, -30, 60)
	against += Vector3.new(0, fall * (if fall > 0 then 0.58 else 0.9), 0) - body.LookVector * math.max(0, fall) * 0.34
	local breeze = Vector3.new(math.sin(self.clock * 0.5), 0, math.cos(self.clock * 0.37)) * (if storm then 17 else 2.2)
	local wind = (against + breeze) * self.scale
	self.rest = math.min(self.rest + dt, STEP * 3)
	local steps = math.floor(self.rest / STEP)
	if steps > 0 then
		self.rest -= steps * STEP
		local carried = moved * (0.72 / steps) -- most of the way it goes along with the body, the rest it trails
		for _ = 1, steps do
			self.clock += STEP
			for _, sheet in self.sheets do
				stepSheet(self, sheet, body, carried, wind, STEP)
			end
		end
	else
		for _, sheet in self.sheets do
			for i in sheet.pos do
				sheet.pos[i] += moved
				sheet.prev[i] += moved
			end
		end
	end
	-- the bones
	local inside = body:Inverse()
	for _, sheet in self.sheets do
		local flat = sheet.flat or {}
		sheet.flat = flat
		for i, p in sheet.pos do
			flat[i] = inside * p
		end
		for c = 0, sheet.cols - 1 do
			for r = 0, sheet.rows - 1 do
				local i = c * sheet.rows + r + 1
				local was = sheet.turn[i]
				if was == nil then
					local frame = frameAt(sheet.rest, c, r, sheet.cols, sheet.rows)
					was = if frame then frame:Inverse() else false
					sheet.turn[i] = was
				end
				local now = was and frameAt(flat, c, r, sheet.cols, sheet.rows)
				local turn = if now then now * was else CFrame.identity
				local b = sheet.bones[i]
				b.bone.Transform = b.back * (CFrame.new(flat[i]) * turn * b.turn)
			end
		end
	end
	-- the water: brighter in a slow pulse, more of it the faster the wearer goes
	local speed = self.velocity.Magnitude
	local pulse = 0.5 + 0.5 * math.sin(self.clock * 1.6)
	if self.looks.Water then
		self.looks.Water.EmissiveStrength = LOOK.Shine.Water * (0.82 + 0.36 * pulse)
	end
	if self.looks.Cape then
		self.looks.Cape.EmissiveStrength = LOOK.Shine.Cape * (0.85 + 0.3 * pulse)
	end
	local full = self.shown > 0.5 and near
	for _, beam in self.flow do
		beam.Enabled = full
	end
	for _, drop in self.drops do
		drop.Rate = if full then 3 + math.min(speed, 40) * 0.55 else 0
	end
	for _, mist in self.mist do
		mist.Rate = if full and speed > 12 then math.min(speed, 40) * 0.16 else 0
	end
	return true
end

-- 0 to 1: put away behind a jetpack or a tank, and in the wearer's own first-person view
function Rig:show(amount)
	if math.abs(amount - self.shown) < 0.004 then
		return
	end
	self.shown = amount
	for part in self.parts do
		part.LocalTransparencyModifier = 1 - amount
		part.CastShadow = amount > 0.5
	end
end

function Rig:destroy()
	self.model:Destroy()
end

return Rig
