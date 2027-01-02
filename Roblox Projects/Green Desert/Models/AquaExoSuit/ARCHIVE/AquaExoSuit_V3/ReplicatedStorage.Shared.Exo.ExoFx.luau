-- ExoFx (2027-01-01): all water the Aqua Exo-Suit makes, on this screen: jets, the beam, bombs and their splash, slams, the trail, and the
-- storm of water the suit comes out of. Nothing here decides anything; ExoClient says what happens. Meshes (Vortex, Crown, Wave, ...)
-- are Assets.Models.ExoFx, made in Blender; pictures are ExoConfig.Textures. Everything lives in workspace.ExoFx and is thrown away by itself.
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local folder = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Exo")
local Config = require(folder:WaitForChild("ExoConfig"))
local Bombs = require(folder:WaitForChild("ExoBombs"))
local Sound = require(folder:WaitForChild("ExoSound"))
local Screen = require(folder:WaitForChild("ExoScreen"))
local meshes = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Models"):WaitForChild("ExoFx")
local T = Config.Textures
local player = Players.LocalPlayer

local Fx = { pace = 1 } -- pace: slow motion while it is being looked at in Studio
local rad, clamp, random = math.rad, math.clamp, math.random
local WHITE, CYAN, BLUE = Config.White, Config.Cyan, Config.Blue

local place = workspace:FindFirstChild("ExoFx") or Instance.new("Folder")
place.Name = "ExoFx"
place.Parent = workspace
Fx.place = place
-- everything without a body hangs on this one still part in the middle of the world
local air = Instance.new("Part")
air.Name = "Air"
air.Anchored, air.CanCollide, air.CanTouch, air.CanQuery = true, false, false, false
air.Transparency, air.Size, air.CFrame = 1, Vector3.one, CFrame.identity
air.Parent = place

local function few() -- fewer drops with the setting ReducedEffects
	return if player:GetAttribute("ReducedEffects") == true then 0.4 else 1
end
-- bright sand washes out light that is added: little of it by day, much by night
local glow, glowAt = 0.12, 0
local function shine()
	local now = os.clock()
	if now - glowAt > 1 then
		glowAt = now
		local hour = Lighting.ClockTime
		glow = if hour > 6.5 and hour < 17.8 then 0.15 else 0.7
	end
	return glow
end

local function seq(...)
	local keys = {}
	for _, k in { ... } do
		table.insert(keys, NumberSequenceKeypoint.new(k[1], k[2], k[3] or 0))
	end
	return NumberSequence.new(keys)
end
local function range(a, b)
	return NumberRange.new(a, b or a)
end

-- ---------- drops, splashes, mist ----------
local KIND = {
	drops = { Texture = T.Streak, Orientation = Enum.ParticleOrientation.VelocityParallel, Size = seq({ 0, 0.75, 0.35 }, { 1, 0.25 }), Squash = NumberSequence.new(0.45), Lifetime = range(0.5, 1.1), Speed = range(26, 62), Acceleration = Vector3.new(0, -74, 0),
		SpreadAngle = Vector2.new(58, 58), Transparency = seq({ 0, 0 }, { 0.7, 0.1 }, { 1, 1 }), Color = ColorSequence.new(Color3.fromRGB(196, 238, 255), Color3.fromRGB(70, 176, 255)), lit = 1 },
	beads = { Texture = T.Glow, Size = seq({ 0, 0.5, 0.25 }, { 1, 0.15 }), Lifetime = range(0.5, 1.2), Speed = range(14, 44), Acceleration = Vector3.new(0, -66, 0), SpreadAngle = Vector2.new(75, 75), Transparency = seq({ 0, 0 }, { 0.8, 0.15 }, { 1, 1 }),
		Color = ColorSequence.new(WHITE, BLUE), lit = 1 },
	up = { Texture = T.SplashUp, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, Size = seq({ 0, 5 }, { 1, 9 }), Lifetime = range(0.5, 0.8), Speed = range(4, 12), SpreadAngle = Vector2.new(22, 22),
		Rotation = range(-12, 12), Transparency = seq({ 0, 0 }, { 1, 0.1 }), lit = 0.8, ZOffset = 0.5 },
	out = { Texture = T.SplashOut, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, Size = seq({ 0, 5 }, { 1, 10 }), Lifetime = range(0.35, 0.6), Speed = range(0, 4), SpreadAngle = Vector2.new(40, 40),
		Rotation = range(0, 360), Transparency = seq({ 0, 0 }, { 1, 0.15 }), lit = 0.9, ZOffset = 1 },
	mist = { Texture = T.Foam, Size = seq({ 0, 2.5, 1 }, { 1, 9, 2 }), Lifetime = range(0.7, 1.5), Speed = range(8, 26), Drag = 3, SpreadAngle = Vector2.new(80, 80), Rotation = range(0, 360), RotSpeed = range(-60, 60), Transparency = seq({ 0, 0.55 }, { 0.4, 0.7 }, { 1, 1 }),
		Color = ColorSequence.new(WHITE), lit = 0.4 },
	dust = { Texture = T.Foam, Size = seq({ 0, 3, 1 }, { 1, 12, 3 }), Lifetime = range(0.9, 1.8), Speed = range(16, 42), Drag = 3.5, SpreadAngle = Vector2.new(85, 85), Rotation = range(0, 360), RotSpeed = range(-50, 50), Transparency = seq({ 0, 0.45 }, { 0.4, 0.68 }, { 1, 1 }),
		Color = ColorSequence.new(Color3.fromRGB(236, 196, 140)), lit = 0 },
	flash = { Texture = T.Glow, Size = seq({ 0, 9 }, { 0.25, 16 }, { 1, 4 }), Lifetime = range(0.22, 0.28), Speed = range(0), Transparency = seq({ 0, 0 }, { 0.4, 0.3 }, { 1, 1 }), Color = ColorSequence.new(WHITE, CYAN), lit = 4, ZOffset = 2 },
	star = { Texture = T.Flare, Size = seq({ 0, 1 }, { 0.2, 7 }, { 1, 0 }), Lifetime = range(0.2, 0.34), Speed = range(0), Rotation = range(0, 90), RotSpeed = range(-90, 90), Transparency = seq({ 0, 0 }, { 0.6, 0.1 }, { 1, 1 }), Color = ColorSequence.new(WHITE, CYAN), lit = 4, ZOffset = 2.5 },
	ring = { Texture = T.Ring, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Size = seq({ 0, 2 }, { 0.3, 20 }, { 1, 34 }), Lifetime = range(0.55), Speed = range(0.05), Transparency = seq({ 0, 0 }, { 0.4, 0.25 }, { 1, 1 }), Rotation = range(0, 360), lit = 2 },
	cracks = { Texture = T.Cracks, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Size = seq({ 0, 10 }, { 0.04, 22 }, { 1, 24 }), Lifetime = range(3), Speed = range(0.002), Transparency = seq({ 0, 0 }, { 0.5, 0.25 }, { 1, 1 }), Rotation = range(0, 360), lit = 2.5 },
}

local function emitter(kind, parent, change)
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	e.LightInfluence = 0
	e.EmissionDirection = Enum.NormalId.Top
	local lit = 1
	for _, list in { KIND[kind], change or {} } do
		for key, value in list do
			if key == "lit" then
				lit = value
			else
				e[key] = value
			end
		end
	end
	e.LightEmission = clamp(shine() * lit, 0, 1)
	e.TimeScale = Fx.pace
	if lit == 0 then
		e.LightInfluence = 1
	end
	e.Name = kind
	e.Parent = parent
	return e
end
local function spotOn(cf)
	local a = Instance.new("Attachment")
	a.CFrame = cf
	a.Parent = air
	return a
