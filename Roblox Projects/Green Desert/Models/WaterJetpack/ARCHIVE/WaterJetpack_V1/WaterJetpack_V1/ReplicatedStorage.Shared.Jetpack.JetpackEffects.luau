-- JetpackEffects: everything one worn jetpack looks and sounds like, on each screen: the two water jets, their mist, the
-- splashes where they land, the takeoff and landing bursts, the thin trail at speed, the refill stream, the tank's water,
-- the lights and the sounds. One set per jetpack, built when it is put on, switched on and off and reused while it
-- flies, and destroyed when it is taken off. It only shows; the server alone decides what is watered.
-- Textures are the game's own water set (RealWater, WaterFX).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(script.Parent.JetpackConfig)
local Real = require(ReplicatedStorage.Shared.Water.RealWater).TEX
local Toon = require(ReplicatedStorage.Shared.Water.WaterFX).Textures
local WaterQuality = require(ReplicatedStorage.WaterVFX.Modules.WaterEmitterConfig)

local rgb, rad, sin, cos, tau = Color3.fromRGB, math.rad, math.sin, math.cos, math.pi * 2
local JET = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(120, 206, 255)), ColorSequenceKeypoint.new(0.35, rgb(70, 156, 255)), ColorSequenceKeypoint.new(1, rgb(164, 212, 255)) })
local WHITE = ColorSequence.new(rgb(236, 250, 255), rgb(150, 214, 255))
local DROP = ColorSequence.new(rgb(196, 234, 255), rgb(120, 200, 255))
local CYAN = ColorSequence.new(rgb(196, 246, 255), rgb(70, 196, 232))
local SPEED, GRAVITY = 44, 34 -- of the water leaving a nozzle
local INHERIT = 0.6 -- how much of the player's speed the water keeps
local RING_OFF, RING_ON = rgb(12, 58, 104), rgb(70, 196, 255)
local LAMP_OK, LAMP_LOW, LAMP_DRY, LAMP_FILL = rgb(64, 240, 176), rgb(255, 150, 40), rgb(255, 56, 40), rgb(90, 214, 255)
local TANK, TANK_LIT = rgb(24, 122, 240), rgb(120, 206, 255)

local function seq(...)
	local list, points = { ... }, {}
	for i = 1, #list, 2 do
		table.insert(points, NumberSequenceKeypoint.new(list[i], list[i + 1]))
	end
	return NumberSequence.new(points)
end

local function make(class, props, parent)
	local inst = Instance.new(class)
	for key, value in props do
		inst[key] = value
	end
	inst.Parent = parent
	return inst
end

local function emitter(parent, props)
	local e = make("ParticleEmitter", { Enabled = false, Rate = 0, Color = JET, LightInfluence = 0.7, LightEmission = 0.3 }, nil)
	for key, value in props do
		e[key] = value
	end
	e.Parent = parent
	return e
end

local function pad(name, size, parent)
	return make("Part", { Name = name, Size = size, Transparency = 1, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false }, parent)
end

-- particles that lie flat on the ground or on water
local function flat(parent, props)
	props.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	props.EmissionDirection = Enum.NormalId.Top
	props.Speed = NumberRange.new(0.02)
	props.SpreadAngle = Vector2.zero
	return emitter(parent, props)
end

local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Include
ground.FilterDescendantsInstances = { workspace.Terrain, workspace:FindFirstChild("Map") }
ground.IgnoreWater = false
ground.RespectCanCollide = true
local function under(position, reach)
	return workspace:Raycast(position, Vector3.new(0, -(reach or 140), 0), ground)
end

local Effects = {}
Effects.__index = Effects

