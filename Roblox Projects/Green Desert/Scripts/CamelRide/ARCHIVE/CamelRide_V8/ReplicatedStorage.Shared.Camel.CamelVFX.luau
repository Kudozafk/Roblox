-- CamelVFX: the water camel's effects on this screen, one function each, all pooled on the camel and each with its own
-- switch in CamelConfig.Effects (2026-12-28: WaterJet is one unbroken stream while the button is held): DrinkSplash, WaterIntake, ReservoirCharge, MouthCharge, WaterJet, GroundSplash,
-- RestoreGrowth, ChargedIdle (and FootDust). `state` is the camel's record from Features.CamelAnimator, which keeps
-- state.mouth, state.reservoir (world points), state.level (0-1) and state.model up to date every frame.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(script.Parent.CamelConfig)
local RealWater = require(ReplicatedStorage.Shared.Water:WaitForChild("RealWater"))
local VFXModules = ReplicatedStorage:WaitForChild("WaterVFX"):WaitForChild("Modules")
local Emitter = require(VFXModules:WaitForChild("WaterEmitterConfig"))
local Impact = require(VFXModules:WaitForChild("WaterImpactController"))

local CamelVFX = {}
local On, C, TEX = Config.Effects, Config.Colors, RealWater.TEX
local RIPPLE = Emitter.Textures.RippleRing
local G = 60 -- gravity of the game's water, studs/s2
local rgb, NS, NR = Color3.fromRGB, NumberSequence.new, NumberRange.new
local BLUE = ColorSequence.new(rgb(165, 215, 255), rgb(45, 145, 240))

local function keys(...)
	local t = {}
	local a = { ... }
	for i = 1, #a, 2 do
		table.insert(t, NumberSequenceKeypoint.new(a[i], a[i + 1]))
	end
	return NumberSequence.new(t)
end
local function amount(n)
	local _, q = Emitter.quality()
	return math.max(1, math.floor(n * q.droplets * Config.EFFECT_INTENSITY + 0.5))
end
local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	e.Color = BLUE
	e.LightInfluence = 0.5
	e.LightEmission = 0.35
	for k, v in props do
		e[k] = v
	end
	e.Parent = parent
	return e
end
local function point(part, name)
	local a = Instance.new("Attachment")
	a.Name = name
	a.Parent = part
	return a
end

