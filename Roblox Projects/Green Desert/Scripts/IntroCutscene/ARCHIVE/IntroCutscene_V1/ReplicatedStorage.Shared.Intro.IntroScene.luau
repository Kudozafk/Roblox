-- IntroScene: the intro cutscene itself. new() builds the set and the cast on this screen; update(t, dt) puts every actor,
-- the camera and the light where they belong at second t (it can be called with any t, so a moment can be looked at on its
-- own; cloth and springs then settle first); destroy() takes all of it away. It changes nothing on the server and nothing on
-- other screens.
-- `power` runs through all of it: Soalar's strength is the green that is left. His sun, his light, the life at his feet, his
-- shield, the way he stands and the leaves he wears all follow it.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Models = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Models")
local Config = require(script.Parent:WaitForChild("IntroConfig"))
local Stage = require(script.Parent:WaitForChild("IntroStage"))
local Actors = require(script.Parent:WaitForChild("IntroActors"))
local Figure = require(script.Parent:WaitForChild("IntroFigure"))

local Scene = {}
Scene.__index = Scene
local sin, cos, clamp, noise, max, min, pi = math.sin, math.cos, math.clamp, math.noise, math.max, math.min, math.pi
local sm = Stage.smooth
local O = Config.Origin
local EAST, WEST = Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0)
local V3 = Vector3.new
local rgb = Color3.fromRGB
local SPARKLE, SMOKE = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/smoke_main.dds"
local SIZE = 1.3 -- Soalar next to a villager: a god stands over them
local STAFF = 1.45

-- ---------- where things are ----------
local CUT, BACK, STRIKE, SLAM, BREAK = Config.Cut, Config.Back, Config.Strike, Config.Slam, Config.Break
local WALK, STOP, STOPPING = 4.4, 12.2, 2.2 -- studs a second; when the walkers slow down, and for how long
local function walked(t)
	if t < STOP then
		return WALK * t
	end
	local u = min(t - STOP, STOPPING)
	return WALK * (STOP + u - u * u / (2 * STOPPING))
end
local LAST_X, Z = 20, 26
local START_X = LAST_X - walked(100)
local function pace(t)
	return 1 - sm(STOP, STOP + STOPPING, t)
end
-- one step towards the storm, then pushed back when the shield breaks
local function soalarX(t)
	return START_X + walked(t) + 2.4 * sm(33.6, 35.4, t) - 1.2 * sm(41, 43, t) - 1.6 * sm(BREAK, BREAK + 0.7, t)
end
-- how far down the dunes still are while the storm piles them up
local function duneDrop(t)
	return -26 * (1 - sm(31, 46.5, t)) - 0.6
end
local function ground(x, z, t)
	if t >= CUT then
		return Stage.dunes(x, z)
	end
	return if t < 31 then Stage.meadow(x, z) else max(Stage.meadow(x, z), Stage.dunes(x, z) + duneDrop(t))
end
local function stand(x, z, facing, t, lift)
	local p = V3(O.X + x, O.Y + ground(x, z, t) + (lift or 0), O.Z + z)
	return CFrame.lookAt(p, p + facing)
end
local function world(x, y, z)
	return V3(O.X + x, O.Y + y, O.Z + z)
end
local function toward(from, to)
	local d = V3(to.X - from.X, 0, to.Z - from.Z)
	return if d.Magnitude > 0.01 then d.Unit else EAST
end
-- 0..1..0 between a and b
local function bump(t, a, b)
	return sin(pi * clamp((t - a) / (b - a), 0, 1))
end
-- his strength: the green that is left
local function strength(t)
	if t >= CUT then
		return 0
	end
	local flicker = 0.5 + noise(t * 8, 4.2)
	return clamp(0.85 + 0.35 * bump(t, STRIKE - 0.4, 21) - 0.12 * sm(22, 30, t) + 0.55 * bump(t, SLAM - 0.3, SLAM + 3) - 0.86 * sm(37.5, BREAK, t) - 0.30 * flicker * sm(39, 41, t) * (1 - sm(BREAK, 44, t)), 0, 1.35)
end
local function stormAt(t)
	return if t < CUT then sm(26, 33.5, t) else 0
end

-- ---------- light: t, then the look; blended in between ----------
local function L(clock, bright, ambient, outdoor, shift, exposure, density, haze, glare, color, decay, tint, saturation, contrast, cover)
	return { clock = clock, bright = bright, ambient = ambient, outdoor = outdoor, shift = shift, exposure = exposure, density = density, haze = haze, glare = glare, color = color, decay = decay, tint = tint, saturation = saturation, contrast = contrast, cover = cover }
end
local DAY = L(9.3, 3.1, rgb(150, 138, 112), rgb(170, 160, 130), rgb(255, 238, 205), 0.06, 0.24, 1.0, 0.25, rgb(206, 226, 255), rgb(255, 234, 196), rgb(255, 252, 243), 0.16, 0.05, 0.5)
local BEFORE = table.clone(DAY)
BEFORE.clock = 14.2
local DIM = L(14.6, 1.7, rgb(118, 100, 92), rgb(140, 116, 100), rgb(240, 190, 140), 0, 0.36, 2.0, 0.2, rgb(214, 160, 112), rgb(196, 116, 72), rgb(255, 234, 210), 0, 0.08, 0.8)
local STORM = L(14.8, 1.3, rgb(120, 92, 74), rgb(140, 104, 80), rgb(236, 170, 110), 0.05, 0.56, 2.6, 0.2, rgb(214, 142, 92), rgb(190, 110, 70), rgb(255, 224, 194), -0.05, 0.10, 0.9)
local PEAK = L(15, 0.9, rgb(104, 76, 60), rgb(120, 86, 66), rgb(220, 150, 96), 0, 0.84, 3.0, 0.1, rgb(188, 118, 74), rgb(150, 82, 50), rgb(255, 216, 180), -0.12, 0.12, 0.9)
local PALE = L(8.2, 2.3, rgb(150, 138, 128), rgb(168, 154, 140), rgb(255, 232, 204), 0.04, 0.40, 2.0, 0.1, rgb(238, 218, 192), rgb(238, 210, 176), rgb(255, 248, 238), -0.24, 0.04, 0.55)
local NOON = L(9, 2.9, rgb(150, 132, 108), rgb(172, 150, 122), rgb(255, 238, 208), 0.02, 0.27, 1.2, 0.2, rgb(214, 224, 246), rgb(255, 224, 180), rgb(255, 250, 241), 0.06, 0.05, 0.4)
local GOLD = L(16.9, 2.5, rgb(170, 128, 108), rgb(198, 148, 122), rgb(255, 172, 104), 0.08, 0.28, 1.6, 0.6, rgb(255, 206, 160), rgb(255, 150, 86), rgb(255, 230, 208), 0.12, 0.06, 0.45)
local DUSK = L(17.35, 2.1, rgb(150, 112, 112), rgb(178, 130, 124), rgb(255, 150, 90), 0.06, 0.32, 2.0, 0.9, rgb(255, 176, 128), rgb(255, 116, 66), rgb(255, 220, 198), 0.12, 0.08, 0.45)
local LIGHT = { { 0, DAY }, { 20.49, DAY }, { 20.5, BEFORE }, { 26, DIM }, { 30, DIM }, { 34, STORM }, { 43.8, STORM }, { 45.9, PEAK }, { CUT, PALE }, { 59.9, PALE }, { 62, NOON }, { 73.9, NOON }, { 74, GOLD }, { 80, GOLD }, { 80.1, DUSK }, { 100, DUSK } }
local function lookAt(t)
	for i = 1, #LIGHT - 1 do
		local a, b = LIGHT[i], LIGHT[i + 1]
		if t < b[1] then
			local u = sm(a[1], b[1], t)
			local out = {}
			for key, value in a[2] do
				local other = b[2][key]
				out[key] = if typeof(value) == "Color3" then value:Lerp(other, u) else value + (other - value) * u
			end
			return out
		end
	end
	return table.clone(DUSK)