-- ---------- sounds ----------
local function sound(self, name, spec, looped)
	local s = make("Sound", {
		Name = name, SoundId = spec.id, Volume = if looped then 0 else spec.volume, Looped = looped, RollOffMode = Enum.RollOffMode.InverseTapered,
		RollOffMinDistance = Config.SoundRange[1], RollOffMaxDistance = Config.SoundRange[2], SoundGroup = SoundService:FindFirstChild("Effects"),
	}, self.handle)
	table.insert(self.made, s)
	if spec.spare then
		-- a clip that cannot be played (still in review) falls back to one from the game's own set
		task.delay(12, function()
			if s.Parent and s.TimeLength == 0 then
				s.SoundId = spec.spare
				if looped and s:GetAttribute("On") then
					s:Play()
				end
			end
		end)
	end
	return s
end

-- fades a loop to `level` (0 to 1 of its volume); a silent loop is stopped, not left running
local function level(s, spec, target, dt, rate)
	local want = spec.volume * target
	s.Volume += (want - s.Volume) * math.min(dt * rate, 1)
	local on = target > 0 or s.Volume > 0.01
	if on ~= (s:GetAttribute("On") == true) then
		s:SetAttribute("On", on)
		if on then
			s:Play()
		else
			s:Stop()
		end
	end
end

local function shot(s, vary)
	s.PlaybackSpeed = 1 + (math.random() - 0.5) * (vary or 0)
	s:Play()
end

