-- Fireworks (2026-12-30, owner: "if an area is restored to 100% that area gets a bunch of fireworks"): one firework on this
-- screen. Fireworks.launch(ground, height, style, palette, size) sends a rocket up from `ground` and bursts it `height`
-- studs above; Fireworks.burst(position, style, palette, size) bursts at once. Styles: Peony (a round shell), Willow (gold
-- rain that falls slowly), Ring, Comet (thick tails that arc over) and Crackle (a shell that ends in flickers).
-- The show that uses it is Features.AreaCelebration. Nothing here runs unless it is called.
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local AUDIO = "rbxassetid://88333374842514" -- one file, a slot for each sound (see CLIPS: start, length in seconds)
local CLIPS = {
	Launch1 = { 0.2, 1.5 }, Launch2 = { 1.95, 1.3 }, Boom1 = { 3.5, 3 }, Boom2 = { 6.75, 3 }, Boom3 = { 10, 2.4 }, Big = { 12.65, 4.2 },
	Crackle1 = { 17.1, 2.2 }, Crackle2 = { 19.55, 1.7 }, Glitter = { 21.5, 3 },
}
local SOUND_SPEED = 1100 -- studs a second: a far burst is seen a moment before it is heard
local STAR = "rbxasset://textures/particles/sparkles_main.dds"

local Fireworks = {}
local rgb = Color3.fromRGB
-- the game's own colours: two for the stars and one they fade to
Fireworks.Palettes = {
	Sun = { rgb(255, 196, 40), rgb(255, 244, 190), rgb(255, 110, 20) },
	Oasis = { rgb(40, 214, 220), rgb(200, 255, 255), rgb(20, 110, 220) },
	Leaf = { rgb(96, 230, 70), rgb(230, 255, 170), rgb(20, 140, 60) },
	Bloom = { rgb(255, 84, 160), rgb(255, 210, 235), rgb(170, 40, 200) },
	Ember = { rgb(255, 74, 44), rgb(255, 214, 140), rgb(170, 20, 30) },
	Dusk = { rgb(160, 96, 255), rgb(230, 210, 255), rgb(60, 60, 220) },
}

local function make(class, props, parent)
	local thing = Instance.new(class)
	for key, value in props do
		thing[key] = value
	end
	thing.Parent = parent
	return thing
end
local function anchor(cf, size, life)
	local part = make("Part", {
		Name = "Firework", Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Transparency = 1,
		Size = size or Vector3.one, CFrame = cf,
	}, workspace)
	Debris:AddItem(part, life)
	return part
end
local function curve(...)
	local points = {}
	for _, p in { ... } do
		table.insert(points, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0))
	end
	return NumberSequence.new(points)
end
local function fade(a, b, c)
	return ColorSequence.new({ ColorSequenceKeypoint.new(0, b), ColorSequenceKeypoint.new(0.22, a), ColorSequenceKeypoint.new(1, c) })
end
-- by day light alone vanishes against the sky, so the stars turn more solid
local function glow()
	local hour = Lighting.ClockTime
	return if hour > 6.2 and hour < 17.8 then 0.3 else 0.8
end

function Fireworks.sound(name, at, volume, life)
	local clip = CLIPS[name]
	if AUDIO == "rbxassetid://0" or not clip then
		return
	end
	local camera = workspace.CurrentCamera
	task.delay((camera.CFrame.Position - at).Magnitude / SOUND_SPEED, function()
		local part = anchor(CFrame.new(at), nil, life or 6)
		local sound = make("Sound", {
			SoundId = AUDIO, Volume = volume, PlaybackSpeed = 0.94 + math.random() * 0.14, RollOffMode = Enum.RollOffMode.InverseTapered,
			RollOffMinDistance = 160, RollOffMaxDistance = 2600, SoundGroup = SoundService:FindFirstChild("Effects"),
			PlaybackRegionsEnabled = true, PlaybackRegion = NumberRange.new(clip[1], clip[1] + clip[2]),
		}, part)
		sound:Play()
	end)
end

local function stars(parent, count, props)
	local e = make("ParticleEmitter", {
		Texture = STAR, Rate = 0, LightInfluence = 0, LightEmission = glow(), Brightness = 1.7, SpreadAngle = Vector2.new(180, 180), Rotation = NumberRange.new(0, 360),
	}, nil)
	for key, value in props do
		e[key] = value
	end
	e.Parent = parent
	e:Emit(count)
	return e
end
-- how fast a star must start to end up `reach` studs out, with this drag
local function speedFor(reach, drag)
	return reach * drag * 0.6931