end

-- ---------- camera: each shot gives where it is, what it looks at and its field of view ----------
local ease = sm
local SCARAB_X, SCARAB_Z = -70, 12 -- where the last shot finds it
local WIDE_FROM, WIDE_TO = V3(-58, 40, 112), V3(-8, 11, -34) -- the same view before and after the storm
local SHOTS = {
	{ 0, 7.2, function(t, u)
		local x = soalarX(t)
		return WIDE_FROM:Lerp(V3(x + 30, 12, 62), ease(0.25, 1, u)), WIDE_TO:Lerp(V3(x, 8.5, 22), ease(0.3, 1, u)), 58 - 8 * u
	end },
	{ 7.2, 14.2, function(t, u)
		local x = soalarX(t)
		return V3(x + 26 - 5 * u, ground(x + 24, 22, t) + 5 + 1.0 * u, 21.5 + 1.5 * u), V3(x - 2.5, ground(x, Z, t) + 6.9, 29), 50
	end },
	{ 14.2, 17.4, function(t, u)
		local x = soalarX(t)
		return V3(x + 17 - 2 * u, ground(x + 15, 33, t) + 2.6, 33 - 0.6 * u), V3(x - 0.4, ground(x, Z, t) + 8.4, 27), 54 - 3 * u
	end },
	{ 17.4, 20.5, function(t, u)
		local x = soalarX(t)
		return V3(x + 24 + 5 * u, 17 + 3 * u, 62 + 5 * u), V3(x - 6, 8, 14), 56
	end },
	{ 20.5, 25.2, function(t, u)
		return V3(-3 + 3 * u, ground(-3, 40, t) + 9 + 2.5 * u, 45 - 2 * u), V3(64, 14 + 8 * u, 8), 60 - 5 * u
	end },
	{ 25.2, 30, function(t, u)
		return V3(18.6 - 0.8 * u, ground(18, 16, t) + 4.9, 15.6 + 1.2 * u), V3(13.0 - 0.6 * u, ground(12, 27, t) + 4.3, 27.4), 42 - 4 * u
	end },
	{ 30, SLAM - 0.55, function(t, u)
		return V3(12 + 2 * u, 15 - 2 * u, 80 - 8 * u), V3(27 - 5 * u, 11, 0), 60
	end },
	{ SLAM - 0.55, 39.3, function(t, u)
		return V3(41 - 1.5 * u, ground(40, 38, t) + 3.4, 44 - 1.5 * u), V3(21.5, ground(21, Z, t) + 8.4, 26), 56 - 3 * u
	end },
	{ 39.3, BREAK, function(t, u)
		return V3(38 - 2.5 * u, ground(38, 27, t) + 5.6 + 0.8 * u, 27.5 - 2.2 * u), V3(20.4, ground(20, Z, t) + 8.0 - 0.7 * u, 26.4), 48 - 6 * u
	end },
	{ BREAK, CUT, function(t, u)
		return V3(35 + 2 * u, ground(34, 36, t) + 6.2, 43 + 1.5 * u), V3(13 - 5 * u, ground(12, Z, t) + 5, 26.5), 58
	end },
	{ CUT, 54, function(t, u)
		return WIDE_FROM + V3(7 * u, 9 - 2 * u, -5 * u), WIDE_TO + V3(3 * u, 0, 0), 58 - 3 * u
	end },
	{ 54, 60, function(t, u)
		return V3(14.5 - 2.5 * u, Stage.dunes(14, 35) + 4.4 + 0.4 * u, 35.5 - 1.6 * u), V3(0, Stage.dunes(0, 27) + 4.1, 27.2), 42 - 4 * u
	end },
	{ 60, 74, function(t, u)
		return V3(4 + 12 * u, 32 - 6 * u, 84 - 14 * u), V3(5, 9, -8), 54
	end },
	{ 74, 80.2, function(t, u)
		return V3(-16 + 2 * u, Stage.dunes(-16, 30) + 3.6, 33 - 2.4 * u), V3(2, Stage.dunes(2, 27) + 5.2 + 1.2 * ease(0.2, 1, u), 27), 46 - 4 * u
	end },
	{ 80.2, 200, function(t)
		local u = clamp((t - 80.2) / 6.6, 0, 1)
		return V3(14, Stage.dunes(12, 30) + 9, 31):Lerp(V3(-34, Stage.dunes(SCARAB_X, SCARAB_Z) + 8, 24), ease(0, 0.52, u)) + V3(-1.2 * u, 0, 0), V3(-34, 10, 20):Lerp(V3(SCARAB_X, Stage.dunes(SCARAB_X, SCARAB_Z) + 5, SCARAB_Z), ease(0, 0.5, u)), 54 - 12 * u
	end },
}

-- ---------- small makers ----------
local function volume(parent, size)
	local part = Instance.new("Part")
	part.Name = "Air"
	part.Size = size
	part.Transparency = 1
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
	part.Parent = parent
	return part
end
local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Shape, e.ShapeStyle, e.Rate = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume, 0
	for key, value in props do
		e[key] = value
	end
	e.Parent = parent
	return e
end
local function curve(...)
	local keys = {}
	for _, k in { ... } do
		table.insert(keys, NumberSequenceKeypoint.new(k[1], k[2]))
	end
	return NumberSequence.new(keys)
end

local function fixed(part)
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
	return part
end

