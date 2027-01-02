-- DroneEffects: everything a drone looks and sounds like beyond its body, on each screen: the eight-nozzle spray, the
-- splashes where it lands, the refill stream, rotor wash and the sounds. Each drone gets one set of emitters, beams and
-- sounds that is switched on and off and reused (nothing is created while it flies). It only shows what the server's
-- attributes say; it never decides what is watered. Textures are the game's own water set (RealWater, WaterFX).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(script.Parent.DroneConfig)
local Real = require(ReplicatedStorage.Shared.Water.RealWater).TEX
local Toon = require(ReplicatedStorage.Shared.Water.WaterFX).Textures
local WaterQuality = require(ReplicatedStorage.WaterVFX.Modules.WaterEmitterConfig)

local rgb = Color3.fromRGB
local rad, sin, cos, tau = math.rad, math.sin, math.cos, math.pi * 2
local WATER = ColorSequence.new(rgb(226, 243, 255), rgb(128, 192, 242))
local CYAN = ColorSequence.new(rgb(196, 246, 255), rgb(70, 196, 232))
local SPEED, GRAVITY = 26, 50 -- of the falling water
-- (2027-01-01, owner: "when it's low on water, it goes yellow, then red, just like the image shows") the tank, its
-- lamps and the glow of its nozzles: blue, yellow at 25% or less, red when it is empty (the colours of the guns, AbilityConfig)
local Ability = require(script.Parent.Parent:WaitForChild("ToolAbility"):WaitForChild("AbilityConfig"))
local WHITE = rgb(255, 255, 255)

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
	local e = make("ParticleEmitter", { Enabled = false, Rate = 0, Color = WATER, LightInfluence = 0.75, LightEmission = 0.25 }, nil)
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
local FLAT = { Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, Speed = NumberRange.new(0.02), SpreadAngle = Vector2.zero }
local function flat(parent, props)
	for key, value in FLAT do
		props[key] = value
	end
	return emitter(parent, props)
end

local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Include
ground.FilterDescendantsInstances = { workspace.Terrain }
ground.IgnoreWater = false
local function under(position)
	return workspace:Raycast(position, Vector3.new(0, -260, 0), ground)
end

local Effects = {}
Effects.__index = Effects

-- ---------- sounds ----------
local function sound(parent, name, spec, looped)
	local s = make("Sound", {
		Name = name, SoundId = spec.id, Volume = if looped then 0 else spec.volume, Looped = looped, RollOffMode = Enum.RollOffMode.InverseTapered,
		RollOffMinDistance = Config.SoundRange[1], RollOffMaxDistance = Config.SoundRange[2], SoundGroup = SoundService:FindFirstChild("Effects"),
	}, parent)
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
	s.Volume += (want - s.Volume) * math.min(dt * (rate or 5), 1)
	local on = target > 0 or s.Volume > 0.01
	if on ~= (s:GetAttribute("On") == true) then
		s:SetAttribute("On", on)
		if on then
			s.TimePosition = 0
			s:Play()
		else
			s:Stop()
		end
	end
end

