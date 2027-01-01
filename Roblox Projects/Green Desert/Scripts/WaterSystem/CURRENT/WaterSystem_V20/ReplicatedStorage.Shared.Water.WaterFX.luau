-- WaterFX: the game's stylized water effects, built on each screen (nothing here is sent to the server). Textures are
-- the cel-shaded water set in the repo (VFX/WaterTextures, drawn from the owner's references): cyan water with white
-- highlight edges, swirls, splash rings, blobs, droplets, bubbles and glints. Used by VillagerLife (the staff) and
-- ToolEffects (tools: equip flourish, a swirl at the nozzle on each use, splashes where water lands).
--   WaterFX.aura(part, opts)            water that keeps flowing around a part (streams, swirls, bubbles, drips, glints).
--                                       Returns a handle: handle.step(now), handle.setEnabled(on), handle.destroy().
--   WaterFX.flourish(part, seconds, s)  a short spiral of water rising around a part, then a splash of droplets (equip).
--   WaterFX.swirlBurst(position, s)     a quick spin of water and bubbles at a point (a tool's nozzle on use).
--   WaterFX.splash(position, r, big)    where water lands: a foamy ring spreading on the ground, blobs and droplets.
-- Every effect is skipped or cut down with the LocalPlayer attribute ReducedEffects (WaterFX.reduced()).
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local WaterFX = {}

-- Uploaded texture assets (VFX/WaterTextures in the repo, uploaded 2026-11-28). An empty entry uses the built-in
-- stand-in below.
WaterFX.Textures = {
	Ribbon = "rbxassetid://117829316333288",
	Swirl = "rbxassetid://75547067072231",
	Ring = "rbxassetid://86931219471895",
	Blob = "rbxassetid://98694348697830",
	Droplet = "rbxassetid://99101404166016",
	Bubble = "rbxassetid://83367825234119",
	Sparkle = "rbxassetid://118483406354703",
}
local STAND_IN = {
	Ribbon = "",
	Swirl = "rbxasset://textures/particles/sparkles_main.dds",
	Ring = "",
	Blob = "rbxasset://textures/particles/smoke_main.dds",
	Droplet = "rbxasset://textures/particles/sparkles_main.dds",
	Bubble = "rbxasset://textures/particles/sparkles_main.dds",
	Sparkle = "rbxasset://textures/particles/sparkles_main.dds",
}
local function tex(name)
	local id = WaterFX.Textures[name]
	return if id ~= "" then id else STAND_IN[name]
end
WaterFX.tex = tex

local rgb = Color3.fromRGB
local WATER = rgb(120, 220, 255)
local WHITE = rgb(255, 255, 255)
WaterFX.WATER = WATER

local function numbers(...)
	local points = {}
	local list = { ... }
	for index = 1, #list, 2 do
		table.insert(points, NumberSequenceKeypoint.new(list[index], list[index + 1]))
	end
	return NumberSequence.new(points)
end

local function new(className, props, parent)
	local inst = Instance.new(className)
	for key, value in props do
		inst[key] = value
	end
	inst.Parent = parent
	return inst
end

function WaterFX.reduced()
	local player = Players.LocalPlayer
	return player ~= nil and player:GetAttribute("ReducedEffects") == true
end

-- ---------- particle looks (s = size scale) ----------
local function swirlLook(s, rate)
	return {
		Name = "Swirls", Texture = tex("Swirl"), Rate = rate or 0, Lifetime = NumberRange.new(0.55, 0.85),
		Size = numbers(0, 0.5 * s, 0.4, 0.8 * s, 1, 0.95 * s), Transparency = numbers(0, 1, 0.12, 0, 0.6, 0.1, 1, 1),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-420, 420), Speed = NumberRange.new(0, 0),
		LightEmission = 0.1, Brightness = 1.1, LockedToPart = true, ZOffset = 0.5, Color = ColorSequence.new(WHITE),
	}
end

local function bubbleLook(s, rate)
	return {
		Name = "Bubbles", Texture = tex("Bubble"), Rate = rate or 0, Lifetime = NumberRange.new(0.8, 1.4),
		Size = numbers(0, 0.06 * s, 0.2, 0.16 * s, 1, 0.12 * s), Transparency = numbers(0, 0.2, 0.8, 0.3, 1, 1),
		Speed = NumberRange.new(0.6 * s, 1.6 * s), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 1.2, 0),
		Drag = 2, LightEmission = 0.25, Color = ColorSequence.new(WHITE),
	}
