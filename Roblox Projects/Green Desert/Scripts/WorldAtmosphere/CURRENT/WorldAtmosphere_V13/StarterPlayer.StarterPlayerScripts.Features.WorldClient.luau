-- WorldClient: what each player sees and hears of the world's atmosphere (roadmap Phase 7), all on this screen.
--   Lighting: blended through the day from WorldConfig.Light by Lighting.ClockTime (set by the server), with a colour
--   grade, the Atmosphere and drifting clouds; sandstorms (Workspace attribute Weather) blend in over BlendSeconds.
--   Particles around the player: dust motes by day, blowing sand in a storm, heat shimmer over sand at midday, fireflies
--   over green ground at night.
--   (2026-12-05) Heatwave (Weather = "Heatwave", by day): bleached glaring warm haze, slight blur, strong shimmer.
--   Sounds: desert wind, birds over green ground by day, crickets at night, the storm's howl, and running water at the
--   pond and at springs once found. They play through the SoundGroup "Ambience" (volume: Settings' SfxVolume).
--   Night lights: a warm light at the market and a soft blue glow over the pond.
-- The Settings switch ReducedEffects (LocalPlayer attribute) thins the particles and drops the shimmer.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local WorldConfig = require(ReplicatedStorage.Shared.World.WorldConfig)
local Gear = require(ReplicatedStorage.Shared:WaitForChild("Gear"):WaitForChild("GearConfig"))
local Graphics = require(ReplicatedStorage.Shared:WaitForChild("Graphics"):WaitForChild("Graphics")) -- (2027-01-01) the graphics quality
local player = Players.LocalPlayer
local rgb = Color3.fromRGB

-- ---------- the look ----------
local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
atmosphere.Parent = Lighting
local grade = Lighting:FindFirstChild("WorldGrade") or Instance.new("ColorCorrectionEffect")
grade.Name = "WorldGrade"
grade.Parent = Lighting
local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
clouds.Parent = workspace.Terrain
-- (2026-12-05) heatwave: a slight blur that comes in with the heat (none in ReducedEffects)
local heatBlur = Lighting:FindFirstChild("HeatBlur") or Instance.new("BlurEffect")
heatBlur.Name = "HeatBlur"
heatBlur.Size = 0
heatBlur.Enabled = false
heatBlur.Parent = Lighting
-- (2026-12-27) the hotter heatwave: glare (bloom, sun rays), a swollen sun and a burning screen edge
local function heatEffect(class, name)
	local effect = Lighting:FindFirstChild(name) or Instance.new(class)
	effect.Name = name
	effect.Enabled = false
	effect.Parent = Lighting
	return effect
end
local heatBloom = heatEffect("BloomEffect", "HeatBloom")
heatBloom.Size = 36
heatBloom.Threshold = 1.7
heatBloom.Intensity = 0
local heatRays = heatEffect("SunRaysEffect", "HeatRays")
heatRays.Spread = 0.9
heatRays.Intensity = 0
-- (2027-01-01) light in the air, all day: a soft bloom round what glows, and the sun's rays (WorldConfig.Scatter)
local Scatter = WorldConfig.Scatter
local worldBloom = heatEffect("BloomEffect", "WorldBloom")
worldBloom.Size = Scatter.Bloom.size
local worldRays = heatEffect("SunRaysEffect", "WorldRays")
worldRays.Spread = Scatter.Rays.spread
pcall(function()
	Lighting.EnvironmentSpecularScale = Scatter.Specular
end)
local sky = Lighting:FindFirstChildOfClass("Sky") -- without a Sky the Atmosphere does not draw at all
local sunSize = sky and sky.SunAngularSize or 21

local edgeGui = Instance.new("ScreenGui")
edgeGui.Name = "HeatEdge"
edgeGui.DisplayOrder = -20 -- under every menu and button
edgeGui.IgnoreGuiInset = true
edgeGui.ResetOnSpawn = false
edgeGui.Enabled = false
local edges = {}
for _, side in {
	{ UDim2.fromScale(1, 0.34), UDim2.fromScale(0, 0), 90 },
	{ UDim2.fromScale(1, 0.34), UDim2.fromScale(0, 0.66), -90 },
	{ UDim2.fromScale(0.22, 1), UDim2.fromScale(0, 0), 0 },
	{ UDim2.fromScale(0.22, 1), UDim2.fromScale(0.78, 0), 180 },
} do
	local frame = Instance.new("Frame")
	frame.Size = side[1]
	frame.Position = side[2]
	frame.BorderSizePixel = 0
	frame.Active = false
	frame.BackgroundColor3 = rgb(255, 104, 24)
	frame.BackgroundTransparency = 1
	local fade = Instance.new("UIGradient")
	fade.Rotation = side[3]
	fade.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.35, 0.55), NumberSequenceKeypoint.new(1, 1) })
	fade.Parent = frame
	frame.Parent = edgeGui
	table.insert(edges, frame)