-- ---------- building one drone's set ----------
function Effects.new(body, holder)
	local self = setmetatable({}, Effects)
	local root = body.PrimaryPart
	self.body, self.root, self.holder = body, root, holder
	self.flow, self.pull, self.groundClock, self.splashClock, self.look = 0, 0, 0, 0, 0
	self.random = Random.new()

	-- the spray: per nozzle a core (beam), streaks, spray clumps and mist
	self.nozzles = {}
	for i = 1, Config.NozzleCount do
		local at = root:FindFirstChild(string.format("SprayOrigin_%02d", i))
		if at then
			local vary = 0.92 + self.random:NextNumber() * 0.16 -- no two nozzles look the same
			local low = make("Attachment", { Name = string.format("SprayLanding_%02d", i) }, root)
			local n = { at = at, low = low, order = i, vary = vary }
			n.beam = make("Beam", {
				Name = string.format("SprayCone_%02d", i), Attachment0 = at, Attachment1 = low, Texture = Real.Sheet, TextureMode = Enum.TextureMode.Wrap,
				TextureLength = 9, TextureSpeed = 2.9 * vary, Width0 = 0.3, Width1 = 5 * vary, FaceCamera = true, Segments = 8, Color = WATER,
				LightEmission = 0.25, LightInfluence = 0.8, Enabled = false,
			}, at)
			n.streaks = emitter(at, {
				-- (a round drop stretched along its fall: the Streak texture lies across the fall at this size)
				Name = "WaterDroplets", Texture = Toon.Droplet, Color = ColorSequence.new(rgb(255, 255, 255)), Squash = seq(0, -1.3, 1, -1.8), Orientation = Enum.ParticleOrientation.VelocityParallel, EmissionDirection = Enum.NormalId.Bottom,
				Speed = NumberRange.new(SPEED * 0.85 * vary, SPEED * 1.1 * vary), SpreadAngle = Vector2.new(17, 21), Acceleration = Vector3.new(0, -GRAVITY, 0),
				Size = seq(0, 0.2, 0.25, 0.3, 1, 0.42), Transparency = seq(0, 0.25, 0.15, 0.08, 0.7, 0.25, 1, 0.7),
			})
			n.spray = emitter(at, {
				Name = "SprayFine", Texture = Real.Spray, EmissionDirection = Enum.NormalId.Bottom, Speed = NumberRange.new(SPEED * 0.75, SPEED * 0.95),
				SpreadAngle = Vector2.new(15, 19), Acceleration = Vector3.new(0, -GRAVITY, 0), Size = seq(0, 0.5, 1, 3.4 * vary),
				Transparency = seq(0, 0.6, 0.5, 0.76, 1, 1), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90),
			})
			n.mist = emitter(at, {
				Name = string.format("SprayMist_%02d", i), Texture = Real.Mist, EmissionDirection = Enum.NormalId.Bottom, Speed = NumberRange.new(10, 15),
				SpreadAngle = Vector2.new(20, 24), Drag = 0.8, Acceleration = Vector3.new(0, -6, 0), Lifetime = NumberRange.new(1, 1.5),
				Size = seq(0, 1, 1, 6.5), Transparency = seq(0, 0.82, 0.5, 0.88, 1, 1), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-20, 20),
			})
			table.insert(self.nozzles, n)
		end
	end

	-- where it lands: one small pad hops between random spots on the real ground and emits a little at each
	self.landing = pad("GroundFX", Vector3.new(1.4, 0.1, 1.4), holder)
	self.crown = emitter(self.landing, { Name = "GroundSplash", Texture = Real.Crown, EmissionDirection = Enum.NormalId.Top, Speed = NumberRange.new(0.5, 1.6),
		Lifetime = NumberRange.new(0.25, 0.4), Size = seq(0, 0.7, 1, 1.8), Transparency = seq(0, 0.25, 0.5, 0.45, 1, 1) })
	self.flung = emitter(self.landing, { Name = "WaterImpactParticles", Texture = Toon.Droplet, Color = ColorSequence.new(rgb(255, 255, 255)), Squash = seq(0, -0.9, 1, -0.3), Orientation = Enum.ParticleOrientation.VelocityParallel,
		EmissionDirection = Enum.NormalId.Top, Speed = NumberRange.new(5, 11), SpreadAngle = Vector2.new(52, 52), Acceleration = Vector3.new(0, -GRAVITY, 0),
		Lifetime = NumberRange.new(0.28, 0.46), Size = seq(0, 0.2, 1, 0.26), Transparency = seq(0, 0.2, 0.5, 0.35, 1, 1) })
	self.haze = emitter(self.landing, { Name = "GroundMist", Texture = Real.Mist, EmissionDirection = Enum.NormalId.Top, Speed = NumberRange.new(0.6, 2.2),
		SpreadAngle = Vector2.new(70, 70), Drag = 1.6, Lifetime = NumberRange.new(0.9, 1.5), Size = seq(0, 1.6, 1, 5), Transparency = seq(0, 0.84, 0.5, 0.89, 1, 1),
		Rotation = NumberRange.new(0, 360) })
	self.ripple = flat(self.landing, { Name = "SmallGroundRipples", Texture = WaterQuality.Textures.RippleRing, Lifetime = NumberRange.new(0.45, 0.7),
		Size = seq(0, 0.3, 1, 2.6), Transparency = seq(0, 0.35, 1, 1), ZOffset = 0.3 })
	self.splashes = { sound(self.landing, "GroundSplash1", Config.Sounds.Splash1), sound(self.landing, "GroundSplash2", Config.Sounds.Splash2) }

	-- rotor wash: dust off dry sand, rings on water
	self.wash = pad("RotorWash", Vector3.new(11, 0.1, 9), holder)
	self.dust = emitter(self.wash, { Name = "DustSwirl", Texture = Real.Mist, Color = ColorSequence.new(rgb(224, 190, 138)), LightEmission = 0, LightInfluence = 1,
		EmissionDirection = Enum.NormalId.Top, Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(86, 86), Drag = 1.4, Lifetime = NumberRange.new(0.9, 1.6),
		Size = seq(0, 1.2, 1, 5.5), Transparency = seq(0, 1, 0.2, 0.86, 1, 1), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40) })
	self.washRing = flat(self.wash, { Name = "WashRings", Texture = Toon.Ring, Color = ColorSequence.new(rgb(224, 246, 255)), Lifetime = NumberRange.new(1, 1.5),
		Size = seq(0, 3, 1, 15), Transparency = seq(0, 0.6, 1, 1), ZOffset = 0.2 })

	-- the refill: ribbons of water winding up from the surface into the tank, drops, and rings drawn inward
	self.well = pad("RefillFX", Vector3.new(4.5, 0.1, 4.5), holder)
	self.rise = emitter(self.well, { Name = "RefillDroplets", Texture = Toon.Droplet, Color = CYAN, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(5, 5),
		Speed = NumberRange.new(6, 9), Acceleration = Vector3.new(0, 3, 0), Size = seq(0, 0.1, 0.3, 0.42, 1, 0.12), Transparency = seq(0, 0.5, 0.2, 0.05, 0.8, 0.2, 1, 1),
		Rotation = NumberRange.new(-20, 20), LightEmission = 0.35 })
	self.float = emitter(self.well, { Name = "RefillFloating", Texture = Toon.Bubble, Color = CYAN, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(24, 24),
		Speed = NumberRange.new(1.5, 4), Lifetime = NumberRange.new(1, 1.7), Size = seq(0, 0.05, 0.4, 0.28, 1, 0), Transparency = seq(0, 0.2, 1, 0.8), LightEmission = 0.35 })
	self.rings = flat(self.well, { Name = "RefillRings", Texture = Toon.Ring, Color = CYAN, Lifetime = NumberRange.new(1.3, 1.5), LightEmission = 0.4,
		Size = seq(0, 9, 1, 1.2), Transparency = seq(0, 1, 0.3, 0.45, 0.85, 0.4, 1, 1), ZOffset = 0.2 })
	self.swirl = flat(self.well, { Name = "RefillSwirl", Texture = Toon.Swirl, Color = CYAN, Lifetime = NumberRange.new(0.9, 1.1), LightEmission = 0.35,
		Size = seq(0, 4.5, 1, 6.5), Transparency = seq(0, 1, 0.3, 0.35, 1, 1), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(200, 260), ZOffset = 0.25 })
	-- the column itself: two crossing sheets of water pulled up from the surface, wide at the bottom
	self.foot = make("Attachment", { Name = "RefillFoot" }, self.well)
	self.column = {}
	for k = 1, 2 do
		self.column[k] = make("Beam", { Name = "RefillColumn", Attachment0 = self.foot, Attachment1 = root:FindFirstChild("RefillEffectOrigin"), Texture = Real.Sheet,
			TextureMode = Enum.TextureMode.Wrap, TextureLength = 5 + k * 2, TextureSpeed = 1 + k * 0.45, Width0 = if k == 1 then 3.4 else 1.5, Width1 = 0.55, FaceCamera = true,
			Segments = 8, Color = CYAN, LightEmission = 0.35, LightInfluence = 0.5, Enabled = false }, self.well)
	end
	self.ribbons = {}
	for k = 1, 4 do
		local a = make("Attachment", {}, self.well)
		local b = make("Attachment", {}, self.well)
		local trail = make("Trail", { Name = "RefillStream", Attachment0 = a, Attachment1 = b, Texture = Toon.Ribbon, TextureMode = Enum.TextureMode.Stretch, Lifetime = 0.42,
			MinLength = 0.05, FaceCamera = true, LightEmission = 0.35, LightInfluence = 0.4, Color = CYAN, Transparency = seq(0, 0.05, 0.6, 0.25, 1, 1),
			WidthScale = seq(0, 0.5, 0.2, 1, 1, 0.1), Enabled = false }, self.well)
		self.ribbons[k] = { a = a, b = b, trail = trail, u = 0 }
	end

	local tank = root:FindFirstChild("RefillEffectOrigin")
	self.tankGlints = emitter(tank, { Name = "TankGlints", Texture = Toon.Sparkle, Color = CYAN, Lifetime = NumberRange.new(0.35, 0.6), Speed = NumberRange.new(3, 8),
		SpreadAngle = Vector2.new(180, 180), Size = seq(0, 0, 0.3, 0.7, 1, 0), LightEmission = 0.8 })
	self.pulse = flat(tank, { Name = "RefillCompletePulse", Texture = Toon.Ring, Color = CYAN, Lifetime = NumberRange.new(0.6), LightEmission = 0.6,
		Size = seq(0, 2, 1, 17), Transparency = seq(0, 0.1, 1, 1) })
	self.light = make("PointLight", { Name = "RefillLight", Color = rgb(110, 220, 250), Range = 13, Brightness = 0, Shadows = false, Enabled = false }, root)

	-- sounds
	local S = Config.Sounds
	self.fly = sound(root, "RotorFly", S.RotorFly, true)
	self.hum = sound(root, "RotorHover", S.RotorHover, true)
	self.hiss = sound(root, "Spray", S.Spray, true)
	self.draw = sound(root, "Refill", S.Refill, true)
	self.chime = sound(root, "RefillComplete", Config.RefillCompletionChime)
	self.beep = sound(root, "StatusBeep", S.Beep)

	self.volume, self.surface, self.base, self.glass = body.TankWaterVolume, body.TankWaterSurface, body.TankWaterBase, body.WaterTank
	self.scale = body:GetAttribute("StudsPerMetre")
	self.clear = self.glass.Transparency
	self.lamps = {}
	for _, d in body:GetChildren() do
		if d.Name:find("^IndicatorLight") or d.Name:find("^NozzleGlow") or d.Name == "DroneGlow" then
			table.insert(self.lamps, d)
		end
	end
	self.glow = make("PointLight", { Name = "StateLight", Range = 15, Brightness = 1.1, Shadows = false }, self.glass)
	self:paint("Ready", true)
	return self