end

local function dripLook(s, rate)
	return {
		Name = "Drips", Texture = tex("Droplet"), Rate = rate or 0, Lifetime = NumberRange.new(0.5, 0.8),
		Size = numbers(0, 0.14 * s, 1, 0.08 * s), Transparency = numbers(0, 0.05, 0.8, 0.2, 1, 1),
		Speed = NumberRange.new(0.5 * s, 2 * s), SpreadAngle = Vector2.new(70, 70), Acceleration = Vector3.new(0, -14, 0),
		EmissionDirection = Enum.NormalId.Bottom, LightEmission = 0.2, Color = ColorSequence.new(WHITE),
	}
end

local function glintLook(s, rate)
	return {
		Name = "Glints", Texture = tex("Sparkle"), Rate = rate or 0, Lifetime = NumberRange.new(0.3, 0.5),
		Size = numbers(0, 0, 0.3, 0.32 * s, 1, 0), Rotation = NumberRange.new(0, 90), RotSpeed = NumberRange.new(-90, 90),
		Speed = NumberRange.new(0, 0), LightEmission = 1, Color = ColorSequence.new(rgb(220, 250, 255)),
		Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
	}
end

local function blobLook(s)
	return {
		Name = "Blobs", Texture = tex("Blob"), Rate = 0, Lifetime = NumberRange.new(0.35, 0.6),
		Size = numbers(0, 0.35 * s, 0.25, 0.7 * s, 1, 0.1 * s), Transparency = numbers(0, 0, 0.7, 0.15, 1, 1),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200, 200),
		Speed = NumberRange.new(7 * s, 14 * s), SpreadAngle = Vector2.new(40, 40), Acceleration = Vector3.new(0, -45, 0),
		EmissionDirection = Enum.NormalId.Top, LightEmission = 0.15, Color = ColorSequence.new(WHITE),
	}
end

local function emitter(parent, look)
	return new("ParticleEmitter", look, parent)
end

-- A point to emit from: an invisible anchored part that removes itself.
local function point(position, life)
	local anchor = new("Part", {
		Name = "WaterFX", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, Anchored = true, CanCollide = false,
		CanTouch = false, CanQuery = false, CastShadow = false, Position = position,
	}, workspace)
	Debris:AddItem(anchor, life or 2)
	return anchor
end

-- ---------- streams: ribbons of water that orbit a centre ----------
local function makeStream(holder, width, life)
	local a = new("Attachment", { Name = "StreamA" }, holder)
	local b = new("Attachment", { Name = "StreamB" }, holder)
	local trail = new("Trail", {
		Name = "Stream", Attachment0 = a, Attachment1 = b, Texture = tex("Ribbon"), TextureMode = Enum.TextureMode.Stretch,
		Lifetime = life, MinLength = 0.02, FaceCamera = false, LightEmission = 0.15, LightInfluence = 0.1, Brightness = 1.3,
		Color = ColorSequence.new(WHITE), Transparency = numbers(0, 0, 0.55, 0.15, 1, 1),
		WidthScale = numbers(0, 0.35, 0.2, 1, 1, 0.15),
	}, holder)
	if tex("Ribbon") == "" then
		trail.Color = ColorSequence.new(rgb(200, 245, 255), WATER)
		trail.LightEmission = 0.6
	end
	return { a = a, b = b, trail = trail, width = width }
end

-- Places a stream's two attachments on its orbit at time `now` (world space, round `centre`).
local function placeStream(stream, centre, spec, now, radius, height)
	local angle = now * spec.speed + spec.phase
	local r = radius * (1 + 0.14 * math.sin(angle * 1.7 + spec.phase))
	local h = height * math.sin(angle * 0.85 + spec.phase * 2)
	local dir = spec.tilt * Vector3.new(math.cos(angle), 0, math.sin(angle))
	local up = spec.tilt * Vector3.new(0, 1, 0)
	local at = centre + dir * r + up * h
	local across = (up * 0.9 + dir * 0.45).Unit * stream.width
	stream.a.WorldPosition = at - across * 0.5
	stream.b.WorldPosition = at + across * 0.5
