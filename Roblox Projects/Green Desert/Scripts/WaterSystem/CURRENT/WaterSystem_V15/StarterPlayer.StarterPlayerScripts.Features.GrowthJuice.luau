-- GrowthJuice: restored ground comes alive on screen (roadmap Phase 7, plant growth animations). Each newly restored
-- cell's grass and flowers spring up from the ground with a little bounce (the server already ripples the cells
-- outward from the water); a new sapling or bush grows from nothing; a plant that grows a stage gives off sparkles.
-- Only near the camera; skipped with the Settings switch ReducedEffects. The server's sizes are always where it ends.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local NEAR = 160
-- (2026-12-06, owner: "make the growing/connecting of the grass patches more smooth and satisfying") each blade,
-- leaf and flower now springs up on its own beat (STAGGER apart, the tallest last), over a little longer, with a soft
-- sway as it settles, and a few leaf flecks puff out of the ground with the first cells of a pour
local SECONDS = 0.6
local STAGGER = 0.035
local lastFleck = 0

local function backOut(t)
	local c = 1.7
	t -= 1
	return 1 + (c + 1) * t * t * t + c * t * t
end

local function near(position)
	return (workspace.CurrentCamera.CFrame.Position - position).Magnitude < NEAR
end

-- ---------- (2026-12-06, owner's grass & wildflower growth brief) the Blender meadow's growth ----------
-- A cell of the Blender meadow (Vegetation: parts with the attribute VegKind) grows in five beats over about 1.2 s:
-- 1 impact (0-0.15 s): droplets, a small ring and a green glow where the water landed; 2 sprouting (0.15-0.35 s):
-- the patch's blades start up from the ground, green motes rise; 3 growth (0.35-0.65 s): the grass reaches up and
-- out, leaves drift up, soft light rays; 4 bloom (0.65-0.9 s): the flowers open one by one, petals float; 5 complete
-- (0.9-1.2 s): a green energy ring sweeps out, a few glowing motes, everything settles and fades. Cells landing
-- together share one set of effects (a burst), so a big pour is not a storm of particles. Each sound is its own
-- asset with its own volume, pitch jitter and cooldown (SOUNDS), in the Effects sound group (the volume slider).
-- ReducedEffects keeps the growth but drops the particles, lights and sounds.
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local TEX = {
	Leaf = "rbxassetid://113126461860557", Petal = "rbxassetid://78628809189434", Sparkle = "rbxassetid://136436762037661",
	Ring = "rbxassetid://113479847790969", Glow = "rbxassetid://138576468321958", Ray = "rbxassetid://88280245119418",
}
-- volume, playback speed, +- pitch jitter, seconds before it can play again, seconds it plays (then fades)
local SOUNDS = {
	Impact = { id = "rbxassetid://9117942768", volume = 0.16, speed = 1.15, jitter = 0.12, cooldown = 0.2, length = 0.4 }, -- Pro Sound Effects: Puddle Impact Small 1
	Grow = { id = "rbxassetid://9114518260", volume = 0.3, speed = 1.1, jitter = 0.12, cooldown = 0.3, length = 0.8 }, -- Pro Sound Effects: Foliage Movement 2
	Bloom = { id = "rbxassetid://135385970610304", volume = 0.12, speed = 1.1, jitter = 0.15, cooldown = 0.7, length = 0.6 }, -- Twinkle08
	Complete = { id = "rbxassetid://9125646918", volume = 0.12, speed = 1.15, jitter = 0.08, cooldown = 1.2, length = 1.0 }, -- Pro Sound Effects: Magic Whooshes Shimmering 7
}
local AMBIENT = { id = "rbxassetid://9112832297", volume = 0.22, reach = 45, full = 160 } -- Pro Sound Effects: Mountain Birds 2 (loop)
local GREEN = Color3.fromRGB(110, 230, 90)
local GOLD = Color3.fromRGB(230, 240, 120)
local PETALS = { Color3.fromRGB(255, 137, 189), Color3.fromRGB(255, 212, 79), Color3.fromRGB(255, 255, 255), Color3.fromRGB(165, 85, 247), Color3.fromRGB(76, 195, 255) }
-- when each kind starts growing and for how long (seconds)
local TIMING = { patch = { 0.15, 0.08, 0.5 }, grass = { 0.18, 0.1, 0.5 }, leaf = { 0.2, 0.12, 0.45 }, flower = { 0.62, 0.22, 0.32 } }
local MAX_BURSTS = 5
local TAU_ = math.pi * 2
local BURST_JOIN = 10 -- studs: cells this close to a fresh burst share it

local soundAt = {}
local function effectsGroup()
	return SoundService:FindFirstChild("Effects")
end
local function playSound(name, anchor)
	local def = SOUNDS[name]
	local now = os.clock()
	if now - (soundAt[name] or 0) < def.cooldown then
		return
	end
	soundAt[name] = now
	local s = Instance.new("Sound")
	s.SoundId = def.id
	s.Volume = def.volume
	s.PlaybackSpeed = def.speed + (math.random() * 2 - 1) * def.jitter
	s.RollOffMaxDistance = 90
	s.SoundGroup = effectsGroup()
	s.Parent = anchor
	s:Play()
	task.delay(def.length, function()
		if s.Parent then
			TweenService:Create(s, TweenInfo.new(0.25), { Volume = 0 }):Play()
			Debris:AddItem(s, 0.3)
		end
	end)
end

local function emitter(attachment, props)
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	e.LightEmission = props.light or 0.4
	e.Texture = props.texture
	e.Color = props.color
	e.Size = props.size
	e.Transparency = props.transparency or NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.2), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = props.lifetime
	e.Speed = props.speed
	e.SpreadAngle = props.spread or Vector2.new(40, 40)
	e.EmissionDirection = Enum.NormalId.Top
	e.Acceleration = props.acceleration or Vector3.zero
	e.Drag = props.drag or 0
	e.Rotation = props.rotation or NumberRange.new(0, 360)
	e.RotSpeed = props.rotSpeed or NumberRange.new(-90, 90)
	e.Orientation = props.orientation or Enum.ParticleOrientation.FacingCamera
	e.Shape = props.shape or Enum.ParticleEmitterShape.Disc
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.LockedToPart = false
	e.Parent = attachment
	return e