-- ---------- set up once per camel ----------
function CamelVFX.attach(state)
	local model = state.model
	local holder = Instance.new("Part")
	holder.Name = "CamelFX"
	holder.Size = Vector3.one * 0.2
	holder.Transparency = 1
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanTouch = false
	holder.CanQuery = false
	holder.CastShadow = false
	holder.CFrame = state.base
	holder.Parent = workspace:FindFirstChild("RealWater") or workspace
	local fx = { holder = holder, pulses = {}, throat = {}, jets = {}, fill = 0, boost = 0 }
	state.fx = fx
	fx.mouth = point(holder, "MouthWaterPoint")
	fx.reservoir = point(holder, "ReservoirGlowPoint")
	fx.ground = point(holder, "GroundImpactPoint")
	fx.water = point(holder, "DrinkPoint")
	fx.foot = point(holder, "FootPoint")
	for i = 1, 5 do
		fx.throat[i] = model:FindFirstChild("Camel_ThroatGlow" .. i)
	end
	fx.glowPart, fx.waterPart = model:FindFirstChild("Camel_Glow"), model:FindFirstChild("Camel_Water")
	-- the canister: light, slow bubbles while it holds water (ChargedIdle), a rush of them while it fills (ReservoirCharge)
	fx.light = Instance.new("PointLight")
	fx.light.Color = C.glow
	fx.light.Range = 11
	fx.light.Brightness = 0
	fx.light.Shadows = false
	fx.light.Parent = fx.reservoir
	fx.bubbles = emitter(fx.reservoir, {
		Name = "ChargedIdle", Texture = "rbxassetid://83367825234119", LockedToPart = true, Shape = Enum.ParticleEmitterShape.Cylinder, EmissionDirection = Enum.NormalId.Top,
		Speed = NR(0.5, 1.0), Lifetime = NR(0.8, 1.3), Size = keys(0, 0.04, 0.4, 0.13, 1, 0.05), Transparency = keys(0, 1, 0.2, 0.25, 0.8, 0.35, 1, 1), LightEmission = 0.6, SpreadAngle = Vector2.new(6, 6), ZOffset = 0.6,
	})
	fx.fillSparks = emitter(fx.reservoir, {
		Name = "ReservoirCharge", Texture = TEX.Streak, Color = ColorSequence.new(rgb(190, 240, 255), C.glow), Orientation = Enum.ParticleOrientation.VelocityParallel, EmissionDirection = Enum.NormalId.Top,
		Speed = NR(2, 4), SpreadAngle = Vector2.new(35, 35), Acceleration = Vector3.new(0, 3, 0), Lifetime = NR(0.4, 0.8), Size = keys(0, 0.3, 1, 0), Transparency = keys(0, 0.2, 1, 1), LightEmission = 0.8,
	})
	-- the mouth: water drawn in from the air into a wobbling ball before each spray
	fx.gather = emitter(fx.mouth, {
		Name = "MouthCharge", Texture = TEX.Streak, Orientation = Enum.ParticleOrientation.VelocityParallel, Shape = Enum.ParticleEmitterShape.Sphere, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Speed = NR(5, 8), Lifetime = NR(0.22, 0.32), Size = keys(0, 0.15, 0.6, 0.5, 1, 0.2), Transparency = keys(0, 1, 0.3, 0.15, 1, 0.3), LightEmission = 0.5,
	})
	fx.drip = emitter(fx.mouth, {
		Name = "MouthDrips", Texture = TEX.Streak, Orientation = Enum.ParticleOrientation.VelocityParallel, EmissionDirection = Enum.NormalId.Bottom, Speed = NR(0.5, 2), SpreadAngle = Vector2.new(30, 30),
		Acceleration = Vector3.new(0, -G * 0.7, 0), Lifetime = NR(0.45, 0.7), Size = keys(0, 0.45, 1, 0.35), Transparency = keys(0, 0.1, 0.8, 0.2, 1, 1),
	})
	fx.puff = emitter(fx.mouth, {
		Name = "SprayPuff", Texture = TEX.Mist, Color = ColorSequence.new(rgb(120, 190, 250)), LightEmission = 0.05, Speed = NR(1, 5), SpreadAngle = Vector2.new(60, 60), Drag = 3, Lifetime = NR(0.3, 0.5), Size = NS(0.5, 1.8), Transparency = keys(0, 0.75, 1, 1), Rotation = NR(0, 360),
	})
	fx.mouthLight = Instance.new("PointLight")
	fx.mouthLight.Color = C.glow
	fx.mouthLight.Range = 9
	fx.mouthLight.Brightness = 0
	fx.mouthLight.Shadows = false
	fx.mouthLight.Parent = fx.mouth
	local ball = Instance.new("Part")
	ball.Name = "MouthWater"
	ball.Shape = Enum.PartType.Ball
	ball.Material = Enum.Material.SmoothPlastic
	ball.Color = C.water
	ball.Transparency = 1
	ball.Reflectance = 0.12
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanTouch = false
	ball.CanQuery = false
	ball.CastShadow = false
	ball.Size = Vector3.one * 0.1
	ball.Parent = holder
	fx.ball = ball
	-- drinking
	fx.ripple = emitter(fx.water, {
		Name = "DrinkRipple", Texture = RIPPLE, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, Speed = NR(0.02), Lifetime = NR(1.0, 1.3),
		Size = NS(0.6, 5.5), Transparency = keys(0, 0.35, 0.5, 0.6, 1, 1), Color = ColorSequence.new(rgb(225, 245, 255)), ZOffset = 0.2,
	})
	fx.sip = emitter(fx.water, {
		Name = "DrinkSplash", Texture = TEX.Streak, Orientation = Enum.ParticleOrientation.VelocityParallel, EmissionDirection = Enum.NormalId.Top, Speed = NR(5, 9), SpreadAngle = Vector2.new(42, 42),
		Acceleration = Vector3.new(0, -G * 0.6, 0), Lifetime = NR(0.3, 0.5), Size = keys(0, 0.45, 1, 0.2), Transparency = keys(0, 0.1, 1, 1),
	})
	fx.intake = emitter(fx.water, {
		Name = "WaterIntake", Texture = "rbxassetid://99101404166016", EmissionDirection = Enum.NormalId.Top, Shape = Enum.ParticleEmitterShape.Disc, Speed = NR(1.6, 3.2), SpreadAngle = Vector2.new(12, 12), Lifetime = NR(0.28, 0.42),
		Size = keys(0, 0.12, 0.5, 0.26, 1, 0.05), Transparency = keys(0, 0.4, 0.5, 0.05, 1, 0.8), Color = ColorSequence.new(rgb(150, 225, 255), C.glow), LightEmission = 0.8,
	})
	fx.dust = emitter(fx.foot, {
		Name = "FootDust", Texture = TEX.Mist, Color = ColorSequence.new(rgb(226, 196, 146)), LightEmission = 0, LightInfluence = 1, EmissionDirection = Enum.NormalId.Top, Speed = NR(0.8, 2.4), SpreadAngle = Vector2.new(75, 75), Drag = 3,
		Lifetime = NR(0.5, 0.9), Size = NS(0.7, 2.3), Transparency = keys(0, 0.72, 0.4, 0.82, 1, 1), Rotation = NR(0, 360),
	})
	state.model.Destroying:Connect(function()
		holder:Destroy()
	end)
	return fx
