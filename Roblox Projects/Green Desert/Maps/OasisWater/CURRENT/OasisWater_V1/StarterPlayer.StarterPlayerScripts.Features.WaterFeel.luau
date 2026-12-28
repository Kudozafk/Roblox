-- WaterFeel (client, 2026-12-27, owner: "make it feel and look like water"): how the oasis, the pools and the falls answer.
--   Players in water: a splash when they drop in (bigger from higher up), rings and a wake as they wade or swim, drips after.
--   The falls: standing under one presses you down and out; its pool drifts you gently away from the foot.
--   Camera under water: a soft blue-green tint and blur.
--   Shore foam (Map.Landmarks.Lake.ShoreFoam) washes in and out; lily pads bob on the waves.
-- All on this screen; the server is told nothing. Thinned by the Settings switch ReducedEffects.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local SEE = 150 -- studs from the camera within which others' splashes are drawn
local SPLASH = "rbxassetid://9120585530" -- Pro Sound Effects, Creator Store
local PADDLE = "rbxassetid://9117942473"
local RING = "rbxassetid://130562343357239"
local DROPS = "rbxassetid://76481125380229"
local MIST = "rbxassetid://116843137502693"
local FALLS = { half = 11, front = 7, back = 5, down = 42, out = 9, pool = 27, drift = 5.5 }

local player = Players.LocalPlayer
local lake = workspace:WaitForChild("Map"):WaitForChild("Landmarks"):WaitForChild("Lake")
local function reduced()
	return player:GetAttribute("ReducedEffects") == true
end
local function volume()
	return math.clamp(tonumber(player:GetAttribute("SfxVolume")) or 1, 0, 1)
end

-- the height of the open water at a point, or nil
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances = { workspace.Terrain }
ray.IgnoreWater = false
local function surfaceAt(p, above, below)
	local hit = workspace:Raycast(p + Vector3.new(0, above, 0), Vector3.new(0, -(above + below), 0), ray)
	return if hit and hit.Material == Enum.Material.Water then hit.Position.Y else nil
end

local function seq(...)
	local keys, v = {}, { ... }
	for i = 1, #v, 2 do
		table.insert(keys, NumberSequenceKeypoint.new(v[i], v[i + 1]))
	end
	return NumberSequence.new(keys)
end
local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	e.LightInfluence = 1
	for k, value in props do
		e[k] = value
	end
	e.Parent = parent
	return e
end

local folder = Instance.new("Folder")
folder.Name = "WaterFeel"
folder.Parent = workspace

-- one set of emitters per player, moved along the surface
local kits = {}
local function kitOf(who)
	local kit = kits[who]
	if kit then
		return kit
	end
	local part = Instance.new("Part")
	part.Name = "Surface"
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Transparency = 1
	part.Size = Vector3.new(1.6, 0.1, 1.6)
	part.Parent = folder
	kit = { part = part, wet = false, nextRing = 0, dripUntil = 0, last = nil }
	kit.ring = emitter(part, {
		Texture = RING, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Speed = NumberRange.new(0.02), EmissionDirection = Enum.NormalId.Top,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, Lifetime = NumberRange.new(1.3, 1.9), Rotation = NumberRange.new(0, 360),
		Size = seq(0, 1.4, 0.4, 4.6, 1, 8.5), Transparency = seq(0, 0.35, 0.35, 0.55, 1, 1), LightEmission = 0.1,
	})
	kit.drops = emitter(part, {
		Texture = DROPS, Speed = NumberRange.new(9, 19), SpreadAngle = Vector2.new(38, 38), EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, -58, 0),
		Lifetime = NumberRange.new(0.45, 0.8), Rotation = NumberRange.new(0, 360), Size = seq(0, 0.5, 0.4, 1.3, 1, 1.7), Transparency = seq(0, 0.15, 0.6, 0.4, 1, 1), LightEmission = 0.15,
	})
	kit.spray = emitter(part, {
		Texture = MIST, Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(65, 65), EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, -5, 0),
		Lifetime = NumberRange.new(0.5, 0.95), Rotation = NumberRange.new(0, 360), Size = seq(0, 1.5, 1, 6), Transparency = seq(0, 0.55, 1, 1), LightEmission = 0.2,
	})
	kit.splash = Instance.new("Sound")
	kit.splash.SoundId = SPLASH
	kit.splash.RollOffMaxDistance = 90
	kit.splash.Parent = part
	kit.paddle = Instance.new("Sound")
	kit.paddle.SoundId = PADDLE
	kit.paddle.RollOffMaxDistance = 50
	kit.paddle.Parent = part
	kits[who] = kit
	return kit