end

-- ---------- the tank's water ----------
local LYING = CFrame.Angles(0, 0, rad(90))
-- every light of the drone in the colour of what is left
function Effects:paint(name, at_once)
	if self.state == name then
		return
	end
	self.state = name
	local colors = Ability.States[name]
	self.tankColor, self.lampColor = colors.water:Lerp(colors.glow, 0.3), colors.glow
	local seconds = if at_once then 0 else 0.45
	local function to(part, goal)
		TweenService:Create(part, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
	end
	for _, lamp in self.lamps do
		to(lamp, { Color = colors.glow })
	end
	for _, part in { self.volume, self.base } do
		to(part, { Color = self.tankColor })
	end
	to(self.surface, { Color = colors.web })
	to(self.glass, { Color = colors.glass, Transparency = if name == "Out" then 0.45 else self.clear })
	to(self.glow, { Color = colors.glow })
end
function Effects:setLevel(share)
	share = math.clamp(share, 0, 1)
	if self.shown and math.abs(self.shown - share) < 0.002 then
		return
	end
	self.shown = share
	self:paint(Ability.stateOf(if share <= 0.005 then 0 else share))
	local full = 0.335 * self.scale
	local h = math.max(full * share, 0.02)
	local bottom = -0.505 * self.scale
	self.volume.Size = Vector3.new(h, self.volume.Size.Y, self.volume.Size.Z)
	self.volume.Mount.C0 = CFrame.new(0, bottom + h / 2, 0) * LYING
	self.surface.Mount.C0 = CFrame.new(0, bottom + h + 0.01, 0) * LYING
	local dry = share <= 0.005
	self.volume.Transparency = if dry then 1 else 0
	self.surface.Transparency = if dry then 1 else 0
	self.base.Transparency = if dry then 1 else 0
end

function Effects:refillDone()
	self.chime:Play()
	self.pulse:Emit(1)
	self.tankGlints:Emit(16)
	for _, lamp in self.lamps do
		lamp.Color = WHITE
		TweenService:Create(lamp, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Color = self.lampColor }):Play()
	end