end

local STREAM_SPECS = {
	{ speed = 3.3, tilt = CFrame.Angles(math.rad(16), 0, math.rad(10)), phase = 0 },
	{ speed = -2.8, tilt = CFrame.Angles(math.rad(-22), math.rad(60), math.rad(-8)), phase = 2.1 },
	{ speed = 3.8, tilt = CFrame.Angles(math.rad(8), math.rad(120), math.rad(26)), phase = 4.2 },
	{ speed = -3.5, tilt = CFrame.Angles(math.rad(-10), math.rad(200), math.rad(14)), phase = 1.1 },
}

-- Water that keeps flowing around `part`. opts: radius (orbit, studs), height (bob), streams (1-4), width (ribbon),
-- life (ribbon length in seconds), scale (particle size), swirlRate, bubbleRate, dripRate, glintRate.
function WaterFX.aura(part, opts)
	opts = opts or {}
	local radius = opts.radius or part.Size.Magnitude * 0.45
	local scale = opts.scale or radius
	local holder = new("Folder", { Name = "WaterAura" }, part)
	local centreAt = new("Attachment", { Name = "AuraCentre" }, part)
	local streams = {}
	for index = 1, math.clamp(opts.streams or 3, 1, #STREAM_SPECS) do
		local stream = makeStream(part, opts.width or radius * 0.45, opts.life or 0.55)
		stream.trail.Parent = holder
		table.insert(streams, stream)
	end
	-- swirls spin at the centre; bubbles, drips and glints come off the part's surface
	local emitters = {
		emitter(centreAt, swirlLook(scale * 1.6, opts.swirlRate or 3.5)),
		emitter(part, bubbleLook(scale * 1.6, opts.bubbleRate or 3)),
		emitter(part, dripLook(scale * 1.4, opts.dripRate or 2.5)),
		emitter(part, glintLook(scale * 1.5, opts.glintRate or 2)),
	}
	for index = 2, 4 do
		emitters[index].Shape = Enum.ParticleEmitterShape.Sphere
		emitters[index].ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		emitters[index].ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
		emitters[index].Name = "WaterAura" .. emitters[index].Name
	end
	local handle = { streams = streams, emitters = emitters, enabled = true }
	function handle.step(now)
		if not handle.enabled then
			return
		end
		local centre = part.Position
		for index, stream in streams do
			placeStream(stream, centre, STREAM_SPECS[index], now, radius, opts.height or radius * 0.25)
		end
	end
	function handle.setEnabled(on)
		if handle.enabled == on then
			return
		end
		handle.enabled = on
		for _, stream in streams do
			stream.trail.Enabled = on
		end
		for _, e in emitters do
			e.Enabled = on
		end
	end
	function handle.destroy()
		holder:Destroy()
		centreAt:Destroy()
		for _, e in emitters do
			e:Destroy()
		end
		for _, stream in streams do
			stream.a:Destroy()
			stream.b:Destroy()
		end
	end
	handle.step(os.clock())
	return handle
end

-- A short spiral of water rising around `part` (a tool being equipped), then a splash of drops and glints.
function WaterFX.flourish(part, seconds, s)
	if WaterFX.reduced() or not part or not part.Parent then
		return
	end
	seconds = seconds or 0.7
	s = s or 1
	local radius = math.clamp(part.Size.Magnitude * 0.45, 0.6, 1.6) * s
	local aura = WaterFX.aura(part, {
		radius = radius, streams = 2, width = radius * 0.4, life = 0.35, scale = radius * 0.6,
		swirlRate = 0, bubbleRate = 0, dripRate = 0, glintRate = 0,
	})
	local started = os.clock()
	local connection
	connection = RunService.RenderStepped:Connect(function()
		local t = (os.clock() - started) / seconds
		if t >= 1 or not part.Parent then
			connection:Disconnect()
			aura.setEnabled(false)
			task.delay(0.5, aura.destroy)
			return
		end
		-- the spiral climbs from below the part to above it, widening as it goes
		local centre = part.Position + Vector3.new(0, (t - 0.5) * radius * 2.2, 0)
		for index, stream in aura.streams do
			local spec = STREAM_SPECS[index]
			local angle = (os.clock() - started) * spec.speed * 2.2 + spec.phase
			local dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local at = centre + dir * radius * (0.7 + 0.5 * t)
			local across = Vector3.new(0, stream.width, 0)
			stream.a.WorldPosition = at - across * 0.5
			stream.b.WorldPosition = at + across * 0.5
		end
	end)
	local anchor = point(part.Position, 2)
	emitter(anchor, swirlLook(radius * 1.2)):Emit(2)
	task.delay(seconds * 0.85, function()
		if not part.Parent then
			return
		end
		anchor.Position = part.Position + Vector3.new(0, radius, 0)
		emitter(anchor, bubbleLook(radius)):Emit(6)
		local drips = emitter(anchor, dripLook(radius))
		drips.EmissionDirection = Enum.NormalId.Top
		drips.SpreadAngle = Vector2.new(60, 60)
		drips.Speed = NumberRange.new(3 * radius, 6 * radius)
		drips:Emit(8)
		emitter(anchor, glintLook(radius)):Emit(4)
	end)
end

-- A quick spin of water and bubbles at a point: a tool's nozzle when it is used.
function WaterFX.swirlBurst(position, s)
	if WaterFX.reduced() then
		return
	end
	s = s or 1
	local anchor = point(position, 1.5)
	local swirl = emitter(anchor, swirlLook(0.9 * s))
	swirl.Lifetime = NumberRange.new(0.3, 0.45)
	swirl.LockedToPart = false
	swirl:Emit(1)
	emitter(anchor, bubbleLook(0.9 * s)):Emit(3)
	emitter(anchor, glintLook(0.9 * s)):Emit(1)
end

-- Where water lands: a foamy ring spreading on the ground, splash blobs, droplets and bubbles.
function WaterFX.splash(position, radius, big)
	radius = math.max(radius or 1.5, 1)
	local ringTexture = tex("Ring")
	local start = radius * 0.7
	local disc = new("Part", {
		Name = "SplashRing", Size = Vector3.new(start, 0.05, start), CFrame = CFrame.new(position + Vector3.new(0, 0.12, 0)),
		Transparency = 1, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false,
	}, workspace)
	local goal = { Size = Vector3.new(radius * 2.3, 0.05, radius * 2.3) }
	local info = TweenInfo.new(if big then 0.7 else 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	if ringTexture ~= "" then
		-- tinted a deeper blue so it reads on pale sand; it stays clear while it spreads, then fades
		local decal = new("Decal", { Face = Enum.NormalId.Top, Texture = ringTexture, Transparency = 0, Color3 = rgb(110, 190, 255) }, disc)
		TweenService:Create(decal, TweenInfo.new(info.Time, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	else
		disc.Shape = Enum.PartType.Cylinder
		disc.CFrame = CFrame.new(position + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90))
		disc.Size = Vector3.new(0.2, start, start)
		disc.Material = Enum.Material.Neon
		disc.Color = rgb(150, 210, 255)
		disc.Transparency = 0.35
		goal = { Size = Vector3.new(0.2, radius * 2, radius * 2), Transparency = 1 }
	end
	TweenService:Create(disc, info, goal):Play()
	Debris:AddItem(disc, 1)
	if WaterFX.reduced() then
		return
	end
	local s = math.clamp(radius / 2, 0.6, 2) * (if big then 1.3 else 1)
	local anchor = point(position + Vector3.new(0, 0.3, 0), 2)
	emitter(anchor, blobLook(s)):Emit(if big then 9 else 5)
	local drops = emitter(anchor, dripLook(s))
	drops.EmissionDirection = Enum.NormalId.Top
	drops.SpreadAngle = Vector2.new(55, 55)
	drops.Speed = NumberRange.new(6 * s, 12 * s)
	drops.Acceleration = Vector3.new(0, -40, 0)
	drops:Emit(if big then 14 else 7)
	emitter(anchor, bubbleLook(s)):Emit(if big then 6 else 3)
end

return WaterFX