function Scene.new(kit, light)
	local self = setmetatable({ light = light, last = nil, shot = 0 }, Scene)
	self.stage = Stage.new(kit, light)
	local root = self.stage.folder
	local cast = Instance.new("Folder")
	cast.Name = "Cast"
	cast.Parent = root
	self.cast = cast
	-- ----- the cast: Soalar, and the two who follow him -----
	self.soalar = Figure.skinned(kit.Soalar, cast, SIZE)
	self.keeper = Figure.skinned(kit.ArtifactVillager, cast, 1)
	self.villager = Figure.r15(kit.Villager, cast)
	self.villager:wear(kit.VillagerCloth)
	self.scarab = Actors.scarab("OneOfAKind", cast)
	self.camel = Actors.camel(Models.Camel, cast, 4)
	self.camel.model.Parent = nil
	local staff = Models.MagicWaterStaff:Clone()
	for _, d in staff:GetDescendants() do
		if d:IsA("BasePart") then
			fixed(d)
			if d.Name:find("Point") then
				d.Transparency = 1
			end
		end
	end
	staff:ScaleTo(staff:GetScale() * STAFF)
	staff.Parent = cast
	self.staff = staff
	self.orb = staff:FindFirstChild("Staff_Orb") or staff.PrimaryPart
	self.jewels = { staff:FindFirstChild("Staff_Water"), staff:FindFirstChild("Staff_Veins") }
	-- ----- his power -----
	local halo = self.soalar.model.Soalar_HaloGlow
	self.halo = halo
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness, glow.Shadows = rgb(255, 214, 120), 46, 1, false
	glow.Parent = self.orb
	self.glow = glow
	local heart = volume(root, V3(1, 1, 1)) -- the light behind his head
	self.heart = heart
	self.flare = emitter(heart, { Texture = SPARKLE, Color = ColorSequence.new(rgb(255, 226, 140)), LightEmission = 1, LightInfluence = 0, LockedToPart = true, Lifetime = NumberRange.new(1.6, 2.4), Speed = NumberRange.new(0, 0),
		Size = curve({ 0, 12 }, { 0.5, 19 }, { 1, 13 }), Transparency = curve({ 0, 1 }, { 0.4, 0.82 }, { 1, 1 }), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-14, 14), ZOffset = -4 })
	local ring = volume(root, V3(11, 13, 11)) -- leaves and sparks that turn round him
	self.ring = ring
	self.whirl = emitter(ring, { Texture = Config.Leaf, LightInfluence = 0.4, LightEmission = 0.15, Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, Lifetime = NumberRange.new(1.8, 2.8), Size = curve({ 0, 0 }, { 0.2, 0.55 }, { 0.8, 0.5 }, { 1, 0 }),
		Speed = NumberRange.new(1, 2.5), SpreadAngle = Vector2.new(180, 180), Acceleration = V3(0, 3.2, 0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-160, 160), LockedToPart = true })
	self.sparks = emitter(ring, { Texture = SPARKLE, Color = ColorSequence.new(rgb(190, 255, 120), rgb(255, 220, 110)), LightEmission = 1, LightInfluence = 0, Lifetime = NumberRange.new(1.2, 2.2), Size = curve({ 0, 0 }, { 0.3, 0.6 }, { 1, 0 }),
		Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(180, 180), Acceleration = V3(0, 4, 0) })
	-- rings of light that run out over the ground when the staff strikes (the shape of his own sun)
	self.waves = {}
	for i = 1, 3 do
		local wave = fixed(halo:Clone())
		wave:ClearAllChildren()
		wave.Name, wave.Material, wave.Color = "Wave", Enum.Material.Neon, if i == 2 then rgb(168, 255, 96) else rgb(255, 222, 110)
		self.waves[i] = wave
	end
	self.waveSize = halo.Size
	-- strength that rises out of the land into the staff
	local roots = volume(root, V3(1, 1, 1))
	roots.Position = world(LAST_X, 0, Z)
	local tip = Instance.new("Attachment")
	tip.Parent = self.orb
	tip.WorldCFrame = CFrame.new(self.orb.Position) * CFrame.Angles(0, 0, pi / 2)
	self.streams = {}
	for i = 1, if light then 6 else 11 do
		local a = i * 2.39996
		local r = 7 + 11 * ((i * 0.618) % 1)
		local from = Instance.new("Attachment")
		local x, z = LAST_X + cos(a) * r, Z + sin(a) * r
		from.Parent = roots -- first the parent: a world place only means something once it has one
		from.WorldCFrame = CFrame.new(world(x, Stage.meadow(x, z) + 0.2, z)) * CFrame.Angles(0, 0, pi / 2)
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = from, tip
		beam.CurveSize0, beam.CurveSize1 = 6 + 3 * (i % 3), 4
		beam.Width0, beam.Width1, beam.Segments, beam.FaceCamera = 1.1, 0.25, 20, true
		beam.LightEmission, beam.LightInfluence = 0.55, 0
		beam.Color = ColorSequence.new(rgb(84, 226, 60), rgb(255, 214, 84))
		beam.Transparency = NumberSequence.new(1)
		beam.Parent = from
		self.streams[i] = { beam = beam, from = from, a = a }
	end
	-- his shield: a dome of light over all of them, with a thin bright edge
	local shield = fixed(Instance.new("Part"))
	shield.Shape, shield.Material, shield.Color = Enum.PartType.Ball, Enum.Material.ForceField, rgb(255, 214, 104)
	shield.Name = "Shield"
	self.shield = shield
	local inner = shield:Clone()
	inner.Color = rgb(170, 255, 120)
	self.shield2 = inner
	self.shards = emitter(ring, { Texture = SPARKLE, Color = ColorSequence.new(rgb(255, 236, 160)), LightEmission = 1, LightInfluence = 0, Lifetime = NumberRange.new(0.6, 1.4), Size = curve({ 0, 1.6 }, { 1, 0 }), Speed = NumberRange.new(16, 46), Drag = 2,
		SpreadAngle = Vector2.new(180, 180), Acceleration = V3(-40, -14, 0) })
	-- leaves he loses when he weakens
	self.crown = emitter(self.soalar.model.Soalar_Leaves, { Texture = Config.Leaf, LightInfluence = 1, Lifetime = NumberRange.new(1, 1.8), Size = NumberSequence.new(0.6), Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(60, 60), Acceleration = V3(-46, -6, 6),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-400, 400) })
	-- dust where the buildings come down
	local rubble = volume(root, V3(16, 4, 16))
	self.rubble = rubble
	self.rubbleDust = emitter(rubble, { Texture = SMOKE, Color = ColorSequence.new(rgb(226, 190, 140)), Lifetime = NumberRange.new(1.4, 2.6), Size = curve({ 0, 5 }, { 1, 15 }), Speed = NumberRange.new(4, 12), SpreadAngle = Vector2.new(180, 60), Acceleration = V3(-14, 2, 0),
		Transparency = curve({ 0, 0.5 }, { 0.5, 0.65 }, { 1, 1 }), Rotation = NumberRange.new(0, 360) })
	-- ----- the air -----
	local air = volume(root, Vector3.new(70, 34, 70))
	self.air = air
	self.motes = emitter(air, { Texture = SPARKLE, Color = ColorSequence.new(rgb(255, 236, 150)), LightEmission = 1, LightInfluence = 0, Lifetime = NumberRange.new(4, 7),
		Size = curve({ 0, 0 }, { 0.3, 0.32 }, { 0.7, 0.26 }, { 1, 0 }), Speed = NumberRange.new(0.3, 1.2), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0.3, 0.25, 0) })
	self.petals = emitter(air, { Texture = Config.Leaf, LightInfluence = 1, Lifetime = NumberRange.new(4, 6), Size = NumberSequence.new(0.42), Speed = NumberRange.new(1, 2.5),
		SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(-1.2, -0.5, 0.4), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120), Transparency = curve({ 0, 1 }, { 0.15, 0 }, { 0.85, 0 }, { 1, 1 }) })
	local gale = volume(root, Vector3.new(64, 34, 70)) -- its Right side blows west
	self.gale = gale
	self.sand = emitter(gale, { Texture = SPARKLE, Color = ColorSequence.new(rgb(255, 222, 172)), LightEmission = 0, Lifetime = NumberRange.new(0.7, 1.2), Size = NumberSequence.new(0.5), Squash = NumberSequence.new(-2),
		Speed = NumberRange.new(60, 90), SpreadAngle = Vector2.new(6, 6), EmissionDirection = Enum.NormalId.Right, Orientation = Enum.ParticleOrientation.VelocityParallel, Transparency = NumberSequence.new(0.25) })
	self.dust = emitter(gale, { Texture = SMOKE, Color = ColorSequence.new(rgb(222, 172, 118)), LightEmission = 0, Lifetime = NumberRange.new(1.4, 2.2), Size = curve({ 0, 10 }, { 1, 24 }), Speed = NumberRange.new(30, 46),
		SpreadAngle = Vector2.new(10, 10), EmissionDirection = Enum.NormalId.Right, Transparency = curve({ 0, 1 }, { 0.25, 0.45 }, { 0.75, 0.55 }, { 1, 1 }), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40) })
	self.torn = emitter(gale, { Texture = Config.Leaf, LightInfluence = 1, Lifetime = NumberRange.new(1.2, 2), Size = NumberSequence.new(0.7), Speed = NumberRange.new(34, 58), SpreadAngle = Vector2.new(14, 14),
		EmissionDirection = Enum.NormalId.Right, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-500, 500) })
	-- ----- the glint of gold in the dunes -----
	local spot = volume(root, Vector3.one)
	spot.Position = world(SCARAB_X, Stage.dunes(SCARAB_X, SCARAB_Z) + 3.4, SCARAB_Z)
	local star = Instance.new("BillboardGui")
	star.Name = "Glint"
	star.Size, star.LightInfluence, star.Brightness, star.Enabled = UDim2.fromScale(14, 14), 0, 3, false
	star.StudsOffsetWorldSpace = Vector3.new(4, 0, 1)
	local rays = {}
	for i, r in { { 1, 0.035 }, { 0.035, 1 }, { 0.5, 0.02 }, { 0.5, 0.02 } } do
		local ray = Instance.new("Frame")
		ray.AnchorPoint, ray.Position, ray.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(r[1], r[2])
		ray.Rotation = if i > 2 then 45 + 90 * (i - 3) else 0
		ray.BorderSizePixel, ray.BackgroundColor3 = 0, rgb(255, 232, 190)
		local fade = Instance.new("UIGradient")
		fade.Rotation = if i == 2 then 90 else 0
		fade.Transparency = curve({ 0, 1 }, { 0.5, 0 }, { 1, 1 })
		fade.Parent = ray
		ray.Parent = star
		table.insert(rays, ray)
	end
	star.Parent = spot
	self.star, self.rays = star, rays
	self.glints = emitter(spot, { Texture = SPARKLE, Color = ColorSequence.new(rgb(255, 230, 130)), LightEmission = 1, LightInfluence = 0, Lifetime = NumberRange.new(0.8, 1.6), Speed = NumberRange.new(0.5, 2.5),
		SpreadAngle = Vector2.new(180, 180), Size = curve({ 0, 0 }, { 0.4, 0.5 }, { 1, 0 }) })
	spot.Size = Vector3.new(7, 3, 6)
	-- ----- light -----
	self.atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	self.grade = Lighting:FindFirstChild("WorldGrade")
	self.clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
	return self
