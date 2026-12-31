-- ThunderCloud (2026-12-05, look v2): draws the Thunder Cloud game-pass storm over its owner when the server says so
-- (GameEvents.ThunderCloud). Everything here is local and cosmetic. Look follows the user's concept sheet (SVFX entry
-- visual-styles/blue-electric-storm-cloud-palette): blue cloud lit from inside, branching white-core bolts in a blue
-- halo, small arcs crackling over the cloud, sparks, a charge glow before each strike, a gentle idle float.
-- Timing (flashes, bolts, ring, sound) still comes from Shared.ThunderCloud.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage.Shared.ThunderCloud)
local remote = ReplicatedStorage:WaitForChild("GameEvents"):WaitForChild("ThunderCloud")
-- (2026-12-06) The same storm also plays for a Thunder Cloud bottle (ThunderBottleClient): the BindableEvent PlayStorm
-- (owner, spec) with spec = { key, position (fixed ground point under the storm), palette (the bottle's variant colours,
-- Shared.ThunderBottle), height }. P is the palette being built; the pass storm uses Config's. Each bolt fires the
-- BindableEvent Strike (key, ground point under its tip, strength) so the bottle can add ground impacts and thunder.
local P = Config
local strikeEvent = Instance.new("BindableEvent")
strikeEvent.Name = "Strike"
strikeEvent.Parent = script

local SfxKit
do
	local sfx = SoundService:FindFirstChild("Sfx")
	local kit = sfx and sfx:FindFirstChild("SfxKit")
	if kit then
		SfxKit = require(kit)
	end
end

local FPS = 30
local active = {} -- owner -> true while their storm plays

local function part(props, parent)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		p[k] = v
	end
	p.Parent = parent
	return p
end

-- light flicker: on at once, dip, second pulse, gone after 4 frames
local function flashShape(dt)
	if dt < 0 then
		return 0
	end
	local f = dt * FPS
	if f < 1 then
		return 1 - 0.65 * f
	elseif f < 2 then
		return 0.35 + 0.5 * (f - 1)
	elseif f < 4 then
		return 0.85 * (1 - (f - 2) / 2)
	end
	return 0
end

-- bolt flicker: strike, near-off, strike, half, gone after 5 frames
local BOLT_KEYS = { { 0, 1 }, { 1, 0.15 }, { 2, 0.9 }, { 3, 0.4 }, { 5, 0 } }
local function boltShape(dt)
	if dt < 0 then
		return 0
	end
	local f = dt * FPS
	for i = 1, #BOLT_KEYS - 1 do
		local a, b = BOLT_KEYS[i], BOLT_KEYS[i + 1]
		if f < b[1] then
			return a[2] + (b[2] - a[2]) * (f - a[1]) / (b[1] - a[1])
		end
	end
	return 0
end

-- A segment is two Neon parts: a thin near-white core inside a wider, see-through blue halo.
local function segmentParts(model, list, a, b, width)
	local mid = (a + b) / 2
	local len = (b - a).Magnitude
	local cf = CFrame.lookAt(mid, b)
	table.insert(list.core, part({
		Name = "BoltCore", Material = Enum.Material.Neon, Color = P.BOLT_CORE, Transparency = 1,
		Size = Vector3.new(width, width, len + width * 0.5), CFrame = cf,
	}, model))
	table.insert(list.glow, part({
		Name = "BoltGlow", Material = Enum.Material.Neon, Color = P.BOLT_GLOW, Transparency = 1,
		Size = Vector3.new(width * 3.2, width * 3.2, len + width), CFrame = cf,
	}, model))
end

-- cloud (look v3): soft particle puffs, not solid balls. Plastic spheres read as shiny balloons; the concept's cloud
-- is soft smoke. Each layer is a few invisible anchor parts with a locked-to-part smoke emitter, filled once at the
-- start (no constant spawning). LightInfluence 0 keeps the measured blues exact in the bright desert sun.
-- Built-in smoke. explosion01_smoke_main was tried and renders black (dark texture). A custom round puff texture
-- would give clearer billows; set Config.PUFF_TEXTURE to its rbxassetid once uploaded.
local SMOKE = (Config.PUFF_TEXTURE ~= nil and Config.PUFF_TEXTURE ~= "") and Config.PUFF_TEXTURE
	or "rbxasset://textures/particles/smoke_main.dds"