end
Players.PlayerRemoving:Connect(function(who)
	if kits[who] then
		kits[who].part:Destroy()
		kits[who] = nil
	end
end)

local function play(sound, loud, pitch)
	sound.Volume = loud * volume()
	sound.PlaybackSpeed = pitch * (0.93 + math.random() * 0.14)
	sound:Play()
end

local function stepPlayer(who, now, eye)
	local character = who.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or (root.Position - eye).Magnitude > SEE then
		if kits[who] then
			kits[who].wet, kits[who].last = false, nil
		end
		return
	end
	local kit = kitOf(who)
	local at = root.Position
	local feet = at.Y - humanoid.HipHeight - root.Size.Y / 2
	local level = surfaceAt(at, 3, 7)
	local wet = level ~= nil and feet < level - 0.35
	local few = if reduced() then 0.4 else 1
	local last, first = kit.last, kit.last == nil
	local moved = if last then at - last.at else Vector3.zero
	local gone = if last then math.max(now - last.time, 1e-3) else 1
	local pace, fall = (moved * Vector3.new(1, 0, 1)).Magnitude / gone, -moved.Y / gone
	kit.last = { at = at, time = now }
	if pace > 200 then
		pace, fall, first = 0, 0, true -- moved there by the game
	end
	if wet then
		kit.part.CFrame = CFrame.new(at.X, level + 0.12, at.Z)
		if not kit.wet and not first then
			local force = math.clamp((math.max(fall, 0) + pace * 0.25) / 55, 0.08, 1)
			kit.drops:Emit(math.ceil((6 + 46 * force) * few))
			kit.drops.Speed = NumberRange.new(6 + 8 * force, 11 + 24 * force)
			kit.spray:Emit(math.ceil(12 * force * few))
			kit.ring:Emit(2)
			play(if force > 0.3 then kit.splash else kit.paddle, 0.25 + 0.55 * force, 1.12 - 0.25 * force)
		elseif now >= kit.nextRing then
			kit.ring:Emit(1)
			if pace > 4 then
				kit.drops.Speed = NumberRange.new(4, 9)
				kit.drops:Emit(math.ceil(math.clamp(pace / 5, 1, 5) * few))
				if not kit.paddle.IsPlaying then
					play(kit.paddle, 0.16, 1.1)
				end
			end
			kit.nextRing = now + (if pace > 4 then math.clamp(4.2 / pace, 0.2, 0.7) else 1.7) / (if few < 1 then 0.6 else 1)
		end
		kit.dripUntil = now + 2.2
	elseif now < kit.dripUntil and not first then
		kit.part.CFrame = CFrame.new(at - Vector3.new(0, 1, 0))
		kit.drops.Speed = NumberRange.new(0.2, 1.4)
		if math.random() < 0.55 * few then
			kit.drops:Emit(1)
		end
	end
	kit.wet = wet
end

-- ---------- the falls push ----------
local falls = {}
local function addFall(model)
	if not model.Name:match("^Waterfall%d+$") or falls[model] then
		return
	end
	task.spawn(function()
		local base, top = model:WaitForChild("Base", 30), model:WaitForChild("Top", 30)
		if base and top then
			falls[model] = { base = base.Position, top = top.Position.Y }
		end
	end)
end
for _, m in lake:GetChildren() do
	addFall(m)
end
lake.ChildAdded:Connect(addFall)