end

-- A flat ring on the ground that grows from `from` to `to` studs across over `seconds`, fading out.
local function groundRing(position, from, to, seconds, color, startAlpha)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(from, 0.05, from)
	p.CFrame = CFrame.new(position + Vector3.new(0, 0.12, 0))
	local d = Instance.new("Decal")
	d.Texture = TEX.Ring
	d.Face = Enum.NormalId.Top
	d.Color3 = color
	d.Transparency = startAlpha
	d.Parent = p
	p.Parent = workspace
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(p, info, { Size = Vector3.new(to, 0.05, to) }):Play()
	TweenService:Create(d, info, { Transparency = 1 }):Play()
	Debris:AddItem(p, seconds + 0.1)
end

local bursts = {}
local function newBurst(position, hasFlowers)
	local anchor = Instance.new("Part")
	anchor.Anchored, anchor.CanCollide, anchor.CanTouch, anchor.CanQuery, anchor.CastShadow = true, false, false, false, false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(4, 0.2, 4)
	anchor.Position = position + Vector3.new(0, 0.2, 0)
	local at = Instance.new("Attachment")
	at.Parent = anchor
	local light = Instance.new("PointLight")
	light.Color = GREEN
	light.Brightness = 0
	light.Range = 12
	light.Shadows = false
	light.Parent = anchor
	anchor.Parent = workspace
	local burst = { position = position, born = os.clock(), flowers = hasFlowers, anchor = anchor }
	table.insert(bursts, burst)
	local droplets = emitter(at, { texture = TEX.Sparkle, light = 0.3, color = ColorSequence.new(Color3.fromRGB(190, 230, 255)),
		size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.28), NumberSequenceKeypoint.new(1, 0.05) }), lifetime = NumberRange.new(0.3, 0.5),
		speed = NumberRange.new(5, 9), spread = Vector2.new(70, 70), acceleration = Vector3.new(0, -35, 0) })
	local motes = emitter(at, { texture = TEX.Glow, light = 0.8, color = ColorSequence.new(GREEN, GOLD),
		size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(0.5, 0.22), NumberSequenceKeypoint.new(1, 0) }), lifetime = NumberRange.new(0.7, 1.1),
		speed = NumberRange.new(1.5, 3.5), spread = Vector2.new(25, 25), acceleration = Vector3.new(0, 1.5, 0), drag = 1 })
	local leaves = emitter(at, { texture = TEX.Leaf, light = 0.1, color = ColorSequence.new(Color3.fromRGB(110, 200, 70), Color3.fromRGB(170, 225, 100)),
		size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0.22) }), lifetime = NumberRange.new(0.9, 1.3),
		speed = NumberRange.new(3, 5), spread = Vector2.new(45, 45), acceleration = Vector3.new(0, -2.5, 0), drag = 2, rotSpeed = NumberRange.new(-200, 200) })
	local petals = emitter(at, { texture = TEX.Petal, light = 0.15, color = ColorSequence.new(PETALS[math.random(#PETALS)]),
		size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22), NumberSequenceKeypoint.new(1, 0.16) }), lifetime = NumberRange.new(0.9, 1.4),
		speed = NumberRange.new(2, 4), spread = Vector2.new(60, 60), acceleration = Vector3.new(0, -2, 0), drag = 2.5, rotSpeed = NumberRange.new(-160, 160) })
	local rays = emitter(at, { texture = TEX.Ray, light = 1, color = ColorSequence.new(Color3.fromRGB(170, 255, 140)),
		transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(1, 1) }),
		size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.2), NumberSequenceKeypoint.new(1, 3) }), lifetime = NumberRange.new(0.5, 0.7),
		speed = NumberRange.new(0.2, 0.5), spread = Vector2.new(8, 8), rotation = NumberRange.new(0, 0), rotSpeed = NumberRange.new(0, 0),
		orientation = Enum.ParticleOrientation.FacingCameraWorldUp })
	local sparkles = emitter(at, { texture = TEX.Sparkle, light = 1, color = ColorSequence.new(GOLD, GREEN),
		size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.35), NumberSequenceKeypoint.new(1, 0) }), lifetime = NumberRange.new(0.6, 0.9),
		speed = NumberRange.new(1, 3), spread = Vector2.new(50, 50), acceleration = Vector3.new(0, 2, 0) })
	-- 1 impact
	droplets:Emit(10)
	groundRing(position, 0.6, 3.2, 0.3, Color3.fromRGB(200, 240, 255), 0.35)
	TweenService:Create(light, TweenInfo.new(0.15), { Brightness = 1.6 }):Play()
	playSound("Impact", anchor)
	-- 2 sprouting
	task.delay(0.15, function()
		motes.Rate = 26
		playSound("Grow", anchor)
	end)
	-- 3 growth
	task.delay(0.35, function()
		leaves:Emit(6)
		rays:Emit(3)
	end)
	task.delay(0.65, function()
		motes.Rate = 0
		-- 4 bloom
		if burst.flowers then
			for _ = 1, 2 do
				petals.Color = ColorSequence.new(PETALS[math.random(#PETALS)])
				petals:Emit(4)
			end
			playSound("Bloom", anchor)
		end
	end)
	-- 5 complete
	task.delay(0.9, function()
		groundRing(position, 1, 9, 0.55, GREEN, 0.25)
		sparkles:Emit(8)
		playSound("Complete", anchor)
		TweenService:Create(light, TweenInfo.new(0.5), { Brightness = 0 }):Play()
	end)
	Debris:AddItem(anchor, 2.6)
	return burst
end

local function joinBurst(position, hasFlowers)
	local now = os.clock()
	for index = #bursts, 1, -1 do
		if now - bursts[index].born > 0.6 then
			table.remove(bursts, index)
		end
	end
	for _, burst in bursts do
		if now - burst.born < 0.25 and (burst.position - position).Magnitude < BURST_JOIN then
			burst.flowers = burst.flowers or hasFlowers
			return
		end
	end
	if #bursts < MAX_BURSTS then
		newBurst(position, hasFlowers)
	end
end

local animating = setmetatable({}, { __mode = "k" }) -- parts growing now (the sway leaves them alone)
local meadow = {}
local function popMeadow(parts)
	local start = os.clock()
	local list, flowers, sumX, sumZ, minY = {}, false, 0, 0, math.huge
	for _, part in parts do
		local kind = part:GetAttribute("VegKind")
		local timing = TIMING[kind] or TIMING.patch
		local size, cf = part.Size, part.CFrame
		local base = cf * CFrame.new(0, -size.Y / 2, 0)
		table.insert(list, { part = part, size = size, base = base, kind = kind, delay = timing[1] + math.random() * timing[2], seconds = timing[3], sway = (math.random() - 0.5) * 0.12 })
		flowers = flowers or kind == "flower"
		sumX += base.X
		sumZ += base.Z
		minY = math.min(minY, base.Y)
		animating[part] = true
		part.Size = Vector3.new(size.X * 0.3, size.Y * 0.02, size.Z * 0.3)
		part.CFrame = base * CFrame.new(0, part.Size.Y / 2, 0)
	end
	table.insert(meadow, { list = list, start = start })
	if not player:GetAttribute("ReducedEffects") then
		joinBurst(Vector3.new(sumX / #parts, minY, sumZ / #parts), flowers)
	end
end

-- Grass and flowers: every part scales up from the ground point under the cell.
local popping = {}
local function popFolder(folder)
	local vegetation = {}
	for _, part in folder:GetChildren() do
		if part:IsA("BasePart") and part:GetAttribute("VegKind") then
			table.insert(vegetation, part)
		end
	end
	if #vegetation > 0 then
		if near(vegetation[1].Position) then
			popMeadow(vegetation)
		end
		return
	end
	if player:GetAttribute("ReducedEffects") then
		return
	end
	local parts, minY, sumX, sumZ = {}, math.huge, 0, 0
	for _, part in folder:GetDescendants() do
		if part:IsA("BasePart") then
			table.insert(parts, { part = part, cframe = part.CFrame, size = part.Size })
			minY = math.min(minY, part.Position.Y - part.Size.Y / 2)
			sumX += part.Position.X
			sumZ += part.Position.Z
		end
	end
	if #parts == 0 then
		return
	end
	local base = Vector3.new(sumX / #parts, minY, sumZ / #parts)
	if not near(base) then
		return
	end
	-- shorter parts first: grass, then leaves, then flower heads
	table.sort(parts, function(a, b)
		return a.cframe.Position.Y < b.cframe.Position.Y
	end)
	local start = os.clock() + math.random() * 0.1
	for index, p in parts do
		p.delay = math.min(index * STAGGER, 0.3)
		p.sway = (math.random() - 0.5) * 0.5
		p.part.Size = p.size * 0.05
		p.part.CFrame = CFrame.new(base) * p.cframe.Rotation
	end
	local item = { parts = parts, base = base, start = start }
	table.insert(popping, item)
	if os.clock() - lastFleck > 0.25 then
		lastFleck = os.clock()
		local anchor = Instance.new("Part")
		anchor.Size = Vector3.new(2, 0.2, 2)
		anchor.Transparency = 1
		anchor.Anchored = true
		anchor.CanCollide = false
		anchor.CanTouch = false
		anchor.CanQuery = false
		anchor.Position = base + Vector3.new(0, 0.3, 0)
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(Color3.fromRGB(120, 210, 90), Color3.fromRGB(190, 240, 120))
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
		e.Lifetime = NumberRange.new(0.5, 0.9)
		e.Speed = NumberRange.new(3, 6)
		e.SpreadAngle = Vector2.new(50, 50)
		e.EmissionDirection = Enum.NormalId.Top
		e.Acceleration = Vector3.new(0, -8, 0)
		e.Rate = 0
		e.Parent = anchor
		anchor.Parent = workspace
		e:Emit(8)
		game:GetService("Debris"):AddItem(anchor, 1.2)
	end
end

-- Saplings and bushes: the whole model grows from a tenth of its size, from its base (its bottom stays on the ground).
local growing = {}
-- Scales a model to `k` of its size `full`, moving it so its bottom stays where it was at full size.
local function scaleFromBase(item, k)
	item.model:ScaleTo(item.scale * k)
	item.model:PivotTo(item.pivot + Vector3.new(0, item.bottomOffset * (k - 1), 0))
end
local function popModel(model)
	if player:GetAttribute("ReducedEffects") or not model:IsA("Model") then
		return
	end
	-- (2026-12-06, streaming) a plant that streams in as the player walks up is not new: no pop
	local planted = model:GetAttribute("PlantedAt")
	if type(planted) == "number" and workspace:GetServerTimeNow() - planted > 3 then
		return
	end
	task.wait(0.1) -- let the server's first size arrive
	if not model.Parent or not near(model:GetPivot().Position) then
		return
	end
	local scale = model:GetScale()
	local pivot = model:GetPivot()
	-- the model's lowest point along the world's Y (its GetBoundingBox is turned with its pivot, an upright cylinder)
	local lowest = math.huge
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			local cf, half = part.CFrame, part.Size / 2
			local reach = math.abs(cf.RightVector.Y) * half.X + math.abs(cf.UpVector.Y) * half.Y + math.abs(cf.LookVector.Y) * half.Z
			lowest = math.min(lowest, cf.Position.Y - reach)
		end
	end
	local item = { model = model, scale = scale, start = os.clock(), pivot = pivot, bottomOffset = pivot.Position.Y - lowest }
	scaleFromBase(item, 0.1)
	table.insert(growing, item)
end

local function sparkle(model)
	if player:GetAttribute("ReducedEffects") or not model.Parent then
		return
	end
	local position = model:GetPivot().Position
	if not near(position) then
		return
	end
	local anchor = Instance.new("Part")
	anchor.Size = Vector3.new(2, 2, 2)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.Position = position + Vector3.new(0, 2, 0)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(Color3.fromRGB(170, 255, 130), Color3.fromRGB(255, 245, 150))
	emitter.LightEmission = 0.7
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
	emitter.Lifetime = NumberRange.new(0.8, 1.3)
	emitter.Speed = NumberRange.new(3, 7)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = Vector3.new(0, 3, 0)
	emitter.Rate = 0
	emitter.Parent = anchor
	anchor.Parent = workspace
	emitter:Emit(18)
	game:GetService("Debris"):AddItem(anchor, 2)
end

-- the meadow's growth: blades rise faster than they spread, then overshoot a little and settle
local function bloomOut(t)
	local c = 2.4
	t -= 1
	return 1 + (c + 1) * t * t * t + c * t * t
end
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	for index = #meadow, 1, -1 do
		local item = meadow[index]
		local done = true
		for _, p in item.list do
			local t = math.clamp((now - item.start - p.delay) / p.seconds, 0, 1)
			if t < 1 then
				done = false
			end
			if p.part.Parent and t > 0 then
				local sy, sxz
				if t >= 1 then
					sy, sxz = 1, 1
				elseif p.kind == "flower" then
					sy, sxz = math.max(bloomOut(t), 0.02), math.max(bloomOut(math.min(t * 1.15, 1)), 0.05)
				else
					sy, sxz = math.max(backOut(t), 0.02), 0.3 + 0.7 * math.min(t * 1.35, 1)
				end
				local size = Vector3.new(p.size.X * sxz, p.size.Y * sy, p.size.Z * sxz)
				local wobble = if t >= 1 then 0 else math.sin(t * math.pi * 2.5) * (1 - t) * p.sway
				p.part.Size = size
				p.part.CFrame = p.base * CFrame.Angles(wobble, 0, wobble * 0.7) * CFrame.new(0, size.Y / 2, 0)
			end
		end
		if done then
			for _, p in item.list do
				animating[p.part] = nil
			end
			table.remove(meadow, index)
		end
	end
	for index = #popping, 1, -1 do
		local item = popping[index]
		local done = true
		for _, p in item.parts do
			local t = math.clamp((now - item.start - p.delay) / SECONDS, 0, 1)
			if t < 1 then
				done = false
			end
			if p.part.Parent then
				local s = if t >= 1 then 1 else math.max(backOut(t), 0.05)
				local sway = if t >= 1 then 0 else math.sin(t * math.pi * 2) * (1 - t) * p.sway
				p.part.Size = p.size * s
				p.part.CFrame = CFrame.new(item.base + (p.cframe.Position - item.base) * s) * CFrame.Angles(sway, 0, sway * 0.6) * p.cframe.Rotation
			end
		end
		if done then
			table.remove(popping, index)
		end
	end
	for index = #growing, 1, -1 do
		local item = growing[index]
		local t = math.clamp((now - item.start) / (SECONDS * 1.6), 0, 1)
		if item.model.Parent then
			scaleFromBase(item, if t >= 1 then 1 else math.max(backOut(t), 0.1))
		end
		if t >= 1 then
			table.remove(growing, index)
		end
	end
end)

-- ---------- ambient motion and sound: the meadow near you sways in a soft breeze ----------
-- Each plant sways at its own speed and phase (flowers more than grass), with slow gusts rolling across the field; at
-- most MAX_SWAY plants within SWAY_REACH studs, moved together 30 times a second. A light outdoor loop (birds, air)
-- fades in with the amount of meadow around you.
local SWAY_REACH, MAX_SWAY = 45, 500
local swayList, swayCount, nearCount = {}, 0, 0
local rest = setmetatable({}, { __mode = "k" })
local function gatherSway()
	swayCount, nearCount = 0, 0
	local root = workspace:FindFirstChild("GroundDecor")
	if not root then
		return
	end
	local cam = workspace.CurrentCamera.CFrame.Position
	local calm = player:GetAttribute("ReducedEffects")
	for _, chunk in root:GetChildren() do
		local cell = chunk:FindFirstChildWhichIsA("Folder")
		local first = cell and cell:FindFirstChildWhichIsA("BasePart")
		if first and (first.Position - cam).Magnitude < SWAY_REACH + 45 then
			for _, c in chunk:GetChildren() do
				for _, part in c:GetChildren() do
					if part:IsA("BasePart") and part:GetAttribute("VegKind") and (part.Position - cam).Magnitude < SWAY_REACH then
						nearCount += 1
						if not calm and not animating[part] and swayCount < MAX_SWAY then
							if not rest[part] then
								local flower = part:GetAttribute("VegKind") == "flower"
								rest[part] = { cf = part.CFrame, h = part.Size.Y, phase = math.random() * TAU_, speed = 0.9 + math.random() * 0.8, amp = if flower then 0.05 else 0.016 }
							end
							swayCount += 1
							swayList[swayCount] = part
						end
					end
				end
			end
		end
	end
	for index = swayCount + 1, #swayList do
		swayList[index] = nil
	end
end

local ambient = Instance.new("Sound")
ambient.Name = "MeadowAmbience"
ambient.SoundId = AMBIENT.id
ambient.Looped = true
ambient.Volume = 0
ambient.Parent = SoundService
local nextGather, nextSway, ambientTarget = 0, 0, -1
local moveParts, moveFrames = {}, {}
RunService.Heartbeat:Connect(function()
	local now = os.clock()
	if now >= nextGather then
		nextGather = now + 0.5
		gatherSway()
		ambient.SoundGroup = effectsGroup()
		local target = if player:GetAttribute("OnTitle") == true then 0 else AMBIENT.volume * math.min(nearCount / AMBIENT.full, 1)
		if math.abs(target - ambientTarget) > 0.01 then
			ambientTarget = target
			if target > 0 and not ambient.IsPlaying then
				ambient:Play()
			end
			TweenService:Create(ambient, TweenInfo.new(1.5), { Volume = target }):Play()
		end
	end
	if now < nextSway or swayCount == 0 then
		return
	end
	nextSway = now + 1 / 30
	local n = 0
	for index = 1, swayCount do
		local part = swayList[index]
		local r = rest[part]
		if r and part.Parent and not animating[part] then
			local p = r.cf.Position
			local gust = math.sin(now * 0.45 + p.X * 0.04 + p.Z * 0.03) * 0.6 + 0.4
			local a = math.sin(now * r.speed + r.phase) * r.amp * (0.6 + gust)
			n += 1
			moveParts[n] = part
			moveFrames[n] = r.cf * CFrame.new(0, -r.h / 2, 0) * CFrame.Angles(a, 0, a * 0.6) * CFrame.new(0, r.h / 2, 0)
		end
	end
	for index = n + 1, #moveParts do
		moveParts[index] = nil
		moveFrames[index] = nil
	end
	if n > 0 then
		workspace:BulkMoveTo(moveParts, moveFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)

local restored = workspace:WaitForChild("Restored")
local plants = restored:WaitForChild("Plants")
-- Grass and flowers are built on this screen by GroundDecor, which says when a freshly restored cell appears.
script.Parent:WaitForChild("GroundDecor"):WaitForChild("DecorPop").Event:Connect(function(folder)
	task.defer(popFolder, folder)
end)
local function watchPlant(model)
	if model:IsA("Model") then
		model:GetAttributeChangedSignal("Stage"):Connect(function()
			sparkle(model)
		end)
	end
end
plants.ChildAdded:Connect(function(model)
	watchPlant(model)
	task.spawn(popModel, model)
end)
for _, model in plants:GetChildren() do
	watchPlant(model)
end