end

function Effects:status()
	self.beep:Play()
end

-- ---------- every frame ----------
-- s = { spraying, refilling, refillPoint, speed, near (inside EffectRange), distance }
function Effects:step(dt, now, s)
	local reduced = WaterQuality.quality() == "LOW"
	if now - self.look > 0.5 then
		-- a slow look at the quality level and at the ground below
		self.look = now
		self.quality = Config.Quality[WaterQuality.quality()] or Config.Quality.MEDIUM
		self.thin = if s.distance > 220 then 0.55 else 1
		self.below = under(self.root.Position)
	end
	local q = self.quality
	local below = self.below

	-- the spray opens and closes over a moment
	local wasOn = self.flow > 0.02
	self.flow = math.clamp(self.flow + (if s.spraying then dt * 3.2 else -dt * 4), 0, 1)
	local on = self.flow > 0.02 and s.near and below ~= nil
	if on then
		local floorY = below.Position.Y
		for index, n in self.nozzles do
			local used = q.nozzles >= 8 or index % 2 == 1
			-- nozzles open one after the other, from the middle outward
			local wait = (math.abs(n.order - 4.5) - 0.5) * 0.16
			local open = if s.spraying then math.clamp((self.flow - wait) / 0.5, 0, 1) else self.flow
			local from = n.at.WorldPosition
			local height = math.max(from.Y - floorY, 1)
			local fall = (-SPEED + math.sqrt(SPEED * SPEED + 2 * GRAVITY * height)) / GRAVITY
			if not n.fall or math.abs(n.fall - fall) > 0.02 then
				n.fall = fall
				n.streaks.Lifetime = NumberRange.new(fall * 0.94, fall * 1.04)
				n.spray.Lifetime = NumberRange.new(fall * 0.9, fall * 1.1)
			end
			local live = used and open > 0.15
			n.streaks.Enabled, n.spray.Enabled, n.mist.Enabled = live and s.spraying, live and s.spraying, live and s.spraying and q.mist > 0
			n.streaks.Rate = q.streaks * open * self.thin
			n.spray.Rate = q.spray * open * self.thin
			n.mist.Rate = q.mist * open
			local showBeam = q.beams and used and open > 0.05
			n.beam.Enabled = showBeam
			if showBeam then
				local reach = height * (if s.spraying then math.min(open * 1.3, 1) else 1)
				local down = -n.at.WorldCFrame.UpVector
				n.low.WorldPosition = from + down * (reach / math.max(-down.Y, 0.4))
				if math.abs((n.shown or -1) - open) > 0.04 then
					n.shown = open
					n.beam.Transparency = seq(0, 1 - 0.9 * open, 0.3, 1 - 0.7 * open, 0.75, 1 - 0.42 * open, 1, 1)
				end
			end
		end
		-- contact, on the real shape of the ground
		if self.flow > 0.75 and s.spraying then
			self.groundClock += dt * q.ground * self.thin
			while self.groundClock > 1 do
				self.groundClock -= 1
				local a, r = self.random:NextNumber() * tau, math.sqrt(self.random:NextNumber())
				local spot = self.root.CFrame * CFrame.new(cos(a) * r * 14, 0, sin(a) * r * 9.5)
				local hit = under(Vector3.new(spot.X, floorY + 12, spot.Z))
				if hit then
					self.landing.CFrame = CFrame.new(hit.Position + Vector3.new(0, 0.12, 0))
					self.flung:Emit(3)
					if self.random:NextNumber() < 0.6 then
						self.crown:Emit(1)
					end
					if hit.Normal.Y > 0.93 and self.random:NextNumber() < 0.45 then
						self.ripple:Emit(1)
					end
					if not reduced and self.random:NextNumber() < 0.3 then
						self.haze:Emit(1)
					end
				end
			end
			self.splashClock -= dt
			if self.splashClock <= 0 then
				self.splashClock = 0.55 + self.random:NextNumber() * 0.6
				local clip = self.splashes[self.random:NextInteger(1, 2)]
				clip.PlaybackSpeed = 0.88 + self.random:NextNumber() * 0.24
				clip:Play()
			end
		end
	elseif wasOn or self.sprayLive then
		for _, n in self.nozzles do
			n.streaks.Enabled, n.spray.Enabled, n.mist.Enabled, n.beam.Enabled, n.shown = false, false, false, false, nil
		end
	end
	self.sprayLive = on

	-- the refill stream
	self.pull = math.clamp(self.pull + (if s.refilling then dt * 2.5 else -dt * 5), 0, 1)
	local pulling = self.pull > 0.02 and s.near and s.refillPoint ~= nil
	if pulling then
		self.well.CFrame = CFrame.new(s.refillPoint + Vector3.new(0, 0.15, 0))
		local top = self.root.RefillEffectOrigin.WorldPosition
		local base = s.refillPoint
		local height = math.max(top.Y - base.Y, 1)
		local life = height / 8.6
		self.rise.Lifetime = NumberRange.new(life * 0.8, life)
		self.rise.Rate = q.ground * 2.2
		self.float.Rate = q.ground * 0.5
		self.rings.Rate, self.swirl.Rate = 1.7, 1.3
		for _, e in { self.rise, self.float, self.rings, self.swirl } do
			e.Enabled = s.refilling
		end
		for k, ribbon in self.ribbons do
			local used = k <= q.trails and s.refilling
			if used then
				local u = (now * 0.95 + k / q.trails) % 1
				if u < ribbon.u then
					ribbon.trail.Enabled = false -- back at the water: start a fresh ribbon
					ribbon.trail:Clear()
				else
					ribbon.trail.Enabled = true
				end
				ribbon.u = u
				local r = 0.3 + 2.9 * (1 - u) ^ 1.7
				local a = now * 4.4 + k * tau / q.trails
				local at = base:Lerp(Vector3.new(top.X, base.Y, top.Z), u) + Vector3.new(cos(a) * r, 0.1 + height * (0.45 * u + 0.55 * u * u), sin(a) * r)
				local wide = Vector3.new(cos(a), 0.6, sin(a)) * 0.36 -- across the way it travels, or the ribbon would be edge-on
				ribbon.a.WorldPosition = at + wide
				ribbon.b.WorldPosition = at - wide
			else
				ribbon.trail.Enabled = false
				ribbon.u = 0
			end
		end
		for k, beam in self.column do
			beam.Enabled = true
			if math.abs((self.columnShown or -1) - self.pull) > 0.04 or self.pull == 1 and self.columnShown ~= 1 then
				beam.Transparency = seq(0, 1, 0.12, 1 - 0.55 * self.pull, 0.6, 1 - 0.8 * self.pull, 1, 1 - 0.7 * self.pull)
				if k == 2 then
					self.columnShown = self.pull
				end
			end
		end
		local beat = self.pull * (0.62 + 0.38 * sin(now * 5))
		self.volume.Color = self.tankColor:Lerp(self.lampColor, beat * 0.8)
		self.base.Color = self.volume.Color
		self.light.Enabled = true
		self.light.Brightness = beat * 0.9
	elseif self.refillLive then
		for _, e in { self.rise, self.float, self.rings, self.swirl } do
			e.Enabled = false
		end
		for _, ribbon in self.ribbons do
			ribbon.trail.Enabled = false
			ribbon.u = 0
		end
		for _, beam in self.column do
			beam.Enabled = false
		end
		self.columnShown = nil
		self.light.Enabled = false
		self.volume.Color, self.base.Color = self.tankColor, self.tankColor
	end
	self.refillLive = pulling

	-- rotor wash, only close to the surface
	local height = if below then self.root.Position.Y - below.Position.Y else math.huge
	local close = s.near and height < 28
	if close then
		self.wash.CFrame = CFrame.new(self.root.Position.X, below.Position.Y + 0.25, self.root.Position.Z)
		local strength = 1 - height / 28
		local wet = below.Material == Enum.Material.Water
		self.dust.Enabled = below.Material == Enum.Material.Sand and not on and not reduced
		self.dust.Rate = 16 * strength
		self.washRing.Enabled = wet and height < 22
		self.washRing.Rate = 1.6
	elseif self.washLive then
		self.dust.Enabled, self.washRing.Enabled = false, false
	end
	self.washLive = close

	-- sounds
	local S = Config.Sounds
	local audible = s.distance < Config.SoundRange[2] * 1.1
	local pace = math.clamp(s.speed / (Config.FlightSpeed * 0.6), 0, 1)
	level(self.fly, S.RotorFly, if audible then pace else 0, dt, 2.5)
	level(self.hum, S.RotorHover, if audible then 1 - pace * 0.8 else 0, dt, 2.5)
	self.fly.PlaybackSpeed = 0.94 + 0.1 * pace
	level(self.hiss, S.Spray, if audible and s.spraying then 1 else 0, dt, 7)
	level(self.draw, S.Refill, if audible and s.refilling then 1 else 0, dt, 8)
end

function Effects:destroy()
	self.landing:Destroy()
	self.wash:Destroy()
	self.well:Destroy()
end

return Effects