local LAYERS = {
	-- name, colour key, anchors, height, puff size, puffs per anchor, glow (LightEmission), opacity, zoffset, half-width
	{ "shadow", "CLOUD_SHADOW", 8, function(edge, rng) return rng:NextNumber(-1.6, -0.6) end, 8.5, 5, 0, 1, 0, 14 },
	{ "glow", "GLOW_COLOR", 6, function(edge, rng) return rng:NextNumber(-2.4, -1) end, 7, 3, 1, 0.45, 0.8, 12 },
	{ "body", "CLOUD_BODY", 9, function(edge, rng) return (0.6 + rng:NextNumber(0, 2.6)) * edge end, 8.5, 5, 0, 1, 0.3, 13 },
	{ "lit", "CLOUD_LIT", 9, function(edge, rng) return (4.5 + rng:NextNumber(0, 2.2)) * edge end, 6, 4, 0.35, 1, 1, 10.5 },
}
-- (2026-12-30, owner: "integrate the model we made") The bottle's Blender cloud at full size, ReplicatedStorage.Assets.Models.StormCloud
-- (28 studs wide, three shades: Base, Body, Top), stands in the middle of the storm; the puffs above are its soft edge now, thinner
-- than they were. It gathers from small to full size, takes each palette's colours, and flashes with the lightning.
local LIFT = { Base = 0.2, Body = 0.22, Top = 0 } -- a solid cloud draws darker than smoke, so its colours go this far toward the light one
local SOLID = { { "Base", "CLOUD_SHADOW", 0.5 }, { "Body", "CLOUD_BODY", 0.75 }, { "Top", "CLOUD_LIT", 0.75 } } -- part, colour, how much a flash turns it
local PUFF_SHARE = { shadow = 0.5, glow = 1, body = 0.4, lit = 0.35 }
local function buildSolid(model)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local source = assets and assets:FindFirstChild("Models") and assets.Models:FindFirstChild("StormCloud")
	local list = {}
	if not source then
		return list -- (the puffs alone, as before)
	end
	local middle = source.PrimaryPart.Position - Vector3.new(0, 1.2, 0)
	for _, def in SOLID do
		local p = source[def[1] ].Clone(source[def[1] ])
		p.Name = "Cloud" .. def[1]
		p.Color = P[def[2] ]:Lerp(P.CLOUD_LIT, LIFT[def[1] ])
		p.Transparency = 1
		local at = p.CFrame - middle
		local size = p.Size
		p.CFrame = at
		p.Parent = model
		table.insert(list, { part = p, at = at, size = size, base = P[def[2] ]:Lerp(P.CLOUD_LIT, LIFT[def[1] ]), turn = def[3] })
	end
	return list
end