-- ---------- building one jetpack's set ----------
-- pack: the worn model (its PackHandle, nozzles and tank); holder: where the pads on the ground go; torso: for the trail
function Effects.new(pack, holder)
	local self = setmetatable({ pack = pack, handle = pack.PackHandle, made = {}, jets = {}, look = 0, splashClock = 0, ringClock = 0, pull = 0, lit = -1 }, Effects)
	self.random = Random.new()
	self.folder = make("Folder", { Name = "JetpackFX" }, holder)

	for index, side in { "Left", "Right" } do
		local nozzle = pack["ThrusterNozzle_" .. side]
		local from, mistFrom = nozzle["WaterJetOrigin_" .. side], nozzle["WaterMistOrigin_" .. side]
		local landing = pad("JetLanding_" .. side, Vector3.new(1.6, 0.1, 1.6), self.folder)
		local j = { from = from, landing = landing, open = 0, clock = 0, ring = pack["ThrusterInnerRing_" .. side], lamp = pack["StatusLight_" .. side], phase = index * 1.7 }
		-- the beams curve with the water: their attachments' X axis runs along the flow
		j.top = make("Attachment", { Name = "JetTop", CFrame = from.CFrame * CFrame.Angles(0, 0, rad(-90)) }, nozzle)
		j.foot = make("Attachment", { Name = "JetFoot" }, landing)
		j.beams = {}
		-- the see-through blue body of the water, under the two flowing textures
		j.body = make("Beam", { Name = "WaterJetBody", Attachment0 = j.top, Attachment1 = j.foot, Width0 = 0.4, Width1 = 2, FaceCamera = true, Segments = 14, Color = ColorSequence.new(rgb(62, 142, 255), rgb(120, 186, 255)),
			LightEmission = 0, LightInfluence = 0.2, ZOffset = -0.1, Enabled = false }, nozzle)
		for k = 1, 2 do
			j.beams[k] = make("Beam", { Name = if k == 1 then "WaterJet" else "WaterJetCore", Attachment0 = j.top, Attachment1 = j.foot, Texture = if k == 1 then Real.Sheet else Real.Jet,
				TextureMode = Enum.TextureMode.Wrap, TextureLength = if k == 1 then 11 else 7, TextureSpeed = if k == 1 then 3.4 else 5, Width0 = 0.5, Width1 = 3, FaceCamera = true, Segments = 14,
				Color = if k == 1 then JET else WHITE, LightEmission = if k == 1 then 0.05 else 0.35, LightInfluence = 0.15, ZOffset = if k == 1 then 0 else 0.1, Enabled = false }, nozzle)
		end
		local down = { EmissionDirection = Enum.NormalId.Bottom, VelocityInheritance = INHERIT, Acceleration = Vector3.new(0, -GRAVITY, 0) }
		local function falling(parent, props)
			for key, value in down do
				if props[key] == nil then
					props[key] = value
				end
			end
			return emitter(parent, props)
		end
		j.drops = falling(from, { Name = "WaterDroplets", Texture = Toon.Droplet, Color = DROP, LightInfluence = 0.25, Squash = seq(0, -1.4, 1, -1.9), Orientation = Enum.ParticleOrientation.VelocityParallel,
			Speed = NumberRange.new(SPEED * 0.9, SPEED * 1.08), SpreadAngle = Vector2.new(8, 8), Size = seq(0, 0.26, 0.3, 0.42, 1, 0.56), Transparency = seq(0, 0.3, 0.12, 0.06, 0.7, 0.2, 1, 0.75) })
		j.spray = falling(from, { Name = "JetSpray", Texture = Real.Spray, Color = JET, LightInfluence = 0.25, Speed = NumberRange.new(SPEED * 0.82, SPEED), SpreadAngle = Vector2.new(6, 6), Size = seq(0, 0.6, 1, 4.2),
			Transparency = seq(0, 0.35, 0.5, 0.62, 1, 1), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120) })
		j.mist = falling(mistFrom, { Name = "JetMist", Texture = Real.Mist, Speed = NumberRange.new(9, 17), SpreadAngle = Vector2.new(15, 15), Drag = 0.9, Acceleration = Vector3.new(0, -7, 0),
			Lifetime = NumberRange.new(0.7, 1.15), Size = seq(0, 0.7, 1, 4.6), Transparency = seq(0, 0.78, 0.4, 0.86, 1, 1), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-25, 25) })
		-- where it lands
		j.flung = emitter(landing, { Name = "WaterImpactParticles", Texture = Toon.Droplet, Color = ColorSequence.new(rgb(255, 255, 255)), Squash = seq(0, -0.9, 1, -0.3), Orientation = Enum.ParticleOrientation.VelocityParallel,
			EmissionDirection = Enum.NormalId.Top, Speed = NumberRange.new(9, 19), SpreadAngle = Vector2.new(56, 56), Acceleration = Vector3.new(0, -52, 0),
			Lifetime = NumberRange.new(0.34, 0.66), Size = seq(0, 0.42, 1, 0.24), Transparency = seq(0, 0.1, 0.6, 0.3, 1, 1) })
		j.crown = emitter(landing, { Name = "GroundSplash", Texture = Real.Crown, EmissionDirection = Enum.NormalId.Top, Speed = NumberRange.new(1, 3),
			Lifetime = NumberRange.new(0.28, 0.46), Size = seq(0, 1.6, 1, 5), Transparency = seq(0, 0.2, 0.5, 0.45, 1, 1) })
		j.haze = emitter(landing, { Name = "GroundMist", Texture = Real.Mist, EmissionDirection = Enum.NormalId.Top, Speed = NumberRange.new(3, 8), SpreadAngle = Vector2.new(82, 82), Drag = 1.8,
			Lifetime = NumberRange.new(0.7, 1.2), Size = seq(0, 1.6, 1, 6), Transparency = seq(0, 0.72, 0.5, 0.84, 1, 1), Rotation = NumberRange.new(0, 360) })
		j.ripple = flat(landing, { Name = "GroundRipples", Texture = WaterQuality.Textures.RippleRing, Lifetime = NumberRange.new(0.45, 0.7), Size = seq(0, 0.6, 1, 5), Transparency = seq(0, 0.3, 1, 1), ZOffset = 0.3 })
		j.glint = emitter(landing, { Name = "WetGlint", Texture = Toon.Sparkle, EmissionDirection = Enum.NormalId.Top, Speed = NumberRange.new(1, 4), SpreadAngle = Vector2.new(80, 80),
			Lifetime = NumberRange.new(0.25, 0.5), Size = seq(0, 0, 0.4, 0.55, 1, 0), LightEmission = 0.8 })
		table.insert(self.jets, j)
		for _, inst in { j.top, j.body, j.beams[1], j.beams[2], j.drops, j.spray, j.mist } do
			table.insert(self.made, inst)
		end
	end

	-- the hover's rings and the bursts, under the player
	self.below = pad("BelowFX", Vector3.new(3, 0.1, 3), self.folder)
	self.hoverRing = flat(self.below, { Name = "HoverRings", Texture = Toon.Ring, Color = ColorSequence.new(rgb(214, 244, 255)), Lifetime = NumberRange.new(0.9, 1.1), LightEmission = 0.4,
		Size = seq(0, 4, 1, 17), Transparency = seq(0, 1, 0.15, 0.4, 1, 1), ZOffset = 0.25 })
	self.blast = emitter(self.below, { Name = "BurstDroplets", Texture = Toon.Droplet, Color = ColorSequence.new(rgb(255, 255, 255)), Squash = seq(0, -1, 1, -0.4), Orientation = Enum.ParticleOrientation.VelocityParallel,
		EmissionDirection = Enum.NormalId.Top, Speed = NumberRange.new(16, 34), SpreadAngle = Vector2.new(70, 70), Acceleration = Vector3.new(0, -58, 0), Lifetime = NumberRange.new(0.5, 0.95),
		Size = seq(0, 0.45, 1, 0.24), Transparency = seq(0, 0.05, 0.7, 0.3, 1, 1) })
	self.cloud = emitter(self.below, { Name = "BurstMist", Texture = Real.Mist, EmissionDirection = Enum.NormalId.Top, Speed = NumberRange.new(10, 22), SpreadAngle = Vector2.new(86, 86), Drag = 2.6,
		Lifetime = NumberRange.new(0.9, 1.6), Size = seq(0, 2, 1, 9), Transparency = seq(0, 0.55, 0.5, 0.8, 1, 1), Rotation = NumberRange.new(0, 360) })
	self.shock = flat(self.below, { Name = "BurstRing", Texture = Toon.Ring, Color = ColorSequence.new(rgb(232, 250, 255)), Lifetime = NumberRange.new(0.55), LightEmission = 0.5,
		Size = seq(0, 3, 1, 26), Transparency = seq(0, 0.15, 1, 1), ZOffset = 0.3 })

	-- the thin mist left behind at speed
	local back = make("Attachment", { Name = "TrailOrigin", Position = Vector3.new(0, -1.2, 0.9) }, self.handle)
	self.trail = emitter(back, { Name = "AirTrail", Texture = Real.Mist, Speed = NumberRange.new(0.5, 2), SpreadAngle = Vector2.new(180, 180), Lifetime = NumberRange.new(0.45, 0.85),
		Size = seq(0, 0.6, 1, 2.6), Transparency = seq(0, 0.78, 0.5, 0.88, 1, 1), Rotation = NumberRange.new(0, 360) })
	self.trailDrops = emitter(back, { Name = "AirTrailDrops", Texture = Toon.Bubble, Color = CYAN, Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -14, 0),
		Lifetime = NumberRange.new(0.4, 0.8), Size = seq(0, 0.16, 1, 0.05), Transparency = seq(0, 0.2, 1, 0.9) })
	table.insert(self.made, back)

	-- the refill: water winding up from the surface into the pack
	self.well = pad("RefillFX", Vector3.new(2.4, 0.1, 2.4), self.folder)
	self.wellFoot = make("Attachment", { Name = "RefillFoot", CFrame = CFrame.Angles(0, 0, rad(90)) }, self.well)
	self.inlet = make("Attachment", { Name = "RefillInlet", CFrame = CFrame.new(0, 0.95, 0.56) * CFrame.Angles(0, 0, rad(-90)) }, self.handle)
	table.insert(self.made, self.inlet)
	self.stream = {}
	for k = 1, 2 do
		self.stream[k] = make("Beam", { Name = "RefillStream", Attachment0 = self.wellFoot, Attachment1 = self.inlet, Texture = Real.Sheet, TextureMode = Enum.TextureMode.Wrap, TextureLength = 3 + k,
			TextureSpeed = 1 + k * 0.5, Width0 = if k == 1 then 1.5 else 0.7, Width1 = 0.34, FaceCamera = true, Segments = 16, Color = CYAN, LightEmission = 0.4, LightInfluence = 0.5, Enabled = false }, self.well)
	end
	self.rings = flat(self.well, { Name = "RefillRings", Texture = Toon.Ring, Color = CYAN, Lifetime = NumberRange.new(1, 1.2), LightEmission = 0.4, Size = seq(0, 6, 1, 0.8), Transparency = seq(0, 1, 0.3, 0.4, 0.85, 0.4, 1, 1), ZOffset = 0.2 })
	self.swirl = flat(self.well, { Name = "RefillSwirl", Texture = Toon.Swirl, Color = CYAN, Lifetime = NumberRange.new(0.8, 1), LightEmission = 0.35, Size = seq(0, 2.4, 1, 3.8), Transparency = seq(0, 1, 0.3, 0.3, 1, 1),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(200, 260), ZOffset = 0.25 })
	self.rise = emitter(self.well, { Name = "RefillDroplets", Texture = Toon.Droplet, Color = CYAN, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(20, 20), Speed = NumberRange.new(6, 11),
		Acceleration = Vector3.new(0, -16, 0), Lifetime = NumberRange.new(0.5, 0.8), Size = seq(0, 0.12, 0.3, 0.34, 1, 0.1), Transparency = seq(0, 0.3, 1, 0.8), LightEmission = 0.35 })
	self.glints = emitter(self.inlet, { Name = "TankGlints", Texture = Toon.Sparkle, Color = CYAN, Lifetime = NumberRange.new(0.3, 0.55), Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(180, 180),
		Size = seq(0, 0, 0.3, 0.6, 1, 0), LightEmission = 0.8 })

	local S = Config.Sounds
	self.sounds = {}
	for name, spec in S do
		self.sounds[name] = sound(self, name, spec, name == "Thrust" or name == "Wind" or name == "Refill")
	end

	-- the tank
	self.tank = {}
	for _, side in { "Left", "Right" } do
		local water = pack["TankWater_" .. side]
		table.insert(self.tank, { part = water, weld = water.Level, rest = water.Level.C0, size = water.Size })
	end
	self.surface = pack.TankWaterSurface
	self.surfaceRest = self.surface.Level.C0
	self.screen = pack.TankGaugeScreen
	return self
