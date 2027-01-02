-- LightScatter (2027-01-01, owner: "volumetric scattering for lighting to make everything come more to life"): light you can see in
-- the air. Roblox's lights have no volumetric switch, so this draws what scattering would do, near the camera only:
--   halos    a soft glow in the air round the lamps (torches, braziers, lanterns), in the lamp's own colour and as bright as it
--            burns: hardly there by day, full at night, widest in a sandstorm, when the sand catches the light;
--   shafts   by day, where something (a palm, a tent, an arch) breaks the sun: a slanting beam through the gap with dust in it.
-- The big part of the look is WorldClient's (Atmosphere, sun rays, bloom: WorldConfig.Light and WorldConfig.Scatter).
-- Fewer on phones and low graphics; with ReducedEffects only the four nearest halos. Numbers: WorldConfig.Scatter.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local WorldConfig = require(ReplicatedStorage.Shared.World.WorldConfig)
local C = WorldConfig.Scatter
local player = Players.LocalPlayer
local GLOW, MOTE = C.Glow, C.Mote
local UP = Vector3.yAxis

local folder = Instance.new("Folder")
folder.Name = "LightScatter"
folder.Parent = workspace
local function new(class, props, parent)
	local inst = Instance.new(class)
	for key, value in props do
		inst[key] = value
	end
	inst.Parent = parent
	return inst
end
local function part(name)
	return new("Part", { Name = name, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Transparency = 1, Size = Vector3.one }, folder)
end
local function keys(...)
	local t, a = {}, { ... }
	for i = 1, #a, 2 do
		table.insert(t, NumberSequenceKeypoint.new(a[i], a[i + 1]))
	end
	return NumberSequence.new(t)
end

-- how much this screen should draw: 0 (ReducedEffects) to 1
local function share()
	if player:GetAttribute("ReducedEffects") == true then
		return 0
	end
	local level = UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value
	local weak = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	return if (level > 0 and level <= 3) or weak then 0.5 else 1
end

-- ---------- halos ----------
local lamps = {} -- [PointLight] = true
local map = workspace:WaitForChild("Map")
local function add(light)
	if light:IsA("PointLight") and light.Range >= C.Halo.least and light.Name ~= "NightLight" then
		lamps[light] = true
	end
end
map.DescendantAdded:Connect(add)
map.DescendantRemoving:Connect(function(light)
	lamps[light] = nil
end)
task.spawn(function()
	for index, light in map:GetDescendants() do
		add(light)
		if index % 5000 == 0 then
			task.wait()
		end
	end
end)

local halos = {}
for index = 1, C.Halo.most do
	local base = part("Halo")
	local low, high = new("Attachment", {}, base), new("Attachment", {}, base)
	halos[index] = { base = base, low = low, high = high, power = 0,
		beam = new("Beam", { Attachment0 = low, Attachment1 = high, FaceCamera = true, Segments = 1, Texture = GLOW, TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 0, LightEmission = 1, LightInfluence = 0, Enabled = false }, base) }
end

local function lampAt(light)
	local at = light.Parent
	return if at:IsA("Attachment") then at.WorldPosition elseif at:IsA("BasePart") then at.Position else nil
end