end

local STYLES = {}
function STYLES.Peony(part, c, size)
	local v = speedFor(62 * size, 1.9)
	stars(part, 190, { Color = fade(c[1], c[2], c[3]), Speed = NumberRange.new(v * 0.93, v), Drag = 1.9, Lifetime = NumberRange.new(1.5, 2.1), Acceleration = Vector3.new(0, -7, 0), Size = curve({ 0, 5.4 * size }, { 0.7, 4 * size }, { 1, 0 }) })
	stars(part, 80, { Color = ColorSequence.new(c[2], c[1]), Speed = NumberRange.new(v * 0.42, v * 0.5), Drag = 1.9, Lifetime = NumberRange.new(1.2, 1.7), Acceleration = Vector3.new(0, -7, 0), Size = curve({ 0, 4.2 * size }, { 1, 0 }) })
	-- each star's tail
	stars(part, 170, { Color = fade(c[1], c[2], c[3]), Speed = NumberRange.new(v * 0.55, v * 0.9), Drag = 1.9, Lifetime = NumberRange.new(0.8, 1.4), Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = NumberRange.new(0), Squash = curve({ 0, 2.2 }, { 1, 1 }), Size = curve({ 0, 3.4 * size }, { 1, 0 }), Transparency = curve({ 0, 0.25 }, { 1, 1 }) })
end
function STYLES.Willow(part, c, size)
	local v = speedFor(66 * size, 1.5)
	for k = 0, 2 do -- the same shell three times, each a little behind: long hanging tails
		task.delay(k * 0.09, function()
			if part.Parent then
				stars(part, 130, { Color = fade(c[1], c[2], c[3]), Speed = NumberRange.new(v * (0.88 - k * 0.12), v * (1 - k * 0.12)), Drag = 1.5, Lifetime = NumberRange.new(2.6, 3.8), Acceleration = Vector3.new(0, -13, 0), Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = NumberRange.new(0), Squash = curve({ 0, 1.6 }, { 1, 2.4 }), Size = curve({ 0, 4.4 * size }, { 0.6, 3 * size }, { 1, 0 }), Transparency = curve({ 0, 0 }, { 0.65, 0.2 }, { 1, 1 }) })
			end
		end)
	end
end
-- stars that this script moves itself, each with a real tail: a ring, or comets that arc over
local moving = {}
local function movers(part, count, directionOf, reach, seconds, gravity, width, colour, tail)
	local list = {}
	for i = 1, count do
		local a = make("Attachment", {}, part)
		local b = make("Attachment", {}, part)
		make("Trail", { Attachment0 = a, Attachment1 = b, Lifetime = tail, FaceCamera = true, LightInfluence = 0, LightEmission = glow(), Brightness = 1.5, Color = colour, MinLength = 0.05, WidthScale = curve({ 0, 0.35 }, { 0.08, 1 }, { 1, 0 }), Transparency = curve({ 0, 0 }, { 0.6, 0.35 }, { 1, 1 }) }, part)
		table.insert(list, { a = a, b = b, dir = directionOf(i) })
	end
	table.insert(moving, { list = list, start = os.clock(), reach = reach, seconds = seconds, gravity = gravity, width = width, part = part })
end
function STYLES.Ring(part, c, size)
	local tilt = CFrame.Angles(math.rad(math.random(-65, 65)), math.random() * 6.28, math.rad(math.random(-40, 40)))
	movers(part, 26, function(i)
		local a = i / 26 * math.pi * 2
		return tilt:VectorToWorldSpace(Vector3.new(math.cos(a), 0, math.sin(a)))
	end, 70 * size, 1.9, 7, 1.15 * size, ColorSequence.new(c[1], c[3]), 0.55)
	local v = speedFor(30 * size, 2)
	stars(part, 110, { Color = fade(c[1], c[2], c[3]), Speed = NumberRange.new(v * 0.8, v), Drag = 2, Lifetime = NumberRange.new(1.2, 1.8), Size = curve({ 0, 4.6 * size }, { 1, 0 }) })
end
function STYLES.Comet(part, c, size)
	movers(part, 20, function(i)
		local a = i * 2.39996
		return Vector3.new(math.cos(a) * 0.9, 0.25 + 0.75 * (i % 4) / 3, math.sin(a) * 0.9).Unit
	end, 74 * size, 2.6, 26, 1.7 * size, ColorSequence.new(c[1], c[3]), 0.95)
	local v = speedFor(20 * size, 2)
	stars(part, 70, { Color = fade(c[1], c[2], c[3]), Speed = NumberRange.new(v * 0.5, v), Drag = 2, Lifetime = NumberRange.new(0.9, 1.6), Size = curve({ 0, 4 * size }, { 1, 0 }) })