end

-- ---------- the tank's water ----------
function Effects:setLevel(share, slosh)
	share = math.clamp(share, 0, 1)
	local tilt = slosh or CFrame.identity
	if not self.surface:FindFirstChild("Level") then
		return -- the pack has come apart
	end
	if self.shown and math.abs(self.shown - share) < 0.002 and self.sloshed == tilt then
		return
	end
	self.shown, self.sloshed = share, tilt
	local dry = share <= 0.004
	local top
	for _, t in self.tank do
		local h = math.max(t.size.Y * share, 0.02)
		local down = (t.size.Y - h) / 2
		t.part.Size = Vector3.new(t.size.X, h, t.size.Z)
		t.weld.C0 = t.rest - Vector3.new(0, down, 0)
		t.part.Transparency = if dry then 1 else 0
		top = t.size.Y - h
	end
	self.surface.Level.C0 = (self.surfaceRest - Vector3.new(0, top, 0)) * tilt
	self.surface.Transparency = if dry then 1 else 0
end

-- ---------- moments ----------
function Effects:activate()
	shot(self.sounds.Activate, 0.06)
end

local function burst(self, size)
	local hit = under(self.handle.Position, 26)
	if not hit then
		return
	end
	self.below.CFrame = CFrame.new(hit.Position + Vector3.new(0, 0.2, 0))
	local q = self.quality or Config.Quality.MEDIUM
	self.shock:Emit(if size > 0.6 then 2 else 1)
	self.blast:Emit(math.floor(q.ground * 2.6 * size))
	if q.mist > 0 then
		self.cloud:Emit(math.floor(q.ground * 0.8 * size))
	end