end
edgeGui.Parent = player:WaitForChild("PlayerGui")

local function lerpLook(a, b, t)
	local out = {}
	for key, value in a do
		local other = b[key]
		if typeof(value) == "Color3" then
			out[key] = value:Lerp(other, t)
		else
			out[key] = value + (other - value) * t
		end
	end
	return out
end

local function lookAt(hour, keys)
	for index = 1, #keys - 1 do
		local a, b = keys[index], keys[index + 1]
		if hour >= a.t and hour <= b.t then
			local t = if b.t > a.t then (hour - a.t) / (b.t - a.t) else 0
			t = t * t * (3 - 2 * t) -- smooth
			return lerpLook(a.look, b.look, t)
		end
	end
	return keys[1].look
end

-- How much daylight (0 night, 1 day) and how hot (1 at midday, for the shimmer).
local function daylight(hour)
	if hour >= 7 and hour <= 17.5 then
		return 1
	elseif hour <= 5 or hour >= 19 then
		return 0
	elseif hour < 7 then
		return (hour - 5) / 2
	end
	return 1 - (hour - 17.5) / 1.5
end
local function heat(hour)
	return math.clamp(1 - math.abs(hour - 13) / 2.5, 0, 1)
end

-- ---------- particles around the player ----------
local fxFolder = Instance.new("Folder")
fxFolder.Name = "WorldFx"
fxFolder.Parent = workspace
local function volume(name, size)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = fxFolder
	return part
end
local air = volume("Air", Vector3.new(60, 24, 60))
local ground = volume("Ground", Vector3.new(60, 6, 60))

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.Rate = 0
	for key, value in props do
		e[key] = value
	end
	e.Parent = parent
	return e
end
local dust = emitter(air, {
	Texture = SPARKLE, Color = ColorSequence.new(rgb(255, 240, 210)), LightEmission = 0.3, Lifetime = NumberRange.new(6, 10),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.16), NumberSequenceKeypoint.new(0.8, 0.16), NumberSequenceKeypoint.new(1, 0) }),
	Speed = NumberRange.new(0.3, 1), SpreadAngle = Vector2.new(180, 180), Transparency = NumberSequence.new(0.35), Drag = 0.5,
	Acceleration = Vector3.new(0.6, 0.1, 0.3),
})
-- (2026-12-27) the storm's sand could hardly be seen: brighter streaks and bigger, thicker clouds of it
local sand = emitter(air, {
	Texture = SPARKLE, Color = ColorSequence.new(rgb(255, 226, 178)), LightEmission = 0, Lifetime = NumberRange.new(0.8, 1.4),
	Size = NumberSequence.new(0.5), Speed = NumberRange.new(50, 75), SpreadAngle = Vector2.new(6, 6), Squash = NumberSequence.new(2),
	EmissionDirection = Enum.NormalId.Right, Transparency = NumberSequence.new(0.25), Orientation = Enum.ParticleOrientation.VelocityParallel,
})
local puffs = emitter(air, {
	Texture = SMOKE, Color = ColorSequence.new(rgb(224, 178, 126)), LightEmission = 0, Lifetime = NumberRange.new(1.6, 2.4),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 12), NumberSequenceKeypoint.new(1, 24) }), Speed = NumberRange.new(26, 38),
	SpreadAngle = Vector2.new(10, 10), EmissionDirection = Enum.NormalId.Right,
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.4), NumberSequenceKeypoint.new(0.75, 0.5), NumberSequenceKeypoint.new(1, 1) }),
	Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40),
})
local shimmer = emitter(ground, {
	Texture = SMOKE, Color = ColorSequence.new(rgb(255, 245, 225)), LightEmission = 0.2, Lifetime = NumberRange.new(3, 5),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 5), NumberSequenceKeypoint.new(1, 10) }), Speed = NumberRange.new(0.5, 1.5),
	EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(10, 10),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.93), NumberSequenceKeypoint.new(1, 1) }),
})
-- (2026-12-27) heatwave: hot air curling up from dry ground, and glowing motes in it
local wisps = emitter(ground, {
	Texture = SMOKE, Color = ColorSequence.new(rgb(255, 214, 150)), LightEmission = 0.5, LightInfluence = 0, Lifetime = NumberRange.new(2.5, 4),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 7) }), Squash = NumberSequence.new(1.2),
	Speed = NumberRange.new(2, 4), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(12, 12),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 0.82), NumberSequenceKeypoint.new(1, 1) }),
	RotSpeed = NumberRange.new(-15, 15),
})
local embers = emitter(ground, {
	Texture = SPARKLE, Color = ColorSequence.new(rgb(255, 176, 74), rgb(255, 96, 28)), LightEmission = 1, LightInfluence = 0, Brightness = 2,
	Lifetime = NumberRange.new(3, 5), Speed = NumberRange.new(1.5, 3.5), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(35, 35),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.28), NumberSequenceKeypoint.new(1, 0) }),
	Acceleration = Vector3.new(0.4, 0.5, 0.2), Drag = 0.4,
})
local fireflies = emitter(ground, {
	Texture = SPARKLE, Color = ColorSequence.new(rgb(215, 255, 120)), LightEmission = 1, LightInfluence = 0, Lifetime = NumberRange.new(4, 7),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.15, 0.32), NumberSequenceKeypoint.new(0.5, 0.12),
		NumberSequenceKeypoint.new(0.75, 0.32), NumberSequenceKeypoint.new(1, 0) }),
	Speed = NumberRange.new(0.4, 1.2), SpreadAngle = Vector2.new(180, 180), Drag = 1, RotSpeed = NumberRange.new(-60, 60),
	Acceleration = Vector3.new(0, 0.25, 0),
})