end

-- ---------- the water's path along the throat ----------
-- a pulse of blue light, mouth to canister (dir 1) or back (dir -1)
function CamelVFX.pulse(state, dir, seconds, strength)
	table.insert(state.fx.pulses, { t0 = os.clock(), dir = dir, seconds = seconds, k = strength or 1 })
end

-- ---------- drinking ----------
function CamelVFX.drinkSplash(state, at, big)
	if not On.DrinkSplash then
		return
	end
	local fx = state.fx
	fx.water.WorldCFrame = CFrame.new(at + Vector3.new(0, 0.08, 0))
	fx.ripple:Emit(big and 2 or 1)
	fx.sip:Emit(amount(big and 12 or 5))
end
function CamelVFX.waterIntake(state)
	if not On.WaterIntake then
		return
	end
	state.fx.intake:Emit(amount(7))
	CamelVFX.pulse(state, 1, 0.85, 0.75)
	state.fx.boost = 0.7
end
function CamelVFX.reservoirCharge(state, strong)
	if not On.ReservoirCharge then
		return
	end
	local fx = state.fx
	fx.boost = strong and 1.6 or 0.9
	fx.bubbles:Emit(amount(strong and 22 or 9))
	if strong then
		fx.fillSparks:Emit(amount(16))
	end
end
function CamelVFX.drips(state, n)
	state.fx.drip:Emit(amount(n))
end

-- ---------- charging ----------
function CamelVFX.mouthCharge(state, seconds)
	if not On.MouthCharge then
		return
	end
	local fx = state.fx
	fx.charge = { t0 = os.clock(), seconds = seconds }
	fx.gather.Rate = 90 * Config.EFFECT_INTENSITY
	task.delay(seconds * 0.85, function()
		fx.gather.Rate = 0
	end)
end

-- ---------- the stream ----------
-- The stream is a train of water parcels: every STEP seconds one leaves wherever the mouth is at that instant and falls on
-- its own arc to where the camel aims, so the stream bends and trails correctly while the camel turns, walks or sweeps its
-- aim. Beams join each parcel to the next one (the newest to the mouth): a solid blue body with bright water over it, wider
-- and thinner as it breaks up. It lasts as long as the button is held.
local STEP = 0.055
local function newSegment(holder)
	local at = point(holder, "JetPoint")
	local segment = { at = at }
	for _, layer in { "body", "skin" } do
		local b = Instance.new("Beam")
		b.Attachment1 = at -- its far end; the near end is the parcel behind it, or the mouth
		b.FaceCamera = true
		b.Segments = 5
		b.Enabled = false
		if layer == "body" then
			b.Color = C.jet
			b.LightEmission = 0.05
			b.LightInfluence = 0.25
			b.ZOffset = -0.1
		else
			b.Texture = TEX.Sheet
			b.TextureMode = Enum.TextureMode.Wrap
			b.TextureLength = 5
			b.TextureSpeed = 7
			b.Color = ColorSequence.new(rgb(185, 226, 255), rgb(95, 180, 250))
			b.LightEmission = 0.12
			b.LightInfluence = 0.4
		end
		b.Parent = holder
		segment[layer] = b
	end
	return segment