end

function Effects:takeoff()
	shot(self.sounds.Takeoff, 0.06)
	if self.near then
		burst(self, 1)
	end
end

function Effects:land(quiet)
	if not quiet then
		shot(self.sounds.Landing, 0.08)
	end
	if self.near then
		burst(self, 0.45)
	end
end

function Effects:lowWater()
	self.sounds.LowWater:Play()
end

function Effects:empty()
	self.sounds.Empty:Play()
end

function Effects:refillDone()
	self.sounds.RefillDone:Play()
	self.glints:Emit(18)
	for _, t in self.tank do
		t.part.Color = TANK_LIT
		TweenService:Create(t.part, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Color = TANK }):Play()
	end
end

-- ---------- every frame ----------
-- s = { left, right (jet output, 0 off, 1 hover), velocity, near (inside EffectRange), distance, share (of the tank),
--       refilling, refillPoint, dry, mine }
function Effects:step(dt, now, s)
	self.near = s.near
	if now - self.look > 0.5 or not self.quality then
		self.look = now
		self.quality = Config.Quality[WaterQuality.quality()] or Config.Quality.MEDIUM
		self.thin = (if s.distance > 160 then 0.55 else 1) * Config.SprayParticleRate
	end
	local q, thin = self.quality, self.thin
	local speed = (s.velocity * Vector3.new(1, 0, 1)).Magnitude

	local strongest = 0
	for index, j in self.jets do
		local want = if index == 1 then s.left else s.right
		-- an empty tank only sputters
		if s.dry and want > 0 then
			want *= math.max(0, sin(now * 23 + j.phase) * 0.6 + sin(now * 9.1) * 0.5)
		end
		j.open += (want - j.open) * math.min(dt * (if want > j.open then 11 else 6), 1)
		if want == 0 and j.open < 0.02 then
			j.open = 0
		end
		local power = j.open * Config.SprayIntensity
		strongest = math.max(strongest, power)
		j.ring.Color = RING_OFF:Lerp(RING_ON, math.clamp(power * 0.85 + sin(now * 17 + j.phase) * 0.05 * power, 0, 1))
		local live = s.near and power > 0.04
		if live then
			j.live = true
			local at = j.from.WorldCFrame
			local start = at.Position
			local out = SPEED * (0.75 + 0.25 * math.min(power, 1.6))
			local flow = -at.UpVector * out
			local world = flow + s.velocity * INHERIT -- how a drop travels over the ground
			-- when does a drop reach the ground? (two passes: the ground there may be higher or lower)
			local floorY = j.floorY or (start.Y - 12)
			local fall, hit
			for _ = 1, 2 do
				local height = math.max(start.Y - floorY, 0.4)
				fall = math.min((world.Y + math.sqrt(world.Y * world.Y + 2 * GRAVITY * height)) / GRAVITY, 1.7)
				local over = start + Vector3.new(world.X, 0, world.Z) * fall
				hit = under(Vector3.new(over.X, start.Y + 1, over.Z), 90)
				floorY = if hit then hit.Position.Y else start.Y - 60
			end
			j.floorY = floorY
			-- the jet as seen from the player: the water already falling stays behind the moving nozzle
			local seen = flow - s.velocity * (1 - INHERIT)
			local reach = fall * math.clamp(power * 2.2, 0.12, 1)
			local finish = start + seen * reach - Vector3.new(0, GRAVITY * reach * reach / 2, 0)
			local finishFlow = (seen - Vector3.new(0, GRAVITY * reach, 0)).Unit
			local length = (finish - start).Magnitude
			local low = math.clamp(1 - (start.Y - floorY) / 46, 0.25, 1) -- a splash is stronger when hovering low
			if hit then
				j.landing.CFrame = CFrame.new(hit.Position + Vector3.new(0, 0.15, 0))
			end
			local side = finishFlow:Cross(Vector3.zAxis)
			side = if side.Magnitude < 0.05 then Vector3.yAxis else side.Unit
			j.foot.WorldCFrame = CFrame.fromMatrix(finish, finishFlow, side)
			for k, beam in j.beams do
				beam.Enabled = k <= q.beams
				beam.CurveSize0, beam.CurveSize1 = length * 0.33, length * 0.33
				local wobble = 1 + sin(now * 13 + j.phase + k) * 0.05
				beam.Width0 = (if k == 1 then 0.62 else 0.42) * (0.7 + 0.3 * math.min(power, 1.5)) * wobble
				beam.Width1 = (if k == 1 then 1.7 + length * 0.19 else 0.8 + length * 0.065) * wobble
			end
			j.body.Enabled = true
			j.body.CurveSize0, j.body.CurveSize1 = length * 0.33, length * 0.33
			j.body.Width0, j.body.Width1 = j.beams[1].Width0 * 0.8, j.beams[1].Width1 * 0.72
			local shade = math.clamp(power, 0, 1)
			if math.abs((j.shade or -1) - shade) > 0.04 then
				j.shade = shade
				j.beams[1].Transparency = seq(0, 1 - shade, 0.4, 1 - 0.92 * shade, 0.8, 1 - 0.68 * shade, 1, 1 - 0.2 * shade)
				j.body.Transparency = seq(0, 1 - 0.8 * shade, 0.3, 1 - 0.55 * shade, 0.75, 1 - 0.3 * shade, 1, 1)
				j.beams[2].Transparency = seq(0, 1 - shade, 0.45, 1 - 0.75 * shade, 1, 1 - 0.15 * shade)
			end
			if not j.fall or math.abs(j.fall - fall) > 0.02 then
				j.fall = fall
				j.drops.Lifetime = NumberRange.new(fall * 0.92, fall * 1.04)
				j.spray.Lifetime = NumberRange.new(fall * 0.88, fall * 1.08)
			end
			local rate = math.min(power, 1.7) * thin
			j.drops.Enabled, j.spray.Enabled, j.mist.Enabled = true, true, q.mist > 0
			j.drops.Rate, j.spray.Rate, j.mist.Rate = q.drops * rate, q.spray * rate, q.mist * rate
			-- the landing, once the first water is down
			j.running = (j.running or 0) + dt
			if hit and j.running > fall * 0.8 and power > 0.2 then
				j.clock += dt * q.ground * rate * low
				while j.clock > 1 do
					j.clock -= 1
					local a, r = self.random:NextNumber() * tau, math.sqrt(self.random:NextNumber()) * (1 + length * 0.085)
					j.landing.CFrame = CFrame.new(hit.Position + Vector3.new(cos(a) * r, 0.15, sin(a) * r))
					j.flung:Emit(3)
					local pick = self.random:NextNumber()
					if pick < 0.42 then
						j.crown:Emit(1)
					elseif pick < 0.62 and hit.Normal.Y > 0.9 then
						j.ripple:Emit(1)
					elseif pick < 0.8 and q.mist > 0 then
						j.haze:Emit(1)
					elseif pick < 0.95 then
						j.glint:Emit(1)
					end
				end
			end
		elseif j.live then
			j.live, j.shade, j.running, j.clock, j.floorY = false, nil, 0, 0, nil
			j.drops.Enabled, j.spray.Enabled, j.mist.Enabled = false, false, false
			j.body.Enabled, j.beams[1].Enabled, j.beams[2].Enabled = false, false, false
		end
	end

	-- rings spreading under a hover, and the splashing sound (throttled)
	if s.near and strongest > 0.4 and not s.dry then
		self.splashClock -= dt
		local hit = nil
		self.ringClock -= dt
		if speed < 9 and self.ringClock <= 0 then
			self.ringClock = 0.55
			hit = under(self.handle.Position, 26)
			if hit and hit.Normal.Y > 0.85 then
				self.below.CFrame = CFrame.new(hit.Position + Vector3.new(0, 0.2, 0))
				self.hoverRing:Emit(1)
			end
		end
		if self.splashClock <= 0 then
			self.splashClock = 0.7 + self.random:NextNumber() * 0.6
			if under(self.handle.Position, 30) then
				shot(self.sounds[if self.random:NextNumber() < 0.5 then "Impact1" else "Impact2"], 0.25)
			end
		end
	end

	-- the trail in the air
	local trailing = s.near and q.trail > 0 and strongest > 0.3 and speed > 18
	self.trail.Enabled, self.trailDrops.Enabled = trailing, trailing
	if trailing then
		local k = math.clamp((speed - 18) / 30, 0.2, 1) * thin
		self.trail.Rate, self.trailDrops.Rate = q.trail * k, q.trail * 1.4 * k
	end

	-- the refill stream
	self.pull = math.clamp(self.pull + (if s.refilling then dt * 4 else -dt * 5), 0, 1)
	local pulling = self.pull > 0.02 and s.near and s.refillPoint ~= nil
	if pulling then
		self.well.CFrame = CFrame.new(s.refillPoint + Vector3.new(0, 0.15, 0))
		local span = (self.inlet.WorldPosition - self.well.Position).Magnitude
		for k, beam in self.stream do
			beam.Enabled = true
			beam.CurveSize0, beam.CurveSize1 = span * 0.5 + sin(now * 3 + k) * 0.4, span * 0.45
			beam.Transparency = seq(0, 1, 0.1, 1 - 0.85 * self.pull, 0.8, 1 - 0.75 * self.pull, 1, 1 - 0.4 * self.pull)
		end
		self.rings.Rate, self.swirl.Rate, self.rise.Rate, self.glints.Rate = 2, 1.6, q.ground * 1.2, 5
	end
	if pulling ~= self.pulling or s.refilling ~= self.filling then
		self.pulling, self.filling = pulling, s.refilling
		for _, e in { self.rings, self.swirl, self.rise, self.glints } do
			e.Enabled = pulling and s.refilling
		end
		if not pulling then
			self.stream[1].Enabled, self.stream[2].Enabled = false, false
		end
	end

	-- the lights
	local lamp = LAMP_OK
	if s.refilling then
		lamp = LAMP_OK:Lerp(LAMP_FILL, 0.5 + 0.5 * sin(now * 7))
	elseif s.share <= 0.004 then
		lamp = if now % 0.4 < 0.2 then LAMP_DRY else rgb(70, 14, 10)
	elseif s.share <= Config.LowWaterThreshold then
		lamp = if now % 0.8 < 0.45 then LAMP_LOW else rgb(84, 44, 12)
	end
	for _, j in self.jets do
		j.lamp.Color = lamp
	end

	-- sounds
	local S, audible = Config.Sounds, s.distance < Config.SoundRange[2] * 1.1
	level(self.sounds.Thrust, S.Thrust, if audible then math.clamp(strongest * 0.72, 0, 1.15) else 0, dt, 9)
	self.sounds.Thrust.PlaybackSpeed = 0.88 + 0.14 * math.min(strongest, 1.6)
	local rush = math.clamp((s.velocity.Magnitude - 12) / 42, 0, 1)
	level(self.sounds.Wind, S.Wind, if audible and strongest > 0 then rush else 0, dt, 3)
	self.sounds.Wind.PlaybackSpeed = 0.85 + rush * 0.35
	level(self.sounds.Refill, S.Refill, if audible and s.refilling then 1 else 0, dt, 9)
	if s.refilling then
		self.sounds.Refill.PlaybackSpeed = 0.9 + s.share * 0.35 -- a filling tank rises in pitch
	end
end

function Effects:destroy()
	self.folder:Destroy()
	for _, inst in self.made do
		inst:Destroy()
	end
end

return Effects