end
-- a frame whose up is the way the surface faces
local function facing(at, normal)
	local side = if math.abs(normal.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis
	local right = side:Cross(normal).Unit
	return CFrame.fromMatrix(at, right, normal, right:Cross(normal))
end
Fx.facing = facing
-- list: { { kind, count, changes }, ... }: all at once, once
local function burst(at, normal, list)
	local a = spotOn(facing(at, normal or Vector3.yAxis))
	local long = 0
	local share = few()
	for _, entry in list do
		local e = emitter(entry[1], a, entry[3])
		e:Emit(math.max(1, math.floor(entry[2] * (if entry[2] > 3 then share else 1))))
		long = math.max(long, e.Lifetime.Max)
	end
	Debris:AddItem(a, long + 0.3)
	return a
end
Fx.burst = burst

local function light(at, brightness, reach, seconds)
	local a = spotOn(CFrame.new(at))
	local l = Instance.new("PointLight")
	brightness *= 0.25 + shine()
	l.Color, l.Brightness, l.Range, l.Shadows = CYAN, brightness, reach, false
	l.Parent = a
	Debris:AddItem(a, seconds + 0.2)
	local t = 0
	Fx.every(function(dt)
		t += dt
		l.Brightness = brightness * math.max(0, 1 - t / seconds)
		return t < seconds
	end)
end

-- ---------- things that go on for a while ----------
local running = {}
function Fx.every(step)
	table.insert(running, step)
end
function Fx.step(dt)
	for i = #running, 1, -1 do
		local ok, more = pcall(running[i], dt)
		if not ok then
			warn("ExoFx: " .. tostring(more))
		end
		if not ok or not more then
			table.remove(running, i)
		end
	end
end

-- a mesh from Blender, placed by its own origin
local function mesh(name)
	local part = meshes[name]:Clone()
	local size, off = part.Size, part:GetAttribute("Off")
	part.Parent = place
	return part, function(cf, scale)
		if typeof(scale) == "number" then
			scale = Vector3.one * scale
		end
		part.Size = size * scale
		part.CFrame = cf * CFrame.new(off * scale)
	end
end
-- it grows, turns and fades. scale: from, to (numbers or vectors)
local function bloom(name, cf, from, to, seconds, options)
	options = options or {}
	local part, put = mesh(name)
	local t, spin = 0, random() * 6.28
	if options.color then
		part.Color = options.color
	end
	local function show()
		local p = math.min(t / seconds, 1)
		local grown = 1 - (1 - p) ^ (options.ease or 3)
		local a, b = if typeof(from) == "number" then Vector3.one * from else from, if typeof(to) == "number" then Vector3.one * to else to
		local scale = a:Lerp(b, grown)
		if options.fall then
			scale *= Vector3.new(1, math.max(0.02, math.sin(math.min(1, p * 1.02) * math.pi) ^ 0.7), 1) -- up, and back down into the ground
		end
		put(cf * CFrame.Angles(0, spin + (options.spin or 0) * t, 0), scale)
		part.Transparency = (options.clear or 0) + (1 - (options.clear or 0)) * clamp((p - (options.hold or 0.45)) / (1 - (options.hold or 0.45)), 0, 1)
	end
	show()
	Fx.every(function(dt)
		t += dt
		if t >= seconds then
			part:Destroy()
			return false
		end
		show()
		return true
	end)
	return part
end
Fx.bloom = bloom

local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Include
ground.FilterDescendantsInstances = { workspace.Terrain }
ground.IgnoreWater = false
function Fx.below(at, reach)
	local hit = workspace:Raycast(at, Vector3.new(0, -reach, 0), ground)
	if hit then
		return hit.Position, hit.Normal, hit.Material == Enum.Material.Water
	end
	return nil
end

-- plates of ground thrown up around a hit
local function slabs(at, count, near, far, high)
	for i = 1, count do
		local angle = i / count * 2 * math.pi + (random() - 0.5) * 0.5
		local reach = near + random() * (far - near)
		local spot = at + Vector3.new(math.cos(angle) * reach, 0, math.sin(angle) * reach)
		local under, normal = Fx.below(spot + Vector3.new(0, 8, 0), 20)
		if under then
			local part, put = mesh("Slab" .. random(1, 4))
			local hit = workspace:Raycast(under + Vector3.new(0, 1, 0), Vector3.new(0, -3, 0), ground)
			local material = if hit then hit.Material else Enum.Material.Sand
			part.Material = if material == Enum.Material.Water then Enum.Material.Sand else material
			part.Color = workspace.Terrain:GetMaterialColor(part.Material)
			local size = 0.7 + random() * 0.9
			local flat = CFrame.new(under) * CFrame.Angles(0, -angle + math.pi / 2, 0)
			local lean, jump, t = rad(24 + random() * 34), high * (0.5 + random() * 0.8), -reach * 0.006
			put(flat * CFrame.new(0, -2, 0), size)
			Fx.every(function(dt)
				t += dt
				if t < 0 then
					return true
				elseif t > 2.9 then
					part:Destroy()
					return false
				end
				local rise = 1 - (1 - math.min(t / 0.13, 1)) ^ 3
				local hop = if t < 0.5 then math.sin(t / 0.5 * math.pi) * jump else 0
				local sunk = clamp((t - 1.9) / 1, 0, 1) ^ 2
				put(flat * CFrame.new(0, -1.1 + rise * 0.95 + hop - sunk * 1.6, 0) * CFrame.Angles(lean * rise, 0, hop * 0.3), size)
				return true
			end)
		end
	end
end

-- ---------- a big splash (bombs, the slam) ----------
function Fx.splash(at, normal, size, own, low)
	normal = normal or Vector3.yAxis
	local cf = facing(at, normal)
	local s = size / 20
	bloom("Burst", cf * CFrame.new(0, 1.5 * s, 0), 1.2 * s, 9 * s, 0.34, { hold = 0.25 })
	local tall = if low then 0.34 else 1 -- low: someone stands in it and must be seen
	bloom("Crown", cf, Vector3.new(2.4, 1, 2.4) * s, Vector3.new(7.4, 7.6 * tall, 7.4) * s, 0.85, { fall = true, hold = 0.6, ease = 2.4 })
	if not low then
		bloom("Crown", cf, Vector3.new(1.2, 2, 1.2) * s, Vector3.new(3.4, 12, 3.4) * s, 1.05, { fall = true, hold = 0.6, ease = 2.4 })
	end
	bloom("Wave", cf, Vector3.new(2, 2, 2) * s, Vector3.new(17, 4, 17) * s, 0.7, { hold = 0.35 })
	burst(at + normal * 0.3, normal, {
		{ "flash", 2, { Size = seq({ 0, 14 * s }, { 0.25, 34 * s }, { 1, 8 * s }) } },
		{ "star", 2, { Size = seq({ 0, 2 * s }, { 0.2, 26 * s }, { 1, 0 }) } },
		{ "ring", 1, { Size = seq({ 0, 4 * s }, { 0.35, 42 * s }, { 1, 60 * s }) } },
		{ "up", if low then 4 else 9, { Size = seq({ 0, (if low then 5 else 9) * s }, { 1, (if low then 11 else 19) * s }), Speed = range(8 * s, (if low then 22 else 34) * s), Lifetime = range(0.55, 0.95) } },
		{ "out", if low then 1 else 3, { Size = seq({ 0, 10 * s }, { 1, 30 * s }) } },
		{ "drops", 46, { Speed = range(36 * s + 10, 92 * s + 10), Size = seq({ 0, 1.7 * s + 0.4, 0.5 }, { 1, 0.4 }), SpreadAngle = Vector2.new(50, 50), Lifetime = range(0.7, 1.5) } },
		{ "beads", 30, { Speed = range(20, 66), Lifetime = range(0.7, 1.4) } },
		{ "mist", if low then 8 else 16, { Size = seq({ 0, 5 * s, 2 }, { 1, 17 * s, 4 }), Speed = range(12, 44) } },
	})
	light(at + normal * 3, 7, 46 * s + 8, 0.45)
	Screen.shake(0.62 * math.min(1.2, s), at)
end

-- ---------- jets ----------
local JETS = { "FootJetL", "FootJetR", "PalmJetL", "PalmJetR", "BackJetL", "BackJetR" }
local function strip(a, b, texture, width0, width1, long, speed, changes)
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a, b
	beam.FaceCamera = true
	beam.Texture, beam.TextureMode, beam.TextureLength, beam.TextureSpeed = texture, Enum.TextureMode.Wrap, long, speed
	beam.Width0, beam.Width1 = width0, width1
	beam.LightInfluence = 0
	beam.Segments = 1
	for key, value in changes or {} do
		beam[key] = value
	end
	beam.Parent = air
	return beam
end

-- what a suit trails: one set for each worn suit. levels: how hard each jet blows, 0 to 1.5
function Fx.jets(body)
	local set = { all = {}, level = {}, parts = {} }
	local function keep(x)
		table.insert(set.parts, x)
		return x
	end
	for _, name in JETS do
		local a, b = keep(spotOn(CFrame.identity)), keep(spotOn(CFrame.identity))
		local wide = if name:sub(1, 4) == "Foot" then 1 elseif name:sub(1, 4) == "Back" then 0.95 else 0.6
		local fade = seq({ 0, 0.05 }, { 0.5, 0.35 }, { 1, 1 })
		local jet = { a = a, b = b, wide = wide, level = 0,
			body = keep(strip(a, b, T.BeamCore, 1, 2, 9, 5, { Transparency = seq({ 0, 0 }, { 0.55, 0.12 }, { 1, 1 }), LightEmission = 0, Color = ColorSequence.new(Color3.fromRGB(110, 205, 255), BLUE), ZOffset = -0.05 })),
			core = keep(strip(a, b, T.BeamCore, 0.5, 0.7, 6, 5, { Transparency = fade, LightEmission = 0.6, ZOffset = 0.05 })),
			skin = keep(strip(a, b, T.BeamSkin, 0.8, 2.2, 5, 4.5, { Transparency = seq({ 0, 0 }, { 0.6, 0.15 }, { 1, 1 }), LightEmission = 0.35 })),
			drops = emitter("drops", a, { EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(10, 10), Speed = range(26, 44), Lifetime = range(0.25, 0.6), Size = seq({ 0, 0.9, 0.3 }, { 1, 0.25 }), Acceleration = Vector3.new(0, -40, 0) }),
			mist = emitter("mist", b, { EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(20, 20), Speed = range(6, 16), Size = seq({ 0, 0.8 }, { 1, 2.8 }), Lifetime = range(0.3, 0.6), Transparency = seq({ 0, 0.72 }, { 1, 1 }) }),
		}
		set.all[name] = jet
	end
	-- lines off the fins and the wings, and the sheet of water between the boots
	set.trails = {}
	for _, name in { "FinTipL", "FinTipR", "WingL", "WingR" } do
		local a, b = keep(spotOn(CFrame.identity)), keep(spotOn(CFrame.identity))
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a, b
		trail.Color = ColorSequence.new(WHITE, CYAN)
		trail.Transparency = seq({ 0, 0.15 }, { 1, 1 })
		trail.WidthScale = seq({ 0, 1 }, { 1, 0 })
		trail.LightInfluence, trail.LightEmission = 0, 0.3
		trail.FaceCamera = true
		trail.Lifetime = 0.45
		trail.Enabled = false
		trail.Parent = air
		keep(trail)
		table.insert(set.trails, { name = name, a = a, b = b, trail = trail })
	end
	local a, b = set.all.FootJetL.a, set.all.FootJetR.a
	local wake = Instance.new("Trail")
	wake.Attachment0, wake.Attachment1 = a, b
	wake.Texture, wake.TextureMode, wake.TextureLength = T.BeamSkin, Enum.TextureMode.Wrap, 14
	wake.Transparency = seq({ 0, 0.15 }, { 0.5, 0.45 }, { 1, 1 })
	wake.WidthScale = seq({ 0, 1.2 }, { 1, 4.2 })
	wake.LightInfluence, wake.LightEmission, wake.FaceCamera = 0, 0.25, true
	wake.Lifetime, wake.Enabled = 0.75, false
	wake.Parent = air
	set.wake = keep(wake)
	set.rain = emitter("drops", a, { EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(70, 70), Speed = range(2, 12), Lifetime = range(0.7, 1.3), Size = seq({ 0, 0.8, 0.3 }, { 1, 0.35 }), Acceleration = Vector3.new(0, -62, 0) })
	set.rainMist = emitter("mist", b, { Speed = range(1, 5), Lifetime = range(0.7, 1.2), Size = seq({ 0, 1.6 }, { 1, 5.5 }), Transparency = seq({ 0, 0.78 }, { 1, 1 }) })
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Range, lamp.Brightness, lamp.Shadows = CYAN, 13, 0, false
	lamp.Parent = keep(spotOn(CFrame.identity))
	set.lamp = lamp
	-- the helix of water round the body at full speed
	set.coil, set.putCoil = mesh("Helix")
	set.coil.Transparency = 1
	keep(set.coil)
	set.spin, set.coilShare, set.ground, set.waves = 0, 0, 0, 0

	-- power: { foot, palm, back }, wet: the trail waters, speed: studs a second
	function set.update(dt, power, wet, speed, boost, near)
		local lit = shine()
		local flicker = 1 + math.noise(os.clock() * 23, 7) * 0.18
		for name, jet in set.all do
			local want = power[name:sub(1, 4)] or 0
			jet.level += (want - jet.level) * (1 - math.exp(-dt * 11))
			local level = jet.level * flicker
			local on = level > 0.03 and near
			jet.core.Enabled, jet.skin.Enabled, jet.body.Enabled = on, on, on
			local from = body:at(name)
			jet.a.CFrame = from
			if on then
				local long = (1.6 + 6.6 * level) * jet.wide
				jet.b.CFrame = from * CFrame.new(0, -long, 0)
				jet.core.Width0, jet.core.Width1 = 0.9 * jet.wide, (0.8 + level * 0.8) * jet.wide
				jet.skin.Width0, jet.skin.Width1 = 1.2 * jet.wide, (1.7 + level * 2.1) * jet.wide
				jet.body.Width0, jet.body.Width1 = 1.5 * jet.wide, (1.8 + level * 2) * jet.wide
				jet.core.LightEmission = 0.35 + lit * 0.6
			end
			jet.drops.Rate = if on then 62 * level * jet.wide * few() else 0
			jet.mist.Rate = if on then 20 * level * jet.wide * few() else 0
		end
		local fast = near and speed > 30
		for _, entry in set.trails do
			local cf = body:at(entry.name)
			entry.a.CFrame, entry.b.CFrame = cf * CFrame.new(0, 0.11, 0), cf * CFrame.new(0, -0.11, 0)
			entry.trail.Enabled = fast
			entry.trail.Lifetime = clamp(speed / 190, 0.2, 0.7)
		end
		set.wake.Enabled = near and speed > 22 and power.Foot > 0.2
		set.rain.Rate = if wet and near then clamp(30 + speed * 1.1, 0, 130) * few() else 0
		set.rainMist.Rate = if wet and near and speed > 12 then 26 * few() else 0
		set.lamp.Parent.CFrame = body:at("Core")
		set.lamp.Brightness = if near then (0.5 + lit * 1.8) * (body.lit or 1) else 0
		set.boosted = if boost then (set.boosted or 0) + dt else 0
		set.coilShare += ((if boost and near and set.boosted < 0.55 then 1 else 0) - set.coilShare) * (1 - math.exp(-dt * 8))
		set.spin += dt * 14
		if set.coilShare > 0.02 then
			local way = if speed > 1 then body.velocity.Unit else Vector3.zAxis
			local middle = (body.frame * CFrame.new(0, 3, 0)).Position
			set.putCoil(CFrame.lookAt(middle + way * 4.4, middle - way * 9, if math.abs(way.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis) * CFrame.Angles(0, 0, set.spin), Vector3.new(3.1, 3.1, 1.9) * (0.7 + 0.3 * set.coilShare))
			set.coil.Transparency = 1 - 0.8 * set.coilShare
		elseif set.coil.Transparency < 1 then
			set.coil.Transparency = 1
		end
	end
	-- the jets on the ground below: spray in a circle when low, a rooster tail when fast, and the splashes of the watering trail
	function set.wash(dt, feet, speed, wet, velocity)
		set.ground += dt
		if set.ground < 0.07 then
			return
		end
		set.ground = 0
		local at, normal, pool = Fx.below(feet + Vector3.new(0, 1, 0), 52)
		if not at then
			return
		end
		local height = feet.Y - at.Y
		if height < 15 then
			local close = 1 - height / 15
			burst(at + normal * 0.25, normal, {
				{ if pool then "mist" else "dust", if pool then 2 else 1, { Speed = range(18, 34), SpreadAngle = Vector2.new(88, 88), Size = seq({ 0, 1.4 }, { 1, 5 + close * 3 }), Lifetime = range(0.5, 0.9), Transparency = seq({ 0, 0.62 }, { 1, 1 }) } },
				{ "ring", 1, { Size = seq({ 0, 2 }, { 1, 9 + close * 7 }), Lifetime = range(0.4), Transparency = seq({ 0, 0.45 + 0.3 * (1 - close) }, { 1, 1 }) } },
			})
		end
		if height < 11 and speed > 45 then
			burst(at + normal * 0.2, (normal * 1.4 - velocity.Unit * 0.6).Unit, {
				{ "up", 2, { Size = seq({ 0, 4 }, { 1, 10 }), Speed = range(10, 24) } }, { "drops", 7, { Speed = range(22, 50), SpreadAngle = Vector2.new(26, 26) } }, { "mist", 2, { Size = seq({ 0, 2 }, { 1, 8 }) } },
			})
		elseif wet and height < Config.Trail.Height and not pool then
			local spot = at + Vector3.new((random() - 0.5) * 9, 0, (random() - 0.5) * 9) - velocity * math.min(0.5, height / 60)
			local under, slope = Fx.below(spot + Vector3.new(0, 6, 0), 16)
			if under then
				burst(under + slope * 0.15, slope, { { "up", 1, { Size = seq({ 0, 1.6 }, { 1, 4 }), Lifetime = range(0.35, 0.5) } }, { "beads", 3, { Speed = range(8, 18), Size = seq({ 0, 0.25 }, { 1, 0.1 }) } } })
			end
		end
	end
	function set.destroy()
		for _, x in set.parts do
			x:Destroy()
		end
	end
	return set
end

-- ---------- the beam ----------
function Fx.beam()
	local set = { on = false, head = 0, tail = 0, width = 0, parts = {}, hitAt = nil, pulse = 0, clock = random() * 9 }
	local function keep(x)
		table.insert(set.parts, x)
		return x
	end
	local a, b = keep(spotOn(CFrame.identity)), keep(spotOn(CFrame.identity))
	local curl = {}
	local solid0 = NumberSequence.new(0)
	local core = keep(strip(a, b, T.BeamCore, 2, 2, 30, 7, { ZOffset = 0.3, Transparency = solid0 }))
	local skin = keep(strip(a, b, T.BeamSkin, 3, 3, 16, 8, { ZOffset = 0.15, Transparency = solid0 }))
	local water = keep(strip(a, b, T.BeamCore, 4, 4, 24, 6, { Transparency = solid0, LightEmission = 0, Color = ColorSequence.new(Color3.fromRGB(70, 178, 255), Color3.fromRGB(30, 130, 250)) }))
	local halo = keep(strip(a, b, T.BeamCore, 7, 7, 60, 3, { Transparency = NumberSequence.new(0.74), Color = ColorSequence.new(BLUE), ZOffset = -0.2 }))
	for i = 1, 3 do -- strands that whip round it
		local c, d = keep(spotOn(CFrame.identity)), keep(spotOn(CFrame.identity))
		curl[i] = { c = c, d = d, beam = keep(strip(c, d, T.Flow, 1, 1.4, 22, 5, { Segments = 26, ZOffset = 0.2, Transparency = solid0 })) }
		curl[i].beam.Texture = T.BeamSkin
	end
	local coil, putCoil = mesh("Helix")
	local coilEnd, putCoilEnd = mesh("Helix")
	keep(coil)
	keep(coilEnd)
	coil.Transparency, coilEnd.Transparency = 1, 1
	local muzzle = keep(spotOn(CFrame.identity)) -- its up is the way of the beam
	local hit = keep(spotOn(CFrame.identity))
	local rings = emitter("ring", muzzle, { Size = seq({ 0, 1.5 }, { 0.3, 4.5 }, { 1, 7 }), Speed = range(210), Lifetime = range(0.5), Transparency = seq({ 0, 0.1 }, { 0.6, 0.4 }, { 1, 1 }) })
	local spit = emitter("drops", muzzle, { SpreadAngle = Vector2.new(7, 7), Speed = range(90, 210), Lifetime = range(0.25, 0.7), Size = seq({ 0, 1.6, 0.5 }, { 1, 0.4 }), Acceleration = Vector3.new(0, -50, 0) })
	local flare = emitter("star", muzzle, { Size = seq({ 0, 1.4 }, { 0.3, 3.2 }, { 1, 0 }), LockedToPart = true, Lifetime = range(0.1, 0.16) })
	local bloomAt = emitter("flash", muzzle, { Size = seq({ 0, 1.7 }, { 1, 2.3 }), LockedToPart = true, Lifetime = range(0.08, 0.1), Transparency = seq({ 0, 0.35 }, { 1, 0.9 }), LightEmission = 0 })
	local recoil = emitter("mist", muzzle, { EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(50, 50), Speed = range(10, 24), Size = seq({ 0, 0.8 }, { 1, 3.4 }), Lifetime = range(0.25, 0.5) })
	local hits = {
		{ emitter("up", hit, { Size = seq({ 0, 6 }, { 1, 14 }), Speed = range(12, 34), SpreadAngle = Vector2.new(34, 34) }), 13 }, { emitter("out", hit, { Size = seq({ 0, 5 }, { 1, 13 }) }), 7 },
		{ emitter("drops", hit, { Speed = range(30, 84), SpreadAngle = Vector2.new(62, 62) }), 90 }, { emitter("beads", hit, { Speed = range(20, 60) }), 46 }, { emitter("mist", hit, { Size = seq({ 0, 3 }, { 1, 13 }), Speed = range(14, 34) }), 22 },
		{ emitter("flash", hit, { Size = seq({ 0, 9 }, { 1, 13 }), Lifetime = range(0.1, 0.15), Transparency = seq({ 0, 0.2 }, { 1, 1 }) }), 16 }, { emitter("star", hit, { Size = seq({ 0, 6 }, { 0.3, 15 }, { 1, 0 }), Lifetime = range(0.08, 0.14) }), 10 },
		{ emitter("ring", hit, { Size = seq({ 0, 3 }, { 1, 24 }), Lifetime = range(0.4) }), 6 },
	}
	local sizes = {}
	for i, entry in hits do
		sizes[i] = entry[1].Size
	end
	set.big = 1
	local lampA, lampB = Instance.new("PointLight"), Instance.new("PointLight")
	for lamp, at in { [lampA] = muzzle, [lampB] = hit } do
		lamp.Color, lamp.Range, lamp.Brightness, lamp.Shadows = CYAN, 26, 0, false
		lamp.Parent = at
	end
	-- charging: water drawn into the palm
	local drawn = emitter("beads", muzzle, { Shape = Enum.ParticleEmitterShape.Sphere, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, Speed = range(9, 15), Acceleration = Vector3.zero, Lifetime = range(0.2, 0.34), Size = seq({ 0, 0.1 }, { 0.5, 0.42 }, { 1, 0.05 }) })
	local orb, putOrb = mesh("Orb")
	keep(orb)
	orb.Transparency = 1

	-- charge: nil, or 0..1 while it gathers
	function set.charge(from, share)
		muzzle.CFrame = from
		drawn.Rate = if share then 90 * few() else 0
		if share then
			local size = (0.12 + 0.52 * share ^ 1.5) * (1 + math.sin(os.clock() * 60) * 0.06 * share)
			putOrb(from * CFrame.new(0, 0.55 * share + 0.25, 0) * CFrame.Angles(os.clock() * 7, os.clock() * 9, 0), size)
			orb.Transparency = 0.1
			lampA.Brightness = (0.4 + shine() * 4.5) * share
			flare.Rate = if share > 0.6 then 14 else 0
		else
			orb.Transparency = 1
		end
	end
	function set.fire()
		set.on, set.head, set.tail, set.struck = true, 0, 0, false
	end
	function set.stop()
		if set.on then
			set.on = false
			set.gone = 0
		end
	end
	-- from: the palm (its up is the way the palm faces), at: where it ends, solid: it hits something there
	function set.update(dt, from, at, normal, solid, near)
		set.clock += dt
		if not set.on and not set.gone then
			if set.quiet then
				return false
			end
			set.quiet = true
			for _, e in { rings, spit, bloomAt, recoil } do
				e.Rate = 0
			end
			if drawn.Rate <= 0 then
				flare.Rate = 0
				lampA.Brightness = 0
			end
			lampB.Brightness = 0
			for _, entry in hits do
				entry[1].Rate = 0
			end
			for _, x in set.parts do
				if x:IsA("Beam") then
					x.Enabled = false
				end
			end
			coil.Transparency, coilEnd.Transparency = 1, 1
			return false
		end
		set.quiet = false
		local lit = shine()
		local way = at - from.Position
		local long = way.Magnitude
		way = if long > 0.1 then way.Unit else from.UpVector
		if set.on then
			set.head = math.min(long, set.head + dt * 560)
			set.width += (1 - set.width) * (1 - math.exp(-dt * 22))
		else
			set.gone += dt
			set.width = math.max(0, 1 - set.gone / 0.16)
			set.tail = math.min(long, set.tail + dt * 620)
			if set.width <= 0 then
				set.gone = nil
			end
		end
		local reach = math.min(set.head, long)
		local arrived = reach >= long - 0.5
		local root = from.Position
		local start, stop = root + way * math.min(set.tail, reach), root + way * reach
		local frame = CFrame.lookAt(root, root + way, if math.abs(way.Y) > 0.97 then Vector3.xAxis else Vector3.yAxis)
		a.CFrame, b.CFrame = CFrame.new(start), CFrame.new(stop)
		local throb = 1 + math.noise(set.clock * 26, 1.7) * 0.22 + (if set.head < long then 0.35 else 0)
		local w = set.width * throb
		core.Width0, core.Width1 = 1.2 * w, 1.9 * w
		skin.Width0, skin.Width1 = 2.8 * w, 5 * w
		water.Width0, water.Width1 = 3.2 * w, 5.6 * w
		halo.Width0, halo.Width1 = 5 * w, 10 * w
		core.LightEmission, skin.LightEmission, halo.LightEmission = 0.45 + lit * 0.5, 0.3 + lit * 0.6, 0.2 + lit * 0.7
		for i, strand in curl do
			local turn = set.clock * (9 + i * 2.3) + i * 2.1
			local bow = (1.6 + i * 0.5) * w
			local out = Vector3.new(math.cos(turn), math.sin(turn), 0)
			-- the strand leaves to one side and comes in from the other: an S that whirls
			strand.c.CFrame = CFrame.fromMatrix(start, frame:VectorToWorldSpace((Vector3.new(0, 0, -1) + out * bow / math.max(reach * 0.4, 1)).Unit), frame:VectorToWorldSpace(Vector3.new(-out.Y, out.X, 0)))
			strand.d.CFrame = CFrame.fromMatrix(stop, frame:VectorToWorldSpace((Vector3.new(0, 0, -1) + out * bow / math.max(reach * 0.4, 1)).Unit), frame:VectorToWorldSpace(Vector3.new(-out.Y, out.X, 0)))
			strand.beam.CurveSize0, strand.beam.CurveSize1 = reach * 0.4, reach * 0.4
			strand.beam.Width0, strand.beam.Width1 = 0.9 * w, 1.9 * w
			strand.beam.LightEmission = 0.25 + lit * 0.5
		end
		for _, x in set.parts do
			if x:IsA("Beam") then
				x.Enabled = near ~= false and reach > 1
			end
		end
		local first = math.min(reach, 26)
		putCoil(frame * CFrame.new(0, 0, -math.min(set.tail, reach)) * CFrame.Angles(0, 0, -set.clock * 17), Vector3.new(1.7 * w, 1.7 * w, first / 10))
		coil.Transparency = if set.on and reach > 6 then 0.12 else 1
		if arrived and reach > 54 then
			putCoilEnd(frame * CFrame.new(0, 0, -reach + 26) * CFrame.Angles(0, 0, -set.clock * 15), Vector3.new(2.5 * w, 2.5 * w, 2.6))
			coilEnd.Transparency = if set.on then 0.15 else 1
		else
			coilEnd.Transparency = 1
		end
		muzzle.CFrame = facing(root, way)
		local share = few()
		local on = set.on
		rings.Rate = if on then 9 else 0
		rings.Lifetime = range(clamp(reach / 210, 0.1, 1.2))
		spit.Rate, recoil.Rate, flare.Rate, bloomAt.Rate = if on then 70 * share else 0, if on then 22 * share else 0, if on then 16 else 0, if on then 14 else 0
		lampA.Brightness = (0.5 + lit * 5) * w
		local wet = on and arrived and solid
		hit.CFrame = facing(stop + (normal or Vector3.yAxis) * 0.4, normal or -way)
		for _, entry in hits do
			entry[1].Rate = if wet then entry[2] * share else 0
		end
		-- what it hits close by splashes smaller, so the one who fires it still sees something
		local big = clamp(long / 55, 0.4, 1.15)
		if math.abs(big - set.big) > 0.1 then
			set.big = big
			for i, entry in hits do
				local keys = {}
				for _, k in sizes[i].Keypoints do
					table.insert(keys, NumberSequenceKeypoint.new(k.Time, k.Value * big, k.Envelope * big))
				end
				entry[1].Size = NumberSequence.new(keys)
			end
		end
		lampB.Brightness = if wet then (1 + lit * 6) * throb else 0
		set.stopAt = stop
		if wet then
			if not set.struck then
				set.struck = true
				if set.onStrike then
					set.onStrike(stop, normal)
				end
				bloom("Burst", hit.CFrame, 1.5 * big, 7 * big, 0.3, { hold = 0.2 })
				bloom("Wave", hit.CFrame, 2 * big, Vector3.new(12, 3, 12) * big, 0.6, { hold = 0.3 })
			end
			set.pulse -= dt
			if set.pulse <= 0 then
				set.pulse = 0.11
				bloom("Crown", hit.CFrame, Vector3.new(1.4, 1, 1.4) * big, Vector3.new(3.2 + random() * 1.6, 2.6 + random() * 2.4, 3.2 + random() * 1.6) * big, 0.36, { fall = true, hold = 0.5, ease = 2 })
				if random() < 0.35 then
					bloom("Wave", hit.CFrame, Vector3.new(2, 1.5, 2) * big, Vector3.new(10, 1.6, 10) * big, 0.5, { hold = 0.2 })
				end
			end
		end
		return true
	end
	function set.destroy()
		for _, x in set.parts do
			x:Destroy()
		end
	end
	return set
end

-- ---------- bombs ----------
-- the ball itself: clear water outside, a bright storm of it inside, currents winding round, and for a big one rings (radius 1 = the ball)
local function ball()
	local set = { t = random() * 9, parts = {} }
	local function piece(name)
		local part, put = mesh(name)
		part.Transparency = 1
		table.insert(set.parts, part)
		return part, put
	end
	local water, putWater = piece("Orb")
	local storm, putStorm = piece("OrbStorm")
	local shell, putShell = piece("BombShell")
	local rings, putRings = piece("BombRings")
	-- radius in studs, power 0 to 1, clear: 0 as it is, 1 gone
	function set.put(dt, at, radius, power, clear)
		set.t += dt * (1 + power * 1.3)
		local t = set.t
		local throb = 1 + math.sin(t * 21) * 0.025 + math.noise(t * 5, 2) * 0.05
		local r = radius * throb
		putWater(CFrame.new(at) * CFrame.Angles(t * 1.9, t * 2.6, 0), r * (1 + 0.04 * math.sin(t * 13)))
		putStorm(CFrame.new(at) * CFrame.Angles(-t * 3.1, t * 1.7, t * 2.2), r * (0.8 + 0.04 * math.sin(t * 17)))
		putShell(CFrame.new(at) * CFrame.Angles(0.35, t * 7.5, 0.2), r * 1.02)
		putRings(CFrame.new(at) * CFrame.Angles(0.15 * math.sin(t * 2), -t * 5.2, 0.2 * math.cos(t * 1.7)), r * (0.92 + 0.05 * math.sin(t * 9)))
		clear = clear or 0
		water.Transparency = 1 - 0.62 * (1 - clear)
		storm.Transparency = 1 - (0.75 + 0.25 * power) * (1 - clear)
		shell.Transparency = 1 - (0.95 - 0.1 * math.sin(t * 11)) * (1 - clear)
		rings.Transparency = 1 - 0.95 * clamp((power - 0.3) / 0.25, 0, 1) * (1 - clear)
	end
	function set.hide()
		for _, part in set.parts do
			part.Transparency = 1
		end
	end
	function set.destroy()
		for _, part in set.parts do
			part:Destroy()
		end
	end
	return set
end
local function size(power)
	local small, big = Config.Bomb.Orb[1], Config.Bomb.Orb[2]
	return small + (big - small) * power
end

-- the bomb growing in the raised hand: water torn out of the ground and the air into it, rings closing in at the feet, and light
function Fx.charge(body)
	local set = { on = false, share = 0, pulse = 0, sizes = -1 }
	local things = {}
	local function keep(x)
		table.insert(things, x)
		return x
	end
	local heart = keep(spotOn(CFrame.identity)) -- the middle of the ball
	local drawn = emitter("beads", heart, { Shape = Enum.ParticleEmitterShape.Sphere, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, Acceleration = Vector3.zero, Drag = -1.5 })
	local streaks = emitter("drops", heart, { Shape = Enum.ParticleEmitterShape.Sphere, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, Acceleration = Vector3.zero, SpreadAngle = Vector2.new(12, 12) })
	local halo = emitter("flash", heart, { LockedToPart = true, Lifetime = range(0.16, 0.2), ZOffset = -2, Transparency = seq({ 0, 1 }, { 0.5, 0.5 }, { 1, 1 }) })
	local stars = emitter("star", heart, { LockedToPart = true })
	local drip = emitter("beads", heart, { EmissionDirection = Enum.NormalId.Bottom, Speed = range(2, 10), SpreadAngle = Vector2.new(60, 60) })
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Brightness, lamp.Range, lamp.Shadows = CYAN, 0, 20, false
	lamp.Parent = heart
	-- ropes of water from the ground into the ball
	local ropes = {}
	for i = 1, 5 do
		local a, b = keep(spotOn(CFrame.identity)), keep(spotOn(CFrame.identity))
		local foot = keep(spotOn(CFrame.identity))
		ropes[i] = { a = a, b = b, foot = foot, turn = i / 5 * 2 * math.pi, skin = keep(strip(a, b, T.BeamSkin, 1, 0.3, 7, 3.4, { Segments = 18, Transparency = NumberSequence.new(1), ZOffset = 0.1 })),
			core = keep(strip(a, b, T.BeamCore, 1, 0.3, 9, 3.4, { Segments = 18, Transparency = NumberSequence.new(1), LightEmission = 0, Color = ColorSequence.new(Color3.fromRGB(80, 190, 255), BLUE) })), spray = emitter("up", foot, { Size = seq({ 0, 1.4 }, { 1, 3.4 }), Lifetime = range(0.3, 0.5) }) }
	end
	local orb = ball()
	local function quiet()
		for _, e in { drawn, streaks, halo, stars, drip } do
			e.Rate = 0
		end
		for _, rope in ropes do
			rope.spray.Rate = 0
			rope.skin.Enabled, rope.core.Enabled = false, false
		end
		lamp.Brightness = 0
		orb.hide()
	end
	quiet()
	function set.start()
		set.on, set.age, set.pulse, set.sizes, set.flash = true, 0, 0, -1, 0
	end
	function set.full()
		set.flash = 1
		local at, r = heart.CFrame.Position, size(set.share)
		burst(at, nil, { { "star", 2, { Size = seq({ 0, r }, { 0.25, r * 6 }, { 1, 0 }), Lifetime = range(0.3, 0.42) } }, { "flash", 2, { Size = seq({ 0, r * 2 }, { 0.3, r * 5 }, { 1, r }) } }, { "drops", 26, { SpreadAngle = Vector2.new(180, 180) } }, { "ring", 1, { Size = seq({ 0, r }, { 1, r * 9 }), Lifetime = range(0.45) } } })
		bloom("Burst", CFrame.new(at), r * 0.8, r * 2.5, 0.26, { hold = 0.2 })
		local ground_, normal = Fx.below(body.base.Position, 14)
		if ground_ then
			bloom("Breaker", facing(ground_, normal), 1.2, Vector3.new(8, 3, 8), 0.6, { hold = 0.3, fall = true })
			burst(ground_ + normal * 0.2, normal, { { "ring", 1, { Size = seq({ 0, 4 }, { 1, 30 }) } }, { "dust", 10 } })
		end
	end
	-- apart: it is let go without being thrown, and falls down as plain water
	function set.stop(apart)
		if not set.on then
			return
		end
		set.on = false
		quiet()
		if apart then
			local at, r = heart.CFrame.Position, size(set.share)
			burst(at, -Vector3.yAxis, { { "drops", 24, { Speed = range(2, 16), SpreadAngle = Vector2.new(120, 120) } }, { "out", 2, { Size = seq({ 0, r * 2 }, { 1, r * 5 }) } }, { "beads", 20, { Speed = range(2, 14) } }, { "mist", 5 } })
		end
	end
	function set.update(dt, share, near)
		if not set.on or not body.world.HandR then
			return
		end
		set.share = share
		set.age += dt
		set.flash *= math.exp(-dt * 6)
		local r = size(share) * clamp(set.age / 0.3, 0.12, 1) * (1 + set.flash * 0.18)
		local at = body:ball(r)
		heart.CFrame = CFrame.new(at)
		if not near then
			quiet()
			return
		end
		orb.put(dt, at, r, share)
		local lit, few_ = shine(), few()
		lamp.Brightness, lamp.Range = (0.6 + lit * 4) * (0.3 + share), 16 + 20 * share
		drawn.Rate, streaks.Rate, halo.Rate, stars.Rate, drip.Rate = (50 + 90 * share) * few_, (26 + 60 * share) * few_, 9, if share > 0.5 then 5 else 0, 12 * share * few_
		if math.abs(share - set.sizes) > 0.07 then
			set.sizes = share
			local reach = 5 + r * 2.6
			drawn.Speed, drawn.Lifetime, drawn.Size = range(reach * 1.5, reach * 2.2), range(0.3, 0.46), seq({ 0, 0.1 }, { 0.5, 0.4 + share * 0.5 }, { 1, 0.1 })
			streaks.Speed, streaks.Lifetime, streaks.Size = range(reach * 2, reach * 2.8), range(0.22, 0.34), seq({ 0, 0.2 }, { 0.5, 0.7 + share }, { 1, 0.1 })
			halo.Size = seq({ 0, r * 3 }, { 0.5, r * 4.4 }, { 1, r * 3 })
			stars.Size = seq({ 0, r }, { 0.3, r * 3.2 }, { 1, 0 })
		end
		-- the ropes whirl round and climb
		local under, normal = Fx.below(body.base.Position, 30)
		local feet = body.base.Position - Vector3.new(0, 3, 0)
		for i, rope in ropes do
			rope.turn += dt * (1.6 + 2.6 * share)
			local wide = 5.2 + i % 2 * 1.6 - share * 1.2
			local out = Vector3.new(math.cos(rope.turn), 0, math.sin(rope.turn))
			local along = Vector3.new(-out.Z, 0, out.X)
			local spot = feet + out * wide
			local ground_, slope = nil, nil
			if under then
				ground_, slope = Fx.below(spot + Vector3.new(0, 4, 0), 34)
			end
			local from = ground_ or spot - Vector3.new(0, 2, 0)
			local live = clamp((share * 5.5 - (i - 1) * 0.75) * 1.4, 0, 1)
			rope.a.CFrame = CFrame.fromMatrix(from, (Vector3.yAxis * 1.1 + along * 0.8).Unit, out)
			rope.b.CFrame = CFrame.fromMatrix(at + out * r * 0.7, (-out * 1.0 + along * 0.5 + Vector3.new(0, 0.5, 0)).Unit, Vector3.yAxis)
			rope.foot.CFrame = facing(from, slope or Vector3.yAxis)
			rope.spray.Rate = if ground_ and live > 0.3 then 9 * few_ else 0
			local long = (at - from).Magnitude
			for _, beam in { rope.skin, rope.core } do
				beam.Enabled = live > 0.02
				beam.CurveSize0, beam.CurveSize1 = long * 0.55, long * 0.4
			end
			rope.skin.Width0, rope.skin.Width1 = (0.9 + share * 0.9) * live, 0.5 + share * 0.5
			rope.core.Width0, rope.core.Width1 = (0.7 + share * 0.6) * live, 0.4 + share * 0.3
			rope.skin.LightEmission = 0.25 + lit * 0.5
			rope.skin.Transparency = seq({ 0, 1 - 0.7 * live }, { 0.3, 1 - live }, { 1, 1 - 0.8 * live })
			rope.core.Transparency = seq({ 0, 1 - 0.5 * live }, { 0.3, 1 - 0.7 * live }, { 1, 1 - 0.6 * live })
		end
		set.pulse -= dt
		if set.pulse <= 0 and under then
			set.pulse = 0.34 - 0.14 * share
			burst(under + normal * 0.2, normal, { { "ring", 1, { Size = seq({ 0, 12 + 14 * share }, { 1, 3 }), Lifetime = range(0.45), Transparency = seq({ 0, 1 }, { 0.4, 0.35 }, { 1, 0.7 }) } }, { "dust", 2, { Speed = range(6, 14), Size = seq({ 0, 1 }, { 1, 4 }) } } })
		end
	end
	function set.destroy()
		orb.destroy()
		for _, x in things do
			x:Destroy()
		end
	end
	return set
end

-- some seconds from now, on the effects' own clock
local function after(seconds, act)
	Fx.every(function(dt)
		seconds -= dt
		if seconds > 0 then
			return true
		end
		act()
		return false
	end)
end
-- a tower of water shoots up, hangs there, and comes down as rain
local function tower(cf, high, wide, seconds)
	local part, put = mesh("Tower")
	local t, spin = 0, random() * 6
	local function show()
		local up = 1 - (1 - clamp(t / (seconds * 0.24), 0, 1)) ^ 3
		local down = clamp((t / seconds - 0.46) / 0.54, 0, 1)
		put(cf * CFrame.new(0, -high * 0.1 * down, 0) * CFrame.Angles(0, spin + t * 1.5, 0), Vector3.new(wide * (0.55 + 0.45 * up + down * 0.5), high * up * (1 - down ^ 1.7 * 0.62), wide * (0.55 + 0.45 * up + down * 0.5)))
		part.Transparency = 0.04 + 0.96 * clamp((down - 0.35) / 0.65, 0, 1)
	end
	show()
	Fx.every(function(dt)
		t += dt
		if t >= seconds then
			part:Destroy()
			return false
		end
		show()
		return true
	end)
end

-- where a bomb comes down. radius: what turns green (and how big all of this is). power: 0 a small one, 1 a full one
function Fx.blast(at, normal, radius, power, own, solid)
	normal = normal or Vector3.yAxis
	local cf = facing(at, normal)
	local up = facing(at, (normal + Vector3.yAxis * 1.2).Unit)
	local s = radius / 20
	local function go()
		local V = Vector3.new
		-- the front of the blast, the crack in the middle of it
		bloom("Dome", cf, V(1, 1, 1) * s, V(15, 12, 15) * s, 0.5 + 0.15 * power, { hold = 0.1, clear = 0.3, ease = 3.4 })
		bloom("Burst", cf * CFrame.new(0, s, 0), 2 * s, 11 * s, 0.34, { hold = 0.3 })
		bloom("Burst", cf * CFrame.new(0, s, 0), 1 * s, 7 * s, 0.5, { hold = 0.35 })
		-- tongues of water, the tower, and solid drops thrown out of it
		bloom("Petals", cf, V(2, 1, 2) * s, V(7, 8, 7) * s, 0.85 + 0.25 * power, { fall = true, hold = 0.6, ease = 2.6 })
		bloom("Petals", cf * CFrame.Angles(0, 0.4, 0), V(1, 2, 1) * s, V(4, 12, 4) * s, 1 + 0.25 * power, { fall = true, hold = 0.6, ease = 2.6 })
		tower(up, (5.4 + 2 * power) * s, (3 + 0.5 * power) * s, 1.15 + 0.65 * power)
		bloom("Beads", up, V(3, 3, 3) * s, V(17, 19, 17) * s, 1.05, { fall = true, hold = 0.7, ease = 2.4, spin = 0.6 })
		-- the wave over the ground, as far as it will be green, and another behind it
		local run = 0.75 + 0.35 * power
		bloom("Breaker", cf, V(2, 3, 2) * s, V(15.8, 6.5, 15.8) * s, run, { fall = true, hold = 0.5, ease = 2 })
		after(0.17, function()
			bloom("Breaker", cf, V(2, 3, 2) * s, V(11.5, 4.6, 11.5) * s, run, { fall = true, hold = 0.5, ease = 2 })
		end)
		burst(at + normal * 0.3, normal, {
			{ "flash", 2, { Size = seq({ 0, 16 * s }, { 0.25, 36 * s }, { 1, 9 * s }) } },
			{ "star", 2, { Size = seq({ 0, 3 * s }, { 0.2, 30 * s }, { 1, 0 }), Lifetime = range(0.26, 0.4) } },
			{ "ring", 1, { Size = seq({ 0, 4 * s }, { 0.35, 42 * s }, { 1, 58 * s }) } }, { "ring", 1, { Size = seq({ 0, 2 * s }, { 0.35, 24 * s }, { 1, 40 * s }), Lifetime = range(0.8) } },
			{ "up", 8, { Size = seq({ 0, 8 * s }, { 1, 18 * s }), Speed = range(12 * s, 40 * s), Lifetime = range(0.6, 1.05) } },
			{ "out", 2, { Size = seq({ 0, 10 * s }, { 1, 30 * s }) } },
			{ "drops", 44 + 34 * power, { Speed = range(30 * s + 12, 74 * s + 20), Size = seq({ 0, 1.3 * s + 0.5, 0.5 }, { 1, 0.4 }), SpreadAngle = Vector2.new(54, 54), Lifetime = range(0.8, 1.7) } },
			{ "beads", 30 + 24 * power, { Speed = range(20, 50 * s + 20), Size = seq({ 0, 0.5 * s + 0.2, 0.3 }, { 1, 0.15 }), Lifetime = range(0.8, 1.6) } },
			{ "mist", 14 + 8 * power, { Size = seq({ 0, 5 * s, 2 }, { 1, 16 * s, 4 }), Speed = range(14, 30 * s + 14) } },
		})
		light(at + normal * 4 * s, 9, clamp(44 * s + 8, 20, 60), 0.55)
		if solid then
			burst(at + normal * 0.14, normal, { { "cracks", 1, { Size = seq({ 0, 9 * s }, { 0.05, 21 * s }, { 1, 22 * s }), Lifetime = range(2.4, 3) } }, { "dust", 16, { Size = seq({ 0, 3 * s, 1 }, { 1, 12 * s, 3 }), Speed = range(18, 30 * s + 18) } } })
			slabs(at, 8 + math.floor(8 * power), 4 * s, 9 * s, 2.4 * s)
		end
		-- the tower comes down again
		after(0.55 + 0.2 * power, function()
			local cloud = spotOn(CFrame.new(at + Vector3.new(0, 17 * s, 0)))
			local rain = emitter("drops", cloud, { EmissionDirection = Enum.NormalId.Bottom, Speed = range(4, 26), SpreadAngle = Vector2.new(68, 68), Lifetime = range(0.7, 1.2), Size = seq({ 0, 1, 0.4 }, { 1, 0.5 }), Acceleration = Vector3.new(0, -80, 0) })
			rain.Rate = (60 + 110 * power) * few()
			local splat = spotOn(cf * CFrame.new(0, 0.4, 0))
			local patter = emitter("up", splat, { Size = seq({ 0, 1.6 * s }, { 1, 4.4 * s }), Speed = range(2, 8), Lifetime = range(0.35, 0.55), SpreadAngle = Vector2.new(70, 70) })
			patter.Rate = 12 * few()
			after(0.5 + 0.7 * power, function()
				rain.Rate, patter.Rate = 0, 0
			end)
			Debris:AddItem(cloud, 4)
			Debris:AddItem(splat, 4)
		end)
		Screen.shake(0.34 + 0.3 * power, at)
	end
	if power > 0.35 then
		-- a big one draws itself together for a blink before it goes off
		local orb = ball()
		local t, r = 0, size(power)
		burst(at + normal * r * 0.5, normal, { { "ring", 1, { Size = seq({ 0, 22 * s }, { 1, 1 }), Lifetime = range(0.1) } }, { "star", 1, { Size = seq({ 0, 2 }, { 0.5, 12 * s }, { 1, 16 * s }), Lifetime = range(0.1) } } })
		Fx.every(function(dt)
			t += dt
			if t >= 0.1 then
				orb.destroy()
				go()
				return false
			end
			local p = t / 0.1
			orb.put(dt, at + normal * r * 0.5, r * (1 + 0.2 * p) * (1 - p ^ 3 * 0.85), power)
			return true
		end)
	else
		go()
	end
end

function Fx.bomb(origin, velocity, character, own, power, done)
	local seconds, at, normal, material = Bombs.path(origin, velocity, character)
	local radius = Config.Bomb.Radius + (Config.Bomb.BigRadius - Config.Bomb.Radius) * power
	local r = size(power)
	local orb = ball()
	local a, b, c = spotOn(CFrame.identity), spotOn(CFrame.identity), spotOn(CFrame.identity)
	local trails = {}
	for i = 1, 2 do -- a broad bright tail and a wide soft one
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1, trail.FaceCamera = a, b, true
		trail.Texture, trail.TextureMode, trail.TextureLength = if i == 1 then T.BeamSkin else T.BeamCore, Enum.TextureMode.Wrap, 10 + r * 4
		trail.Lifetime, trail.LightInfluence, trail.LightEmission = 0.36 + 0.14 * power, 0, if i == 1 then 0.3 else 0
		trail.Color = if i == 1 then ColorSequence.new(WHITE) else ColorSequence.new(Color3.fromRGB(90, 196, 255), BLUE)
		trail.Transparency, trail.WidthScale = seq({ 0, if i == 1 then 0 else 0.25 }, { 1, 1 }), seq({ 0, if i == 1 then 1 else 1.25 }, { 1, 0.1 })
		trail.Parent = air
		trails[i] = trail
	end
	local drops = emitter("drops", c, { Speed = range(4, 12 + 8 * r), SpreadAngle = Vector2.new(180, 180), Lifetime = range(0.3, 0.8), Size = seq({ 0, 0.5 + 0.3 * r }, { 1, 0.2 }) })
	local mist = emitter("mist", c, { Speed = range(1, 5), Size = seq({ 0, 1.3 * r }, { 1, 3.4 * r }), Lifetime = range(0.3, 0.7), Transparency = seq({ 0, 0.68 }, { 1, 1 }) })
	local halo = emitter("flash", c, { LockedToPart = true, Size = seq({ 0, r * 3 }, { 0.5, r * 4.4 }, { 1, r * 3 }), Lifetime = range(0.14, 0.18), ZOffset = -2, Transparency = seq({ 0, 1 }, { 0.5, 0.5 }, { 1, 1 }) })
	drops.Rate, mist.Rate, halo.Rate = (70 + 60 * power) * few(), 40 * few(), 10
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Range, lamp.Brightness = CYAN, 16 + 18 * power, 0.5 + shine() * 3.5
	lamp.Parent = c
	local way = velocity.Unit
	burst(origin, way, { { "flash", 1, { Size = seq({ 0, 3 * r }, { 1, 2 * r }) } }, { "ring", 1, { Size = seq({ 0, r }, { 1, 7 * r }), Lifetime = range(0.3) } }, { "drops", 16 + 14 * power, { SpreadAngle = Vector2.new(28, 28), Speed = range(30, 76) } }, { "mist", 6, { Size = seq({ 0, r }, { 1, 3.4 * r }) } } })
	if power > 0.3 then
		bloom("Wave", facing(origin, -way), r * 0.7, Vector3.new(r * 3, r * 1.6, r * 3), 0.4, { hold = 0.25 })
	end
	local t, puff = 0, 0
	Fx.every(function(dt)
		t += dt
		if t >= seconds then
			orb.destroy()
			for _, trail in trails do
				trail.Enabled = false
				Debris:AddItem(trail, 1)
			end
			drops.Rate, mist.Rate, halo.Rate = 0, 0, 0
			lamp:Destroy()
			for _, x in { a, b, c } do
				Debris:AddItem(x, 1)
			end
			Fx.blast(at, normal, radius, power, own, Fx.ground(material))
			if power > 0.35 then
				Sound.play("BombBlast", at, 0.75 + 0.35 * power, 1.1 - 0.12 * power)
			else
				Sound.play(if random() < 0.5 then "Bomb1" else "Bomb2", at, 1, 0.94 + random() * 0.12)
			end
			if done then
				done(at, normal)
			end
			return false
		end
		local here = Bombs.at(origin, velocity, t)
		orb.put(dt, here, r, power)
		c.CFrame = CFrame.new(here)
		a.CFrame, b.CFrame = CFrame.new(here + Vector3.new(0, r * 0.85, 0)), CFrame.new(here - Vector3.new(0, r * 0.85, 0))
		puff -= dt
		if power > 0.3 and puff <= 0 then -- hoops of water left behind in the air
			puff = 0.085
			local going = (velocity - Vector3.new(0, Config.Bomb.Gravity * t, 0)).Unit
			bloom("Wave", facing(here, -going), r * 0.55, Vector3.new(r * 1.5, r * 0.8, r * 1.5), 0.42, { hold = 0.2, clear = 0.25 })
		end
		return true
	end)
	return seconds
end
-- a small one growing in either hand for the moment before a quick throw
function Fx.gather(body, which, seconds)
	local orb, t = ball(), 0
	Fx.every(function(dt)
		t += dt
		if t >= seconds or body.gone or not body.world.Chest then
			orb.destroy()
			return false
		end
		orb.put(dt, body:at("Bomb" .. which).Position, 0.15 + (size(0) - 0.15) * (t / seconds) ^ 0.7, 0)
		return true
	end)
end
function Fx.ground(material)
	return material ~= nil and material ~= Enum.Material.Water
end

-- ---------- flying off, full speed, coming down ----------
function Fx.takeOff(feet)
	local at, normal, pool = Fx.below(feet + Vector3.new(0, 2, 0), 12)
	if not at then
		return
	end
	local cf = facing(at, normal)
	bloom("Crown", cf, Vector3.new(1.6, 1, 1.6), Vector3.new(4, 4.4, 4), 0.6, { fall = true, hold = 0.5 })
	bloom("Wave", cf, 1.4, Vector3.new(9, 2.4, 9), 0.55, { hold = 0.3 })
	burst(at + normal * 0.3, normal, { { "ring", 1, { Size = seq({ 0, 2 }, { 1, 24 }) } }, { "up", 5, { Size = seq({ 0, 5 }, { 1, 11 }), Speed = range(8, 22) } }, { "drops", 24 }, { "mist", 9 }, { if pool then "mist" else "dust", 10 } })
	Screen.shake(0.34, at)
end
function Fx.boost(body, velocity)
	local middle = (body.frame * CFrame.new(0, 3, 0)).Position
	local way = if velocity.Magnitude > 1 then velocity.Unit else body.base.LookVector
	local cf = facing(middle - way * 1.5, -way)
	bloom("Wave", cf, 1.4, Vector3.new(8.5, 7, 8.5), 0.42, { hold = 0.25 })
	bloom("Wave", cf * CFrame.new(0, 4, 0), 1, Vector3.new(5.5, 6, 5.5), 0.5, { hold = 0.25 })
	bloom("Burst", cf, 0.8, 4.4, 0.24, { hold = 0.2 })
	burst(middle - way * 2, -way, { { "ring", 2, { Size = seq({ 0, 2 }, { 1, 22 }), Lifetime = range(0.35, 0.5), Speed = range(4, 22) } }, { "flash", 1 }, { "drops", 30, { SpreadAngle = Vector2.new(42, 42), Speed = range(20, 70) } }, { "mist", 12, { SpreadAngle = Vector2.new(50, 50) } } })
end
function Fx.slam(feet, own)
	local at, normal, pool = Fx.below(feet + Vector3.new(0, 3, 0), 14)
	if not at then
		return
	end
	Fx.splash(at, normal, 19, own, true)
	if not pool then
		burst(at + normal * 0.12, normal, { { "cracks", 1 }, { "dust", 22 } })
		slabs(at, 11, 4, 8.5, 1.8)
	end
	Screen.shake(0.9, at)
end
function Fx.land(feet)
	local at, normal = Fx.below(feet + Vector3.new(0, 2, 0), 10)
	if at then
		burst(at + normal * 0.2, normal, { { "ring", 1, { Size = seq({ 0, 1 }, { 1, 13 }), Lifetime = range(0.4) } }, { "dust", 7, { Size = seq({ 0, 1.4 }, { 1, 5 }), Speed = range(10, 22) } }, { "up", 2, { Size = seq({ 0, 2.5 }, { 1, 5 }) } }, { "beads", 10 } })
		Screen.shake(0.2, at)
	end
end
function Fx.foot(at)
	burst(at + Vector3.new(0, 0.1, 0), nil, { { "dust", 2, { Size = seq({ 0, 0.5 }, { 1, 2 }), Speed = range(3, 8), Lifetime = range(0.3, 0.6), Transparency = seq({ 0, 0.6 }, { 1, 1 }) } }, { "beads", 3, { Speed = range(5, 12), Size = seq({ 0, 0.2 }, { 1, 0.08 }), Lifetime = range(0.25, 0.5) } } })
end

-- ---------- the suit comes on ----------
function Fx.suitUp(body, feet, from, own)
	local at, normal, pool = Fx.below(feet + Vector3.new(0, 3, 0), 12)
	at, normal = at or feet, normal or Vector3.yAxis
	local cf = facing(at, normal)
	local flat = CFrame.new(at)
	local gone = false
	local things = {}
	local function keep(x)
		table.insert(things, x)
		return x
	end
	-- the column: two ropes of water round a white-hot middle, and the storm round it
	local low, high = keep(spotOn(flat)), keep(spotOn(flat))
	local wall = keep(strip(low, high, T.BeamSkin, 8, 9, 15, 3.4, { Transparency = NumberSequence.new(1), ZOffset = -1 }))
	local middle = keep(strip(low, high, T.BeamCore, 5, 6, 40, 4, { Transparency = NumberSequence.new(1), ZOffset = -0.5 }))
	local vortex, putVortex = mesh("Vortex")
	local orbit, putOrbit = mesh("Orbit")
	local orbit2, putOrbit2 = mesh("Orbit")
	for _, x in { vortex, orbit, orbit2 } do
		x.Transparency = 1
		keep(x)
	end
	local base = keep(spotOn(cf * CFrame.new(0, 0.3, 0)))
	local spray = emitter("drops", base, { SpreadAngle = Vector2.new(16, 16), Speed = range(40, 78), Shape = Enum.ParticleEmitterShape.Disc, Lifetime = range(0.5, 1) })
	local fog = emitter("mist", base, { Speed = range(14, 30), SpreadAngle = Vector2.new(85, 85), Size = seq({ 0, 2 }, { 1, 9 }) })
	local spout = emitter("up", base, { Size = seq({ 0, 4 }, { 1, 9 }), Speed = range(10, 22) })
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Range, lamp.Brightness, lamp.Shadows = CYAN, 44, 0, false
	lamp.Parent = keep(spotOn(flat * CFrame.new(0, 5, 0)))
	local done = {}
	local function once(name, t, when, act)
		if t >= when and not done[name] then
			done[name] = true
			if from <= when + 0.25 then -- what lies before the short version's start is left out
				act()
			end
		end
	end
	local start = math.max(0.05, from)
	if own then
		Screen.darken(0.85)
	end
	local t = from
	local ended = false
	Fx.every(function(dt)
		if body.gone then
			ended = true
		end
		t = if body.up then body.up.at else t + dt
		if ended or t > 4.2 then
			for _, x in things do
				if x:IsA("Attachment") then
					Debris:AddItem(x, 1.5)
				else
					x:Destroy()
				end
			end
			spray.Rate, fog.Rate, spout.Rate, lamp.Brightness = 0, 0, 0, 0
			if own then
				Screen.darken(0)
			end
			return false
		end
		once("ring", t, 0, function()
			burst(at + normal * 0.15, normal, { { "ring", 1, { Size = seq({ 0, 3 }, { 1, 17 }), Lifetime = range(0.5) } }, { "ring", 1, { Size = seq({ 0, 15 }, { 0.4, 6 }, { 1, 4 }), Lifetime = range(1.5), Transparency = seq({ 0, 1 }, { 0.2, 0 }, { 0.8, 0.1 }, { 1, 1 }), RotSpeed = range(140) } } })
		end)
		once("rise", t, start, function()
			bloom("Crown", cf, Vector3.new(2, 1, 2), Vector3.new(5.4, 6.4, 5.4), 0.8, { fall = true, hold = 0.5 })
			bloom("Wave", cf, 1.5, Vector3.new(12, 3, 12), 0.6, { hold = 0.3 })
			burst(at + Vector3.new(0, 3, 0), nil, { { "flash", 3, { Size = seq({ 0, 8 }, { 0.3, 22 }, { 1, 10 }), Lifetime = range(0.32, 0.4) } }, { "star", 2, { Size = seq({ 0, 4 }, { 0.3, 22 }, { 1, 0 }) } }, { "drops", 40 }, { "mist", 14 } })
			if own then
				Screen.shake(0.45)
			end
		end)
		-- its strength: up at once, whirling tighter before the slam, gone with it
		local p = clamp((t - start) / 0.25, 0, 1)
		local squeeze = clamp((t - 1.56) / 0.26, 0, 1)
		local live = if t < 1.86 then p else 0
		local tall = (22 + 6 * math.sin(t * 9)) * p * (1 + squeeze * 0.6)
		high.CFrame = flat * CFrame.new(0, tall, 0)
		local thin = 1 - squeeze * 0.72
		wall.Width0, wall.Width1 = (6.4 + math.sin(t * 31) * 0.5) * thin, 8.4 * thin
		middle.Width0, middle.Width1 = 3.4 * thin * (1 + squeeze * 0.8), 2.4 * thin
		local lit = shine()
		wall.LightEmission, middle.LightEmission = 0.25 + lit * 0.5, 0.5 + lit * 0.4
		wall.Transparency = seq({ 0, 1 - 0.55 * live }, { 0.6, 1 - 0.5 * live }, { 1, 1 })
		middle.Transparency = seq({ 0, 1 - (0.28 + squeeze * 0.6) * live }, { 0.6, 1 - (0.2 + squeeze * 0.5) * live }, { 1, 1 })
		if live > 0 then
			putVortex(flat * CFrame.Angles(0, -t * (7 + squeeze * 16), 0), Vector3.new(1.35 * thin, 1.25 * p + squeeze * 0.4, 1.35 * thin) * (0.5 + 0.5 * p))
			vortex.Transparency = 0.12 + 0.3 * (1 - p)
			putOrbit(flat * CFrame.new(0, 3.2 + math.sin(t * 5) * 1.2, 0) * CFrame.Angles(0.3, -t * 9, 0.2), 1.5 * thin)
			putOrbit2(flat * CFrame.new(0, 6.6 + math.cos(t * 4) * 1.3, 0) * CFrame.Angles(-0.35, t * 11, 0.1), 1.2 * thin)
			orbit.Transparency, orbit2.Transparency = 0.1, 0.15
		else
			vortex.Transparency, orbit.Transparency, orbit2.Transparency = 1, 1, 1
		end
		local share = few()
		spray.Rate, fog.Rate, spout.Rate = 80 * live * share, 20 * live * share, 7 * live * share
		lamp.Brightness = (live * (5 + squeeze * 9) + (if t > 1.96 then 9 * math.max(0, 1 - (t - 1.96) / 0.8) else 0)) * (0.25 + lit)
		once("slam", t, 1.96, function()
			local feetAt = at
			Fx.splash(feetAt, normal, 21, own, true)
			bloom("Wave", cf, 2, Vector3.new(26, 5, 26), 0.95, { hold = 0.3 })
			if not pool then
				burst(feetAt + normal * 0.12, normal, { { "cracks", 2, { Size = seq({ 0, 14 }, { 0.05, 27 }, { 1, 29 }), Lifetime = range(2.6, 3.4) } }, { "dust", 26 } })
				slabs(feetAt, 16, 4.5, 11, 3)
			end
			if own then
				Screen.shake(1)
				Screen.punch(16)
				Screen.impact(feetAt + Vector3.new(0, 2.5, 0), body, 3)
				Screen.darken(0.6)
			end
		end)
		once("awake", t, 2.64, function()
			for _, name in { "Core" } do
				local spot = body:at(name).Position
				burst(spot, body.base.LookVector, { { "flash", 2, { Size = seq({ 0, 3 }, { 0.3, 9 }, { 1, 2 }) } }, { "star", 2, { Size = seq({ 0, 2 }, { 0.25, 13 }, { 1, 0 }), Lifetime = range(0.35, 0.5) } }, { "ring", 1, { Size = seq({ 0, 1 }, { 1, 11 }), Lifetime = range(0.45) } }, { "beads", 14, { Speed = range(6, 20) } } })
			end
			if own then
				Screen.shake(0.3)
				Screen.darken(0)
			end
		end)
		once("lock", t, 3.12, function()
			burst(at + normal * 0.2, normal, { { "ring", 1, { Size = seq({ 0, 4 }, { 1, 20 }), Lifetime = range(0.5) } }, { "mist", 8 } })
		end)
		return true
	end)
end
-- a plate locks on
function Fx.snap(at, out)
	burst(at, out, { { "star", 1, { Size = seq({ 0, 1 }, { 0.3, 3.8 }, { 1, 0 }), Lifetime = range(0.16, 0.22) } }, { "drops", 7, { Speed = range(14, 34), Size = seq({ 0, 0.5 }, { 1, 0.15 }), SpreadAngle = Vector2.new(70, 70), Lifetime = range(0.25, 0.5) } }, { "ring", 1, { Size = seq({ 0, 0.5 }, { 1, 4.5 }), Lifetime = range(0.22) } } })
end
function Fx.suitDown(body, feet)
	burst(feet + Vector3.new(0, 3, 0), nil, { { "flash", 2, { Size = seq({ 0, 6 }, { 0.3, 14 }, { 1, 5 }) } }, { "out", 2, { Size = seq({ 0, 6 }, { 1, 15 }) } }, { "drops", 40, { SpreadAngle = Vector2.new(180, 180), Speed = range(14, 42) } }, { "mist", 14, { SpreadAngle = Vector2.new(180, 180) } } })
	local at, normal = Fx.below(feet + Vector3.new(0, 2, 0), 10)
	if at then
		bloom("Crown", facing(at, normal), Vector3.new(1.6, 1, 1.6), Vector3.new(4.6, 3.4, 4.6), 0.7, { fall = true, hold = 0.5 })
		bloom("Wave", facing(at, normal), 1.5, Vector3.new(9, 2, 9), 0.6, { hold = 0.3 })
	end
end
-- the tank is full
function Fx.full(body)
	local spot = body:at("Core").Position
	burst(spot, body.base.LookVector, { { "star", 1, { Size = seq({ 0, 2 }, { 0.3, 9 }, { 1, 0 }), Lifetime = range(0.4) } }, { "ring", 1, { Size = seq({ 0, 1 }, { 1, 10 }), Lifetime = range(0.45) } } })
end
-- water drawn up into the suit
function Fx.fill(body)
	local at = Fx.below(body:at("FootJetL").Position + Vector3.new(0, 2, 0), 16)
	if not at then
		return
	end
	local angle, reach = random() * 6.28, 3 + random() * 2.5
	local part, put = mesh("Orb")
	local t, from = 0, at + Vector3.new(math.cos(angle) * reach, 0, math.sin(angle) * reach)
	burst(from, nil, { { "up", 1, { Size = seq({ 0, 1.5 }, { 1, 4 }) } } })
	Fx.every(function(dt)
		t += dt * 2
		if t >= 1 or body.gone then
			part:Destroy()
			return false
		end
		local to = body:at("Core").Position
		local flat = (from:Lerp(to, t ^ 1.5) - to)
		local turn = CFrame.Angles(0, t * 4, 0)
		put(CFrame.new(to + turn:VectorToWorldSpace(flat)) * CFrame.Angles(t * 9, 0, t * 6), Vector3.new(0.28, 0.4, 0.28) * (1 - t * 0.6))
		part.Transparency = 0.1
		return true
	end)
end

return Fx