-- ---------- sounds ----------
local ambienceGroup = SoundService:FindFirstChild("Ambience") or Instance.new("SoundGroup")
ambienceGroup.Name = "Ambience"
ambienceGroup.Parent = SoundService
local function syncVolume()
	ambienceGroup.Volume = math.clamp(tonumber(player:GetAttribute("SfxVolume")) or 1, 0, 1)
end
player:GetAttributeChangedSignal("SfxVolume"):Connect(syncVolume)
syncVolume()

local function loop(name, id)
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = id
	sound.Looped = true
	sound.Volume = 0
	sound.SoundGroup = ambienceGroup
	sound.Parent = SoundService
	sound:Play()
	return sound
end
local S = WorldConfig.Sounds
local beds = {
	wind = loop("AmbienceWind", S.DesertWind),
	birds = loop("AmbienceBirds", S.Birds),
	crickets = loop("AmbienceCrickets", S.Crickets),
	storm = loop("AmbienceStorm", S.Sandstorm),
}

-- Running water at the pond, and at a spring once found.
local function waterSound(source)
	local part = if source:IsA("BasePart") then source else (source:IsA("Model") and (source.PrimaryPart or source:FindFirstChildWhichIsA("BasePart", true)))
	if not part or part:FindFirstChild("WaterAmbience") then
		return
	end
	local sound = Instance.new("Sound")
	sound.Name = "WaterAmbience"
	sound.SoundId = S.Stream
	sound.Looped = true
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 10
	sound.RollOffMaxDistance = 80
	sound.SoundGroup = ambienceGroup
	local function hear()
		local hidden = source:GetAttribute("Hidden") == true and source:GetAttribute("Discovered") ~= true
		sound.Volume = if hidden then 0 else 0.55
	end
	source:GetAttributeChangedSignal("Discovered"):Connect(hear)
	hear()
	sound.Parent = part
	sound.TimePosition = math.random() * 20
	sound:Play()
end
for _, source in CollectionService:GetTagged("WaterSource") do
	waterSound(source)
end
CollectionService:GetInstanceAddedSignal("WaterSource"):Connect(waterSound)

-- ---------- night lights ----------
local nightLights = {}
local function nightLight(part, color, range, brightness)
	if not part then
		return
	end
	local light = Instance.new("PointLight")
	light.Name = "NightLight"
	light.Color = color
	light.Range = range
	light.Shadows = false
	light.Brightness = 0
	light.Parent = part
	table.insert(nightLights, { light = light, full = brightness })