end

-- ---------- the wind at second t: west, in gusts; behind the shield there is almost none ----------
local function windAt(t, sheltered)
	if t >= CUT then
		return V3(-7 + 5 * noise(t * 0.4, 2), 0, 3 * noise(t * 0.5, 8)) * (if t < 60 then 1.5 else 1)
	end
	local s = stormAt(t)
	local gust = 0.8 + 0.5 * noise(t * 0.9, 1.7) + 0.25 * noise(t * 2.7, 5.5)
	local cover = sm(SLAM, SLAM + 0.5, t) * (1 - sm(39.5, BREAK, t) * 0.55) * (1 - sm(BREAK, BREAK + 0.15, t))
	local force = (3.5 + 6 * sm(21, 27, t) + 68 * s) * gust * (1 - sheltered * cover)
	return V3(-force, force * 0.05, force * 0.22 * noise(t * 0.6, 3.1) + 1.5 * noise(t * 0.4, 9))
end

local BODY, HEAD, CHEST = "Body", "Head", "Chest"

-- ---------- Soalar ----------
function Scene:god(t, dt, power)
	local x = soalarX(t)
	local p = pace(t)
	local at = stand(x, Z, EAST, t)
	local storm = stormAt(t)
	local tired = sm(38.6, BREAK, t)
	local fallen = sm(BREAK, BREAK + 0.9, t)
	local step = 0.75 * bump(t, 33.6, 35.4)
	local pose = {
		walk = max(p * 0.85, step), phase = t * 4.15, quick = 1, smile = 0.6 * (1 - sm(20.5, 21.5, t)), brow = 0.15, worry = 0, squint = 0, open = 0,
		pitch = 0.02 - 0.10 * p, yaw = 0, lean = 0, drop = 0,
		handR = { BODY, V3(2.75, 6.1 + 0.35 * p * sin(t * 4.15), -2.1 - 0.5 * p * cos(t * 4.15)) },
	}
	if t < STRIKE - 0.9 then
		-- he looks over the land, and down at his scarab; his open hand passes over the flowers
		pose.yaw = 0.55 * sin(t * 0.62 - 0.6)
		pose.pitch -= 0.14 * max(0, sin(t * 0.62 - 2.2))
		pose.handL = { BODY, V3(-3.3, 5.0 + 0.4 * sin(t * 1.3), -1.9 - 0.7 * sin(t * 0.9)) }
	elseif t < 20.5 then
		-- the staff goes up, comes down, and the land answers
		local up = t < STRIKE - 0.12
		pose.quick = 1.9
		pose.handR = { BODY, if up then V3(2.8, 9.0, -2.5) else V3(2.9, 6.0, -3.0) }
		local rise = sm(STRIKE + 0.2, STRIKE + 2.2, t)
		pose.handL = { BODY, V3(-3.0 - 0.9 * rise, 5.0 + 5.2 * rise, -2.6) }
		pose.lean = if up then -0.12 else 0.10 - 0.22 * rise
		pose.pitch = if up then 0.18 else -0.1 + 0.34 * rise
		pose.brow, pose.open, pose.smile = 0.5, 0.25 * bump(t, STRIKE - 0.3, STRIKE + 1.4), 0.8
	elseif t < 30 then
		-- something is wrong with the sky
		local see = sm(21.6, 22.6, t)
		pose.pitch, pose.yaw = 0.05 + 0.16 * see, -0.05 + 0.10 * sin(t * 0.8) * see
		pose.brow, pose.worry, pose.squint = -0.25 * see, 0.25 * see, 0.30 * sm(26, 28, t)
		pose.lean = 0.05 * see
		pose.handL = { BODY, V3(-2.9, 4.8 + 1.9 * sm(26.5, 28, t), -1.4 - 1.6 * sm(26.5, 28, t)) }
	elseif t < SLAM - 0.95 then
		-- he walks into the wind, an arm before his eyes
		pose.lean, pose.pitch, pose.squint, pose.brow, pose.worry = 0.26, -0.05, 0.55, -0.6, -0.5
		pose.handL = { HEAD, V3(-0.5, 1.0, -3.1) }
	else
		-- he holds it back; then it is too much for him
		local up = t < SLAM - 0.10
		local shake = noise(t * 11, 3) * 0.30 * (0.3 + tired)
		pose.quick = if up then 1.7 else (if t < BREAK then 1.9 else 1.2)
		pose.handR = { BODY, if up then V3(2.9, 9.6, -2.6) else V3(2.9, 6.3 - 1.4 * tired + 0.7 * fallen, -3.0) }
		pose.lean = (if up then -0.20 else 0.20 + 0.10 * tired) - 0.55 * bump(t, BREAK, BREAK + 0.7) - 0.16 * fallen
		pose.drop = 0.5 * (if up then 0 else 1) + 0.9 * tired + 1.5 * fallen
		pose.pitch = (if up then 0.12 else 0.06) - 0.20 * tired - 0.12 * fallen + shake * 0.12
		pose.brow, pose.worry = -0.8 + 0.7 * tired, -1 + 1.9 * tired
		pose.squint = 0.25 + 0.45 * tired
		pose.open = (if t < 38.4 then 0.9 else 0.35 + 0.3 * tired)
		pose.roll = 0.10 * tired
		pose.handL = { BODY, V3(-2.6 - 0.2 * tired, 8.6 - 2.6 * tired + shake, -4.0 + 1.1 * tired) }
		if t > BREAK + 0.5 then -- he looks back at the two behind him, a hand on his heart
			pose.yaw, pose.twist, pose.pitch = -0.95, -0.40, 0.02
			pose.handL = { CHEST, V3(-0.4, 0.5, -2.3) }
			pose.worry = 1
		end
	end
	self.soalar:update(at, pose, t, dt, windAt(t, 0.7) + V3(-WALK * p * 1.6, 0, 0))
	-- the staff stands in his fist; it leans when he does
	local fist = self.soalar:frame("HandR") * V3(0, -0.42 * SIZE, -0.05)
	local tip = CFrame.Angles(-0.10 - 0.10 * tired - 0.14 * fallen, 0, -0.05 - 0.12 * tired - 0.12 * fallen)
	self.staff:PivotTo(CFrame.new(fist) * at.Rotation * tip)

	-- ----- what his strength looks like -----
	local k = clamp(power, 0, 1.35)
	local alive = clamp(k, 0, 1)
	self.halo.Color = rgb(96, 74, 46):Lerp(rgb(255, 206, 92), alive):Lerp(rgb(255, 244, 190), max(0, k - 1) * 2)
	self.halo.Transparency = clamp(0.55 - 0.9 * alive, 0, 0.55)
	self.glow.Brightness = 0.25 + 0.38 * k * k
	self.glow.Range = 20 + 24 * alive
	self.glow.Color = rgb(255, 170, 90):Lerp(rgb(255, 226, 140), alive)
	for _, jewel in self.jewels do
		jewel.Color = rgb(70, 84, 74):Lerp(rgb(150, 255, 120), alive)
	end
	local green = math.floor(alive * 24 + 0.5) / 24
	if self.leafLook ~= green then
		self.leafLook = green
		self.soalar:tint(rgb(214, 168, 112):Lerp(rgb(255, 255, 255), green), "Leaves")
		self.soalar:tint(rgb(212, 204, 198):Lerp(rgb(255, 255, 255), green), "Head")
		self.soalar:tint(rgb(212, 204, 198):Lerp(rgb(255, 255, 255), green), "Jaw")
		self.soalar:tint(rgb(212, 204, 198):Lerp(rgb(255, 255, 255), green), "Lids")
		self.soalar:tint(rgb(212, 204, 198):Lerp(rgb(255, 255, 255), green), "Arms")
		self.soalar:tint(rgb(150, 138, 126):Lerp(rgb(255, 255, 255), green), "Eyes")
		self.soalar:tint(rgb(196, 178, 156):Lerp(rgb(255, 255, 255), green), "Halo")
		self.soalar:tint(rgb(224, 214, 202):Lerp(rgb(255, 255, 255), green), "Body")
	end
	local head = self.soalar:frame("Halo")
	self.heart.CFrame = CFrame.new(head.Position)
	self.ring.CFrame = CFrame.new(at.Position + V3(0, 6.5, 0)) * CFrame.Angles(0, t * 0.9, 0)
	local thin = if self.light then 0.45 else 1
	self.flare.Rate = 3 * alive
	self.flare.Transparency = curve({ 0, 1 }, { 0.4, clamp(1 - 0.09 * k, 0, 1) }, { 1, 1 })
	self.whirl.Rate = (3 + 22 * max(0, k - 0.75) + 26 * bump(t, STRIKE, 20.5)) * alive * thin * (1 - 0.7 * storm)
	self.sparks.Rate = (5 + 60 * max(0, k - 0.85)) * alive * thin
	self.crown.Rate = (14 * tired * (1 - fallen) + 40 * bump(t, BREAK, BREAK + 0.8)) * thin

	-- the land gives: beams out of the ground into the staff
	local give = max(sm(STRIKE + 0.1, STRIKE + 0.9, t) * (1 - sm(19.6, 20.5, t)), 0.75 * sm(SLAM - 0.5, SLAM, t) * (1 - sm(37.5, 41.5, t)))
	for i, s in self.streams do
		local own = clamp(give * 1.3 - 0.3 * ((i * 0.37) % 1), 0, 1)
		s.beam.Enabled = own > 0.02
		if own > 0.02 then
			local run = (t * 0.9 + i * 0.29) % 1 -- a bright place that travels up
			local a, b = clamp(run - 0.16, 0.01, 0.97), clamp(run + 0.16, 0.03, 0.99)
			local base, peak = 1 - 0.34 * own, 1 - 0.72 * own
			s.beam.Transparency = curve({ 0, 1 }, { a, base }, { (a + b) / 2, peak }, { b, base }, { 1, 1 - 0.6 * own })
			s.beam.CurveSize0 = 7 + 2.5 * sin(t * 1.3 + s.a)
		end
	end
	-- rings over the ground
	local foot = self.staff:GetPivot() * V3(0, -2.9 * STAFF, 0)
	for i, wave in self.waves do
		local start = if t < 30 then STRIKE + (i - 1) * 0.42 else SLAM + (i - 1) * 0.22
		local u = (t - start) / (if t < 30 then 2.6 else 1.1)
		if u > 0 and u < 1 then
			local r = 2 + (if t < 30 then 46 else 34) * (1 - (1 - u) ^ 2)
			wave.Size = V3(self.waveSize.X * r / 3.9 * 2, self.waveSize.Y * r / 3.9 * 2, 0.5 + 0.6 * (1 - u))
			wave.CFrame = CFrame.new(foot.X, at.Position.Y + 1.7 + 1.4 * u, foot.Z) * CFrame.Angles(pi / 2, 0, t * 0.6 * (if i == 2 then -1 else 1))
			wave.Transparency = clamp(0.15 + u * u * 0.9, 0, 1)
			wave.Parent = self.cast
		else
			wave.Parent = nil
		end
	end
	-- the shield
	local held = sm(SLAM, SLAM + 0.45, t) * (if t < BREAK then 1 else 0)
	if held > 0.02 then
		local size = (8 + 30 * held) * (1 - 0.22 * tired) * (1 + 0.012 * sin(t * 23))
		local middle = CFrame.new(at.Position + V3(-3.5, 4.5, 0))
		local weak = clamp(0.95 * tired + 0.5 * tired * noise(t * 9, 1.1), 0, 1)
		self.shield.CFrame, self.shield2.CFrame = middle * CFrame.Angles(0, t * 0.4, 0.3), middle * CFrame.Angles(0.4, -t * 0.5, 0)
		self.shield.Size, self.shield2.Size = Vector3.one * size, Vector3.one * (size * 0.97)
		self.shield.Transparency, self.shield2.Transparency = -0.9 + 1.75 * weak, -0.2 + 1.1 * weak
		self.shield.Color = rgb(255, 214, 104):Lerp(rgb(255, 120, 60), tired * 0.8)
		self.shield.Parent, self.shield2.Parent = self.cast, self.cast
	else
		self.shield.Parent, self.shield2.Parent = nil, nil
	end
	if self.last and self.last < BREAK and t >= BREAK then
		self.shards:Emit(if self.light then 60 else 160)
	end