end
local function newJet(holder)
	local nozzle = point(holder, "JetNozzle")
	local jet = { holder = holder, nozzle = nozzle, head = point(holder, "JetHead"), free = {}, parcels = {} }
	jet.streaks = emitter(nozzle, {
		Name = "JetDroplets", Texture = TEX.Streak, Orientation = Enum.ParticleOrientation.VelocityParallel, EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, -G, 0),
		SpreadAngle = Vector2.new(3.4, 3.4), Size = NS(0.75, 1.25), Transparency = keys(0, 0.05, 0.6, 0.2, 1, 0.85), LightEmission = 0.12,
	})
	jet.spray = emitter(nozzle, {
		Name = "JetSpray", Texture = TEX.Spray, EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, -G, 0), SpreadAngle = Vector2.new(4, 4), Size = NS(0.6, 2.3), Transparency = keys(0, 0.45, 0.6, 0.6, 1, 1), Color = ColorSequence.new(rgb(130, 200, 255), rgb(50, 145, 235)), LightEmission = 0.05,
		Rotation = NR(0, 360), RotSpeed = NR(-120, 120),
	})
	return jet
end
local function arc(from, to, T)
	return (to - from) / T + Vector3.new(0, 0.5 * G * T, 0)
end
-- `shot`: the animator's record of the stream; shot.target and shot.T (seconds in the air) change while it pours
function CamelVFX.streamStart(state, shot)
	local fx = state.fx
	fx.charge = nil
	fx.puff:Emit(amount(5))
	fx.boost = 0.8
	if not On.WaterJet then
		return
	end
	local jet = table.remove(fx.jets) or newJet(fx.holder)
	jet.shot, jet.ended, jet.born, jet.count, jet.speed, jet.pulseAt = shot, false, os.clock() - STEP, 0, nil, os.clock() + 0.45
	table.clear(jet.parcels)
	local low = select(1, Emitter.quality()) == "LOW"
	jet.streaks.Rate = (low and 70 or 230) * Config.EFFECT_INTENSITY
	jet.spray.Rate = (low and 10 or 34) * Config.EFFECT_INTENSITY
	fx.puff.Rate = low and 0 or 7
	fx.live = fx.live or {}
	table.insert(fx.live, jet)
end
function CamelVFX.streamEnd(state)
	for _, jet in state.fx.live or {} do
		if not jet.ended then
			jet.ended = true
			jet.streaks.Rate, jet.spray.Rate = 0, 0
		end
	end
	state.fx.puff.Rate = 0