RunService.Heartbeat:Connect(function(dt)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or root.Anchored or humanoid.PlatformStand or humanoid.Sit or humanoid.Health <= 0 then
		return -- the jetpack and the camel are strong enough
	end
	dt = math.min(dt, 0.05)
	local at = root.Position
	for _, f in falls do
		local x, z = at.X - f.base.X, at.Z - f.base.Z
		if math.abs(x) < 40 and math.abs(z) < 40 and at.Y < f.top + 2 and at.Y > f.base.Y - 14 then
			if math.abs(x) < FALLS.half and z > -FALLS.back and z < FALLS.front then
				local v = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = Vector3.new(v.X, math.max(v.Y - FALLS.down * dt, -60), v.Z)
				root.CFrame += Vector3.new(0, 0, FALLS.out * dt)
			elseif at.Y < f.base.Y + 3 then
				local d = math.sqrt(x * x + z * z)
				if d > 1 and d < FALLS.pool and humanoid:GetState() == Enum.HumanoidStateType.Swimming then
					local push = FALLS.drift * (1 - d / FALLS.pool) * dt / d
					root.CFrame += Vector3.new(x * push, 0, math.max(z, 0) * push)
				end
			end
		end
	end
end)

-- ---------- under water ----------
local tint = Instance.new("ColorCorrectionEffect")
tint.Name = "UnderwaterTint"
tint.Enabled = false
tint.TintColor = Color3.fromRGB(132, 214, 222)
tint.Brightness, tint.Contrast, tint.Saturation = -0.04, 0.06, 0.08
tint.Parent = Lighting
local murk = Instance.new("BlurEffect")
murk.Name = "UnderwaterBlur"
murk.Enabled = false
murk.Size = 5
murk.Parent = Lighting

-- ---------- foam and lily pads ----------
local foam = {} -- [part] = { base, out, phase }
local function addFoam(p)
	if p:IsA("BasePart") and not foam[p] then
		foam[p] = { base = p.CFrame, out = p:GetAttribute("Out") or Vector3.zero, phase = (p.Position.X + p.Position.Z * 1.7) * 0.045, beam = p:WaitForChild("Foam", 5) }
	end
end
task.spawn(function()
	local shore = lake:WaitForChild("ShoreFoam", 60)
	if shore then
		shore.ChildAdded:Connect(addFoam)
		shore.ChildRemoved:Connect(function(p)
			foam[p] = nil
		end)
		for _, p in shore:GetChildren() do
			task.spawn(addFoam, p)
		end
	end
end)
local pads = {} -- [part] = CFrame
local function addPads(model)
	if model.Name ~= "LilyPads" then
		return
	end
	local function add(p)
		if p:IsA("BasePart") and not pads[p] then
			pads[p] = p.CFrame
		end
	end
	model.ChildAdded:Connect(add)
	model.ChildRemoved:Connect(function(p)
		pads[p] = nil
	end)
	for _, p in model:GetChildren() do
		add(p)
	end
end
task.spawn(function()
	local life = lake.Parent:WaitForChild("OasisLife", 60)
	if life then
		life.ChildAdded:Connect(addPads)
		for _, m in life:GetChildren() do
			addPads(m)
		end
	end
end)

local waited, under = 0, false
local parts, frames = {}, {}
RunService.RenderStepped:Connect(function(dt)
	waited += dt
	if waited < 1 / 24 then
		return
	end
	waited = 0
	local now = os.clock()
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, who in Players:GetPlayers() do
		stepPlayer(who, now, eye)
	end
	local level = surfaceAt(eye, 30, 2)
	local sunk = level ~= nil and eye.Y < level - 0.1
	if sunk ~= under then
		under = sunk
		tint.Enabled = sunk
		murk.Enabled = sunk and not reduced()
	end
	if reduced() then
		return
	end
	table.clear(parts)
	table.clear(frames)
	for p, f in foam do
		if f.beam and (f.base.Position - eye).Magnitude < 190 then
			local wash = math.sin(now * 0.75 + f.phase)
			table.insert(parts, p)
			table.insert(frames, f.base - f.out * wash * 1.3)
			f.beam.Width0 = 6 + 1.4 * wash
			f.beam.Width1 = f.beam.Width0
		end
	end
	for p, base in pads do
		local q = base.Position
		if (q - eye).Magnitude < 130 then
			local a = now * 1.35 + (q.X + q.Z) * 0.16
			table.insert(parts, p)
			table.insert(frames, CFrame.new(0, 0.1 * math.sin(a), 0) * CFrame.new(q) * CFrame.Angles(0.035 * math.cos(a), 0, 0.03 * math.sin(a * 0.8)) * base.Rotation)
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)