end

-- ---------- the two who follow him: the Desert Villager (v) and the Artifact Villager (k) ----------
function Scene:followers(t, dt)
	local v, k = {}, {}
	local va, ka
	local vWind, kWind = windAt(t, 1), windAt(t, 1)
	if t < CUT then
		local x = soalarX(t)
		local p = pace(t)
		local storm = stormAt(t)
		local near = sm(22, 25.5, t) -- they come close to him, and to each other
		local vx, vz = START_X + walked(t) - 7.6 + 1.2 * near, Z + 4.6 - 1.4 * near
		local kx, kz = START_X + walked(t) - 9.6 + 1.6 * near, Z - 2.6 + 1.9 * near
		local shove = 1.0 * sm(30.5, 32, t) + 1.4 * sm(BREAK, BREAK + 0.6, t)
		vx, kx = vx - shove, kx - shove
		local tiptoe = 0.7 * bump(t, 22, 25.5) + 0.7 * bump(t, 30.5, 32)
		va, ka = stand(vx, vz, EAST, t), stand(kx, kz, EAST, t)
		v.walk, v.phase = max(p, tiptoe), t * 6.6
		k.walk, k.phase = max(p, tiptoe), t * 6.3 + 1.7
		if t < STRIKE - 0.3 then
			-- happy, looking about, at each other, at him
			v.smile, k.smile, v.brow, k.brow = 0.8, 1, 0.2, 0.3
			v.yaw, v.pitch = 0.45 * sin(t * 0.7 + 1), 0.10 + 0.08 * sin(t * 0.9)
			k.yaw, k.pitch = -0.5 * sin(t * 0.63), 0.12 + 0.10 * sin(t * 0.8 + 2)
			k.handL = { BODY, V3(-2.0, 2.6 + 0.3 * sin(t * 2), -1.0 - 0.4 * sin(t * 1.6)) }
			v.open = 0.35 * max(0, noise(t * 2.2, 5)) * 2
		elseif t < 21.4 then
			-- wonder
			local w = sm(STRIKE, STRIKE + 0.8, t)
			v.brow, k.brow, v.open, k.open, v.smile, k.smile = w, w, 0.45 * w, 0.55 * bump(t, STRIKE, 17.6), 1, 1
			v.pitch, k.pitch, v.lean, k.lean = 0.30 * w, 0.36 * w, -0.08 * w, -0.06 * w
			v.yaw, k.yaw = -0.15 + 0.35 * sin(t * 0.9), 0.25 * sin(t * 1.1 + 2)
			k.handR, k.handL = { CHEST, V3(0.30, 0.55, -1.55) }, { CHEST, V3(-0.30, 0.50, -1.60) }
			v.handL = { BODY, V3(-2.3, 3.4 + 0.9 * w, -1.2) }
			v.quick, k.quick = 1.5, 1.5
		elseif t < 26 then
			-- he sees it first and points; she holds her breath
			local see = sm(22, 22.8, t)
			v.brow, v.worry, k.brow, k.worry = 0.6 * see, see, 0.7 * see, see
			v.open, k.open = 0.5 * see, 0.45 * sm(23.2, 23.8, t)
			v.pitch, k.pitch = 0.10 + 0.12 * see, 0.08 + 0.15 * see
			v.handL = { BODY, V3(-1.3, 4.0 + 0.8 * see, -1.0 - 2.2 * see) }
			k.handR, k.handL = { HEAD, V3(0.35, -0.45, -1.5) }, { CHEST, V3(-0.4, 0.4, -1.45) }
			v.quick, k.quick = 1.5, 1.3
			k.yaw = -0.35 * (1 - see) + 0.3 * bump(t, 23.5, 25.8)
		else
			-- the wind reaches them: they screw up their eyes, turn their faces away and cover them
			local hit = sm(26, 28.2, t)
			local cover = clamp(sm(27.0, 28.4, t) - 0.75 * sm(SLAM + 0.2, SLAM + 0.9, t) + 0.95 * sm(BREAK, BREAK + 0.4, t), 0, 1)
			local calm = sm(SLAM + 0.2, SLAM + 1, t) * (1 - sm(BREAK, BREAK + 0.3, t)) -- behind the shield they dare to look
			local shiver = noise(t * 9, 2) * 0.12 * storm
			v.squint, k.squint = clamp(0.35 * hit + 0.55 * cover - 0.3 * calm, 0, 1), clamp(0.4 * hit + 0.6 * cover - 0.35 * calm, 0, 1)
			v.worry, k.worry, v.brow, k.brow = 1, 1, -0.2 + 0.8 * calm, -0.1 + 0.9 * calm
			v.open, k.open = 0.15 + 0.5 * calm + 0.2 * bump(t, 27, 28.6), 0.1 + 0.6 * calm + 0.5 * bump(t, 28.4, 30)
			v.lean, k.lean = 0.20 * hit + 0.14 * cover + shiver, 0.22 * hit + 0.16 * cover - shiver
			v.drop, k.drop = 0.30 * cover + 0.08 * hit, 0.42 * cover + 0.08 * hit
			v.pitch, k.pitch = -0.34 * cover + 0.24 * calm, -0.26 * cover + 0.30 * calm
			v.yaw, k.yaw = 0.30 * cover * (1 - calm) + shiver, -0.42 * cover * (1 - calm) + 0.2 * calm
			v.handL = { HEAD, (V3(-1.5, 0.1, -2.5)):Lerp(V3(-0.10, 1.30 + shiver, -2.35), cover) }
			k.handR = { HEAD, (V3(1.2, -0.4, -2.0)):Lerp(V3(0.15, 1.28 - shiver, -1.95), cover) }
			-- her other hand has hold of his sleeve
			k.handL = { CHEST, V3(-0.7, 0.3 + shiver, -1.4) }
			v.quick, k.quick = 1.6, 1.6
			local gust = max(0, noise(t * 1.1, 4.4))
			v.roll, k.roll = 0.10 * gust * cover, -0.08 * gust * cover
		end
	elseif t < 60 then
		-- they dig themselves out, shake off the sand, and look at what is left
		local up, up2 = sm(48.6, 51.4, t), sm(49.6, 52.4, t)
		va = stand(-1.5, 29.6, V3(0.88, 0, 0.40).Unit, t, -0.1)
		ka = stand(if t < 54 then 6.5 else 1.3, if t < 54 then 28.0 else 25.0, V3(0.80, 0, 0.60).Unit, t, -0.1)
		local shake = bump(t, 50.4, 52)
		v.drop, k.drop = 1.5 * (1 - up), 1.6 * (1 - up2) + 0.5 * bump(t, 55.6, 60.5)
		v.lean, k.lean = 0.6 * (1 - up) + 0.04, 0.6 * (1 - up2) + 0.05 + 0.18 * bump(t, 55.6, 60.5)
		v.yaw, k.yaw = 0.35 * sin(t * 17) * shake + 0.75 * sin((t - 54) * 0.85) * sm(53.5, 54.5, t) * (1 - sm(57.4, 58.2, t)), 0.3 * sin(t * 15) * bump(t, 51.4, 53) - 0.35 * sin((t - 54) * 0.7)
		v.squint, k.squint = 0.55 * (1 - sm(57, 58, t)), 0.35 * (1 - sm(55, 56, t))
		v.worry, k.worry, v.brow, k.brow = 0.9, 1, 0.2, 0.3
		v.open, k.open = 0.25 * bump(t, 54.2, 56), 0.15
		v.pitch, k.pitch = 0.10 - 0.18 * sm(57.4, 58.4, t), 0.02 - 0.30 * bump(t, 55.4, 58.2)
		if t > 52.6 then -- a hand over his eyes against the light, searching
			v.handL = if t < 57.4 then { HEAD, V3(-0.35, 1.35, -2.25) } else { CHEST, V3(-0.3, 0.7, -2.0) }
		end
		if t > 55 then -- her hands on her heart, then she looks at him and he at her: they will not forget
			k.handR, k.handL = { CHEST, V3(0.20, 0.45, -1.5) }, { CHEST, V3(-0.30, 0.30, -1.6) }
		end
		if t > 57.6 then
			v.yaw, k.yaw = 0.85, -0.85
			v.worry, k.worry, k.smile, v.smile, k.brow = 0.5, 0.5, 0.35, 0.4, 0.4
			v.pitch, k.pitch = -0.08 - 0.10 * bump(t, 58.6, 59.5), 0.10
		end
	elseif t < 74 then
		-- days go by: here, then there
		local tick = math.floor(t * 4) / 4
		local function spot(i, time)
			local a = i * 2.2 + 2.6 * noise(time * 0.45, i * 3.7) + time * 0.16
			local r = 25 + 12 * noise(time * 0.6, i * 9.1)
			return V3(cos(a) * r, 0, sin(a) * r * 0.9)
		end
		for i, one in { v, k } do
			local a, b = spot(i, tick), spot(i, tick + 0.2)
			local busy = noise(tick * 1.4, i * 5.3) > -0.05
			local frame = stand(a.X, a.Z, toward(a, if busy then Vector3.zero else b), t)
			if i == 1 then
				va = frame
			else
				ka = frame
			end
			one.walk, one.phase, one.smile = if busy then 0 else 1, tick * 11, 0.6
			one.drop, one.lean = if busy then 0.4 else 0, if busy then 0.35 else 0.05
			if busy then
				local work = sin(tick * 23)
				one.handL, one.handR = { BODY, V3(-0.8, 1.9 + 0.7 * work, -2.0) }, (if i == 2 then { BODY, V3(0.8, 1.9 - 0.7 * work, -2.0) } else nil)
			end
		end
	else
		-- evening. they look up to where he was
		local see = sm(75.2, 77, t)
		va = stand(-0.2, 25.4, CFrame.Angles(0, -0.12, 0) * WEST, t, -0.1)
		ka = stand(3.0, 29.8, CFrame.Angles(0, 0.10, 0) * WEST, t, -0.1)
		v.pitch, k.pitch = -0.10 + 0.42 * see, -0.14 + 0.46 * sm(75.7, 77.5, t)
		v.brow, k.brow, v.worry, k.worry = 0.5 * see, 0.6 * see, 0.35, 0.4
		v.smile, k.smile = 0.15 + 0.7 * sm(76.6, 78, t), 0.1 + 0.9 * sm(77, 78.4, t)
		v.yaw, k.yaw = 0.25 * (1 - see) - 0.5 * bump(t, 78, 80.2), -0.30 * (1 - see) + 0.35 * bump(t, 78.4, 80.4)
		k.handR, k.handL = { CHEST, V3(0.22, 0.55, -1.5) }, { CHEST, V3(-0.26, 0.45, -1.58) }
		v.handL = { CHEST, V3(-0.35, 0.55 + 0.3 * see, -1.95) }
	end
	self.villager:update(va, v, t, dt, vWind)
	self.keeper:update(ka, k, t, dt, kWind)