end
local function stepJet(state, jet, now)
	local shot, mouth, parcels = jet.shot, state.mouth, jet.parcels
	local v = arc(mouth, shot.target, shot.T)
	if not jet.ended then
		jet.nozzle.WorldCFrame = CFrame.lookAt(mouth, mouth + v) * CFrame.Angles(-math.pi / 2, 0, 0)
		jet.head.WorldPosition = mouth
		jet.head.WorldAxis = v.Unit
		local speed = v.Magnitude
		if not jet.speed or math.abs(speed - jet.speed) > jet.speed * 0.04 or jet.T ~= shot.T then
			jet.speed, jet.T = speed, shot.T
			for _, e in { jet.streaks, jet.spray } do
				e.Speed = NR(speed * 0.96, speed * 1.03)
				e.Lifetime = NR(shot.T * 0.92, shot.T * 1.04)
			end
		end
		if now - jet.born > 0.3 then
			jet.born = now - STEP -- the screen stood still for a moment: no burst to catch up
		end
		while now - jet.born >= STEP do
			jet.born += STEP
			jet.count += 1
			local a = jet.count * 2.4
			local segment = table.remove(jet.free) or newSegment(jet.holder)
			table.insert(parcels, { segment = segment, from = mouth, v = arc(mouth, shot.target + Vector3.new(math.cos(a), 0, math.sin(a)) * 0.45, shot.T), T = shot.T, born = jet.born, lead = jet.count == 1 })
		end
		if now >= jet.pulseAt then -- light keeps running from the canister to the mouth
			jet.pulseAt = now + 0.45
			CamelVFX.pulse(state, -1, 0.5, 0.9)
			state.fx.boost = math.max(state.fx.boost, 0.6)
		end
	end
	for _, p in parcels do
		local t = math.min(now - p.born, p.T)
		p.pos = p.from + p.v * t - Vector3.new(0, 0.5 * G * t * t, 0)
		p.age = t / p.T
		p.segment.at.WorldPosition = p.pos
		p.segment.at.WorldAxis = (p.v - Vector3.new(0, G * t, 0)).Unit
	end
	for i, p in parcels do
		local behind = parcels[i + 1]
		local near = if behind then behind.age elseif not jet.ended then 0 else nil
		local body, skin = p.segment.body, p.segment.skin
		local on = near ~= nil and not (p.age >= 1 and near >= 1)
		body.Enabled, skin.Enabled = on, on
		if on then
			local from = if behind then behind.segment.at else jet.head
			if body.Attachment0 ~= from then
				body.Attachment0, skin.Attachment0 = from, from
			end
			local gap = (p.pos - (if behind then behind.pos else mouth)).Magnitude / 3
			for _, b in { body, skin } do
				b.CurveSize0, b.CurveSize1 = gap, -gap
			end
			local far = p.age
			local w0, w1 = 0.55 + 1.35 * near ^ 0.8, 0.55 + 1.35 * far ^ 0.8
			-- the front and the end of the stream run out to a thin, broken edge instead of a flat cut
			local lead, tail = if p.lead then 1 else 0, if jet.ended and i == #parcels - 1 then 1 else 0
			w0 *= 1 - 0.65 * tail
			w1 *= 1 - 0.65 * lead
			body.Width0, body.Width1 = w0 * 0.86, w1 * 0.86
			skin.Width0, skin.Width1 = w0 * 1.7, w1 * 1.7
			body.Transparency = NS(math.min(0.04 + 0.42 * near + tail, 1), math.min(0.04 + 0.42 * far + lead, 1))
			skin.Transparency = NS(math.min(0.10 + 0.25 * near + 0.75 * tail, 1), math.min(0.10 + 0.25 * far + 0.75 * lead, 1))
		end
	end
	-- water that has landed goes back to be used again
	while parcels[1] and parcels[1].age >= 1 and (if parcels[2] then parcels[2].age >= 1 else jet.ended) do
		local segment = table.remove(parcels, 1).segment
		segment.body.Enabled, segment.skin.Enabled = false, false
		table.insert(jet.free, segment)
	end
	return jet.ended and #parcels == 0
end

-- ---------- where it lands ----------
-- `first`: the stream's front hits the ground; the helpings after it land softer, four a second
function CamelVFX.groundSplash(spray, first)
	if not On.GroundSplash then
		return
	end
	local profile, _, size = Emitter.profileFor(Config.ToolId)
	local at, reach = spray.target, spray.radius
	local function land(p, scale)
		Impact.splash(p, { profile = profile, scale = scale * size, source = spray.who, sound = false })
	end
	if not first then
		land(at, 1.5)
		if select(1, Emitter.quality()) ~= "LOW" then
			for k = 1, 2 do
				local a = math.random() * math.pi * 2
				local r = reach * (0.25 + 0.5 * math.random())
				task.delay(0.08 * k, land, at + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r), 0.9)
			end
		end
		return
	end
	land(at, 2.3)
	if select(1, Emitter.quality()) == "LOW" then
		return
	end
	for k = 1, 6 do
		local a = k / 6 * math.pi * 2 + math.random()
		local r = reach * (0.3 + 0.45 * math.random())
		task.delay(0.04 + 0.05 * k, land, at + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r), 0.95)
	end
	task.delay(0.2, land, at, 1.5)
end

