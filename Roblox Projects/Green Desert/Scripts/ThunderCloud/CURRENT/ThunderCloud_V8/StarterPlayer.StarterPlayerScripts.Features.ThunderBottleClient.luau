-- ThunderBottleClient (2026-12-06, owner spec "Thunder Cloud in a Bottle"): everything on screen and in the ears for the
-- Thunder Cloud bottle (the server, ServerScriptService.ThunderBottles, decides who has which bottle and when it opens).
--   Held (every player's bottle near the camera): the little cloud inside swirls, lightning flickers inside, the
--   bottle glows and hums, and every few seconds it shakes in the hand with a glassy rattle.
--   Released (GameEvents.ThunderBottle "release"): the bottle is set down in front of its owner, rattles harder while
--   the rumble rises, the cork pops off, the cloud streams out of the neck and grows into the storm overhead (the
--   Thunder Cloud storm renderer, Features.ThunderCloud PlayStorm, in the bottle's colours), which rains with splashes
--   on the ground, low fog, wind, ground lightning strikes and thunder, then everything fades and the bottle is gone.
-- Both variants run this exact code; only the palette (Shared.ThunderBottle.Palettes) differs. Time-based throughout.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then
	return
end
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local B = require(ReplicatedStorage.Shared.ThunderBottle)
local Storm = require(ReplicatedStorage.Shared.ThunderCloud) -- (2026-12-30) how the storm follows its owner
local S = B.Sounds
local remote = ReplicatedStorage:WaitForChild("GameEvents"):WaitForChild("ThunderBottle")
local stormScript = script.Parent:WaitForChild("ThunderCloud")
local playStorm = stormScript:WaitForChild("PlayStorm")
local strikeEvent = stormScript:WaitForChild("Strike")
local player = Players.LocalPlayer

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SPLASH = "rbxassetid://116071698992087" -- RealWater splash crown
local SCALE = 0.8 -- as the server's tool
local NEAR = 120 -- held-bottle effects within this distance of the camera
local rng = Random.new()

local function reduced()
	return player:GetAttribute("ReducedEffects") == true
end
local function NS(...)
	local list, points = { ... }, {}
	for i = 1, #list, 2 do
		table.insert(points, NumberSequenceKeypoint.new(list[i], list[i + 1]))
	end
	return NumberSequence.new(points)
end
local function randomIn(range)
	return range[1] + (range[2] - range[1]) * rng:NextNumber()
end

-- ---------- sounds ----------
local function effects()
	return SoundService:FindFirstChild("Effects")
end
-- A spatial sound at `at` (a position or a part). seconds: fade out and stop after; looped: keep going (returns it).
local function playSound(id, at, volume, speed, seconds, looped, reach)
	local holder = at
	if typeof(at) == "Vector3" then
		holder = Instance.new("Attachment")
		holder.WorldPosition = at
		holder.Parent = workspace.Terrain
	end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.PlaybackSpeed = (speed or 1) * (0.95 + rng:NextNumber() * 0.1)
	s.Looped = looped == true
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 10
	s.RollOffMaxDistance = reach or 240
	s.SoundGroup = effects()
	s.Parent = holder
	s:Play()
	local function done()
		if holder ~= at then
			holder:Destroy()
		else
			s:Destroy()
		end
	end
	if seconds then
		task.delay(seconds, function()
			if s.Parent then
				TweenService:Create(s, TweenInfo.new(0.3), { Volume = 0 }):Play()
				task.delay(0.35, done)
			end
		end)
	elseif not looped then
		s.Ended:Once(done)
		Debris:AddItem(holder ~= at and holder or s, 20)
	end
	return s, holder
end
local function fadeSound(s, seconds, target)
	if s and s.Parent then
		TweenService:Create(s, TweenInfo.new(seconds), { Volume = target }):Play()
	end
end

-- ---------- held bottles ----------
local held = {} -- [tool] = state
local function bottleParts(container)
	local parts = {}
	for _, d in container:GetDescendants() do
		if d:IsA("BasePart") then
			parts[d.Name] = d
		end
	end
	return parts
end

local function startHeld(tool, character)
	local handle = tool:FindFirstChild("Handle")
	if not handle then
		return nil
	end
	local parts = bottleParts(tool)
	local cloudWeld = handle:FindFirstChild("Cloud_CoreWeld")
	local grip = character:FindFirstChild("RightGrip", true)
	local state = {
		tool = tool,
		handle = handle,
		cloudWeld = cloudWeld,
		cloudBase = cloudWeld and cloudWeld.C0,
		bolts = { parts.Lightning_A, parts.Lightning_B },
		light = handle:FindFirstChild("BottleLight"),
		grip = grip,
		gripBase = grip and grip.C0,
		nextShake = os.clock() + randomIn(B.SHAKE.every),
		shakeAt = -10,
		nextFlick = os.clock() + randomIn(B.INNER_FLICKER.every),
		flickAt = -10,
		flickBolt = 1,
	}
	state.hum = playSound(S.hum.id, handle, S.hum.volume, S.hum.speed, nil, true, 40)
	return state
end

local function stopHeld(state)
	if state.hum then
		state.hum:Destroy()
	end
	if state.grip and state.grip.Parent and state.gripBase then
		state.grip.C0 = state.gripBase
	end
	if state.cloudWeld and state.cloudWeld.Parent and state.cloudBase then
		state.cloudWeld.C0 = state.cloudBase
	end
end

local function stepHeld(state, now)
	-- the little storm inside: the cloud turns and bobs; lightning flickers inside it now and then
	if state.cloudWeld and state.cloudBase then
		state.cloudWeld.C0 = state.cloudBase * CFrame.new(0, math.sin(now * 2.1) * 0.025, 0)
			* CFrame.Angles(math.sin(now * 1.7) * 0.07, now * 1.3, math.cos(now * 1.3) * 0.05)
	end
	if now >= state.nextFlick then
		state.flickAt = now
		state.flickBolt = rng:NextInteger(1, 2)
		state.nextFlick = now + randomIn(B.INNER_FLICKER.every)
	end
	local f = now - state.flickAt
	local on = (f < 0.05) or (f > 0.08 and f < 0.13)
	for index, bolt in state.bolts do
		if bolt then
			bolt.Transparency = if on and index == state.flickBolt then 0 else 1
		end
	end
	if state.light then
		state.light.Brightness = 1 + 0.25 * math.sin(now * 3) + (if on then 4 else 0)
	end
	-- the shake: the bottle jerks in the hand for a moment, with a rattle
	if now >= state.nextShake then
		state.shakeAt = now
		state.nextShake = now + randomIn(B.SHAKE.every)
		playSound(S.shake.id, state.handle, S.shake.volume, S.shake.speed, S.shake.seconds, false, 50)
	end
	local k = (now - state.shakeAt) / B.SHAKE.seconds
	if state.grip and state.grip.Parent and state.gripBase then
		if k >= 0 and k < 1 then
			local a = math.rad(B.SHAKE.angle) * (1 - k)
			state.grip.C0 = state.gripBase * CFrame.Angles(a * math.sin(k * 55), a * 0.4 * math.sin(k * 37), a * math.cos(k * 47))
		else
			state.grip.C0 = state.gripBase
		end
	end
end

local sent = setmetatable({}, { __mode = "k" })
local function wire(tool)
	if sent[tool] ~= nil or not tool:IsA("Tool") or not tool:GetAttribute("ThunderBottle") then
		return
	end
	sent[tool] = false
	tool.Activated:Connect(function()
		if sent[tool] or tool:GetAttribute("Used") then
			return
		end
		sent[tool] = true
		remote:FireServer("release", tool)
		task.delay(2, function()
			if tool.Parent then
				sent[tool] = false -- the server said no (cooldown): it can be tried again
			end
		end)
	end)
end
local function watchCharacter(character)
	character.ChildAdded:Connect(wire)
	for _, child in character:GetChildren() do
		wire(child)
	end
end
player.CharacterAdded:Connect(watchCharacter)
if player.Character then
	watchCharacter(player.Character)
end

RunService.RenderStepped:Connect(function()
	local now = os.clock()
	local camera = workspace.CurrentCamera
	local seen = {}
	for _, who in Players:GetPlayers() do
		local character = who.Character
		local tool = character and character:FindFirstChildOfClass("Tool")
		if tool and tool:GetAttribute("ThunderBottle") and not tool:GetAttribute("Used") then
			local handle = tool:FindFirstChild("Handle")
			if handle and camera and (camera.CFrame.Position - handle.Position).Magnitude < NEAR then
				seen[tool] = true
				if not held[tool] then
					held[tool] = startHeld(tool, character) or false
				end
				if held[tool] then
					stepHeld(held[tool], now)
				end
			end
		end
	end
	for tool, state in held do
		if not seen[tool] then
			if state then
				stopHeld(state)
			end
			held[tool] = nil
		end
	end
end)

-- ---------- the bottle set down (a copy of the tool's model, anchored) ----------
local function placedBottle(palette)
	local model = Instance.new("Model")
	model.Name = "ThunderBottlePlaced"
	local assets = ReplicatedStorage:FindFirstChild("ThunderBottleAssets")
	local glass = assets and assets:FindFirstChild("Bottle_Glass")
	local parts, offsets = {}, {}
	local function add(name, part, offset)
		part.Name = name
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Parent = model
		parts[name] = part
		offsets[name] = offset
	end
	if glass then
		for _, source in assets:GetChildren() do
			if source:IsA("BasePart") then
				local p = source:Clone()
				p.Size *= SCALE
				local rel = glass.CFrame:ToObjectSpace(source.CFrame)
				add(source.Name, p, CFrame.new(rel.Position * SCALE) * rel.Rotation)
			end
		end
	else
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(1.4, 1, 1) * SCALE
		add("Bottle_Glass", p, CFrame.Angles(0, 0, math.rad(90)))
		local c = Instance.new("Part")
		c.Shape = Enum.PartType.Cylinder
		c.Size = Vector3.new(0.3, 0.5, 0.5) * SCALE
		add("Bottle_Cork", c, CFrame.new(0, 0.85 * SCALE, 0) * CFrame.Angles(0, 0, math.rad(90)))
		local k = Instance.new("Part")
		k.Shape = Enum.PartType.Ball
		k.Size = Vector3.new(0.7, 0.45, 0.7) * SCALE
		add("Cloud_Core", k, CFrame.new(0, 0.2 * SCALE, 0))
	end
	for name, p in parts do
		if name == "Bottle_Glass" then
			p.Material, p.Color, p.Transparency = Enum.Material.Glass, Color3.fromRGB(200, 225, 255), 0.6
		elseif name == "Bottle_Cork" then
			p.Material, p.Color = Enum.Material.Wood, Color3.fromRGB(150, 98, 52)
		elseif name == "Bottle_Wire" then
			p.Material, p.Color = Enum.Material.Metal, Color3.fromRGB(150, 155, 162)
		elseif name == "Bottle_Stones" then
			p.Material, p.Color = Enum.Material.Slate, Color3.fromRGB(30, 34, 44)
		elseif name == "Cloud_Core" then
			p.Material, p.Color = Enum.Material.SmoothPlastic, palette.INNER
		elseif name:sub(1, 10) == "Lightning_" then
			p.Material, p.Color, p.Transparency = Enum.Material.Neon, palette.BOLT_CORE, 1
		end
	end
	local light = Instance.new("PointLight")
	light.Color = palette.INNER_GLOW
	light.Range = 9
	light.Brightness = 1.2
	light.Shadows = false
	light.Parent = parts.Bottle_Glass
	local height = (parts.Bottle_Glass.Size.Y)
	return { model = model, parts = parts, offsets = offsets, light = light, height = height }
end

local function place(bottle, cf)
	for name, p in bottle.parts do
		if not bottle.loose or not bottle.loose[name] then
			p.CFrame = cf * bottle.offsets[name]
		end
	end
end

-- ---------- effects pieces ----------
local function anchorPart(name, size, cf, parent)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Parent = parent or workspace
	return p
end
local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	for k, v in props do
		e[k] = v
	end
	e.Parent = parent
	return e
end

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { workspace.Terrain }
local function ground(position)
	local hit = workspace:Raycast(position + Vector3.new(0, 20, 0), Vector3.new(0, -80, 0), groundParams)
	return if hit then hit.Position else position
end

-- a lightning strike hitting the ground: blinding flash, a light, sparks and dust thrown up, a scorch ring, thunder
local function groundStrike(point, palette, strength, loud)
	point = ground(point)
	strength = strength or 1
	local holder = anchorPart("GroundStrike", Vector3.new(1, 1, 1), CFrame.new(point + Vector3.new(0, 0.4, 0)))
	local flash = Instance.new("Part")
	flash.Shape = Enum.PartType.Ball
	flash.Material = Enum.Material.Neon
	flash.Color = palette.FLASH_COLOR
	flash.Size = Vector3.new(2, 2, 2) * strength
	flash.CFrame = holder.CFrame
	flash.Anchored, flash.CanCollide, flash.CanQuery, flash.CanTouch, flash.CastShadow = true, false, false, false, false
	flash.Transparency = 0.05
	flash.Parent = holder
	TweenService:Create(flash, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(7, 7, 7) * strength, Transparency = 1 }):Play()
	local light = Instance.new("PointLight")
	light.Color = palette.FLASH_COLOR
	light.Range = 40
	light.Brightness = 8 * strength
	light.Parent = holder
	TweenService:Create(light, TweenInfo.new(0.35), { Brightness = 0 }):Play()
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Material = Enum.Material.Neon
	ring.Color = palette.BOLT_GLOW
	ring.Size = Vector3.new(0.15, 1, 1)
	ring.CFrame = CFrame.new(point + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.CastShadow = true, false, false, false, false
	ring.Transparency = 0.2
	ring.Parent = holder
	TweenService:Create(ring, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.15, 14 * strength, 14 * strength), Transparency = 1 }):Play()
	if not reduced() then
		local at = Instance.new("Attachment")
		at.Parent = holder
		emitter(at, {
			Texture = SPARK, Color = ColorSequence.new(palette.FLASH_COLOR, palette.GLOW_COLOR), LightEmission = 1,
			Size = NS(0, 0.6, 1, 0), Lifetime = NumberRange.new(0.3, 0.7), Speed = NumberRange.new(10, 26),
			SpreadAngle = Vector2.new(70, 70), Acceleration = Vector3.new(0, -40, 0), EmissionDirection = Enum.NormalId.Top,
		}):Emit(math.floor(30 * strength))
		emitter(at, {
			Texture = SMOKE, Color = ColorSequence.new(Color3.fromRGB(150, 130, 105)), LightInfluence = 1,
			Size = NS(0, 2, 1, 6), Transparency = NS(0, 0.5, 1, 1), Lifetime = NumberRange.new(0.8, 1.4),
			Speed = NumberRange.new(4, 9), SpreadAngle = Vector2.new(80, 80), Drag = 3, EmissionDirection = Enum.NormalId.Top,
			Rotation = NumberRange.new(0, 360),
		}):Emit(6)
	end
	if loud ~= false then
		playSound(S.cracks[rng:NextInteger(1, #S.cracks)], point, S.crackVolume * math.clamp(strength, 0.6, 1.2), 1, S.crackSeconds, false, 400)
		playSound(S.zaps[rng:NextInteger(1, #S.zaps)], point, S.zapVolume, 1, nil, false, 120)
	end
	Debris:AddItem(holder, 1.6)
end

-- a quick extra bolt from the cloud base to a spot on the ground
local function extraBolt(top, point, palette)
	local folder = Instance.new("Folder")
	folder.Name = "ExtraBolt"
	folder.Parent = workspace
	local steps = 10
	local last = top
	local segs = {}
	for k = 1, steps do
		local p = top:Lerp(point, k / steps)
		if k < steps then
			p += Vector3.new(rng:NextNumber(-1.6, 1.6), 0, rng:NextNumber(-1.6, 1.6))
		end
		for _, spec in { { 0.3, palette.BOLT_CORE, 0 }, { 0.9, palette.BOLT_GLOW, 0.5 } } do
			local s = Instance.new("Part")
			s.Material = Enum.Material.Neon
			s.Color = spec[2]
			s.Transparency = spec[3]
			s.Size = Vector3.new(spec[1], spec[1], (p - last).Magnitude + spec[1] * 0.5)
			s.CFrame = CFrame.lookAt((last + p) / 2, p)
			s.Anchored, s.CanCollide, s.CanQuery, s.CanTouch, s.CastShadow = true, false, false, false, false
			s.Parent = folder
			table.insert(segs, { s, spec[3] })
		end
		last = p
	end
	-- strike, near-off, strike again, gone (the pass storm's bolt flicker)
	local started = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local f = (os.clock() - started) * 30
		local k = if f < 1 then 1 elseif f < 2 then 0.15 elseif f < 3 then 0.9 elseif f < 5 then 0.4 * (1 - (f - 3) / 2) else 0
		for _, s in segs do
			s[1].Transparency = 1 - k * (1 - s[2])
		end
		if f >= 5 then
			conn:Disconnect()
			folder:Destroy()
		end
	end)
end

-- ---------- the release ----------
local storms = {} -- [key] = palette, while a bottle storm plays (for its ground strikes)
strikeEvent.Event:Connect(function(key, point, strength)
	local palette = storms[key]
	if palette then
		groundStrike(point, palette, strength)
	end
end)

local function handOf(owner)
	local character = owner and owner.Character
	local hand = character and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm") or character:FindFirstChild("HumanoidRootPart"))
	return hand and hand.Position
end

local function release(owner, variant, position, seed)
	local palette = B.palette(variant)
	local T = B.Timing
	local camera = workspace.CurrentCamera
	if player:GetAttribute("OnTitle") == true or not camera or (camera.CFrame.Position - position).Magnitude > 400 then
		return
	end
	local key = "bottle" .. tostring(seed)
	local srng = Random.new(seed) -- the same extra strikes on every screen
	local bottle = placedBottle(palette)
	bottle.loose = {}
	local from = handOf(owner) or (position + Vector3.new(0, 3, 0))
	local restCF = CFrame.new(position + Vector3.new(0, bottle.height / 2 - 0.05, 0)) * CFrame.Angles(0, srng:NextNumber(0, math.pi * 2), 0)
	place(bottle, CFrame.new(from))
	bottle.model.Parent = workspace
	local neck = bottle.parts.Bottle_Cork
	local cloud = bottle.parts.Cloud_Core
	local bolts = { bottle.parts.Lightning_A, bottle.parts.Lightning_B }
	local effectsFolder = Instance.new("Folder")
	effectsFolder.Name = "ThunderBottleRelease"
	effectsFolder.Parent = workspace
	local soundAt = position + Vector3.new(0, 4, 0)
	local where = position -- the ground point under the storm: the bottle's place, then its owner's feet
	local rumble = playSound(S.rumble.id, soundAt, 0.05, S.rumble.speed, nil, true, 300)
	fadeSound(rumble, T.pop, S.rumble.volume)
	playSound(S.shake.id, position, S.shake.volume, 1.1, 1, false, 60)

	local escaping, streamEmitter, swirl
	local popped, escaped, stormed, rainSound, windSound = false, false, false, nil, nil
	local total = T.storm + 0.8 + B.LENGTH + 0.9
	local nextStrike = T.storm + 0.8 + randomIn(B.STRIKES.every)
	local splashes, fog, dust
	local corkVelocity, corkSpin, corkResting = Vector3.zero, Vector3.zero, false
	local started = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - started
		if stormed then
			where = Storm.chase(where, owner, dt)
			for _, s in { rumble, rainSound, windSound } do
				if s and s.Parent and s.Parent:IsA("Attachment") then
					s.Parent.WorldPosition = where + Vector3.new(0, 4, 0)
				end
			end
			if splashes then
				local floor = ground(where)
				splashes.Parent.CFrame = CFrame.new(floor + Vector3.new(0, 0.3, 0))
				fog.Parent.CFrame = CFrame.new(floor + Vector3.new(0, 2.5, 0))
				dust.Parent.CFrame = CFrame.new(floor + Vector3.new(0, 1.5, 0))
			end
		end
		-- 1 set down: from the hand to the ground on a little arc
		if t < T.place then
			local k = t / T.place
			k = k * k * (3 - 2 * k)
			local p = from:Lerp(restCF.Position, k) + Vector3.new(0, math.sin(k * math.pi) * 1.2, 0)
			place(bottle, CFrame.new(p) * restCF.Rotation)
		elseif t < T.pop then
			-- 2 it rattles harder and harder, the light swells
			local k = (t - T.place) / (T.pop - T.place)
			local a = math.rad(2 + 10 * k)
			place(bottle, restCF * CFrame.Angles(a * math.sin(t * 60), 0, a * math.cos(t * 47)))
			bottle.light.Brightness = 1.2 + 5 * k
		else
			place(bottle, restCF)
		end
		-- inner lightning: faster and faster until the cork goes
		if not escaped then
			local rate = if t < T.place then 3 else 10
			local on = math.sin(t * rate * 6.3) > 0.6
			for index, bolt in bolts do
				if bolt then
					bolt.Transparency = if on and (index == 1) == (math.sin(t * 13) > 0) then 0 else 1
				end
			end
			if cloud then
				cloud.CFrame = restCF * bottle.offsets.Cloud_Core * CFrame.Angles(0, t * 4, 0)
			end
		end
		-- 3 the cork pops
		if t >= T.pop and not popped then
			popped = true
			bottle.loose.Bottle_Cork = true
			corkVelocity = Vector3.new(srng:NextNumber(-4, 4), 26, srng:NextNumber(-4, 4))
			corkSpin = Vector3.new(srng:NextNumber(-12, 12), srng:NextNumber(-6, 6), srng:NextNumber(-12, 12))
			playSound(S.pop.id, position, S.pop.volume, S.pop.speed, nil, false, 120)
			playSound(S.deep.id, soundAt, S.deep.volume, S.deep.speed, 6, false, 400)
			local at = Instance.new("Attachment")
			at.Parent = anchorPart("Neck", Vector3.one, CFrame.new(neck.Position), effectsFolder)
			emitter(at, {
				Texture = SPARK, Color = ColorSequence.new(palette.FLASH_COLOR, palette.GLOW_COLOR), LightEmission = 1,
				Size = NS(0, 0.5, 1, 0), Lifetime = NumberRange.new(0.3, 0.7), Speed = NumberRange.new(6, 16),
				SpreadAngle = Vector2.new(50, 50), Acceleration = Vector3.new(0, -20, 0), EmissionDirection = Enum.NormalId.Top,
			}):Emit(28)
			bottle.light.Brightness = 8
			TweenService:Create(bottle.light, TweenInfo.new(1.5), { Brightness = 0.6 }):Play()
		end
		if popped and neck.Parent and not corkResting then
			local dt = 1 / 60
			corkVelocity += Vector3.new(0, -60 * dt, 0)
			neck.CFrame = (neck.CFrame + corkVelocity * dt) * CFrame.Angles(corkSpin.X * dt, corkSpin.Y * dt, corkSpin.Z * dt)
			local floor = position.Y + neck.Size.Y / 2
			if neck.Position.Y < floor and corkVelocity.Y < 0 then
				-- bounce on the sand, then lie still
				neck.CFrame = neck.CFrame + Vector3.new(0, floor - neck.Position.Y, 0)
				corkVelocity = Vector3.new(corkVelocity.X * 0.4, -corkVelocity.Y * 0.3, corkVelocity.Z * 0.4)
				corkSpin *= 0.5
				if corkVelocity.Y < 2 then
					corkResting = true
				end
			end
		end
		-- 4 the cloud streams out of the neck and grows into the storm above
		if t >= T.escape and not escaping then
			escaping = cloud and cloud:Clone()
			if escaping then
				escaping.Parent = effectsFolder
			end
			if cloud then
				TweenService:Create(cloud, TweenInfo.new(0.5), { Transparency = 1 }):Play()
			end
			playSound(S.whoosh.id, soundAt, S.whoosh.volume, S.whoosh.speed, S.whoosh.seconds, false, 300)
			local mouth = restCF * CFrame.new(0, bottle.height / 2, 0)
			local at = Instance.new("Attachment")
			at.Parent = anchorPart("Stream", Vector3.new(0.4, 0.2, 0.4), mouth, effectsFolder)
			streamEmitter = emitter(at, {
				Texture = SMOKE, Color = ColorSequence.new(palette.CLOUD_BODY, palette.CLOUD_LIT), LightInfluence = 0.2, LightEmission = 0.15,
				Size = NS(0, 0.4, 0.5, 3, 1, 7), Transparency = NS(0, 0.25, 0.7, 0.45, 1, 1), Lifetime = NumberRange.new(0.9, 1.4),
				Speed = NumberRange.new(14, 22), SpreadAngle = Vector2.new(12, 12), Drag = 0.6, Rotation = NumberRange.new(0, 360),
				RotSpeed = NumberRange.new(-80, 80), EmissionDirection = Enum.NormalId.Top, Rate = if reduced() then 25 else 70,
			})
			swirl = emitter(at, {
				Texture = SPARK, Color = ColorSequence.new(palette.GLOW_COLOR), LightEmission = 1, Size = NS(0, 0.4, 1, 0),
				Lifetime = NumberRange.new(0.6, 1), Speed = NumberRange.new(8, 16), SpreadAngle = Vector2.new(25, 25),
				EmissionDirection = Enum.NormalId.Top, Rate = 30,
			})
		end
		if escaping and escaping.Parent and t < T.grown + 0.8 then
			local k = math.clamp((t - T.escape) / (T.grown - T.escape), 0, 1)
			local e = 1 - (1 - k) * (1 - k)
			local widthNow = 0.6 + 23 * e
			local base = escaping.Size / math.max(escaping.Size.X, 0.01)
			escaping.Size = base * widthNow
			local from = restCF.Position + Vector3.new(0, bottle.height / 2, 0)
			local to = where + Vector3.new(0, B.HEIGHT, 0)
			escaping.CFrame = CFrame.new(from:Lerp(to, e)) * CFrame.Angles(0, t * 1.5, 0)
			escaping.Color = palette.CLOUD_SHADOW:Lerp(palette.CLOUD_BODY, e)
			-- solid while small, then it dissolves into the storm's soft cloud
			escaping.Transparency = if t < T.storm + 0.4 then 0.05 + 0.25 * e else math.clamp(0.3 + (t - T.storm - 0.4) / 1.2, 0, 1)
		elseif escaping and escaping.Parent then
			escaping:Destroy()
		end
		if streamEmitter and t >= T.grown then
			streamEmitter.Enabled = false
			swirl.Enabled = false
		end
		-- 5 the storm
		if t >= T.storm and not stormed then
			stormed = true
			escaped = true
			for _, bolt in bolts do
				if bolt then
					bolt.Transparency = 1
				end
			end
			storms[key] = palette
			playStorm:Fire(owner, { key = key, position = position, palette = palette, height = B.HEIGHT, follow = true })
			rainSound = playSound(S.rain.id, soundAt, 0, S.rain.speed, nil, true, 260)
			windSound = playSound(S.wind.id, soundAt, 0, S.wind.speed, nil, true, 260)
			fadeSound(rainSound, 1.5, S.rain.volume)
			fadeSound(windSound, 1.5, S.wind.volume)
			if not reduced() then
				local size = B.RAIN.size
				-- rain splashes on the ground under the storm
				splashes = emitter(anchorPart("Splashes", Vector3.new(size, 0.2, size), CFrame.new(position + Vector3.new(0, 0.3, 0)), effectsFolder), {
					Texture = SPLASH, Color = ColorSequence.new(Color3.fromRGB(215, 235, 255)), LightInfluence = 0.8,
					Size = NS(0, 0.3, 1, 0.9), Transparency = NS(0, 0.35, 1, 1), Lifetime = NumberRange.new(0.18, 0.3),
					Speed = NumberRange.new(0.5, 1.5), EmissionDirection = Enum.NormalId.Top, Shape = Enum.ParticleEmitterShape.Box,
					ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
				})
				-- low fog rolling under the storm, in its colours
				fog = emitter(anchorPart("Fog", Vector3.new(size + 10, 4, size + 10), CFrame.new(position + Vector3.new(0, 2.5, 0)), effectsFolder), {
					Texture = SMOKE, Color = ColorSequence.new(palette.FOG), LightInfluence = 0.6,
					Size = NS(0, 9, 1, 15), Transparency = NS(0, 1, 0.3, 0.86, 0.7, 0.88, 1, 1), Lifetime = NumberRange.new(4, 6),
					Speed = NumberRange.new(0.5, 1.5), SpreadAngle = Vector2.new(180, 20), Rotation = NumberRange.new(0, 360),
					RotSpeed = NumberRange.new(-8, 8), Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
					Acceleration = Vector3.new(1.2, 0, 0.6),
				})
				-- wind: sand blown sideways
				dust = emitter(anchorPart("Wind", Vector3.new(size, 3, size), CFrame.new(position + Vector3.new(0, 1.5, 0)), effectsFolder), {
					Texture = SMOKE, Color = ColorSequence.new(Color3.fromRGB(205, 175, 130)), LightInfluence = 1,
					Size = NS(0, 0.6, 1, 2.2), Transparency = NS(0, 1, 0.3, 0.75, 1, 1), Lifetime = NumberRange.new(1.2, 2),
					Speed = NumberRange.new(0, 1), Acceleration = Vector3.new(16, 0, 7), Rotation = NumberRange.new(0, 360),
					Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
				})
			end
		end
		local inStorm = t >= T.storm + 0.8 and t < T.storm + 0.8 + B.LENGTH
		if splashes then
			splashes.Rate = if inStorm then 90 else 0
			fog.Rate = if inStorm then 5 else 0
			dust.Rate = if inStorm then 10 else 0
		end
		-- extra ground strikes at random spots under the storm (same on every screen)
		if inStorm and t >= nextStrike then
			nextStrike = t + randomIn(B.STRIKES.every)
			local a = srng:NextNumber(0, math.pi * 2)
			local d = math.sqrt(srng:NextNumber()) * B.STRIKES.radius
			local spot = ground(where + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d))
			local top = where + Vector3.new(srng:NextNumber(-8, 8), B.HEIGHT - 3, srng:NextNumber(-3, 3))
			extraBolt(top, spot, palette)
			groundStrike(spot, palette, srng:NextNumber(0.6, 1), true)
		end
		-- the end: sounds fade, the empty bottle and the effects go
		if t >= total - 1.2 and rainSound and rainSound.Volume > 0 and not rainSound:GetAttribute("Fading") then
			rainSound:SetAttribute("Fading", true)
			fadeSound(rainSound, 1.2, 0)
			fadeSound(windSound, 1.2, 0)
			fadeSound(rumble, 1.2, 0)
		end
		if t >= total then
			conn:Disconnect()
			storms[key] = nil
			for _, s in { rainSound, windSound, rumble } do
				if s and s.Parent then
					local holder = s.Parent
					if holder:IsA("Attachment") then
						holder:Destroy()
					else
						s:Destroy()
					end
				end
			end
			for _, p in bottle.parts do
				TweenService:Create(p, TweenInfo.new(1), { Transparency = 1 }):Play()
			end
			Debris:AddItem(bottle.model, 1.1)
			effectsFolder:Destroy()
		end
	end)
end

remote.OnClientEvent:Connect(function(action, a, b, c, d)
	if action == "release" and typeof(a) == "Instance" and B.valid(b) and typeof(c) == "Vector3" then
		release(a, b, c, tonumber(d) or 1)
	elseif action == "notice" and type(a) == "string" then
		pcall(StarterGui.SetCore, StarterGui, "SendNotification", { Title = "Thunder Cloud", Text = a, Duration = 4 })
	end
end)