end

-- ---------- the Prism Scarab, Soalar's own ----------
function Scene:pet(t, dt)
	if t < CUT then
		local p = pace(t)
		local x = START_X + walked(t) + 0.5 - 7 * sm(STOP - 1.4, STOP + 2, t)
		local storm = stormAt(t)
		local hide = sm(26.6, 28.4, t)
		local torn = max(0, t - BREAK - 0.15)
		local sx, sz = x - 1.5 * hide, 35.6 + 0.5 * sin(t * 0.7) * p
		if torn > 0 then
			-- the wind takes it: it slides, lifts and tumbles away
			local far = 1.4 * torn + 3.4 * torn * torn
			local frame = stand(sx - far, sz + 1.0 * torn, EAST, t, max(0, 2.6 * (torn - 0.6)) + 0.6 * sin(torn * 5))
			frame *= CFrame.Angles(1.4 * max(0, torn - 0.6), 1.1 * torn, 2.2 * max(0, torn - 0.7))
			self.scarab:place(frame, { dt = dt, open = 0.8, fly = clamp(torn, 0, 1), wiggle = sin(t * 20) })
		else
			local move = EAST * (WALK * p) - EAST * (if hide > 0 and hide < 1 then 2 else 0)
			self.scarab:place(stand(sx, sz, EAST, t), { dt = dt, velocity = move, headYaw = -0.35 * max(0, sin(t * 0.62 - 1.9)) * (1 - hide) + 0.1 * sin(t * 0.8), headPitch = 0.22 * bump(t, STRIKE, 20) + 0.15 * sm(21.6, 23, t) * (1 - hide),
				open = 0.55 * bump(t, STRIKE + 0.1, STRIKE + 2.2) + 0.35 * bump(t, SLAM, SLAM + 1.2), crouch = 0.95 * sm(28, 30, t), wiggle = 0.25 * storm * sin(t * 17) })
		end
	elseif t >= 74 then
		self.scarab:show(self.cast)
		self.scarab:place(stand(SCARAB_X, SCARAB_Z, V3(0.86, 0, 0.5).Unit, t, -2.3) * CFrame.Angles(0.30, 0, 0.24), { dt = dt, crouch = 1, tired = 1 })
	else
		self.scarab:show(nil)
	end