end
-- (2026-12-06, streaming) the market tent may stream in later, and again after streaming out: light it each time
local map = workspace:FindFirstChild("Map")
local market = map and map:FindFirstChild("Market")
if market then
	local function tent(child)
		if child:IsA("BasePart") and child.Name == "GP_MedievalMarketTent" then
			for index = #nightLights, 1, -1 do
				if not nightLights[index].light.Parent then
					table.remove(nightLights, index)
				end
			end
			nightLight(child, rgb(255, 186, 110), 40, 2.4)
		end
	end
	market.ChildAdded:Connect(tent)
	for _, child in market:GetChildren() do
		tent(child)
	end
end
local gameplay = workspace:FindFirstChild("Gameplay")
nightLight(gameplay and gameplay:FindFirstChild("PondWaterSource", true), rgb(110, 185, 255), 34, 1.2)

-- ---------- every frame ----------
local stormTarget, storm = 0, 0
local heatTarget, heatwave = 0, 0
-- (2027-01-01) the graphics quality: how much of the enhanced light (GraphicsConfig.Light) is blended in; at 0 everything below is what it was
local rich = 0
local plain = { latitude = Lighting.GeographicLatitude, diffuse = Lighting.EnvironmentDiffuseScale, soft = Lighting.ShadowSoftness }
local function richLight(amount, better)
	Lighting.GeographicLatitude = plain.latitude + (Graphics.Config.Latitude - plain.latitude) * amount
	Lighting.EnvironmentDiffuseScale = if better then plain.diffuse + (better.diffuse - plain.diffuse) * amount else plain.diffuse
	Lighting.ShadowSoftness = if better then plain.soft + (better.soft - plain.soft) * amount else plain.soft
end
local lift = 0 -- (2026-12-31) how high the sky view is (Features.SkyView): from up there haze, storm and night must not hide the land
local lantern = 0 -- (2026-12-27) how lit the player's own Oasis Lantern is: it thins the storm on this screen
local sight = 0 -- (2027-01-01) the share of the storm the Scout Goggles take away
local function readWeather()
	local w = workspace:GetAttribute("Weather")
	stormTarget = if w == "Sandstorm" then 1 else 0
	heatTarget = if w == "Heatwave" then 1 else 0
end
workspace:GetAttributeChangedSignal("Weather"):Connect(readWeather)
readWeather()

local green, groundMaterial = 0, nil
local probe = RaycastParams.new()
probe.FilterType = Enum.RaycastFilterType.Include
probe.FilterDescendantsInstances = { workspace.Terrain }
local probeTimer = 0

local function approach(current, target, rate, dt)
	return current + (target - current) * math.min(1, rate * dt)
end