local function buildCloud(model)
	local rng = Random.new(7)
	local layers = {}
	for _, def in LAYERS do
		local name, key, anchors, height, size, puffs, emission, opacity, z, half = table.unpack(def)
		local layer = { name = name, base = P[key], opacity = opacity * (if ReplicatedStorage.Assets.Models:FindFirstChild("StormCloud") then PUFF_SHARE[name] else 1), emitters = {} }
		for i = 1, anchors do
			local x = -half + 2 * half * (i - 0.5) / anchors + rng:NextNumber(-1, 1)
			local edge = 1 - (math.abs(x) / (half + 2)) ^ 2
			local anchor = part({
				Name = "Puff_" .. name, Transparency = 1, Size = Vector3.new(3, 1.5, 6) * (0.6 + 0.4 * edge),
				CFrame = CFrame.new(x, height(edge, rng), rng:NextNumber(-1.5, 1.5)),
			}, model)
			local e = Instance.new("ParticleEmitter")
			e.Texture = SMOKE
			e.Shape = Enum.ParticleEmitterShape.Box
			e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
			e.LockedToPart = true
			e.Rate = 0
			-- (2026-12-06) the puffs live the whole storm (they were 30 s, so the 60 s storm lost its cloud halfway)
			e.Lifetime = NumberRange.new(Config.FADE_IN + Config.LENGTH + Config.FADE_OUT + 10)
			e.Speed = NumberRange.new(0)
			e.Rotation = NumberRange.new(0, 360)
			e.RotSpeed = NumberRange.new(-6, 6)
			local s = size * (0.65 + 0.35 * edge)
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, s, s * 0.2), NumberSequenceKeypoint.new(1, s, s * 0.2) })
			e.LightInfluence = 0
			e.LightEmission = emission
			e.ZOffset = z
			e.Color = ColorSequence.new(layer.base)
			e.Transparency = NumberSequence.new(1)
			e.Parent = anchor
			table.insert(layer.emitters, { emitter = e, count = puffs })
		end
		table.insert(layers, layer)
	end
	return layers
end

-- a jagged bolt from the cloud's base, with side branches (and branches of branches)
local function buildBolt(model, info, length)
	local rng = Random.new(info.seed)
	local list = { core = {}, glow = {} }
	local function walk(start, dir, len, steps, width, depth)
		local last = start
		for k = 1, steps do
			local p = start + dir * (len * k / steps)
			if k < steps or depth > 0 then
				p += Vector3.new(rng:NextNumber(-1.4, 1.4), 0, rng:NextNumber(-0.7, 0.7)) * (len / steps / 1.8)
			end
			segmentParts(model, list, last, p, width)
			if depth < 2 and k > 1 and k < steps - 1 and rng:NextNumber() < (depth == 0 and 0.32 or 0.22) then
				local side = rng:NextNumber() < 0.5 and -1 or 1
				local bdir = Vector3.new(side * rng:NextNumber(0.6, 1.1), -1, rng:NextNumber(-0.3, 0.3)).Unit
				walk(p, bdir, len * rng:NextNumber(0.25, 0.4), math.max(3, math.floor(steps / 2.5)), width * 0.6, depth + 1)
			end
			last = p
		end
	end
	walk(Vector3.new(info.x, -2.5, -0.5), Vector3.new(0, -1, 0), length, 12, 0.32, 0)
	return list
end

-- small arcs that crawl over the cloud surface; each is moved to a new spot every time it fires
local ARC_SEGS = 4
local function placeArc(arc, rng)
	local a = rng:NextNumber(0, math.pi * 2)
	local start = Vector3.new(math.cos(a) * rng:NextNumber(9, 14), rng:NextNumber(-2.5, 4), math.sin(a) * rng:NextNumber(4, 6))
	local dir = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 0.3), rng:NextNumber(-0.3, 0.3)).Unit
	local last = start
	for k = 1, ARC_SEGS do
		local p = last + (dir * 1.6) + Vector3.new(rng:NextNumber(-0.8, 0.8), rng:NextNumber(-0.8, 0.8), 0)
		arc.offsets[k] = CFrame.lookAt((last + p) / 2, p)
		arc.parts[k].Size = Vector3.new(0.16, 0.16, (p - last).Magnitude + 0.1)
		last = p
	end
end

local function buildArcs(model, rng)
	local arcs = {}
	for i = 1, Config.ARCS do
		local arc = { parts = {}, offsets = {}, fireAt = rng:NextNumber(0, 1.5) }
		for k = 1, ARC_SEGS do
			arc.parts[k] = part({ Name = "Arc", Material = Enum.Material.Neon, Color = P.FLASH_COLOR, Transparency = 1, Size = Vector3.one * 0.16 }, model)
		end
		placeArc(arc, rng)
		arcs[i] = arc
	end
	return arcs
end