end

-- ---------- the buildings: whole, then the storm takes them piece by piece ----------
function Scene:buildings(t)
	local dusty = 0
	for _, f in self.stage.falls do
		local u = t - f.when
		if f.down ~= (u > 0) or u > 0 then
			f.down = u > 0
			if u <= 0 then
				f.prop:set(f.home, 1)
			else
				local home = f.home
				local away = CFrame.new(home.Position)
				local frame
				if f.crown then -- beams and roofs break and drop
					frame = away * CFrame.new(-2.5 * u * u, -9 * u * u, 0) * CFrame.Angles(0.10 * u * f.way * 6, 0, 0.35 * u) * home.Rotation
				elseif f.house then -- a low house goes under the sand
					frame = away * CFrame.new(0, -2.2 * u, 0) * CFrame.Angles(0, 0, 0.05 * min(u, 3)) * home.Rotation
				else -- columns go over with the wind, slow and then all at once
					local a = min(1.5, 0.05 * u + 0.42 * u * u)
					frame = away * CFrame.Angles(0, f.way, 0) * CFrame.Angles(0, 0, a) * CFrame.Angles(0, -f.way, 0) * home.Rotation
				end
				f.prop:set(frame, 1)
				if u < 0.12 and not f.dust then
					f.dust = true
					self.rubble.CFrame = CFrame.new(home.Position + V3(-4, 4, 0))
					dusty += 1
				end
			end
		end
	end
	if dusty > 0 then
		self.rubbleDust:Emit(if self.light then 5 else 12)
	end
end