RunService.RenderStepped:Connect(function(dt)
	if player:GetAttribute("InIntro") == true then
		worldBloom.Enabled, worldRays.Enabled = false, false
		if rich > 0 then
			rich = 0
			richLight(0)
		end
		return -- (2026-12-29) the story cutscene paints its own light (Shared.Intro.IntroScene)
	end
	local hour = Lighting.ClockTime
	storm = math.clamp(storm + math.sign(stormTarget - storm) * dt / WorldConfig.Weather.BlendSeconds, 0, 1)
	if math.abs(storm - stormTarget) < 0.001 then
		storm = stormTarget
	end
	local s = storm * storm * (3 - 2 * storm)
	heatwave = math.clamp(heatwave + math.sign(heatTarget - heatwave) * dt / WorldConfig.Weather.Heatwave.BlendSeconds, 0, 1)
	if math.abs(heatwave - heatTarget) < 0.001 then
		heatwave = heatTarget
	end
	local h = heatwave * heatwave * (3 - 2 * heatwave)
	local look = lookAt(hour, WorldConfig.Light)
	local richTarget = Graphics.get("Light")
	local contrast = 0
	if rich ~= richTarget or rich > 0 then
		rich += math.clamp(richTarget - rich, -dt / 1.2, dt / 1.2)
		local better = if rich > 0 then lookAt(hour, Graphics.Config.Light) else nil
		local amount = rich * rich * (3 - 2 * rich)
		if better then
			look = lerpLook(look, better, amount)
			contrast = better.contrast * amount
		end
		richLight(amount, better)
	end
	local St = WorldConfig.Storm
	local Ht = WorldConfig.Heat

	Lighting.Brightness = look.bright * (1 + (St.brightScale - 1) * s)
	Lighting.Ambient = look.ambient
	Lighting.OutdoorAmbient = look.outdoor
	Lighting.ColorShift_Top = look.shift
	Lighting.ExposureCompensation = look.exposure + St.exposure * s * daylight(hour)
	-- gusts: the sand thickens and thins as they roll by; at night it is dark sand, not a glowing wall
	local stormDensity = St.density + St.gust * math.noise(os.clock() * 0.35, 7.3) * 2
	local lit0 = player.Character and player.Character:GetAttribute("LanternOn") == true
	lantern = approach(lantern, if lit0 then 1 else 0, 2, dt)
	-- (2027-01-01) the Scout Goggles' coating takes its own share (GearConfig.Goggles.StormCut)
	sight = approach(sight, if Gear.owns(player, "ScoutGoggles") then Gear.Goggles.StormCut[Gear.level(player, "ScoutGoggles", "Storm")] else 0, 2, dt)
	local cut = (1 - Gear.Lantern.StormCut * lantern) * (1 - sight)
	stormDensity *= cut
	local sandLight = St.nightDim + (1 - St.nightDim) * daylight(hour)
	local function lit(color)
		return Color3.new(color.R * sandLight, color.G * sandLight, color.B * sandLight)
	end
	atmosphere.Density = look.density + (stormDensity - look.density) * s
	atmosphere.Haze = look.haze + (St.haze - look.haze) * s
	atmosphere.Glare = look.glare + (St.glare - look.glare) * s
	atmosphere.Color = look.color:Lerp(lit(St.color), s)
	atmosphere.Decay = look.decay:Lerp(lit(St.decay), s)
	grade.TintColor = look.tint:Lerp(St.tint, s)
	grade.Saturation = look.saturation + (St.saturation - look.saturation) * s
	clouds.Cover = WorldConfig.Clouds.cover + (St.cloudCover - WorldConfig.Clouds.cover) * s
	clouds.Density = WorldConfig.Clouds.density
	clouds.Color = WorldConfig.Clouds.color:Lerp(St.cloudColor, s)
	-- heatwave on top (it never overlaps a storm: the server runs one weather at a time)
	if h > 0 then
		Lighting.Brightness *= 1 + (Ht.brightScale - 1) * h
		Lighting.ExposureCompensation += Ht.exposure * h
		atmosphere.Density += (Ht.density - atmosphere.Density) * h
		atmosphere.Haze += (Ht.haze - atmosphere.Haze) * h
		atmosphere.Glare += (Ht.glare - atmosphere.Glare) * h
		atmosphere.Color = atmosphere.Color:Lerp(Ht.color, h)
		atmosphere.Decay = atmosphere.Decay:Lerp(Ht.decay, h)
		grade.TintColor = grade.TintColor:Lerp(Ht.tint, h)
		grade.Saturation += (Ht.saturation - grade.Saturation) * h
		clouds.Cover += (Ht.cloudCover - clouds.Cover) * h
	end
	grade.Contrast = contrast * (1 - s) * (1 - h) + Ht.contrast * h
	local calm = player:GetAttribute("ReducedEffects") == true
	-- a slow throb of the heat (steady in ReducedEffects)
	local throb = if calm then 0.5 else 0.5 + 0.5 * math.sin(os.clock() * 2 * math.pi / Ht.pulse)
	local blur = if calm then 0 else Ht.blur * h * (0.5 + 0.5 * throb)
	heatBloom.Intensity = Ht.bloom * h * (0.8 + 0.2 * throb)
	heatBloom.Enabled = h > 0.01 and not calm
	heatRays.Intensity = Ht.rays * h
	heatRays.Enabled = h > 0.01 and not calm
	if sky then
		sky.SunAngularSize = sunSize + (Ht.sunSize - sunSize) * h
	end
	edgeGui.Enabled = h > 0.01
	for _, frame in edges do
		frame.BackgroundTransparency = 1 - Ht.edge * h * (0.7 + 0.3 * throb)
	end
	heatBlur.Size = blur
	heatBlur.Enabled = blur > 0.05
	-- The grass wind (GrassWind) blows harder in a storm.
	if math.abs((player:GetAttribute("StormStrength") or 0) - s) > 0.01 or (s == 0 and player:GetAttribute("StormStrength") ~= 0) then
		player:SetAttribute("StormStrength", s)
	end

	local day = daylight(hour)
	local night = 1 - day
	worldBloom.Intensity = (Scatter.Bloom.intensity[1] + (Scatter.Bloom.intensity[2] - Scatter.Bloom.intensity[1]) * night) * (if calm then 0.5 else 1)
	worldBloom.Threshold = Scatter.Bloom.threshold[1] + (Scatter.Bloom.threshold[2] - Scatter.Bloom.threshold[1]) * night
	worldBloom.Enabled = true
	-- strongest when the sun stands low; a storm hides it, a heatwave has rays of its own
	local sunY = Lighting:GetSunDirection().Y
	local lowSun = math.clamp(1 - math.abs(sunY - 0.12) / 0.4, 0, 1)
	worldRays.Intensity = (Scatter.Rays.strength[1] + (Scatter.Rays.strength[2] - Scatter.Rays.strength[1]) * lowSun) * math.clamp(sunY * 8 + 0.6, 0, 1) * (1 - s) * (1 - h) * Graphics.get("Rays")
	worldRays.Enabled = worldRays.Intensity > 0.005 and not calm
	lift = approach(lift, player:GetAttribute("SkyLift") or 0, 6, dt)
	if lift > 0.005 then
		atmosphere.Density *= 1 - 0.88 * lift
		atmosphere.Haze *= 1 - 0.8 * lift
		atmosphere.Glare *= 1 - 0.8 * lift
		clouds.Cover *= 1 - lift
		heatBlur.Size *= 1 - lift
		grade.TintColor = grade.TintColor:Lerp(Color3.new(1, 1, 1), 0.6 * lift * math.max(s, h))
		Lighting.ExposureCompensation += lift * 1.05 * night
		Lighting.OutdoorAmbient = Lighting.OutdoorAmbient:Lerp(rgb(165, 175, 205), 0.75 * lift * night)
	end
	for _, item in nightLights do
		item.light.Brightness = item.full * night
	end

	-- Where the player is: the particle volumes follow, and the ground under them says how green it is.
	local camera = workspace.CurrentCamera
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local centre = if root then root.Position else camera.Focus.Position
	local windDir = Vector3.new(St.wind.X, 0, St.wind.Z).Unit
	-- The air volume sits upwind of the camera with its Right face downwind, so blowing sand streams past.
	local at = camera.CFrame.Position - windDir * 25
	air.CFrame = CFrame.lookAt(at, at + Vector3.new(windDir.Z, 0, -windDir.X))
	ground.CFrame = CFrame.new(centre - Vector3.new(0, 1, 0))
	probeTimer -= dt
	if probeTimer <= 0 then
		probeTimer = 0.5
		local hits, count = 0, 0
		groundMaterial = nil
		for x = -1, 1 do
			for z = -1, 1 do
				local hit = workspace:Raycast(centre + Vector3.new(x * 14, 30, z * 14), Vector3.new(0, -80, 0), probe)
				if hit then
					count += 1
					if WorldConfig.GreenMaterials[hit.Material.Name] then
						hits += 1
					end
					if x == 0 and z == 0 then
						groundMaterial = hit.Material
					end
				end
			end
		end
		green = if count > 0 then hits / count else 0
	end

	local reduced = player:GetAttribute("ReducedEffects") == true
	local thin = if reduced then 0.35 else 1
	dust.Rate = 5 * day * (1 - s) * thin
	sand.Rate = St.streaks * s * thin * (1 - 0.6 * sight) -- (2027-01-01) the goggles thin the streaks before the eyes too
	puffs.Rate = St.puffs * s * thin * cut
	shimmer.Rate = if reduced or groundMaterial ~= Enum.Material.Sand then 0 else 7 * heat(hour) * (1 - s)
	-- heatwave: strong shimmer over any dry ground (not over green or water), thinned in ReducedEffects
	if h > 0 and groundMaterial and groundMaterial ~= Enum.Material.Water and not WorldConfig.GreenMaterials[groundMaterial.Name] then
		shimmer.Rate = math.max(shimmer.Rate, Ht.shimmerRate * h * thin)
		wisps.Rate = Ht.wisps * h * thin
		embers.Rate = Ht.embers * h * thin
	else
		wisps.Rate = 0
		embers.Rate = 0
	end
	fireflies.Rate = 9 * night * green * (1 - s) * thin

	beds.wind.Volume = approach(beds.wind.Volume, (0.32 * (1 - green) + 0.1) * (1 - s), 1.5, dt)
	beds.birds.Volume = approach(beds.birds.Volume, 0.45 * green * day * (1 - s), 1.5, dt)
	beds.crickets.Volume = approach(beds.crickets.Volume, 0.32 * night * (0.35 + 0.65 * green) * (1 - 0.8 * s), 1.5, dt)
	beds.storm.Volume = approach(beds.storm.Volume, 0.8 * s, 1.5, dt)
end)