local function chooseHalos(eye, look, amount)
	local near = {}
	for light in lamps do
		local position = light.Enabled and light.Parent and lampAt(light)
		if position then
			local away = position - eye
			local distance = away.Magnitude
			if distance < C.Halo.reach and (distance < 20 or away.Unit:Dot(look) > 0.2) then
				table.insert(near, { light, distance, position })
			end
		end
	end
	table.sort(near, function(a, b)
		return a[2] < b[2]
	end)
	local most = math.max(4, math.floor(C.Halo.most * amount))
	-- a lamp keeps its halo, so none of them jumps
	local wanted, free = {}, {}
	for index = 1, math.min(#near, most) do
		wanted[near[index][1]] = near[index][3]
	end
	for _, halo in halos do
		if halo.light and wanted[halo.light] then
			wanted[halo.light] = nil
		else
			halo.light = nil
			table.insert(free, halo)
		end
	end
	for light, position in wanted do
		local halo = table.remove(free)
		if halo then
			halo.light, halo.power = light, 0
			halo.base.CFrame = CFrame.new(position)
			halo.beam.Color = ColorSequence.new(light.Color)
			halo.width = math.clamp(light.Range * C.Halo.width, 4, 15)
		end
	end
	for _, halo in free do
		if halo.beam.Enabled and not halo.light then
			halo.beam.Enabled = false
		end
	end
end

-- ---------- shafts ----------
local shafts = {}
for index = 1, C.Shaft.most do
	local base = part("Shaft")
	local low, high = new("Attachment", {}, base), new("Attachment", {}, base)
	shafts[index] = { base = base, low = low, high = high, power = 0, life = 0,
		beam = new("Beam", { Attachment0 = low, Attachment1 = high, FaceCamera = true, Segments = 1, Texture = GLOW, TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 0, LightEmission = 0.9, LightInfluence = 0, Enabled = false }, base),
		motes = new("ParticleEmitter", { Texture = MOTE, Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, LightEmission = 1, LightInfluence = 0, Rate = 5, Enabled = false, Lifetime = NumberRange.new(3, 5),
			Speed = NumberRange.new(0.2, 0.8), SpreadAngle = Vector2.new(180, 180), Size = keys(0, 0, 0.3, 0.13, 0.8, 0.13, 1, 0), Transparency = NumberSequence.new(0.3), Acceleration = Vector3.new(0.3, -0.05, 0.15) }, base) }
end
local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Include
ground.FilterDescendantsInstances = { workspace.Terrain }
local air = RaycastParams.new()
air.FilterType = Enum.RaycastFilterType.Exclude
air.FilterDescendantsInstances = { folder }
local dice = Random.new()

-- a lit spot beside a shaded one: the light comes through a gap there
local function findGap(eye, look, sun)
	local flat = Vector3.new(look.X, 0, look.Z)
	local yaw = math.atan2(flat.X, flat.Z) + dice:NextNumber(-0.9, 0.9)
	local away = dice:NextNumber(14, C.Shaft.reach)
	local from = Vector3.new(eye.X + math.sin(yaw) * away, eye.Y + 30, eye.Z + math.cos(yaw) * away)
	local hit = workspace:Raycast(from, -UP * 90, ground)
	if not hit or hit.Material == Enum.Material.Water then
		return nil
	end
	local foot = hit.Position + UP * 0.6
	if workspace:Raycast(foot, sun * C.Shaft.search, air) then
		return nil
	end
	local side = sun:Cross(UP).Unit * C.Shaft.gap
	for _, way in { side, -side } do
		local shade = workspace:Raycast(foot + way, sun * C.Shaft.search, air)
		local thing = shade and shade.Instance
		if thing and not thing:IsA("Terrain") and thing.Transparency < 0.9 and not thing:FindFirstAncestorWhichIsA("Accessory") and not (thing.Parent and thing.Parent:FindFirstChildOfClass("Humanoid")) and shade.Distance > 7 then
			return foot, shade.Distance
		end
	end
	return nil
end

-- ---------- every frame (20 a second is enough) ----------
local clock, slow = 0, 0
RunService.Heartbeat:Connect(function(dt)
	clock += dt
	if clock < 1 / 20 then
		return
	end
	local step = clock
	clock = 0
	slow += step
	local camera = workspace.CurrentCamera
	local eye, look = camera.CFrame.Position, camera.CFrame.LookVector
	local hour = Lighting.ClockTime
	local storm = tonumber(player:GetAttribute("StormStrength")) or 0
	local story = player:GetAttribute("InIntro") == true
	local amount = share()
	local night = if hour >= 19 or hour <= 5 then 1 elseif hour > 17 then (hour - 17) / 2 elseif hour < 7 then (7 - hour) / 2 else 0
	local sun = Lighting:GetSunDirection()
	-- high enough to come through, gone in a storm
	local day = math.clamp((sun.Y - 0.12) / 0.15, 0, 1) * (1 - storm) * (if story then 0 else 1)

	if slow > 0.4 then
		slow = 0
		chooseHalos(eye, look, amount)
	end
	local lit = C.Halo.day + (C.Halo.night - C.Halo.day) * night
	lit += (C.Halo.storm - lit) * storm
	for _, halo in halos do
		local light = halo.light
		if light then
			halo.power = math.min(1, halo.power + step * 1.5)
			local strength = math.clamp(light.Brightness / 1.6, 0.25, 1.3) * lit * halo.power
			local far = math.clamp(1 - ((halo.base.Position - eye).Magnitude - C.Halo.reach * 0.6) / (C.Halo.reach * 0.4), 0, 1)
			strength *= far
			local seen = light.Enabled and strength > 0.02
			halo.beam.Enabled = seen
			if seen then
				local size = halo.width * (0.9 + 0.1 * light.Brightness) * (1 + 0.5 * storm)
				halo.low.Position, halo.high.Position = -UP * size / 2, UP * size / 2
				halo.beam.Width0, halo.beam.Width1 = size, size
				halo.beam.Transparency = NumberSequence.new(1 - math.min(strength, 0.9))
			end
		end
	end

	local most = if amount == 0 then 0 else math.ceil(C.Shaft.most * amount)
	local tries = 4 -- looks for a gap, each time (a few rays each)
	for index, shaft in shafts do
		if shaft.life > 0 then
			shaft.life -= step
			if (shaft.foot - eye).Magnitude > C.Shaft.reach * 1.5 or shaft.sun:Dot(sun) < 0.996 or day <= 0 or index > most then
				shaft.life = math.min(shaft.life, 0)
			end
		end
		shaft.power = math.clamp(shaft.power + (if shaft.life > 0 then step else -step) / 2.5, 0, 1)
		if shaft.power > 0 then
			local soft = shaft.power * shaft.power * (3 - 2 * shaft.power)
			local near = math.clamp(((shaft.foot + sun * 12) - eye).Magnitude / 16 - 0.3, 0, 1) -- never a white sheet in the face
			shaft.beam.Transparency = NumberSequence.new(1 - C.Shaft.strength * soft * day * near)
		elseif shaft.beam.Enabled then
			shaft.beam.Enabled, shaft.motes.Enabled = false, false
		end
		if shaft.power <= 0 and day > 0 and index <= most and tries > 0 then
			local foot, tall
			while not foot and tries > 0 do
				tries -= 1
				foot, tall = findGap(eye, look, sun)
			end
			local alone = foot ~= nil
			for _, other in shafts do
				if foot and other.power > 0 and (other.foot - foot).Magnitude < 7 then
					alone = false
				end
			end
			if alone then
				local long = math.clamp(tall * 1.15, 16, 70)
				shaft.foot, shaft.sun, shaft.life, shaft.power = foot, sun, dice:NextNumber(14, 26), 0.001
				shaft.base.CFrame = CFrame.lookAt(foot + sun * long * 0.42, foot + sun * long)
				shaft.base.Size = Vector3.new(2.5, 2.5, long * 0.7)
				shaft.low.WorldPosition, shaft.high.WorldPosition = foot - sun * long * 0.12, foot + sun * long
				shaft.beam.Width0 = dice:NextNumber(5, 9)
				shaft.beam.Width1 = shaft.beam.Width0 * 0.7
				local warm = C.Shaft.noon:Lerp(C.Shaft.low, math.clamp(1 - sun.Y * 1.5, 0, 1))
				shaft.beam.Color = ColorSequence.new(warm)
				shaft.motes.Color = ColorSequence.new(warm)
				shaft.beam.Enabled, shaft.motes.Enabled = true, true
			end
		end
	end
end)