function Scene:update(t, dt)
	if not self.stage.folder.Parent then
		error("the set is gone")
	end
	local stage = self.stage
	if t >= CUT and stage.green then
		stage:bury()
		self.soalar:show(nil)
		self.staff.Parent, self.shield.Parent, self.shield2.Parent = nil, nil, nil
		for _, wave in self.waves do
			wave.Parent = nil
		end
		for _, s in self.streams do
			s.beam.Enabled = false
		end
		for _, e in { self.flare, self.whirl, self.sparks, self.crown } do
			e.Rate = 0
			e:Clear()
		end
		for _, actor in { self.villager, self.keeper } do
			actor:tint(rgb(240, 224, 200)) -- dusty
		end
	end
	local storm = stormAt(t)
	local power = strength(t)
	self:followers(t, dt)
	self:pet(t, dt)
	if t < CUT then
		self:god(t, dt, power)
		-- flowers open where he walks, and in a ring when the staff strikes
		local x = soalarX(t)
		for _, item in stage.bloom do
			local open = sm(-1, 3.5, x + 1 - item.x)
			if item.open ~= open then
				item.open = open
				Stage.grow(item, open * (1 + 0.35 * sin(pi * open)))
			end
		end
		for _, item in stage.burst do
			local open = sm(0, 0.8, t - STRIKE - item.far / 15)
			if item.open ~= open then
				item.open = open
				Stage.grow(item, open * (1 + 0.5 * sin(pi * open)))
			end
		end
		self:buildings(t)
	end

	-- ----- the camel finds its way to the new home -----
	if t >= 71.6 then
		if not self.camel.model.Parent then
			self.camel.model.Parent = self.cast
		end
		local u = clamp((t - 71.6) / 2.2, 0, 1)
		if t < 74 then
			self.camel:place(stand(-66 + 38 * u, 34 - 26 * u, V3(38, 0, -26).Unit, t), "Walk", math.floor(t * 7) / 7 * 3)
		else
			self.camel:place(stand(20, 13, V3(-0.8, 0, 0.6).Unit, t), "Idle", t)
		end
	end

	-- ----- the land -----
	if t < CUT then
		local coming = sm(20.5, 37, t)
		for i, wall in stage.walls do
			if t > 20 and t < 35.9 then -- after that the air itself is sand
				local wx = (if i == 1 then 330 else 390) - 190 * coming
				local p = world(wx, -120 + 128 * sm(20.5, 28, t) - 4, (if i == 1 then 0 else 90) + 14 * sin(t * 0.3 + i))
				wall.CFrame = CFrame.lookAt(p, p + WEST) * CFrame.new(0, wall.Size.Y / 2, 0) * CFrame.Angles(0, 0, 0.02 * sin(t * 0.8 + i * 2))
				wall.Parent = stage.folder
			else
				wall.Parent = nil
			end
		end
		if t > 31 then
			stage.dunes.CFrame = CFrame.new(world(0, Stage.DuneMiddle + duneDrop(t), 0))
			stage.dunes.Parent = stage.folder
			stage.pond.CFrame = CFrame.new(world(0, Stage.MeadowWater - 0.2 - 7 * sm(35.9, 41, t), 0)) * CFrame.Angles(0, 0, pi / 2) -- the sand drinks it
		else
			stage.dunes.Parent = nil
		end
		if t > 21 then
			local lean = 0.10 * sm(21, 27, t) + 0.62 * storm
			for i, palm in stage.palms do
				local bend = lean * (0.82 + 0.22 * sin(t * 6.3 + i * 2) + 0.12 * noise(t * 2, i)) + 0.04 * sin(t * 1.3 + i)
				palm:set(CFrame.new(palm.frame.Position) * CFrame.Angles(0, 0, bend) * palm.frame.Rotation, 1)
			end
		end
	else
		-- the oasis comes back
		local level = sm(64.5, 71, t)
		if level > 0 then
			stage.water.CFrame = CFrame.new(world(0, Stage.DuneWater - 4.2 * (1 - level) - 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			stage.water.Parent = stage.home
		else
			stage.water.Parent = nil
		end
		for _, item in stage.shoots do
			local g = sm(item.when, item.when + 1.5, t)
			if item.g ~= g then
				item.g = g
				if g > 0 then
					Stage.grow(item, g * (1 + 0.3 * sin(math.pi * g)))
					item.part.Parent = stage.home
				else
					item.part.Parent = nil
				end
			end
		end
		for _, prop in stage.newPalms do
			local g = sm(prop.when, prop.when + 3, t)
			if prop.g ~= g then
				prop.g = g
				prop:set(prop.frame, g)
			end
		end
		for _, b in stage.buildings do
			b:update(t)
		end
	end

	-- ----- the camera -----
	local shot, index = SHOTS[#SHOTS], #SHOTS
	for i, s in SHOTS do
		if t >= s[1] and t < s[2] then
			shot, index = s, i
			break
		end
	end
	local from, to, fov = shot[3](t, clamp((t - shot[1]) / (shot[2] - shot[1]), 0, 1))
	local camera = workspace.CurrentCamera
	local shake = 0.05 + 0.38 * storm
	local blow = max(0, 1 - (t - STRIKE) / 0.9) * (if t >= STRIKE then 0.8 else 0) + max(0, 1 - (t - SLAM) / 1.1) * (if t >= SLAM then 1.6 else 0) + max(0, 1 - (t - BREAK) / 0.9) * (if t >= BREAK then 1.5 else 0)
	local sway = V3(noise(t * 0.7, 1.5), noise(t * 0.8, 9.5), 0) * 0.25 + V3(noise(t * 6, 3.3), noise(t * 6, 7.7), noise(t * 6, 5.1)) * shake * (if t > 30 and t < CUT then 1 else 0) + V3(noise(t * 17, 2.2), noise(t * 19, 6.6), 0) * blow
	local lowest = ground(from.X, from.Z, t) + 1.6
	if from.Y < lowest then
		from = V3(from.X, lowest, from.Z)
	end
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(O + from + sway, O + to + sway * 0.4)
	camera.FieldOfView = fov
	local jumped = index ~= self.shot
	self.shot = index

	-- ----- the light -----
	local look = lookAt(t)
	if t >= 60 and t < 74 then -- six days pass
		local hour = (8 + (t - 60) / 14 * 24 * 6) % 24
		local day = sm(5, 7.5, hour) * (1 - sm(16.8, 19, hour))
		look.clock = hour
		look.bright *= 0.7 + 0.3 * day
		look.exposure += 0.55 * (1 - day)
		look.ambient = rgb(96, 108, 160):Lerp(look.ambient, day)
		look.outdoor = rgb(116, 130, 190):Lerp(look.outdoor, day)
		look.tint = rgb(214, 224, 255):Lerp(look.tint, day)
		look.color = rgb(70, 82, 130):Lerp(look.color, day)
		look.decay = rgb(60, 60, 110):Lerp(look.decay, day)
	end
	Lighting.ClockTime = look.clock
	Lighting.Brightness = look.bright
	Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.ColorShift_Top = look.ambient, look.outdoor, look.shift
	Lighting.ExposureCompensation = look.exposure
	local a = self.atmosphere
	if a then
		a.Density, a.Haze, a.Glare, a.Color, a.Decay = look.density, look.haze, look.glare, look.color, look.decay
	end
	if self.grade then
		self.grade.TintColor, self.grade.Saturation, self.grade.Contrast = look.tint, look.saturation, look.contrast
	end
	if self.clouds then
		self.clouds.Cover = look.cover
		self.clouds.Color = rgb(255, 255, 255):Lerp(rgb(200, 150, 110), storm)
	end

	-- the land is brighter where he is strong
	if t < CUT then
		Lighting.ExposureCompensation += 0.06 * max(0, power - 0.95)
	end

	-- ----- the air -----
	local thin = if self.light then 0.4 else 1
	local eye = camera.CFrame
	self.air.CFrame = CFrame.new(eye.Position + eye.LookVector * 26)
	self.gale.CFrame = CFrame.lookAt(eye.Position + eye.LookVector * 14 + V3(26, 0, 0), eye.Position + eye.LookVector * 14 + V3(26, 0, 1))
	local gentle = if t < 20.5 then 1 else 0
	local held = if t > SLAM and t < BREAK then 0.55 else 1 -- the shield keeps some of it off the lens
	self.motes.Rate = (30 * gentle + 8 * (if t > 74 then 1 else 0)) * thin
	self.petals.Rate = 7 * gentle * thin
	self.sand.Rate = (if t < CUT then 420 * storm * held else 26 * (if t < 60 then 1 else 0)) * thin
	self.dust.Rate = (if t < CUT then (24 * storm + 40 * sm(42.5, 45, t)) * held else 2.5 * (if t < 60 then 1 else 0)) * thin
	self.torn.Rate = (if t < CUT then 36 * storm * (1 - sm(43, 46, t)) else 0) * thin
	if jumped then -- particles of the shot before would hang in this one
		for _, e in { self.motes, self.petals, self.sand, self.dust, self.torn } do
			e:Clear()
			if e.Rate > 0 then
				e:Emit(math.floor(e.Rate * 0.8))
			end
		end
	end
	local shine = if t > 80.5 then sm(80.5, 81.2, t) else 0
	self.star.Enabled = shine > 0
	if shine > 0 then
		local pulse = (0.7 + 0.3 * sin((t - 80.5) * 3.1)) * shine + 0.9 * math.sin(math.pi * clamp((t - 80.5) / 1.1, 0, 1))
		for i, ray in self.rays do
			ray.BackgroundTransparency = clamp(1 - pulse, 0, 1)
		end
		self.star.Size = UDim2.fromScale(8 + 9 * pulse, 8 + 9 * pulse)
		self.glints.Rate = 9 * thin
	else
		self.glints.Rate = 0
	end
	self.last = t
end

function Scene:destroy()
	for _, actor in { self.soalar, self.keeper, self.villager } do
		actor:destroy()
	end
	for _, wave in self.waves do
		wave:Destroy()
	end
	self.staff:Destroy()
	self.camel.model:Destroy()
	self.scarab:destroy()
	self.shield:Destroy()
	self.shield2:Destroy()
	self.stage:destroy()
end
return Scene
