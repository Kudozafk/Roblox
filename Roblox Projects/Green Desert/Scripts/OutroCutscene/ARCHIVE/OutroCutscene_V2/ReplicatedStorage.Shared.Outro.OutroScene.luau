-- OutroScene: the ending itself, on the real map (the canyon's dry lake, bottom right, and the meadow before it).
-- new() builds the cast on this screen; update(t, dt) puts every actor, the water, the camera and the light where they belong at
-- second t (any t works on its own); destroy() takes it away and puts the ground back as the server has it.
-- Places are written as (s, side): s runs along the old river (0 = the cliff's edge, minus = towards the lake and the meadow,
-- -424 = the near shore), side across it (plus = north-east). See OutroLake.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Models = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Models")
local Config = require(script.Parent:WaitForChild("OutroConfig"))
local Lake = require(script.Parent:WaitForChild("OutroLake"))
local Fall = require(script.Parent:WaitForChild("OutroFall"))
local Animals = require(script.Parent:WaitForChild("OutroAnimals"))
local Dress = require(script.Parent:WaitForChild("OutroDress"))
local Figure = require(ReplicatedStorage.Shared:WaitForChild("Intro"):WaitForChild("IntroFigure"))

local Scene = {}
Scene.__index = Scene
local sin, cos, clamp, noise, max, min, pi, abs = math.sin, math.cos, math.clamp, math.noise, math.max, math.min, math.pi, math.abs
local V3 = Vector3.new
local rgb = Color3.fromRGB
local U, V, Y = Lake.UP, Lake.SIDE, Vector3.yAxis
local SPARKLE, SMOKE = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/smoke_main.dds"
local BURST, LAND, OVER, FLASH, WAKE, JOY = Config.Burst, Config.Land, Config.Over, Config.Flash, Config.Wake, Config.Joy
local GOD = 12 -- Soalar's size: a giant in the sky (in the intro he was 1.3)
local GK = GOD / 1.3 -- the intro's hand places times this
local GOD_S, GOD_Y = -45, 88 -- where his feet are
local HEART = Lake.at(GOD_S, 0, GOD_Y + 78) -- where the light gathers

local function sm(a, b, x)
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local function bump(t, a, b)
	return sin(pi * clamp((t - a) / (b - a), 0, 1))
end
local function mix(a, b, u)
	return a + (b - a) * u
end

-- ---------- the ground ----------
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances = { workspace.Terrain }
ray.IgnoreWater = true
local function height(x, z)
	local hit = workspace:Raycast(V3(x, 75, z), V3(0, -120, 0), ray)
	return if hit then hit.Position.Y else 12
end
local function on(s, side, lift) -- a place on the ground
	local p = Lake.at(s, side, 0)
	return V3(p.X, height(p.X, p.Z) + (lift or 0), p.Z)
end
-- feet at p, looking along dir, leaning with the slope (len: how far apart the feet are)
local function stand(p, dir, len)
	dir = V3(dir.X, 0, dir.Z).Unit
	if len then
		local a, b = p + dir * len / 2, p - dir * len / 2
		local ya, yb = height(a.X, a.Z), height(b.X, b.Z)
		return CFrame.lookAt(V3(p.X, (ya + yb) / 2, p.Z), V3(a.X, ya, a.Z)) * CFrame.new(0, -0.05, 0)
	end
	return CFrame.lookAt(p, p + dir)
end
-- how far along a way of d studs at v studs a second, slowing down in the last second; and how much it still moves
local function trip(t, start, d, v)
	local u = max(t - start, 0)
	local cruise = d / v - 0.5
	if u < cruise then
		return v * u, if t >= start then 1 else 0
	end
	local r = min(u - cruise, 1)
	return v * (cruise + r - r * r / 2), 1 - r
end

-- ---------- light ----------
local function L(clock, bright, ambient, outdoor, shift, exposure, density, haze, glare, color, decay, tint, saturation, contrast, cover)
	return { clock = clock, bright = bright, ambient = ambient, outdoor = outdoor, shift = shift, exposure = exposure, density = density, haze = haze, glare = glare, color = color, decay = decay, tint = tint, saturation = saturation, contrast = contrast, cover = cover }
end
local DAWN = L(8.6, 2.7, rgb(150, 136, 116), rgb(170, 158, 134), rgb(255, 226, 184), 0.04, 0.30, 1.5, 0.4, rgb(214, 224, 240), rgb(255, 222, 176), rgb(255, 250, 240), 0.14, 0.05, 0.5)
local DAY = L(9.6, 3.0, rgb(150, 138, 114), rgb(170, 160, 132), rgb(255, 238, 205), 0.05, 0.25, 1.1, 0.25, rgb(206, 226, 255), rgb(255, 234, 196), rgb(255, 252, 243), 0.16, 0.05, 0.5)
local HUSH = L(9.8, 2.6, rgb(142, 132, 120), rgb(160, 150, 134), rgb(255, 230, 196), 0, 0.27, 1.3, 0.2, rgb(208, 218, 236), rgb(246, 224, 192), rgb(255, 249, 240), 0.10, 0.06, 0.6)
local GLOW = L(10.2, 2.1, rgb(172, 142, 100), rgb(192, 158, 110), rgb(255, 212, 140), 0, 0.31, 1.7, 0.6, rgb(255, 218, 150), rgb(255, 188, 104), rgb(255, 244, 220), 0.08, 0.06, 0.45)
local SHINE = L(10.4, 2.4, rgb(180, 152, 112), rgb(200, 170, 124), rgb(255, 220, 150), 0.03, 0.27, 1.4, 0.7, rgb(255, 226, 168), rgb(255, 198, 116), rgb(255, 247, 228), 0.08, 0.06, 0.4)
local WARM = L(10.4, 2.9, rgb(166, 146, 114), rgb(186, 164, 130), rgb(255, 234, 192), 0, 0.23, 1.0, 0.4, rgb(226, 228, 226), rgb(255, 222, 168), rgb(255, 251, 240), 0.10, 0.06, 0.4)
local BLISS = L(10.6, 3.1, rgb(162, 148, 118), rgb(182, 168, 134), rgb(255, 238, 200), 0.02, 0.22, 0.9, 0.35, rgb(212, 228, 248), rgb(255, 230, 184), rgb(255, 252, 243), 0.16, 0.06, 0.4)
local LIGHT = { { 0, DAWN }, { 8.4, DAY }, { 30, DAY }, { 33, HUSH }, { 39.6, HUSH }, { 42, DAY }, { 65, DAY }, { 74, GLOW }, { 76, SHINE }, { 86, WARM }, { 113, WARM }, { 116.5, BLISS }, { 200, BLISS } }
local function lookAt(t)
	for i = 1, #LIGHT - 1 do
		local a, b = LIGHT[i], LIGHT[i + 1]
		if t < b[1] then
			local u = sm(a[1], b[1], t)
			local out = {}
			for key, value in a[2] do
				local other = b[2][key]
				out[key] = if typeof(value) == "Color3" then value:Lerp(other, u) else mix(value, other, u)
			end
			return out
		end
	end
	return BLISS
end

-- ---------- the water at second t ----------
local function lakeLevel(t)
	local u = clamp((t - Config.Fill) / (Config.Full - Config.Fill), 0, 1)
	return if u <= 0 then nil else -4.2 + (Lake.LEVEL + 4.2) * u ^ 0.53
end
local function riverFront(t) -- how far down the channel the first water is
	return if t < LAND then nil else mix(-6, -121, clamp((t - LAND) / (OVER - LAND), 0, 1) ^ 0.85) - (if t > OVER then 60 else 0)
end

-- ---------- small makers ----------
local function volume(parent, size)
	local part = Instance.new("Part")
	part.Name, part.Size, part.Transparency = "Air", size, 1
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
		table.insert(keys, NumberSequenceKeypoint.new(k[1], clamp(k[2], 0, 100)))
	end
	return NumberSequence.new(keys)
end
local function fixed(part)
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
	return part
end

-- the player as they look now: a copy that the film moves
local function double(parent)
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		return nil
	end
	local was = character.Archivable
	character.Archivable = true
	local copy = character:Clone()
	character.Archivable = was
	for _, d in copy:GetDescendants() do
		if d:IsA("Tool") or d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("Animator") or d:IsA("ParticleEmitter") or d:IsA("Highlight") or d:IsA("BillboardGui") then
			d:Destroy()
		end
	end
	for _, child in copy:GetChildren() do -- gear that is only strapped on for play
		if child:IsA("Model") or child:IsA("Tool") or child:IsA("Folder") then
			child:Destroy()
		end
	end
	local h = copy:FindFirstChildOfClass("Humanoid")
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	h.EvaluateStateMachine = false
	copy.Name = "PlayerDouble"
	local ok, figure = pcall(Figure.r15, copy, parent)
	copy:Destroy()
	if not ok then
		return nil
	end
	for _, d in figure.model:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 0
		end
	end
	return figure
end

-- ---------- building ----------
function Scene.new(kit, light, bare)
	local self = setmetatable({ light = light, shot = 0, wet = 0 }, Scene)
	local root = Instance.new("Folder")
	root.Name = "OutroStage"
	root.Parent = workspace
	self.root = root
	self.me = Players.LocalPlayer
	self.dress = Dress.new(bare, root, light) -- ground that is still sand here (a DEV replay) turns green for the film
	Lake.dry()
	local canyon = workspace.Map.Landmarks:FindFirstChild("Canyon")
	self.real = canyon and canyon:FindFirstChild("RiverFall") -- already flowing (a replay): away until the film is over
	if self.real then
		self.realHome = self.real.Parent
		self.real.Parent = nil
	end
	self.fall = Fall.build(root)
	self.fall.rush.Playing = false -- the film's own sound has it
	self.fall:set(0, 0, 0, 0)

	local cast = Instance.new("Folder")
	cast.Name = "Cast"
	cast.Parent = root
	self.cast = cast
	-- ----- the people -----
	self.villager = Figure.r15(kit.Villager, cast)
	self.villager:wear(kit.VillagerCloth)
	self.keeper = Figure.skinned(kit.ArtifactVillager, cast, 1)
	self.player = double(cast)
	-- ----- Soalar -----
	local soalar = Figure.skinned(kit.Soalar, cast, GOD)
	soalar.stretch = 0.25 * GOD
	self.soalar = soalar
	for _, d in soalar.model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CastShadow = false
		end
	end
	local staff = Models.MagicWaterStaff:Clone()
	for _, d in staff:GetDescendants() do
		if d:IsA("BasePart") then
			fixed(d)
			if d.Name:find("Point") then
				d.Transparency = 1
			end
		end
	end
	staff:ScaleTo(staff:GetScale() * 1.45 * GK)
	self.staff = staff
	self.jewels = { staff:FindFirstChild("Staff_Water"), staff:FindFirstChild("Staff_Veins") }
	self.halo = soalar.model.Soalar_HaloGlow
	local made = Instance.new("Highlight") -- while he is still made of light
	made.FillColor, made.OutlineColor = rgb(255, 210, 78), rgb(255, 250, 220)
	made.DepthMode, made.OutlineTransparency = Enum.HighlightDepthMode.Occluded, 1
	made.Adornee = soalar.model
	made.Enabled = false
	made.Parent = root
	self.made = made
	-- ----- the light in the sky -----
	local sky = volume(root, V3(1, 1, 1))
	sky.CFrame = CFrame.new(HEART)
	self.sky = sky
	local ball = fixed(Instance.new("Part"))
	ball.Shape, ball.Material, ball.Color, ball.Name = Enum.PartType.Ball, Enum.Material.Neon, rgb(255, 236, 150), "Light"
	self.ball = ball
	local far = volume(root, V3(1, 1, 1))
	self.far = far
	local glow = Instance.new("BillboardGui")
	glow.Name, glow.Size, glow.LightInfluence, glow.Brightness, glow.AlwaysOnTop, glow.MaxDistance = "SkyGlow", UDim2.fromScale(3700, 3700), 0, 1.4, false, math.huge
	glow.Enabled = false
	local paint = Instance.new("ImageLabel")
	paint.Size, paint.BackgroundTransparency, paint.Image, paint.ImageTransparency = UDim2.fromScale(1, 1), 1, Config.Glow, 1
	paint.Parent = glow
	local deep = paint:Clone() -- twice: rich gold in the middle, still soft at its edge
	deep.Parent = glow
	self.deep = deep
	glow.Parent = far
	self.glow, self.paint = glow, paint
	local skin = ball:Clone()
	skin.Material, skin.Color, skin.Name = Enum.Material.ForceField, rgb(255, 206, 90), "Shell"
	self.shell = skin
	self.rays = {}
	for i = 1, if light then 10 else 18 do
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = sky, sky
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1, b.FaceCamera, b.Segments = a0, a1, true, 1
		b.LightEmission, b.LightInfluence = 0.55, 0
		b.Color = ColorSequence.new(rgb(255, 236, 160), rgb(255, 200, 84))
		b.Enabled = false
		b.Parent = a0
		self.rays[i] = { beam = b, a0 = a0, a1 = a1, long = 0.75 + 0.5 * ((i * 0.618) % 1) }
	end
	self.flare = emitter(sky, { Texture = SPARKLE, Color = ColorSequence.new(rgb(255, 232, 150)), LightEmission = 1, LightInfluence = 0, LockedToPart = true, Lifetime = NumberRange.new(1.2, 2), Speed = NumberRange.new(0, 0), Size = curve({ 0, 60 }, { 0.5, 130 }, { 1, 70 }),
		Transparency = curve({ 0, 1 }, { 0.4, 0.7 }, { 1, 1 }), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-14, 14), ZOffset = -6 })
	local swarm = volume(root, V3(190, 150, 190))
	swarm.CFrame = CFrame.new(HEART)
	self.gather = emitter(swarm, { Texture = SPARKLE, Color = ColorSequence.new(rgb(255, 244, 180), rgb(255, 204, 90)), LightEmission = 1, LightInfluence = 0, Shape = Enum.ParticleEmitterShape.Sphere, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(1.3, 1.9), Speed = NumberRange.new(46, 62), Size = curve({ 0, 0 }, { 0.3, 3.4 }, { 1, 0.6 }) })
	self.shards = emitter(sky, { Texture = SPARKLE, Color = ColorSequence.new(rgb(255, 240, 180), rgb(255, 196, 70)), LightEmission = 1, LightInfluence = 0, Lifetime = NumberRange.new(1.4, 3.2), Speed = NumberRange.new(60, 190), Drag = 1.3, SpreadAngle = Vector2.new(180, 180),
		Size = curve({ 0, 5 }, { 1, 0 }), Acceleration = V3(0, -9, 0) })
	-- clouds of light at his feet, leaves and sparks round him
	local throne = volume(root, V3(120, 12, 120))
	throne.CFrame = CFrame.new(Lake.at(GOD_S, 0, GOD_Y - 4))
	self.cloud = emitter(throne, { Texture = SMOKE, Color = ColorSequence.new(rgb(255, 240, 206), rgb(255, 220, 156)), LightEmission = 0.05, LightInfluence = 0.6, Lifetime = NumberRange.new(5, 8), Speed = NumberRange.new(1, 4), SpreadAngle = Vector2.new(180, 40),
		Size = curve({ 0, 26 }, { 1, 58 }), Transparency = curve({ 0, 1 }, { 0.2, 0.74 }, { 0.7, 0.82 }, { 1, 1 }), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-8, 8) })
	local ring = volume(root, V3(100, 130, 100))
	self.ring = ring
	self.whirl = emitter(ring, { Texture = Config.Leaf, LightInfluence = 0.4, LightEmission = 0.2, Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, Lifetime = NumberRange.new(3, 5), Size = curve({ 0, 0 }, { 0.2, 4.2 }, { 0.8, 3.6 }, { 1, 0 }),
		Speed = NumberRange.new(4, 9), SpreadAngle = Vector2.new(180, 180), Acceleration = V3(0, 5, 0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120), LockedToPart = true })
	self.sparks = emitter(ring, { Texture = SPARKLE, Color = ColorSequence.new(rgb(200, 255, 130), rgb(255, 222, 110)), LightEmission = 1, LightInfluence = 0, Lifetime = NumberRange.new(2, 4), Size = curve({ 0, 0 }, { 0.3, 3.6 }, { 1, 0 }), Speed = NumberRange.new(3, 10), SpreadAngle = Vector2.new(180, 180), Acceleration = V3(0, 6, 0) })
	-- what the land gives: ribbons of light from the ground into the sky
	local roots = volume(root, V3(1, 1, 1))
	roots.CFrame = CFrame.new(on(-430, 0))
	local top = Instance.new("Attachment")
	top.Parent = sky
	top.WorldCFrame = CFrame.new(HEART) * CFrame.Angles(0, 0, -pi / 2)
	self.streams = {}
	for i = 1, if light then 9 else 18 do
		local side = (((i * 0.618) % 1) - 0.5) * 330
		local s = -500 + 200 * ((i * 0.381) % 1)
		if abs(side) < 26 and s < -400 then
			side += 60
		end
		local from = Instance.new("Attachment")
		from.Parent = roots
		from.WorldCFrame = CFrame.new(on(s, side, 0.5)) * CFrame.Angles(0, 0, pi / 2)
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = from, top
		beam.CurveSize0, beam.CurveSize1 = 90 + 14 * (i % 4), 60
		beam.Width0, beam.Width1, beam.Segments, beam.FaceCamera = 5, 1.4, 24, true
		beam.LightEmission, beam.LightInfluence = 0.3, 0
		beam.Color = ColorSequence.new(rgb(214, 232, 84), rgb(255, 214, 80))
		beam.Transparency = NumberSequence.new(1)
		beam.Enabled = false
		beam.Parent = from
		self.streams[i] = { beam = beam, i = i }
	end
	-- rings of light over the land when his arms go up
	self.waves = {}
	for i = 1, 3 do
		local wave = fixed(kit.Soalar.Soalar_HaloGlow:Clone())
		wave:ClearAllChildren()
		wave.Name, wave.Material, wave.Color = "Wave", Enum.Material.Neon, if i == 2 then rgb(255, 244, 190) else rgb(255, 214, 96)
		self.waves[i] = wave
	end
	self.waveSize = kit.Soalar.Soalar_HaloGlow.Size
	-- a rainbow in the spray
	self.bow = {}
	local bowPart = volume(root, V3(1, 1, 1))
	bowPart.CFrame = CFrame.new(Lake.at(70, 0, 66))
	for i, color in { rgb(255, 92, 84), rgb(255, 164, 70), rgb(255, 232, 92), rgb(120, 226, 106), rgb(92, 180, 255), rgb(150, 120, 240) } do
		local r = 214 - 6.5 * i
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = bowPart, bowPart
		a0.WorldCFrame = CFrame.fromMatrix(Lake.at(70, -r, 66), Y, V)
		a1.WorldCFrame = CFrame.fromMatrix(Lake.at(70, r, 66), -Y, V)
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1, b.CurveSize0, b.CurveSize1 = a0, a1, r * 4 / 3, r * 4 / 3
		b.Width0, b.Width1, b.Segments, b.FaceCamera, b.LightEmission, b.LightInfluence = 7, 7, 60, true, 0.35, 0
		b.Color, b.Enabled = ColorSequence.new(color), false
		b.Parent = a0
		self.bow[i] = b
	end
	-- ----- the cliff before it breaks: dust, drops, stones -----
	local lip = volume(root, V3(34, 2, 3))
	lip.CFrame = CFrame.new(Lake.at(-3, -3, 99.5)) * CFrame.fromMatrix(Vector3.zero, V, Y)
	self.drops = emitter(lip, { Texture = "rbxassetid://86045147520991", Color = ColorSequence.new(rgb(226, 244, 255)), LightEmission = 0.3, Lifetime = NumberRange.new(1.4, 1.9), Speed = NumberRange.new(1, 5), EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(24, 12),
		Size = curve({ 0, 0.7 }, { 1, 1.3 }), Acceleration = V3(0, -44, 0), Orientation = Enum.ParticleOrientation.VelocityParallel })
	self.dust = emitter(lip, { Texture = SMOKE, Color = ColorSequence.new(rgb(236, 206, 160)), Lifetime = NumberRange.new(1.6, 3), Speed = NumberRange.new(3, 10), SpreadAngle = Vector2.new(180, 60), Size = curve({ 0, 4 }, { 1, 13 }), Transparency = curve({ 0, 0.5 }, { 0.5, 0.7 }, { 1, 1 }),
		Acceleration = V3(0, -6, 0) - U * 4, Rotation = NumberRange.new(0, 360) })
	self.stones = {}
	for i = 1, 16 do
		local stone = fixed(Instance.new("Part"))
		stone.Name, stone.Material, stone.Color = "Stone", Enum.Material.Sandstone, rgb(206, 138 + 10 * (i % 3), 84)
		stone.Size = V3(1.2 + (i % 4) * 0.7, 1 + (i % 3) * 0.6, 1.1 + (i % 5) * 0.5)
		self.stones[i] = { part = stone, when = ({ 37.2, 38.3, 39.2, 39.7 })[(i - 1) % 4 + 1] + 0.11 * (i % 3), side = -20 + 34 * ((i * 0.618) % 1), out = 5 + 6 * ((i * 0.381) % 1), spin = i }
	end
	local head = volume(root, V3(44, 2, 6)) -- the first water down the channel
	self.head = head
	self.rushing = emitter(head, { Texture = "rbxassetid://76481125380229", Color = ColorSequence.new(rgb(240, 250, 255)), LightInfluence = 0.6, LightEmission = 0.15, Lifetime = NumberRange.new(0.5, 1), Speed = NumberRange.new(10, 20), Size = curve({ 0, 1.6 }, { 1, 4 }), Transparency = curve({ 0, 0.15 }, { 1, 1 }),
		Acceleration = V3(0, -40, 0), SpreadAngle = Vector2.new(40, 40), Rotation = NumberRange.new(0, 360) })
	-- ----- the air near the camera -----
	local air = volume(root, V3(80, 36, 80))
	self.air = air
	self.motes = emitter(air, { Texture = SPARKLE, Color = ColorSequence.new(rgb(255, 212, 84)), LightEmission = 0.45, LightInfluence = 0, Lifetime = NumberRange.new(4, 7), Size = curve({ 0, 0 }, { 0.3, 0.34 }, { 0.7, 0.28 }, { 1, 0 }), Speed = NumberRange.new(0.3, 1.2), SpreadAngle = Vector2.new(180, 180), Acceleration = V3(0.3, 0.25, 0) })
	self.petals = emitter(air, { Texture = Config.Leaf, LightInfluence = 1, Lifetime = NumberRange.new(4, 6), Size = NumberSequence.new(0.42), Speed = NumberRange.new(1, 2.5), SpreadAngle = Vector2.new(180, 180), Acceleration = V3(-1.2, -0.5, 0.4), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120),
		Transparency = curve({ 0, 1 }, { 0.15, 0 }, { 0.85, 0 }, { 1, 1 }) })
	local meadow = volume(root, V3(300, 3, 260)) -- golden light that leaves the grass
	meadow.CFrame = CFrame.new(Lake.at(-420, 0, 14)) * CFrame.fromMatrix(Vector3.zero, V, Y)
	self.leaving = emitter(meadow, { Texture = SPARKLE, Color = ColorSequence.new(rgb(240, 236, 96), rgb(255, 206, 76)), LightEmission = 0.45, LightInfluence = 0, EmissionDirection = Enum.NormalId.Top, Lifetime = NumberRange.new(5, 8), Speed = NumberRange.new(5, 11), Acceleration = V3(0, 2.2, 0) + U * 1.4, SpreadAngle = Vector2.new(8, 8),
		Size = curve({ 0, 0 }, { 0.2, 1.1 }, { 0.8, 0.9 }, { 1, 0 }) })

	-- mossy rocks for the rabbit's and the squirrel's close-ups (Roblox's grass is as tall as they are)
	self.rocks = {}
	for i, d in { { -508, 18, 3.9 }, { -474.5, -12.5, 3.2 } } do
		local rock = kit.Rock:Clone()
		fixed(rock)
		rock.CanCollide = false
		rock.Size = V3(d[3] * 1.35, 2.5, d[3] * 1.15)
		local p = on(d[1], d[2], 0.55)
		rock.CFrame = CFrame.new(p) * CFrame.Angles(0, i * 2.1, 0)
		rock.Parent = root
		self.rocks[i] = p + Y * 1.08
	end
	-- ----- the animals -----
	local zoo = Instance.new("Folder")
	zoo.Name = "Animals"
	zoo.Parent = cast
	self.all = {}
	local function animal(kind, scale, tint)
		local beast = Animals.new(kit.Animals, kind, zoo, scale, tint)
		self.all[beast] = true
		return beast
	end
	local a = { stag = animal("Stag", 1.05), doe = animal("Doe", 0.98), doe2 = animal("Doe", 0.92), fawn = animal("Fawn", 0.6), fox = animal("Fox", 0.82), cub = animal("Fox", 0.52), cub2 = animal("Fox", 0.47), bear = animal("Bear", 1.3), bearcub = animal("Bear", 0.62), squirrel = animal("Squirrel", 0.55) }
	self.a = a
	self.rabbits, self.birds, self.cranes, self.ducks, self.fishes, self.flies = {}, {}, {}, {}, {}, {}
	for i = 1, 4 do
		self.rabbits[i] = animal("Rabbit", ({ 0.66, 0.6, 0.46, 0.6 })[i])
	end
	for i = 1, if light then 8 else 14 do
		self.birds[i] = animal("Songbird", 0.34 + 0.05 * (i % 3), ({ rgb(255, 255, 255), rgb(255, 236, 150), rgb(255, 186, 176), rgb(196, 255, 190) })[i % 4 + 1])
	end
	for i = 1, 5 do
		self.cranes[i] = animal("Crane", 0.8 - 0.04 * i)
	end
	for i = 1, 5 do
		self.ducks[i] = animal("Duck", 0.62 - 0.03 * i)
	end
	for i = 1, 3 do
		self.fishes[i] = animal("Fish", 0.75 - 0.08 * i)
	end
	for i = 1, if light then 7 else 12 do
		self.flies[i] = animal("Butterfly", 0.23 + 0.04 * (i % 3), ({ rgb(255, 150, 60), rgb(110, 190, 255), rgb(255, 226, 90), rgb(255, 140, 190), rgb(255, 255, 255) })[i % 5 + 1])
	end
	-- a few trees that frame the animals' shots
	self.trees = {}
	for i, d in { { "Olive", -478, -19, 1.25 }, { "Acacia", -540, 34, 1.5 }, { "Cypress", -532, -30, 1.3 }, { "Olive", -470, 48, 1.3 }, { "PaloVerde", -515, -46, 1.35 }, { "Cypress", -505, 52, 1.2 }, { "BerryBush", -486, -24, 1 }, { "Bush", -470, 26, 1.1 }, { "BerryBush", -522, 30, 1 }, { "Acacia", -455, -62, 1.5 }, { "Bush", -452, -22, 1 }, { "PaloVerde", -452, 66, 1.3 } } do
		self.trees[i] = Dress.plant(root, d[1], on(d[2], d[3], -0.35), d[4], i)
	end
	-- the map's wall of clouds would hang over the canyon's rim
	self.walls = {}
	local wall = workspace.Map:FindFirstChild("CloudWall")
	for _, e in if wall then wall:GetDescendants() else {} do
		if e:IsA("ParticleEmitter") and e.Enabled then
			e.Enabled = false
			e:Clear()
			table.insert(self.walls, e)
		end
	end
	-- little glades in the tall flowers where small animals stand (GroundDecor leaves these spots out)
	local glades = {}
	local function glade(s, side, r)
		local p = Lake.at(s, side, 0)
		table.insert(glades, string.format("%.1f,%.1f,%.1f", p.X, p.Z, r))
	end
	for _, g in { { -508, 18, 3.4 }, { -505, 20.6, 2.6 }, { -510.4, 14.6, 2.6 }, { -474.5, -12.5, 3.6 }, { -472.6, -9.8, 2.6 }, { -499, 10, 2.4 }, { -500, 5, 2.4 }, { -501, 0, 2.4 } } do
		glade(g[1], g[2], g[3])
	end
	for side = -26, 16, 5 do
		glade(-457, side, 3.4)
		glade(-463, side, 3.4)
	end
	for _, g in { { -431.5, 9.5 }, { -432.5, -9.2 }, { -430.8, 3.2 }, { -433.5, 12.6 }, { -431, -14 }, { -436, -21 } } do
		glade(g[1], g[2], 2.7)
		glade(g[1] + 4.5, g[2], 2.7)
	end
	self.me:SetAttribute("DecorClear", table.concat(glades, ";"))
	-- ----- light -----
	self.atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	self.grade = Lighting:FindFirstChild("WorldGrade")
	self.clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
	local bloom = Instance.new("BloomEffect")
	bloom.Name, bloom.Intensity, bloom.Size, bloom.Threshold = "OutroBloom", 0.35, 28, 1.6
	bloom.Parent = Lighting
	self.bloom = bloom
	return self
end

-- ---------- the animals ----------
local function flutter(t, seed, middle, wide, high)
	return middle + V * (wide * noise(t * 0.45, seed)) * 2 + U * (wide * noise(t * 0.4, seed + 7)) * 2 + Y * (high * (0.6 + noise(t * 0.8, seed + 3)) + 0.25 * sin(t * 7 + seed))
end
function Scene:beasts(t, dt)
	local a = self.a
	local shown = {}
	local function put(beast, frame, pose)
		shown[beast] = true
		beast:place(frame, pose, t, dt)
	end
	-- a walk from one place to another. o: start, speed, gait, len (feet apart), and pose values for the way and after it
	local function walk(beast, from, to, start, speed, gait, len, pose)
		local d = (to - from).Magnitude
		local dir = (to - from).Unit
		local way, go = trip(t, start, d, speed)
		local p = from + dir * way
		pose = pose or {}
		pose.way, pose.go, pose.gait = way, go, gait
		put(beast, stand(V3(p.X, height(p.X, p.Z), p.Z), dir, len), pose)
		return go
	end
	local function hops(rabbit, from, to, start, speed, long, pose)
		local d = (to - from).Magnitude
		local dir = (to - from).Unit
		local way = clamp((t - start) * speed, 0, d)
		local n = way / long
		local u = n % 1
		local moving = if way > 0 and way < d then 1 else 0
		local along = (n - u + clamp(u / 0.62, 0, 1)) * long
		local p = from + dir * min(along, d)
		pose = pose or {}
		pose.hop, pose.go = u, moving
		put(rabbit, stand(V3(p.X, height(p.X, p.Z), p.Z), dir, 1), pose)
	end
	local function fly(bird, p, before, pose) -- looks where it goes, leans into the turn
		local d = p - before
		d = if d.Magnitude > 1e-3 then d.Unit else U
		put(bird, CFrame.lookAt(p, p + d) * CFrame.Angles(0, 0, pose.bank or 0), pose)
	end

	-- songbirds: beside the camera over the green land, down into the flowers, and round everything at the end
	for i, bird in self.birds do
		if t < 8.5 then
			local function at(x)
				local u = clamp((x - 0.6) / 7.6, 0, 1.2)
				local lead = Lake.at(mix(-760, -540, u), mix(-52, 6, u), mix(80, 26, sm(0, 1, u)))
				local w = 0.7 * x + i * 2.4
				return lead + U * (18 + 16 * sin(i * 1.7) + 6 * u) + V * (11 * cos(w) * (0.6 + 0.4 * sin(i))) + Y * (4 * sin(w * 1.3) - 5 + (i % 5) * 1.6)
			end
			local p, q = at(t), at(t - 0.05)
			fly(bird, p, q, { flap = t * 21 + i * 1.9, glide = sm(0.2, 0.7, sin(t * 1.3 + i * 2.1)), bank = 0.3 * sin(0.7 * t + i * 2.4) })
		elseif t < 14 then
			if i <= 7 then -- they come down between the flowers and hop about
				local spot = on(-497 + 9 * ((i * 0.618) % 1), -11 + 22 * ((i * 0.381) % 1))
				local land = 9.4 + 0.35 * i
				local u = clamp((t - land + 1.6) / 1.6, 0, 1)
				local p = (spot + V * (16 - 5 * i) * 1.0 + U * 22 + Y * 17):Lerp(spot, sm(0, 1, u)) + Y * (1 - u) * 2
				if u < 1 then
					fly(bird, p, p - (spot - p) * 0.05 - V * 0.001, { flap = t * 24 + i, stretch = 0 })
				else
					local peck = max(0, sin(t * 5 + i * 2)) * (if noise(t * 0.9, i) > 0 then 1 else 0)
					put(bird, stand(spot, V * cos(i * 2 + math.floor(t * 0.8 + i)) + U * sin(i * 2 + math.floor(t * 0.8 + i)), nil) * CFrame.new(0, -0.35 * bird.size, 0), { fold = 1, pitch = -0.7 * peck, wag = 1, tail = 0.15 * peck })
				end
			end
		elseif t > 115.2 then
			local function at(x)
				local u = x - 115.2
				local w = u * 0.62 + i * 0.449
				local r = 46 + 7 * (i % 3) + 6 * u
				return Lake.at(-430 + 14 * u, 0, 24 + 6 * u + 3 * (i % 4)) + V * cos(w) * r + U * sin(w) * r * 0.7
			end
			fly(bird, at(t), at(t - 0.05), { flap = t * 20 + i * 1.7, bank = 0.35 })
		end
	end
	-- butterflies
	for i, one in self.flies do
		local middle
		if t < 19 then
			middle = if t < 14 then on(-496, 0, 1.6) elseif t < 16.6 then on(-502, 21, 1.8) else on(-478, -15, 2.4)
		elseif t > 28.8 and t < 31.2 then
			middle = on(-503, -30, 6)
		elseif t > 63 and t < 65.4 then
			middle = on(-424, 18, 3)
		elseif t > 65.4 then
			middle = on(-436, 0, 5)
		end
		if middle and not (t > 70.4 and t < 96.4) and not (t > 98.9 and t < 116) then
			if i == 1 and t > 28.8 and t < 31.2 then -- this one finds the bear's nose
				local nose = self.nose or middle
				local u = sm(28.8, 29.7, t)
				put(one, CFrame.lookAt((nose + V * 5 + Y * 3):Lerp(nose, u), nose + U) * CFrame.Angles(0.3, 0, 0), { flap = if u < 1 then t * 30 else -1.6 + 0.8 * sin(t * 3) })
			else
				local p, q = flutter(t + i * 7, i * 3.3, middle, if t < 19 then 7 else 11, 1.6), flutter(t + i * 7 - 0.1, i * 3.3, middle, if t < 19 then 7 else 11, 1.6)
				local d = p - q
				put(one, CFrame.lookAt(p, p + V3(d.X, 0.2, d.Z) + V * 0.001) * CFrame.Angles(0.35, 0, 0), { flap = t * 26 + i * 2 })
			end
		end
	end
	-- rabbits
	if t > 8.5 and t < 14 then
		hops(self.rabbits[1], on(-499, 17), on(-501, -3), 8.7, 6.2, 2.9)
		hops(self.rabbits[2], on(-494, 24), on(-496, 3), 9.0, 5.8, 2.6)
		hops(self.rabbits[3], on(-492, 27), on(-498, 6.5), 9.2, 5.6, 1.9)
		hops(self.rabbits[4], on(-486, -20), on(-490, -8), 9.6, 4.6, 2.4)
	elseif t >= 14 and t < 16.6 then -- one sits up and smells the flowers
		put(self.rabbits[1], stand(self.rocks[1], -V * 0.8 - U * 0.5), { pitch = 0.16 + 0.05 * sin(t * 13) * (if noise(t * 1.3, 2) > -0.1 then 1 else 0), yaw = 0.35 * sin((t - 14) * 1.6), go = 0, quick = 4 })
		put(self.rabbits[3], stand(on(-505, 20.6), -V - U * 0.2, 1), { graze = 1, go = 0 })
		hops(self.rabbits[2], on(-500, 32), on(-502, 15), 14.2, 5.4, 2.6)
	elseif t > 31 and t < 125.9 and not (t > 35.6 and t < 65.4 and not (t > 63)) then -- with the others on the shore
		local look = if t > 65.6 then 0.35 else 0.05
		put(self.rabbits[1], stand(on(-431.5, 9.5), U - V * 0.1, 1), { pitch = look, yaw = 0.2 * sin(t * 0.7), go = 0 })
		put(self.rabbits[2], stand(on(-432.5, -9.2), U + V * 0.2, 1), { pitch = look, yaw = 0.2 * sin(t * 0.6 + 2), go = 0 })
		put(self.rabbits[3], stand(on(-430.8, 3.2), U - V * 0.2, 1), { pitch = look * 1.2, go = 0 })
	end
	-- the squirrel under its tree
	if t >= 16.4 and t < 19.2 then
		put(a.squirrel, stand(self.rocks[2], V * 0.75 + U * 0.35), { nibble = if t < 18 then 1 else 0, pitch = if t < 18 then -0.12 else 0.12, yaw = if t < 18 then 0 else 0.45, quick = 12 })
	end
	-- the deer family
	if t >= 18.8 and t < 24.05 then
		walk(a.stag, on(-482, 46), on(-482, 7), 17.4, 6.1, "walk", 3.4, { pitch = 0.05 })
		walk(a.doe, on(-486, 58), on(-485, 17), 17.4, 6.2, "walk", 3.2, { yaw = 0.25 * sin(t * 0.9) })
		walk(a.doe2, on(-478, 66), on(-478, 25), 17.4, 6.2, "walk", 3, { pitch = -0.1 })
		walk(a.fawn, on(-490, 70), on(-489.5, 13), 17.8, 9.4, "bound", 2, { tail = 0.9 })
	elseif t < 26.6 and t >= 24.05 then
		local see = sm(24.2, 25.4, t)
		put(a.stag, stand(on(-482, 7), -V, 3.4), { pitch = 0.05 + 0.30 * see, yaw = 0.35 * see, go = 0, quick = 3 })
		put(a.doe, stand(on(-485, 17), -V + U * 0.3, 3.2), { graze = 1, go = 0 })
		put(a.doe2, stand(on(-477, 24), -V - U * 0.4, 3), { pitch = 0.1, go = 0 })
		put(a.fawn, stand(on(-489.5, 12), U - V * 0.4, 2), { pitch = 0.25 * see, yaw = 0.3, tail = 0.6, wag = 0.2, go = 0 })
	end
	-- the fox and her cubs
	if t >= 26.4 and t < 28.85 then
		walk(a.fox, on(-458, -24), on(-456, 14), 25.4, 11, "trot", 2, { tail = 0.1 })
		walk(a.cub, on(-459, -34), on(-459, 6), 25.4, 11, "trot", 1.2, { pitch = 0.1 })
		walk(a.cub2, on(-455, -40), on(-455, 2), 25.4, 11.6, "bound", 1.1, { pitch = 0.1 })
	end
	-- the bear, and what lands on its nose
	if t >= 28.6 and t < 31.25 then
		local go = walk(a.bear, on(-512, -34), on(-500, -29.4), 27.2, 4.6, "walk", 4.2, { pitch = 0.06 + 0.10 * sm(29.6, 30.2, t), roll = 0.16 * sm(30.0, 30.7, t), quick = 3 })
		walk(a.bearcub, on(-520, -41), on(-505, -35), 27.2, 4.9, "walk", 2, { pitch = 0.2 * (1 - go), yaw = -0.3 * (1 - go) })
		local way = trip(t, 27.2, (on(-500, -29.4) - on(-512, -34)).Magnitude, 4.6)
		local dir = V3(on(-500, -29.4).X - on(-512, -34).X, 0, on(-500, -29.4).Z - on(-512, -34).Z).Unit
		local foot = on(-512, -34) + dir * way
		self.nose = V3(foot.X, height(foot.X, foot.Z), foot.Z) + dir * 5.55 + Y * (5.05 + 0.62 * sm(29.6, 30.4, t))
	end
	-- everyone by the shore
	local ashore = (t > 31 and t < 35.7) or (t > 65.2 and t < 79.5) or (t > 96.3 and t < 99) or t > 116
	if ashore then
		local look = sm(65.6, 68, t)
		local cheer = if t > 116 then 1 else 0
		put(a.stag, stand(on(-440, 15), U - V * 0.12, 3.4), { pitch = 0.06 + 0.24 * look, yaw = -0.1, go = 0 })
		put(a.doe, stand(on(-444, 24), U - V * 0.25, 3.2), { pitch = 0.04 + 0.24 * look, go = 0 })
		put(a.fawn, stand(on(-436, 20.5), U - V * 0.2, 2), { pitch = 0.05 + 0.35 * look, tail = 0.5 + 0.4 * cheer, wag = 0.15 * cheer, go = 0 })
		put(a.bear, stand(on(-443, -17), U + V * 0.15, 4.2), { pitch = 0.05 + 0.28 * look, go = 0 })
		put(a.bearcub, stand(on(-436, -21), U + V * 0.2, 2), { pitch = 0.05 + 0.35 * look, go = 0 })
		put(a.fox, stand(on(-433.5, 12.6), U - V * 0.2, 2), { pitch = 0.05 + 0.32 * look, wag = 0.25 * cheer, go = 0 })
		put(a.cub, stand(on(-431.5, -13), U + V * 0.1, 1.2), { pitch = 0.05 + 0.36 * look, wag = 0.3, go = 0 })
		put(a.cub2, stand(on(-430.5, -15.4), U + V * 0.2, 1.1), { pitch = 0.05 + 0.36 * look, wag = 0.3, go = 0 })
	elseif t >= 58.8 and t < 65.4 then -- they drink from the new lake
		local up = sm(64.2, 65, t)
		put(a.doe, stand(on(-420.5, 15), U + V * 0.15, 3.2), { graze = 1 - up, pitch = 0.1 * up, go = 0 })
		put(a.fawn, stand(on(-419.6, 19), U - V * 0.1, 2), { graze = 1 - 0.8 * sm(63.6, 64.2, t), pitch = 0.2 * up, wag = 0.2, tail = 0.4, go = 0 })
		put(a.stag, stand(on(-423.5, 24), U - V * 0.2, 3.4), { graze = 0, pitch = 0.12, yaw = 0.3 * sin(t * 0.6), go = 0 })
		put(a.doe2, stand(on(-421, 29), U, 3), { graze = 1, go = 0 })
	end
	-- cranes: over the stag, along the filling lake, and past the god at the end
	for i, crane in self.cranes do
		local w, k = (i - 3), abs(i - 3)
		if t > 23.5 and t < 26.7 then
			local function at(x)
				return on(-440, 0, 0) + V * (58 - 17 * (x - 23.5)) + V * k * 5 + U * (w * 7 + 6) + Y * (26 + k * 1.4 + 0.6 * sin(x * 2 + i))
			end
			fly(crane, at(t), at(t - 0.05), { flap = t * 6.5 + i * 0.5, stretch = 1, glide = 0.25 })
		elseif t > 50 and t < 60 then
			local function at(x)
				local u = (x - 50) / 9
				return Lake.at(mix(-432, -300, u), mix(-58, 40, u), 56 - 4 * u) - U * k * 7 + V * w * 9 + Y * (sin(x * 1.6 + i) + k)
			end
			fly(crane, at(t), at(t - 0.05), { flap = t * 6 + i * 0.5, stretch = 1, glide = 0.4 })
		elseif t > 115.2 then
			local function at(x)
				local u = (x - 115.2) / 10
				local p = u * 2.2 - 0.9
				return Lake.at(GOD_S - 120 * cos(p), 150 * sin(p) - 20, 96 + 34 * u) + V * w * 13 - U * k * 10 + Y * 2 * sin(x * 1.5 + i)
			end
			crane:resize(1.9 * (1 - 0.04 * i)) -- far away and next to a giant: seen better a little bigger
			fly(crane, at(t), at(t - 0.05), { flap = t * 5.5 + i * 0.5, stretch = 1, glide = 0.3, bank = -0.12 })
		end
	end
	-- ducks: they come down on the water and swim
	if t > 58.8 and t < 126 and not (t > 79.5 and t < 92.8) then
		for i, duck in self.ducks do
			local touch = ({ 60.4, 60.75, 61.2, 61.45, 60.95 })[i]
			local side = -9 + 5 * i
			local rest = Lake.at(-397 + 3 * (i % 2), side, Lake.LEVEL - 0.5 * duck.size)
			local u = t - touch
			if u < 0 then
				local p = rest + U * (-u * 17) + Y * (-u * 6.2 + 0.4) + V * (-u * 3)
				fly(duck, p, p + U * 0.1, { flap = t * 19 + i, stretch = sm(0.35, 0.9, -u), pitch = 0.2 })
			else
				local swim = 9 * (1 - math.exp(-u * 0.9)) + 0.5 * u
				local p = rest - U * swim * 0.8 + V * 1.2 * sin(u * 0.5 + i) + Y * 0.05 * sin(t * 2.4 + i)
				put(duck, CFrame.lookAt(p, p - U + V * 0.4 * cos(u * 0.5 + i)) * CFrame.Angles(0, 0, 0.03 * sin(t * 2 + i)), { fold = sm(0.1, 0.7, u), flap = t * 19, wag = 1, pitch = 0.08 * sin(t * 1.2 + i), yaw = 0.3 * sin(t * 0.7 + i * 2) })
			end
		end
	end
	-- fish leap
	for i, d in { { 61.9, 62.6, -391, 9 }, { 63.4, 64.2, -413.5, 27 }, { 118.6, 119.5, -392, -4 } } do
		local u = (t - d[1]) / (d[2] - d[1])
		if u > -0.02 and u < 1.02 then
			local p0, p1 = Lake.at(d[3], d[4], Lake.LEVEL - 0.6), Lake.at(d[3] + 1, d[4] - 6.5, Lake.LEVEL - 0.6)
			local p = p0:Lerp(p1, u) + Y * 4 * 3.6 * u * (1 - u)
			local dir = (p1 - p0) + Y * 4 * 3.6 * (1 - 2 * u)
			put(self.fishes[i], CFrame.lookAt(p, p + dir) * CFrame.new(0, -0.7, 0), {})
		end
	end
	for beast in self.all do
		if not shown[beast] then
			beast:hide()
		end
	end
end

-- ---------- the villagers and the player ----------
local BODY, HEAD, CHEST = "Body", "Head", "Chest"
function Scene:people(t, dt)
	local there = (t > 31 and t < 35.8) or (t > 65.2 and t < 79.6) or (t > 92.7 and t < 99.1) or t > 111.6
	for _, one in { self.villager, self.keeper, self.player } do
		one:show(if there then self.cast else nil)
	end
	if not there then
		return
	end
	local v, k, p = {}, {}, {}
	local wind = -U * (3 + 2 * noise(t * 0.5, 1)) + V * 2 * noise(t * 0.4, 6)
	if t > 73 and t < 82 then -- the light pushes the air away
		wind += -U * (10 * sm(73, 76, t) + 34 * bump(t, 75.95, 78.4))
	end
	local va, ka, pa = stand(on(-433.5, -5.2), U + V * 0.05), stand(on(-434, 5.0), U - V * 0.05), stand(on(-432, 0), U)
	v.smile, k.smile, p.smile = 0.5, 0.6, 0.4
	if t < 36 then -- they look at the one dry place; the villager points
		local see = sm(32.4, 33.2, t)
		v.handR = { BODY, V3(1.7, 4.4 + 1.3 * see, -1.0 - 2.6 * see) }
		v.pitch, v.yaw, k.yaw, k.pitch = 0.04, -0.15 * see, -0.35 * (1 - see), 0.02
		p.yaw, p.pitch = 0.45 * bump(t, 32.2, 34.6), 0.04
		k.handR, k.handL = { CHEST, V3(0.24, 0.5, -1.5) }, { CHEST, V3(-0.28, 0.4, -1.58) }
		v.brow, k.brow = 0.3, 0.5 * see
	elseif t < 99.1 then
		local see = sm(65.8, 67.8, t)
		local blaze = sm(73.6, 75.6, t) * (1 - sm(78, 79.4, t))
		local up = 0.10 + 0.26 * see
		v.pitch, k.pitch, p.pitch = up, up + 0.04, up
		v.brow, k.brow, v.open, k.open = see, see, 0.35 * see * (1 - blaze), 0.4 * see * (1 - blaze)
		v.smile, k.smile, p.smile = 0.5 + 0.4 * see, 0.6 + 0.4 * see, 0.8
		v.lean, k.lean, p.lean = -0.05 * see + 0.16 * blaze, -0.05 * see + 0.18 * blaze, -0.04 * see + 0.14 * blaze
		v.squint, k.squint = 0.7 * blaze, 0.7 * blaze
		v.quick, k.quick, p.quick = 1.2, 1.2, 1.2
		k.handR, k.handL = { CHEST, V3(0.24, 0.55, -1.5) }, { CHEST, V3(-0.28, 0.45, -1.58) }
		v.handL = { CHEST, V3(-0.35, 0.6, -1.95) }
		if blaze > 0.1 then -- hands against the light
			v.handL = { HEAD, V3(-0.2, 1.2, -2.35) }
			k.handR = { HEAD, V3(0.2, 1.2, -1.95) }
			p.handL = { BODY, V3(-0.35, 5.0, -1.5) }
		end
		if t > 90 then
			v.yaw, k.yaw = 0.35 * bump(t, 96.6, 98.4), -0.35 * bump(t, 96.9, 98.7)
			v.worry, k.worry = 0.4, 0.5
		end
	else -- joy
		local hop = abs(sin((t - JOY) * 5.2)) * sm(JOY, JOY + 0.4, t) * (1 - 0.6 * sm(120, 123, t))
		local w = sin((t - JOY) * 7)
		v.pitch, k.pitch, p.pitch = 0.3, 0.34, 0.3
		v.smile, k.smile, p.smile, v.open, k.open = 1, 1, 1, 0.5, 0.5
		v.brow, k.brow, v.quick, k.quick, p.quick = 1, 1, 1.8, 1.8, 1.8
		if t > JOY - 0.4 then
			v.handR, v.handL = { BODY, V3(2.0 + 0.3 * w, 8.4, -1.0) }, { BODY, V3(-2.0 + 0.3 * w, 8.2, -1.0) }
			k.handR, k.handL = { BODY, V3(1.7 - 0.3 * w, 7.6, -1.0) }, { BODY, V3(-1.7 - 0.3 * w, 7.6, -1.0) }
			p.handR, p.handL = { BODY, V3(1.4 + 0.25 * w, 6.6, -0.5) }, { BODY, V3(-1.4 + 0.25 * w, 6.6, -0.5) }
			va *= CFrame.new(0, 0.5 * hop, 0)
			ka *= CFrame.new(0, 0.45 * abs(cos((t - JOY) * 5.0)) * sm(JOY, JOY + 0.4, t), 0)
			pa *= CFrame.new(0, 0.9 * hop, 0)
		end
	end
	self.villager:update(va, v, t, dt, wind)
	self.keeper:update(ka, k, t, dt, wind)
	if self.player then
		self.player:update(pa, p, t, dt, wind)
	end
end

-- ---------- Soalar ----------
local function mouth(t)
	local x = (t - Config.MouthFrom) * Config.MouthRate
	local i = math.floor(x)
	local a, b = tonumber(Config.Mouth:sub(i + 1, i + 1)), tonumber(Config.Mouth:sub(i + 2, i + 2))
	return if a and b then mix(a, b, x - i) / 9 else 0
end
local GREY = { Leaves = rgb(168, 140, 104), Head = rgb(176, 168, 160), Jaw = rgb(176, 168, 160), Lids = rgb(176, 168, 160), Arms = rgb(176, 168, 160), Eyes = rgb(130, 118, 104), Halo = rgb(160, 144, 122), Body = rgb(186, 176, 164), Skirt = rgb(186, 176, 164), Cape = rgb(150, 150, 136), Brows = rgb(180, 172, 160), Feet = rgb(176, 168, 160) }
function Scene:god(t, dt)
	local here = t > FLASH - 0.15
	self.soalar:show(if here then self.cast else nil)
	local alive = sm(80, WAKE + 0.6, t) -- colour comes back into him
	local awake = sm(WAKE - 0.1, WAKE + 0.8, t)
	self.made.Enabled = here and t < 84.5
	self.made.FillTransparency = clamp(sm(77.6, 83.4, t), 0, 1)
	if here then
		local foot = Lake.at(GOD_S, 0, GOD_Y + 2.2 * sin(t * 0.55) - 10 * (1 - sm(76, 84, t)))
		local at = CFrame.lookAt(foot, foot - U)
		local wind = V3(4, 0, 0) * 1.4 + V * 7 * noise(t * 0.3, 4) + Y * 3 + -U * 30 * (1 - sm(76, 80, t)) + Y * 16 * bump(t, WAKE - 0.4, WAKE + 2.4) + U * 14 * bump(t, JOY - 0.2, JOY + 3)
		local talk = mouth(t)
		local speaking = if t > 86.5 and t < 116.4 then 1 else 0
		local function hand(x, y, z)
			return { BODY, V3(x, y, z) * GK }
		end
		local pose = { quick = 0.62, open = talk * 0.75, smile = 0.75 * awake, brow = 0.35 * awake + 0.25 * talk, worry = 0.25 * awake, squint = 0.16 * sm(87, 88, t), shut = 1 - awake, pitch = -0.42 * (1 - awake) - 0.24 * awake, lean = 0.12 * (1 - awake) }
		if t < WAKE - 0.6 then -- asleep in the light, arms folded over his heart
			pose.handR, pose.handL = { CHEST, V3(0.55, 0.2, -2.0) * GOD }, { CHEST, V3(-0.55, -0.1, -2.1) * GOD }
		elseif t < 86.4 then -- he wakes: the breath, the arms open
			local o = sm(WAKE - 0.6, WAKE + 1.4, t)
			pose.quick = 0.9
			pose.handR, pose.handL = hand(1.4 + 2.2 * o, 5.6 + 0.7 * o, -2.4), hand(-1.4 - 2.4 * o, 5.6 + 0.9 * o, -2.4)
			pose.lean = 0.12 - 0.24 * o
			pose.pitch = -0.42 + 0.62 * bump(t, WAKE - 0.2, WAKE + 3.0) + 0.16 * o
			pose.open = 0.5 * bump(t, WAKE, WAKE + 1.6)
			pose.brow = 0.9 * awake
		elseif t < 92.6 then -- "I can feel it": he looks at his hand, then over the land
			local see = sm(86.4, 87.4, t) * (1 - sm(89.0, 90, t))
			pose.handL = hand(-1.7 - 1.6 * (1 - see), 6.0 - 0.6 * (1 - see) + 0.15 * sin(t * 1.4), -3.3)
			pose.yaw, pose.pitch = 0.42 * see - 0.38 * bump(t, 89.4, 92.4), -0.22 - 0.16 * see
			pose.handR = hand(2.9, 6.1, -2.4)
		elseif t < 99.2 then -- "never gave up on me"
			pose.pitch = -0.34 - 0.05 * sin(t * 1.1)
			pose.worry = 0.35 * (1 - sm(95, 96, t))
			pose.yaw = 0.10 * sin(t * 0.8)
			pose.handL = if t < 95.2 then hand(-2.9, 4.6, -2.2) else { CHEST, V3(-0.35, 0.45, -2.2) * GOD }
			pose.handR = hand(2.9, 6.1, -2.4)
		elseif t < 106.8 then -- "drop by drop ... green": the hand passes over all of it
			local sweep = sm(102.6, 105.6, t)
			pose.handL = hand(-1.6 - 2.5 * sweep, 6.4 - 0.9 * bump(t, 102.6, 105.6), -4.0 + 1.4 * sweep)
			pose.yaw, pose.twist = -0.20 + 0.62 * sweep, -0.06 + 0.2 * sweep
			pose.pitch = -0.28
			pose.handR = hand(2.9, 6.1, -2.4)
		elseif t < 112 then -- "thank you": a hand on his heart, and he bows
			local bow = bump(t, 107.4, 111.8)
			pose.handL = { CHEST, V3(-0.35, 0.45, -2.2) * GOD }
			pose.lean, pose.pitch = 0.22 * bow, -0.30 - 0.20 * bow
			pose.shut = 0.9 * bump(t, 108.2, 110.2)
			pose.smile = 1
			pose.handR = hand(2.9, 6.0, -2.5)
		else -- "alive again": his arms go up, and stay wide open
			local up = sm(JOY - 0.9, JOY + 0.2, t)
			local rest = sm(118.5, 122, t)
			pose.quick = 1.0
			pose.handR = hand(2.9 + 0.6 * up, 6.1 + 3.6 * up - 1.6 * rest, -2.4 + 0.6 * up)
			pose.handL = hand(-2.9 - 0.7 * up, 5.2 + 4.8 * up - 2.6 * rest, -2.4 + 0.6 * up)
			pose.lean, pose.pitch = -0.14 * up * (1 - 0.6 * rest), -0.28 + 0.34 * up * (1 - rest)
			pose.smile, pose.brow = 1, 0.7
			pose.open = max(pose.open, 0.5 * bump(t, JOY, JOY + 2.5))
		end
		pose.look = Vector2.new(0, -0.25 * speaking)
		self.soalar:update(at, pose, t, dt, wind)
		for _, name in { "EyeR", "EyeL" } do -- shut: the eyes sink in, or their shine pokes through the lids
			local bone = self.soalar.target[self.soalar.index[name]]
			bone.Transform *= CFrame.new(0, 0, -0.16 * GOD * clamp(pose.shut, 0, 1))
		end
		-- his staff comes back with his strength
		if t > WAKE - 0.2 then
			self.staff.Parent = self.cast
			local fist = self.soalar:frame("HandR") * V3(0, -0.42 * GOD, -0.05)
			self.staff:PivotTo(CFrame.new(fist) * at.Rotation * CFrame.Angles(-0.06, 0, -0.05))
			for _, jewel in self.jewels do
				jewel.Color = rgb(150, 255, 120)
			end
		else
			self.staff.Parent = nil
		end
		local step = math.floor(alive * 30 + 0.5) / 30
		if self.tone ~= step then
			self.tone = step
			for name, grey in GREY do
				self.soalar:tint(grey:Lerp(rgb(255, 255, 255), step), name)
			end
		end
		self.halo.Color = rgb(120, 100, 70):Lerp(rgb(255, 210, 96), awake):Lerp(rgb(255, 246, 200), 0.7 * bump(t, WAKE - 0.2, WAKE + 2.5) + 0.6 * bump(t, JOY - 0.2, JOY + 3))
		self.halo.Transparency = 0.5 * (1 - awake)
		self.ring.CFrame = CFrame.new(foot + Y * 72) * CFrame.Angles(0, t * 0.5, 0)
	else
		self.staff.Parent = nil
	end

	-- ----- the light that makes him -----
	local thin = if self.light then 0.45 else 1
	local grow = sm(68.5, 75.6, t)
	local gone = sm(FLASH, FLASH + 1.6, t)
	local size = 58 * grow ^ 1.6 * (1 + 0.05 * sin(t * 9)) * (if t < FLASH then 1 else 1 + 2.6 * gone)
	if t > 68.5 and gone < 1 then
		self.ball.Size, self.shell.Size = Vector3.one * max(size, 0.1), Vector3.one * max(size * 1.35, 0.1)
		self.ball.CFrame, self.shell.CFrame = CFrame.new(HEART), CFrame.new(HEART) * CFrame.Angles(0.3, t, 0)
		self.ball.Transparency = if t < FLASH then 0.05 else clamp(0.05 + gone * 1.4, 0, 1)
		self.shell.Transparency = -0.5 + 1.4 * gone
		self.ball.Parent, self.shell.Parent = self.root, self.root
	else
		self.ball.Parent, self.shell.Parent = nil, nil
	end
	-- rays: thin while it gathers, wide when it bursts, soft behind him afterwards
	local behind = t >= 102.7 and t < 106.7
	local power = 0.75 * grow * (1 - gone) + 0.9 * bump(t, FLASH - 0.4, FLASH + 3) + 0.42 * sm(FLASH, FLASH + 2, t) + 0.5 * bump(t, WAKE - 0.3, WAKE + 3) + 0.5 * bump(t, JOY - 0.3, JOY + 5)
	if behind then
		power = 0
	end
	local centre = if here and t > 79 then self.soalar:frame("Halo").Position + U * 14 else HEART + U * 6
	self.sky.CFrame = CFrame.new(centre)
	local face = CFrame.fromMatrix(Vector3.zero, V, Y)
	for i, r in self.rays do
		r.beam.Enabled = power > 0.02
		if power > 0.02 then
			local w = i / #self.rays * 2 * pi + t * 0.07 * (if i % 2 == 0 then 1 else -0.6)
			local dir = face * V3(cos(w), sin(w), 0)
			local long = (110 + 190 * min(power, 1.4)) * r.long
			r.a0.WorldPosition, r.a1.WorldPosition = centre + dir * 8, centre + dir * long
			r.beam.Width0, r.beam.Width1 = 5 + 4 * power, 34 + 46 * power * r.long
			local clear = 1 - clamp((0.30 + 0.10 * sin(t * 1.7 + i * 2)) * power, 0, 0.8)
			r.beam.Transparency = curve({ 0, clear }, { 0.4, 1 - (1 - clear) * 0.55 }, { 1, 1 })
		end
	end
	self.flare.Rate = 4 * clamp(power, 0, 1.4)
	if behind then
		self.flare:Clear()
	end
	self.gather.Rate = 170 * sm(69, 74, t) * (if t < FLASH - 0.6 then 1 else 0) * thin
	self.cloud.Rate = (if t > FLASH + 0.5 then 7 else 0) * thin
	self.whirl.Rate = (if t > WAKE - 0.3 then 9 + 40 * bump(t, WAKE - 0.3, WAKE + 3) + 40 * bump(t, JOY - 0.2, JOY + 5) else 0) * thin
	self.sparks.Rate = (if t > FLASH then 14 + 70 * bump(t, WAKE - 2.5, WAKE + 1.5) else 0) * thin
	if self.last and self.last < FLASH and t >= FLASH then
		self.shards:Emit(if self.light then 90 else 220)
	end
	if self.last and self.last < WAKE and t >= WAKE then
		self.shards:Emit(if self.light then 40 else 110)
	end
	-- ribbons out of the land
	local give = sm(66.5, 69.5, t) * (1 - sm(75.4, 76.4, t)) + 0.75 * sm(78.6, 79.8, t) * (1 - sm(83.4, 85, t))
	for i, s in self.streams do
		local own = clamp(give * 1.35 - 0.35 * ((i * 0.37) % 1), 0, 1)
		s.beam.Enabled = own > 0.02
		if own > 0.02 then
			local run = (t * 0.55 + i * 0.29) % 1
			local a, b = clamp(run - 0.16, 0.01, 0.97), clamp(run + 0.16, 0.03, 0.99)
			local base, peak = 1 - 0.38 * own, 1 - 0.85 * own
			s.beam.Transparency = curve({ 0, 1 }, { a, base }, { (a + b) / 2, peak }, { b, base }, { 1, 1 - 0.7 * own })
		end
	end
	self.leaving.Rate = 190 * sm(65.2, 67.5, t) * (1 - sm(76, 78, t)) * thin + 60 * sm(JOY, JOY + 1, t) * thin
	-- rings of light that run out behind him over the sky
	for i, wave in self.waves do
		local u = (t - JOY - (i - 1) * 0.55) / 2.8
		if u > 0 and u < 1 then
			local r = 40 + 250 * (1 - (1 - u) ^ 2)
			wave.Size = V3(self.waveSize.X * r / 3.9 * 2, self.waveSize.Y * r / 3.9 * 2, 1)
			local p = Lake.at(GOD_S + 40, 0, GOD_Y + 78)
			wave.CFrame = CFrame.lookAt(p, p - U) * CFrame.Angles(0, 0, t * 0.4)
			wave.Transparency = clamp(0.66 + u * 0.36, 0, 1)
			wave.Parent = self.cast
		else
			wave.Parent = nil
		end
	end
	local bow = sm(112.6, 117, t)
	for _, b in self.bow do
		b.Enabled = bow > 0.01
		b.Transparency = curve({ 0, 1 }, { 0.12, 1 - 0.42 * bow }, { 0.5, 1 - 0.55 * bow }, { 0.88, 1 - 0.42 * bow }, { 1, 1 })
	end
end

-- ---------- the river and the lake ----------
function Scene:water(t)
	local falling = clamp((t - BURST) / (LAND - BURST), 0, 1) ^ 1.7
	local front = riverFront(t)
	local step = clamp((t - OVER) / 0.9, 0, 1) ^ 1.5
	local top = sm(37.4, BURST - 0.1, t)
	self.fall:set(top, falling, front or 0, step)
	-- terrain water: a few times a second is enough
	local rate = if self.light then 5 else 14
	local tick = math.floor(t * rate)
	local level = lakeLevel(tick / rate)
	local river = riverFront(tick / rate)
	local again = tick % (rate * 1) == 0 and tick ~= self.again -- once a second in any case: ground that streams in late comes dry
	if again then
		self.again = tick
	end
	if level ~= self.level or again then
		self.level = level
		Lake.lake(level)
	end
	local up = sm(37.4, BURST - 0.1, tick / rate)
	if river ~= self.river or up ~= self.upper or again then
		self.river, self.upper = river, up
		Lake.river(river, up)
	end
	self.drops.Rate = (if t < BURST then 5 * sm(Config.Drip, Config.Drip + 0.3, t) + 90 * sm(37.6, BURST, t) else 0)
	self.dust.Rate = 26 * sm(37, 39.6, t) * (if t < BURST + 0.4 then 1 else 0)
	for _, s in self.stones do
		local u = t - s.when
		if u > 0 and u < 2.4 then
			s.part.CFrame = CFrame.new(Lake.at(-2 - s.out * u, s.side, 99 - 24 * u * u)) * CFrame.Angles(u * 5 + s.spin, u * 3, u * 4)
			s.part.Parent = self.root
		else
			s.part.Parent = nil
		end
	end
	if front and t < OVER + 1.4 then
		local s = if t < OVER then front else mix(-121, -153, (t - OVER) / 1.4)
		self.head.CFrame = CFrame.new(Lake.at(s, -6, (if t < OVER then Lake.channel(s) else 11) + 0.6)) * CFrame.fromMatrix(Vector3.zero, V, Y)
		self.rushing.Rate = if self.light then 60 else 130
	else
		self.rushing.Rate = 0
	end
	-- trees that will stand in the lake are taken away where nobody looks
	if t > 47 and not self.cleared then
		self.cleared = {}
		local plants = workspace:FindFirstChild("Restored") and workspace.Restored:FindFirstChild("Plants")
		for _, list in { if plants then plants:GetChildren() else {}, self.dress.plants } do
			for _, m in list do
				local p = m:GetPivot().Position
				if Lake.drowns(p.X, p.Y, p.Z) then
					self.cleared[m] = m.Parent
					m.Parent = nil
				end
			end
		end
	end
end

-- ---------- camera ----------
local function A(s, side, y)
	return Lake.at(s, side, y)
end
local function G(s, side, lift)
	return on(s, side, lift)
end
local function headOf(self)
	return self.soalar:frame("Head").Position + Y * 1.0 * GOD
end
local SHOTS = {
	{ 0, 8.4, function(t, u) -- over the green land, with the birds
		local e = sm(0, 1, u)
		return A(mix(-800, -566, u), mix(-60, 6, e), mix(94, 30, e)), A(mix(-520, -300, u), mix(-10, 0, e), mix(26, 24, u)), 64 - 6 * u
	end },
	{ 8.4, 14, function(t, u) -- low between the flowers
		return G(-514 + 2.5 * u, 5 - 2 * u, 1.9 + 0.5 * u), G(-494, -1, 2.3), 56 - 4 * u
	end },
	{ 14, 16.5, function(t, u)
		return G(-512.2, 11.6 + 0.5 * u, 3.0), G(-507.6, 18.3, 2.7), 42
	end },
	{ 16.5, 19, function(t, u)
		return G(-470.9, -7.4 - 0.5 * u, 2.7), G(-474.6, -12.6, 2.5), 40
	end },
	{ 19, 24, function(t, u) -- the deer family, alongside
		local side = mix(40, 9, u)
		return G(-505 + 3 * u, side - 3, 3.1), G(-482, side + 1, 4.2), 50 - 4 * u
	end },
	{ 24, 26.5, function(t, u)
		return G(-488.5, -4.2 + 0.8 * u, 2.2), G(-482, 5.4, 6.4 + 0.8 * u), 52
	end },
	{ 26.5, 28.7, function(t, u)
		local side = mix(-10, 12, u)
		return G(-472, side + 3, 3.3), G(-457, side - 1, 2.0), 50
	end },
	{ 28.7, 31.2, function(t, u)
		return G(-483.5 + 0.8 * u, -25, 4.4), G(-498, -29.4, 5.2), 46 - 4 * u
	end },
	{ 31.2, 35.6, function(t, u) -- behind them: the one dry place
		return G(-452 - 2 * u, 7 - 5 * u, 5.2 + 5.5 * sm(0, 1, u)), A(-300, 0, 16 + 4 * u), 60
	end },
	{ 35.6, 37.9, function(t, u)
		return A(-36 + 3 * u, -14 + 3 * u, 91), A(-1, -4, 97.5), 38
	end },
	{ 37.9, 39.75, function(t, u)
		return A(-62, 17, 36), A(-5, -3, 76), 62
	end },
	{ 39.75, 43.1, function(t, u) -- it comes over the edge
		return A(-47 - 3 * u, 17 - 2 * u, 33.5 + 1.5 * u), A(-6, -4, mix(84, 60, sm(0, 0.8, u))), 76
	end },
	{ 43.1, 47, function(t, u)
		return A(-150 + 8 * u, 8 - 8 * u, 46 + 10 * u), A(0, -2, 60 - 4 * u), 58
	end },
	{ 47, 50.3, function(t, u) -- over the second step, at the camera
		return A(-163 - 8 * u, 12, 15.5 + 1.5 * u), A(-112, -8, 24 - 3 * u), 62
	end },
	{ 50.3, 58.9, function(t, u) -- the lake fills
		return A(mix(-476, -452, u), mix(66, -34, sm(0, 1, u)), mix(58, 84, u)), A(-225, 0, mix(14, 6, u)), 62 - 3 * u
	end },
	{ 58.9, 63, function(t, u)
		return A(-417, -15 + 4 * u, 13.4), A(-393, 5, 12.4), 54
	end },
	{ 63, 65.4, function(t, u)
		return A(-405.5 - u, 7, 12.7), A(-420.5, 19, 13.8), 48
	end },
	{ 65.4, 70.4, function(t, u) -- their faces, the light on them
		return A(-410 - 3 * u, -4 + 5 * u, 14.6), G(-434, 0, 4.8 + 0.5 * u), 48 - 4 * u
	end },
	{ 70.4, 79.4, function(t, u) -- the sky
		return G(-452 - 3 * u, 7 - 4 * u, 3.6 + u), A(-60, 0, mix(96, 118, sm(0, 0.5, u))), 66 - 4 * u
	end },
	{ 79.4, 86.4, function(t, u) -- life comes back into him
		return A(mix(-222, -172, sm(0, 1, u)), mix(-34, 14, u), mix(142, 168, u)), A(GOD_S, 0, GOD_Y + mix(80, 92, u)), 50
	end },
	{ 86.4, 92.7, function(t, u, self)
		local head = headOf(self)
		return head - U * (86 - 9 * u) + V * (-32 + 8 * u) - Y * 6, head - Y * 7, 42
	end },
	{ 92.7, 96.4, function(t, u) -- small before him
		return A(-449 - 4 * u, -8, 17.5 + u), A(-60, 4, 122), 58
	end },
	{ 96.4, 98.9, function(t, u)
		return A(-420.5, 3 - 2 * u, 15.6), G(-433.6, 0, 5.2), 44
	end },
	{ 98.9, 102.7, function(t, u, self)
		return A(-168 + 8 * u, -62, 150), A(GOD_S, 0, GOD_Y + 84), 46
	end },
	{ 102.7, 106.7, function(t, u) -- over his shoulder: all of it green
		return A(24 - 4 * u, 74 - 8 * u, 226), A(-420, -60 + 30 * u, 0), 64
	end },
	{ 106.7, 111.9, function(t, u, self)
		local head = headOf(self)
		return head - U * (92 - 12 * u) + V * (20 - 8 * u) - Y * 10, head - Y * (12 + 4 * bump(u, 0, 1)), 40
	end },
	{ 111.9, 116.4, function(t, u)
		return A(-196 - 20 * u, 18, 92 - 10 * u), A(GOD_S, 0, GOD_Y + 74), 60 + 6 * u
	end },
	{ 116.4, 200, function(t) -- all of them
		local u = clamp((t - 116.4) / 9.6, 0, 1)
		return G(-456 - 46 * sm(0, 1, u), 6 + 6 * u, mix(6, 21, sm(0, 1, u))), A(-160, 0, mix(84, 70, u)), 60
	end },
}

function Scene:update(t, dt)
	if not self.root.Parent then
		error("the set is gone")
	end
	self:beasts(t, dt)
	self:people(t, dt)
	self:god(t, dt)
	self:water(t)

	-- ----- the camera -----
	local shot, index = SHOTS[#SHOTS], #SHOTS
	for i, s in SHOTS do
		if t >= s[1] and t < s[2] then
			shot, index = s, i
			break
		end
	end
	local from, to, fov = shot[3](t, clamp((t - shot[1]) / (shot[2] - shot[1]), 0, 1), self)
	local camera = workspace.CurrentCamera
	local quake = 0.5 * sm(37, 39.6, t) * (1 - sm(41, 44, t)) + 1.3 * bump(t, BURST - 0.1, BURST + 1.2) + 1.0 * bump(t, LAND - 0.1, LAND + 1) + 0.25 * sm(72, 76, t) * (1 - sm(76, 78, t)) + 1.8 * max(0, 1 - (t - FLASH) / 1.4) * (if t >= FLASH then 1 else 0) + 0.8 * max(0, 1 - (t - JOY) / 1.2) * (if t >= JOY then 1 else 0)
	local far = clamp((from - to).Magnitude / 40, 0.12, 1)
	local sway = (V * noise(t * 0.7, 1.5) + Y * noise(t * 0.8, 9.5)) * 0.28 * far + (V * noise(t * 15, 3.3) + Y * noise(t * 17, 7.7) + U * noise(t * 13, 5.1)) * quake * (if self.light then 0.4 else 0.8)
	local lowest = height(from.X, from.Z) + 1.1
	if from.Y < lowest and from.Y < 60 then
		from = V3(from.X, lowest, from.Z)
	end
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(from + sway, to + sway * 0.4)
	camera.FieldOfView = fov
	local jumped = index ~= self.shot
	self.shot = index

	-- ----- the light -----
	local look = lookAt(t)
	Lighting.ClockTime = look.clock
	Lighting.Brightness = look.bright
	Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.ColorShift_Top = look.ambient, look.outdoor, look.shift
	local flash = if t >= FLASH then max(0, 1 - (t - FLASH) / 2.2) else 0
	Lighting.ExposureCompensation = look.exposure + 0.9 * flash * flash + 0.25 * bump(t, WAKE - 0.2, WAKE + 1.6) + 0.22 * bump(t, JOY - 0.2, JOY + 2)
	self.bloom.Intensity = 0.35 + 0.5 * sm(70, 75.8, t) * (1 - sm(77, 82, t)) + 0.9 * flash
	local a = self.atmosphere
	if a then
		if t >= 102.7 and t < 106.7 then -- the far view of the green land stays clear
			look.density, look.haze, look.glare = 0.2, 0.6, 0
		end
		a.Density, a.Haze, a.Glare, a.Color, a.Decay = look.density, look.haze, look.glare, look.color, look.decay
	end
	if self.grade then
		self.grade.TintColor, self.grade.Saturation, self.grade.Contrast = look.tint, look.saturation, look.contrast
	end
	if self.clouds then
		self.clouds.Cover = look.cover
		self.clouds.Color = rgb(255, 255, 255):Lerp(rgb(255, 226, 170), sm(66, 74, t) * (1 - sm(86, 90, t)))
	end

	-- ----- the air -----
	local thin = if self.light then 0.4 else 1
	local eye = camera.CFrame
	-- gold behind everything, where the light is
	local gold = clamp(0.95 * sm(66, 74.5, t) - 0.30 * sm(84, 90, t) - 0.35 * sm(112, 118, t), 0, 1) * (if t >= 102.7 and t < 106.7 then 0 else 1)
	self.glow.Enabled = gold > 0.01
	if gold > 0.01 then
		self.paint.ImageTransparency, self.deep.ImageTransparency = 1 - gold, 1 - gold
		self.far.CFrame = CFrame.new(eye.Position + (HEART - eye.Position).Unit * 1500)
	end
	self.air.CFrame = CFrame.new(eye.Position + eye.LookVector * 28)
	local low = if from.Y < 45 then 1 else 0
	self.motes.Rate = (14 + 40 * sm(65.4, 68, t) * (1 - sm(77, 79, t))) * low * thin
	self.petals.Rate = (6 + 60 * sm(JOY, JOY + 0.6, t)) * (if from.Y < 60 then 1 else 0) * thin
	if jumped then
		for _, e in { self.motes, self.petals } do
			e:Clear()
			if e.Rate > 0 then
				e:Emit(math.floor(e.Rate * 0.8))
			end
		end
	end
	-- the grass that each screen grows: near what the film shows, not only near the camera
	local centre = if t < 4 then A(-640, -10, 14) elseif t < 26 then A(-496, 0, 14) else A(-450, 0, 14)
	if self.centre ~= centre then
		self.centre = centre
		self.me:SetAttribute("DecorCentre", centre)
	end
	-- real bodies stay out of the picture (theirs and the others')
	if (self.hid or 0) < os.clock() then
		self.hid = os.clock() + 0.25
		for _, player in Players:GetPlayers() do
			for _, d in if player.Character then player.Character:GetDescendants() else {} do
				if d:IsA("BasePart") then
					d.LocalTransparencyModifier = 1
				end
			end
		end
	end
	self.last = t
end

function Scene:destroy()
	self.me:SetAttribute("DecorCentre", nil)
	self.me:SetAttribute("DecorClear", nil)
	for _, player in Players:GetPlayers() do
		for _, d in if player.Character then player.Character:GetDescendants() else {} do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = 0
			end
		end
	end
	for m, home in self.cleared or {} do
		if home.Parent or home == self.root then
			m.Parent = home
		end
	end
	for _, actor in { self.soalar, self.keeper, self.villager, self.player } do
		actor:destroy()
	end
	for beast in self.all do
		beast:destroy()
	end
	self.staff:Destroy()
	self.bloom:Destroy()
	for _, e in self.walls do
		e.Enabled = true
	end
	if self.real then
		self.real.Parent = self.realHome
	end
	self.dress:undo()
	if workspace:GetAttribute("CanyonFlows") == true then
		Lake.fill()
	else
		Lake.dry()
	end
	self.root:Destroy()
end
return Scene