end
function STYLES.Crackle(part, c, size)
	STYLES.Peony(part, c, size * 0.9)
	task.delay(1.1, function()
		if not part.Parent then
			return
		end
		local cloud = anchor(part.CFrame, Vector3.one * 112 * size, 3)
		local e = stars(cloud, 0, { Color = ColorSequence.new(rgb(255, 250, 225)), Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, Speed = NumberRange.new(0, 3), Lifetime = NumberRange.new(0.08, 0.22), Size = curve({ 0, 0.5 }, { 0.3, 5 * size }, { 1, 0 }), Rate = 420 })
		task.delay(0.95, function()
			e.Rate = 0
		end)
		Fireworks.sound("Crackle" .. math.random(2), part.Position, 0.5)
	end)
end

RunService.Heartbeat:Connect(function()
	for index = #moving, 1, -1 do
		local item = moving[index]
		local t = (os.clock() - item.start) / item.seconds
		if t >= 1 or not item.part.Parent then
			table.remove(moving, index)
		else
			local far = item.reach * (1 - (1 - t) ^ 2.6)
			local drop = -0.5 * item.gravity * (t * item.seconds) ^ 2
			local half = item.width * 0.5 * (1 - t) ^ 0.5
			for _, m in item.list do
				local at = m.dir * far + Vector3.new(0, drop, 0)
				m.a.Position, m.b.Position = at + Vector3.new(0, half, 0), at - Vector3.new(0, half, 0)
			end
		end
	end
end)

function Fireworks.burst(at, style, palette, size)
	local c = Fireworks.Palettes[palette] or Fireworks.Palettes.Sun
	local part = anchor(CFrame.new(at), nil, 6)
	-- the flash
	stars(part, 3, { Color = ColorSequence.new(rgb(255, 255, 245), c[1]), Speed = NumberRange.new(0), Lifetime = NumberRange.new(0.16, 0.26), Size = curve({ 0, 10 }, { 1, 0 }), Brightness = 5 });
	(STYLES[style] or STYLES.Peony)(part, c, size)
	Fireworks.sound(if size > 1.6 then "Big" else "Boom" .. math.random(3), at, if size > 1.6 then 1 else 0.62)
	if style == "Willow" then
		task.delay(0.9, Fireworks.sound, "Glitter", at, 0.35)
	end
end

function Fireworks.launch(ground, height, style, palette, size)
	local c = Fireworks.Palettes[palette] or Fireworks.Palettes.Sun
	local rise = 0.95 + height / 260
	local drift = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * height * 0.18
	local rocket = anchor(CFrame.new(ground), nil, rise + 2)
	local a, b = make("Attachment", { Position = Vector3.new(0, 0.45, 0) }, rocket), make("Attachment", { Position = Vector3.new(0, -0.45, 0) }, rocket)
	make("Trail", { Attachment0 = a, Attachment1 = b, Lifetime = 0.5, FaceCamera = true, LightInfluence = 0, LightEmission = glow(), Brightness = 2.5, Color = ColorSequence.new(c[2], c[1]), WidthScale = curve({ 0, 1 }, { 1, 0 }), Transparency = curve({ 0, 0 }, { 1, 1 }) }, rocket)
	local sparks = make("ParticleEmitter", { Texture = STAR, Rate = 45, LightInfluence = 0, LightEmission = glow(), Color = ColorSequence.new(c[2], rgb(255, 140, 40)), Speed = NumberRange.new(2, 8), SpreadAngle = Vector2.new(30, 30), EmissionDirection = Enum.NormalId.Bottom, Lifetime = NumberRange.new(0.3, 0.7), Size = curve({ 0, 1.1 }, { 1, 0 }) }, rocket)
	Fireworks.sound("Launch" .. math.random(2), ground, 0.32)
	task.spawn(function()
		local start = os.clock()
		local at = ground
		while true do
			local t = math.min((os.clock() - start) / rise, 1)
			local up = 1 - (1 - t) ^ 1.9
			at = ground + drift * t + Vector3.new(math.sin(t * 22) * 0.5, height * up, math.cos(t * 19) * 0.5)
			rocket.CFrame = CFrame.new(at)
			if t >= 1 then
				break
			end
			RunService.Heartbeat:Wait()
		end
		sparks.Enabled = false
		Fireworks.burst(at, style, palette, size)
	end)
end

return Fireworks