local function buildRing(folder)
	local pieces = {}
	for _ = 1, 28 do
		table.insert(pieces, part({ Name = "Ring", Material = Enum.Material.Neon, Color = P.BOLT_GLOW, Transparency = 1, Size = Vector3.new(0.35, 0.35, 1.6) }, folder))
	end
	return pieces
end

local function buildSparks(model)
	local volume = part({ Name = "SparkVolume", Transparency = 1, Size = Vector3.new(24, 7, 9) }, model)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.Color = ColorSequence.new(P.FLASH_COLOR, P.GLOW_COLOR)
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.35, 0.9)
	e.Speed = NumberRange.new(4, 12)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Drag = 3
	e.Rate = 0
	e.Parent = volume
	return volume, e
end

local function play(owner, spec)
	local key = if spec then spec.key else owner
	if active[key] then
		return
	end
	local character = owner.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root and not spec then
		return
	end
	local origin = if spec then spec.position else root.Position
	local height = if spec and spec.height then spec.height else Config.HEIGHT
	P = if spec and spec.palette then spec.palette else Config
	-- the owner always sees their own storm; others only when their character (or camera) is near it
	local me = Players.LocalPlayer
	-- (2026-12-06, owner: "storm cloud shouldn't be visible when on the main menu")
	if me:GetAttribute("OnTitle") == true then
		return
	end
	if owner ~= me then
		local myRoot = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		local from = myRoot and myRoot.Position or (workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position)
		if not from or (from - origin).Magnitude > Config.MAX_DISTANCE then
			return
		end
	end
	active[key] = true

	local rng = Random.new()
	local model = Instance.new("Model")
	model.Name = "ThunderCloud_" .. owner.Name
	local center = part({ Name = "Center", Transparency = 1, Size = Vector3.one }, model)
	model.PrimaryPart = center
	local light = Instance.new("PointLight")
	light.Color = P.GLOW_COLOR
	light.Range = 50
	light.Brightness = 0
	light.Shadows = false
	light.Parent = center
	local layers = buildCloud(model)
	local solid = buildSolid(model)
	local bolts = {}
	for _, info in Config.BOLTS do
		table.insert(bolts, { info = info, parts = buildBolt(model, info, height), shown = false })
	end
	local arcs = buildArcs(model, rng)
	local _, sparks = buildSparks(model)
	-- (2026-12-06) rain over the RAIN.size square the server waters
	local rainSize = (Config.RAIN and Config.RAIN.size) or 60
	local rainPart = part({ Name = "Rain", Transparency = 1, Size = Vector3.new(rainSize, 1, rainSize), CFrame = CFrame.new(0, -3, 0) }, model)
	local rain = Instance.new("ParticleEmitter")
	rain.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	rain.Shape = Enum.ParticleEmitterShape.Box
	rain.EmissionDirection = Enum.NormalId.Bottom
	rain.Color = ColorSequence.new(Color3.fromRGB(170, 215, 255))
	rain.LightEmission = 0.3
	rain.Orientation = Enum.ParticleOrientation.VelocityParallel
	rain.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(1, 0.12) })
	rain.Squash = NumberSequence.new(3)
	rain.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0.6) })
	rain.Lifetime = NumberRange.new(0.9, 1.2)
	rain.Speed = NumberRange.new(34, 40)
	rain.Rate = 0
	rain.Parent = rainPart
	local ringFolder = Instance.new("Folder")
	ringFolder.Name = "Ring"
	ringFolder.Parent = model
	local ring = buildRing(ringFolder)
	-- remember every part's place relative to the cloud centre, so the whole storm can bob and turn
	local rest = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d ~= center then
			rest[d] = d.CFrame
		end
	end
	for _, arc in arcs do
		for n, p in arc.parts do
			rest[p] = arc.offsets[n]
		end
	end
	local movable = {}
	for d in rest do
		if d.Parent ~= ringFolder then
			table.insert(movable, d)
		end
	end
	local cfs = table.create(#movable)
	model.Parent = workspace
	for _, layer in layers do
		for _, e in layer.emitters do
			e.emitter:Emit(e.count)
		end
	end

	local soundStarted = false
	local soundTemplate
	if Config.SOUND_ID ~= "" then
		soundTemplate = Instance.new("Sound")
		soundTemplate.SoundId = Config.SOUND_ID
		soundTemplate.Volume = Config.VOLUME
		soundTemplate.RollOffMaxDistance = Config.MAX_DISTANCE
		soundTemplate.RollOffMinDistance = 30
	end

	local total = Config.FADE_IN + Config.LENGTH + Config.FADE_OUT
	local CYCLE = Config.CYCLE or Config.LENGTH
	local started = os.clock()
	local struck = {}
	local cycleShown = -1
	local connection
	local function finish()
		if connection then
			connection:Disconnect()
		end
		model:Destroy()
		if soundTemplate then
			soundTemplate:Destroy()
		end
		active[key] = nil
	end

	local P = P -- this storm's palette (another storm may start meanwhile)
	connection = RunService.RenderStepped:Connect(function()
		local elapsed = os.clock() - started
		local r = owner.Character and owner.Character:FindFirstChild("HumanoidRootPart")
		local at = if spec then spec.position else (r and r.Position)
		if elapsed >= total or not at or (not spec and owner.Parent ~= Players) then
			finish()
			return
		end
		-- hidden while this screen is on the title
		local onTitle = Players.LocalPlayer:GetAttribute("OnTitle") == true
		model.Parent = if onTitle then nil else workspace
		-- idle float: slow bob and turn
		local pivot = CFrame.new(at + Vector3.new(0, height + math.sin(elapsed * 1.4) * 0.45, 0))
			* CFrame.Angles(0, elapsed * 0.12, math.sin(elapsed * 0.9) * 0.02)
		center.CFrame = pivot
		for i, d in movable do
			cfs[i] = pivot * rest[d]
		end
		workspace:BulkMoveTo(movable, cfs, Enum.BulkMoveMode.FireCFrameChanged)

		local fade
		if elapsed < Config.FADE_IN then
			fade = elapsed / Config.FADE_IN
		elseif elapsed > total - Config.FADE_OUT then
			fade = (total - elapsed) / Config.FADE_OUT
		else
			fade = 1
		end

		local storm = elapsed - Config.FADE_IN -- time since the storm proper began
		rain.Rate = if storm >= 0 and storm < Config.LENGTH then 260 * fade else 0
		-- the sound's timeline repeats every CYCLE seconds: each cycle replays its flashes, bolts, ring and sound
		local cycle = if storm >= 0 then math.floor(storm / CYCLE) else 0
		local t = if storm >= 0 then storm - cycle * CYCLE else storm -- time on the sound's clock
		if storm >= 0 and cycle ~= cycleShown and storm < Config.LENGTH then
			cycleShown = cycle
			soundStarted = false
			table.clear(struck)
		end
		if t >= 0 and not soundStarted and storm < Config.LENGTH then
			soundStarted = true
			if soundTemplate then
				if SfxKit then
					SfxKit.play(soundTemplate, center)
				else
					local s = soundTemplate:Clone()
					s.Parent = center
					s:Play()
				end
			end
		end

		local glow = 0
		for _, flash in Config.FLASHES do
			glow = math.max(glow, flash[2] * flashShape(t - flash[1]))
		end
		-- charge: inner light swells in the CHARGE seconds before each bolt
		local charge = 0
		for _, bolt in bolts do
			local lead = bolt.info.time - t
			if lead >= 0 and lead < Config.CHARGE then
				charge = math.max(charge, 1 - lead / Config.CHARGE)
			end
		end

		local pulse = 0.5 + 0.5 * math.sin(elapsed * 3.1)
		for _, layer in layers do
			local color, opacity
			if layer.name == "glow" then
				color = layer.base:Lerp(P.FLASH_COLOR, glow * 0.6)
				opacity = layer.opacity * math.clamp(0.55 + 0.15 * pulse + 0.5 * charge + 0.8 * glow, 0, 1.6)
			else
				color = layer.base:Lerp(P.FLASH_COLOR, glow * (layer.name == "shadow" and 0.5 or 0.75) + charge * 0.15)
				opacity = layer.opacity
			end
			local cs = ColorSequence.new(color)
			local ts = NumberSequence.new(math.clamp(1 - fade * opacity, 0, 1))
			for _, e in layer.emitters do
				e.emitter.Color = cs
				e.emitter.Transparency = ts
			end
		end
		-- the cloud itself: it grows as it gathers, breathes a little, and lights up from inside
		local grown = 0.35 + 0.65 * (1 - (1 - math.min(elapsed / (Config.FADE_IN * 1.6), 1)) ^ 3)
		local swell = grown * (1 + 0.012 * math.sin(elapsed * 1.9))
		for _, one in solid do
			one.part.Size = one.size * swell
			rest[one.part] = one.at.Rotation + one.at.Position * swell
			one.part.Color = one.base:Lerp(P.FLASH_COLOR, math.clamp(glow * one.turn + charge * 0.2, 0, 1))
			one.part.Transparency = 1 - math.clamp(fade, 0, 1)
		end
		light.Brightness = fade * (1.2 + 0.4 * pulse + 3 * charge + 9 * glow)

		for i, bolt in bolts do
			local k = bolt.info.strength * boltShape(t - bolt.info.time)
			if k > 0 or bolt.shown then
				for _, p in bolt.parts.core do
					p.Transparency = 1 - k
				end
				for _, p in bolt.parts.glow do
					p.Transparency = 1 - k * 0.5
				end
				bolt.shown = k > 0
			end
			if k > 0 and not struck[i] then
				struck[i] = true
				strikeEvent:Fire(key, (pivot * CFrame.new(bolt.info.x, -2.5 - height, -0.5)).Position, bolt.info.strength)
				sparks:Emit(math.floor(45 * bolt.info.strength))
			end
		end
		if t > 0 and fade > 0.5 and rng:NextNumber() < 0.08 + glow * 0.5 then
			sparks:Emit(2)
		end

		-- arcs crackle at random; more of them during flashes and charges
		for _, arc in arcs do
			local age = elapsed - arc.fireAt
			local k = (age >= 0 and age < 0.12) and (1 - age / 0.12) or 0
			for n, p in arc.parts do
				p.Transparency = 1 - k * fade
			end
			if age >= 0.12 then
				arc.fireAt = elapsed + rng:NextNumber(0.15, 1.4) * (1 - 0.7 * math.max(glow, charge))
				placeArc(arc, rng)
				for n, p in arc.parts do
					rest[p] = arc.offsets[n]
				end
			end
		end

		local life = (t - Config.RING.time) / Config.RING.life
		if life >= 0 and life <= 1 then
			local radius = Config.RING.from + (Config.RING.to - Config.RING.from) * life
			local base = at + Vector3.new(0, height - 3, 0)
		if storm >= Config.LENGTH then
			life = 2
		end
			for i, p in ring do
				local a = (i / #ring) * math.pi * 2
				local pos = base + Vector3.new(math.cos(a) * radius, 0, math.sin(a) * radius)
				p.Size = Vector3.new(0.35, 0.35, 2 * math.pi * radius / #ring)
				p.CFrame = CFrame.lookAt(pos, pos + Vector3.new(-math.sin(a), 0, math.cos(a)))
				p.Transparency = life
			end
		elseif life > 1 then
			for _, p in ring do
				p.Transparency = 1
			end
		end
	end)
end

local playStorm = Instance.new("BindableEvent")
playStorm.Name = "PlayStorm"
playStorm.Parent = script
playStorm.Event:Connect(function(owner, spec)
	play(owner, spec)
end)

remote.OnClientEvent:Connect(function(owner)
	if typeof(owner) == "Instance" and owner:IsA("Player") then
		play(owner)
	end
end)