-- fresh leaves thrown up where the ground turned green (the grass itself grows from the game's Restore system)
local leafHolder
function CamelVFX.restoreGrowth(position, cells, radius)
	if not On.RestoreGrowth or cells <= 0 then
		return
	end
	if not leafHolder then
		leafHolder = Instance.new("Attachment")
		leafHolder.Name = "CamelRestoreGrowth"
		leafHolder.Parent = workspace.Terrain
		emitter(leafHolder, {
			Name = "Leaves", Texture = "rbxassetid://113126461860557", Color = ColorSequence.new(rgb(150, 220, 90), rgb(70, 165, 60)), LightEmission = 0, LightInfluence = 1, Shape = Enum.ParticleEmitterShape.Disc, EmissionDirection = Enum.NormalId.Top,
			Speed = NR(5, 11), SpreadAngle = Vector2.new(28, 28), Acceleration = Vector3.new(0, -9, 0), Drag = 1.4, Lifetime = NR(1.0, 1.8), Size = keys(0, 0.1, 0.2, 0.42, 1, 0.2), Transparency = keys(0, 0, 0.75, 0.1, 1, 1),
			Rotation = NR(0, 360), RotSpeed = NR(-200, 200),
		})
		emitter(leafHolder, {
			Name = "GreenPulse", Texture = RIPPLE, Color = ColorSequence.new(rgb(150, 255, 130)), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, Speed = NR(0.02), Lifetime = NR(0.9),
			Transparency = keys(0, 0.35, 0.6, 0.65, 1, 1), LightEmission = 0.5, ZOffset = 0.3,
		})
	end
	leafHolder.WorldPosition = position + Vector3.new(0, 0.4, 0)
	leafHolder.GreenPulse.Size = NS(radius * 0.4, radius * 2.1)
	leafHolder.GreenPulse:Emit(1)
	leafHolder.Leaves:Emit(amount(math.clamp(cells * 0.3, 8, 26)))
end

function CamelVFX.footDust(state, at, strength)
	if not On.FootDust then
		return
	end
	state.fx.foot.WorldPosition = at + Vector3.new(0, 0.2, 0)
	state.fx.dust:Emit(amount(2 + 3 * strength))
end

-- ---------- every frame ----------
function CamelVFX.step(state, dt)
	local fx, now = state.fx, os.clock()
	fx.mouth.WorldPosition = state.mouth
	fx.reservoir.WorldCFrame = state.reservoir
	-- throat light
	local lit = {}
	for i = #fx.pulses, 1, -1 do
		local p = fx.pulses[i]
		local u = (now - p.t0) / p.seconds
		if u >= 1 then
			table.remove(fx.pulses, i)
		else
			local c = if p.dir > 0 then u * 7 - 0.5 else 6.5 - u * 7
			for s = 1, 5 do
				lit[s] = math.max(lit[s] or 0, p.k * math.exp(-((s - c) / 0.85) ^ 2))
			end
		end
	end
	for s, part in fx.throat do
		local a = lit[s] or 0
		local t = if a < 0.03 then 1 else 1 - 0.78 * a
		if part.Transparency ~= t then
			part.Transparency = t
		end
	end
	-- the canister: colour, light and bubbles follow how full it is
	fx.boost = math.max(0, fx.boost - dt * 1.4)
	local level = state.level
	local breathe = 0.5 + 0.5 * math.sin(now * 1.7)
	local g = math.clamp(level * 0.85 + (level > 0.02 and 0.12 or 0) + math.min(fx.boost, 1) * 0.3, 0, 1)
	if not fx.g or math.abs(fx.g - g) > 0.01 then
		fx.g = g
		if fx.glowPart then
			fx.glowPart.Color = C.glowEmpty:Lerp(C.glow, g)
		end
		if fx.waterPart then
			fx.waterPart.Color = C.waterEmpty:Lerp(C.water, math.clamp(0.25 + 0.75 * g, 0, 1))
			fx.waterPart.Transparency = if level < 0.015 then 1 else 0.08
		end
	end
	fx.light.Brightness = On.ChargedIdle and (level * (0.35 + 0.12 * breathe) + math.min(fx.boost, 1.6) * 0.9) or 0
	fx.bubbles.Rate = if On.ChargedIdle and level > 0.05 then 2.5 + 14 * math.min(fx.boost, 1) else 0
	-- the ball of water in the mouth
	local c = fx.charge
	if c then
		local u = math.clamp((now - c.t0) / c.seconds, 0, 1)
		local r = 1.05 * u ^ 0.7 * (1 + 0.10 * math.sin(now * 41))
		fx.ball.Size = Vector3.one * math.max(r, 0.05)
		fx.ball.CFrame = CFrame.new(state.mouth + state.mouthDirection * 0.35)
		fx.ball.Transparency = 0.18
		fx.mouthLight.Brightness = 1.6 * u
		if now - c.t0 > c.seconds + 0.4 then
			fx.charge = nil
		end
	else
		if fx.ball.Transparency ~= 1 then
			fx.ball.Transparency = 1
		end
		fx.mouthLight.Brightness = math.max(0, fx.mouthLight.Brightness - dt * 6)
	end
	if fx.live then
		for i = #fx.live, 1, -1 do
			if stepJet(state, fx.live[i], now) then
				table.insert(fx.jets, table.remove(fx.live, i))
			end
		end
	end
end

return CamelVFX
