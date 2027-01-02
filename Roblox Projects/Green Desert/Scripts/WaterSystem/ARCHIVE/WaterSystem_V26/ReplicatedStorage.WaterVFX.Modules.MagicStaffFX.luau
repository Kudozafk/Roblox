-- MagicStaffFX (2026-12-09, owner brief "Magic Water Staff"): the Magic Water Staff's own look and sound, played on
-- every screen. Cosmetic only: the server has already checked the cast (tool, pass, water, cooldown, range) and decides
-- what turns green; these effects only show what it sent (WaterEvents.Effect and Impact).
-- Its signature, OASIS AWAKENING, in order:
--   cast            the orb flares turquoise, water ribbons wind round the staff head, rune fragments circle the orb
--                   once and fall away as droplets (sound Cast + CastTone)
--   conduit         a ribbon of water with a bright core (RealWater) and two spiralling filaments flies from the orb to
--                   the spot the server chose; a few rune marks travel inside it (Conduit)
--   awaken          where it lands an ancient water seal draws itself on the sand (outer ring, star, inner ring, glyphs)
--                   round a shallow disc of water, thin streams arc in from the ring, then a small whirlpool rises with
--                   three rings of droplets and a few leaves, and squeezes into a glowing water sphere (ImpactSigil,
--                   SigilRing, Vortex). It lasts the profile's `hold` (WaterEmitterConfig Staff).
--   wave            when the server turns the ground green (Impact): the sphere bursts into a low ring of water that
--                   runs out across the sand, a wet shimmer behind it, droplets turning into leaf motes (OasisWave)
--   bloom           sprouts pop up and leaves spiral where ground turned green, batched per impact (the growth sound
--                   is WaterAudioController's, the brief's GrassBloom)
--   returnDroplets  droplets curve back into the orb and a soft pulse closes round it (WaterReturn)
--   upgrade         unlocking the staff (its pass): the orb dims and lights, ribbons spiral up, a ring at the feet
--   completion      an area stage earned while holding it: a large seal, a column of water that breaks into leaf motes
-- Tune here: STAFF (sizes, times, limits), COLORS and SOUNDS ({ id, volume, pitch, rolloff min, rolloff max, cut after }).
-- The sounds are Roblox library sounds (Pro Sound Effects and APM, licensed for Roblox) tuned for the staff; replace
-- the ids with original recordings when they exist. Quality: WaterEmitterConfig.quality() (and the ReducedEffects
-- setting); LOW skips the glyphs, filaments, rune marks and stream arcs and uses fewer droplets, but keeps the seal,
-- the whirlpool and the wave. At most STAFF.maxAwakenings whirlpools per player at once.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local eyeOf = require(game:GetService("ReplicatedStorage").Shared:WaitForChild("SkyView"):WaitForChild("Eye")) -- (2026-12-31) the camera, or the player in the sky view
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Emitter = require(script.Parent:WaitForChild("WaterEmitterConfig"))
local RealWater = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Water"):WaitForChild("RealWater"))

local FX = {}
local TAU = math.pi * 2
local rgb = Color3.fromRGB

FX.STAFF = {
	sealShare = 0.45, sealMin = 2.2, sealMax = 4, -- seal radius: the green patch's radius x sealShare, clamped
	sealSpin = 0.8, -- radians per second the seal turns
	vortexHeight = 3.2, vortexWidth = 0.9,
	waveTime = 0.55, wetTime = 1.6,
	maxAwakenings = 2, -- whirlpools alive at once per player (more casts get the seal and the wave only)
	bloomGap = 0.15, -- seconds between sprout bursts on one screen
	completionGap = 4,
	drawRange = 180, -- effects further than this from the camera are skipped
}
local S = FX.STAFF

FX.COLORS = {
	orb = rgb(98, 223, 255), water = rgb(21, 158, 235), glow = rgb(168, 245, 255), gem = rgb(32, 214, 208),
	rune = rgb(107, 239, 255), life = rgb(131, 232, 91), deep = rgb(20, 91, 154), turquoise = rgb(64, 240, 220),
}
local C = FX.COLORS

local function asset(n)
	return "rbxassetid://" .. n
end
FX.SOUNDS = {
	OrbIdle = { asset(9118859146), 0.06, 1.7, 4, 22 }, -- looped by MagicStaffIdle while the staff is in hand
	Cast = { asset(9119991930), 0.35, 1.6, 8, 70, 0.5 },
	CastTone = { asset(9125646918), 0.12, 1.8, 8, 70 },
	Conduit = { asset(9118859146), 0.3, 1.3, 6, 60, 0.6 },
	ImpactSigil = { asset(9125703162), 0.45, 1.35, 8, 80 },
	SigilRing = { asset(9125646918), 0.1, 1.5, 8, 80 },
	Vortex = { asset(9119525847), 0.35, 0.55, 8, 70, 0.7 },
	OasisWave = { asset(9117823374), 0.35, 1.25, 8, 80, 1.2 },
	WaterReturn = { asset(9120608131), 0.25, 1.5, 5, 45, 0.8 },
	Upgrade = { asset(135385970610304), 0.5, 1.1, 8, 70 },
	Completion = { asset(1841180330), 0.45, 1, 10, 120, 6 },
	CompletionChime = { asset(9125646918), 0.35, 1, 10, 120 },
}
local LEAF = asset(113126461860557)
local RIPPLE = Emitter.Textures.RippleRing
local WET = Emitter.Textures.WetPatch

local holder = Instance.new("Folder")
holder.Name = "MagicStaffFX"
holder.Parent = workspace
FX.holder = holder

-- ---------- helpers ----------
local function lowQuality(reduced)
	return reduced == true or (Emitter.quality()) == "LOW"
end

local function near(position)
	return (eyeOf() - position).Magnitude < S.drawRange
end

function FX.sound(name, position, parent)
	local def = FX.SOUNDS[name]
	if not def then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = "MagicStaff_" .. name
	sound.SoundId = def[1]
	sound.Volume = def[2]
	sound.PlaybackSpeed = def[3] * (0.97 + math.random() * 0.06)
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = def[4]
	sound.RollOffMaxDistance = def[5]
	sound.SoundGroup = SoundService:FindFirstChild("Effects")
	local point
	if parent then
		sound.Parent = parent
	else
		point = Instance.new("Attachment")
		point.WorldPosition = position
		point.Parent = workspace.Terrain
		sound.Parent = point
	end
	sound:Play()
	if def[6] then
		task.delay(def[6], function()
			if sound.Parent then
				TweenService:Create(sound, TweenInfo.new(0.2), { Volume = 0 }):Play()
			end
		end)
	end
	Debris:AddItem(point or sound, (def[6] or 4) + 0.5)
	return sound
end

local function piece(name, size, cf, color, material, transparency, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.Neon
	p.Transparency = transparency or 0
	if shape then
		p.Shape = shape
	end
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Parent = holder
	return p
end

local function tween(object, seconds, goal, style)
	local t = TweenService:Create(object, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end

-- runs step(t) every frame for `seconds` (t from 0), then done()
local function animate(seconds, step, done)
	local start = os.clock()
	local connection
	connection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		local ok, err = pcall(step, math.min(t, seconds))
		if not ok then
			warn("MagicStaffFX: " .. tostring(err))
		end
		if t >= seconds or not ok then
			connection:Disconnect()
			if done then
				done()
			end
		end
	end)
end

local function burst(position, props, count)
	local anchor = piece("Burst", Vector3.new(0.5, 0.2, 0.5), CFrame.new(position), C.glow, Enum.Material.SmoothPlastic, 1)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = 0
	for key, value in props do
		emitter[key] = value
	end
	emitter.Parent = anchor
	emitter:Emit(count)
	Debris:AddItem(anchor, 3.5)
	return anchor
end

local function droplets(position, count, speed)
	return burst(position, {
		Color = ColorSequence.new(C.glow, C.water), LightEmission = 0.6,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.14), NumberSequenceKeypoint.new(1, 0) }),
		Lifetime = NumberRange.new(0.35, 0.6), Speed = NumberRange.new(speed * 0.5, speed), SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -16, 0),
	}, count)
end

local function leaves(position, count, speed, falling)
	return burst(position, {
		Texture = LEAF, Color = ColorSequence.new(rgb(170, 255, 140), C.life), LightEmission = 0.3,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0.15) }),
		Lifetime = NumberRange.new(if falling then 1.8 else 0.8, if falling then 2.8 else 1.4), Speed = NumberRange.new(speed * 0.5, speed),
		SpreadAngle = Vector2.new(if falling then 180 else 40, if falling then 180 else 40), Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-180, 180), Acceleration = Vector3.new(0, if falling then -2.5 else 1.5, 0), Drag = if falling then 1.5 else 0.5,
		EmissionDirection = Enum.NormalId.Top,
	}, count)
end

-- a glowing droplet with a short trail (ribbons, returning water)
local function trailBall(position, size)
	local ball = piece("Droplet", Vector3.one * size, CFrame.new(position), C.glow, Enum.Material.Neon, 0.1, Enum.PartType.Ball)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, size * 0.4, 0)
	a0.Parent = ball
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -size * 0.4, 0)
	a1.Parent = ball
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = 0.22
	trail.FaceCamera = true
	trail.LightEmission = 0.8
	trail.Color = ColorSequence.new(C.glow, C.water)
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Parent = ball
	return ball
end

-- a flat ring of water running out across the ground (the RippleRing texture on a growing invisible slab)
local function ripple(position, color, seconds, fromSize, toSize, alpha)
	local slab = piece("Ripple", Vector3.new(fromSize, 0.05, fromSize), CFrame.new(position + Vector3.new(0, 0.15, 0)), color, Enum.Material.SmoothPlastic, 1)
	local decal = Instance.new("Decal")
	decal.Face = Enum.NormalId.Top
	decal.Texture = RIPPLE
	decal.Color3 = color
	decal.Transparency = alpha or 0
	decal.Parent = slab
	tween(slab, seconds, { Size = Vector3.new(toSize, 0.05, toSize) })
	tween(decal, seconds, { Transparency = 1 }, Enum.EasingStyle.Sine)
	Debris:AddItem(slab, seconds + 0.1)
end

local function staffOf(character)
	local tool = character and character:FindFirstChildOfClass("Tool")
	if tool and tool:GetAttribute("WaterTool") == "MagicWaterStaff" then
		return tool
	end
	return nil
end
FX.staffOf = staffOf

local function orbOf(userId)
	local who = Players:GetPlayerByUserId(userId or 0)
	local tool = who and staffOf(who.Character)
	local muzzle = tool and tool:FindFirstChild("Muzzle")
	return if muzzle and muzzle:IsA("BasePart") then muzzle else nil
end

-- ---------- the orb turns faster for a moment after each cast (MagicStaffIdle reads this) ----------
local boost = {}
function FX.spinBoost(userId)
	return if (boost[userId or 0] or 0) > os.clock() then 5 else 1
end

-- ---------- A. cast: the staff wakes ----------
function FX.cast(nozzle, who, reduced)
	boost[who or 0] = os.clock() + 1.1
	if not near(nozzle) then
		return
	end
	FX.sound("Cast", nozzle)
	FX.sound("CastTone", nozzle)
	local flare = piece("OrbFlare", Vector3.one * 0.9, CFrame.new(nozzle), C.turquoise, Enum.Material.Neon, 0.35, Enum.PartType.Ball)
	tween(flare, 0.35, { Size = Vector3.one * 1.7, Transparency = 1 })
	Debris:AddItem(flare, 0.4)
	local low = lowQuality(reduced)
	local ribbons = {}
	for k = 1, (if low then 2 else 3) do
		ribbons[k] = trailBall(nozzle, 0.14)
	end
	animate(0.45, function(t)
		for k, ball in ribbons do
			local a = t * 14 + k * TAU / #ribbons
			local r = 0.8 - t * 0.6
			ball.CFrame = CFrame.new(nozzle + Vector3.new(math.cos(a) * r, -0.7 + t * 2.4, math.sin(a) * r))
		end
	end, function()
		for _, ball in ribbons do
			ball:Destroy()
		end
	end)
	if low then
		return
	end
	-- rune fragments circle the orb once, then fall away as droplets
	local runes = {}
	for k = 1, 6 do
		runes[k] = piece("RuneFragment", Vector3.new(0.05, 0.2, 0.02), CFrame.new(nozzle), C.rune, Enum.Material.Neon, 0.1)
	end
	animate(0.4, function(t)
		for k, rune in runes do
			local a = k * TAU / 6 + t / 0.4 * TAU
			local p = nozzle + Vector3.new(math.cos(a) * 0.95, math.sin(t * 8 + k) * 0.1, math.sin(a) * 0.95)
			rune.CFrame = CFrame.lookAt(p, nozzle) * CFrame.Angles(0, 0, t * 6)
			rune.Transparency = 0.1 + t / 0.4 * 0.6
		end
	end, function()
		for _, rune in runes do
			rune:Destroy()
		end
		droplets(nozzle, 10, 4)
	end)
end

-- ---------- B. the water conduit ----------
function FX.conduit(from, to, T, reduced)
	if not near(from) and not near(to) then
		return
	end
	FX.sound("Conduit", from:Lerp(to, 0.3))
	RealWater.stream(from, to, { T = T, duration = 0.25, rate = 150, size = { 0.12, 0.2 }, spread = 1.2, beam = 0.32, beamSpeed = 7, beamSpread = 1.3, spray = 10 })
	if lowQuality(reduced) then
		return
	end
	local base = piece("Conduit", Vector3.one * 0.2, CFrame.new(from), C.glow, Enum.Material.SmoothPlastic, 1)
	local a0 = Instance.new("Attachment")
	a0.Parent = base
	local a1 = Instance.new("Attachment")
	a1.Parent = base
	local filaments = {}
	for k = 1, 2 do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a0, a1
		beam.FaceCamera = true
		beam.Segments = 20
		beam.Width0, beam.Width1 = 0.09, 0.06
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Color = ColorSequence.new(C.glow, C.orb)
		beam.Transparency = NumberSequence.new(0.15, 0.4)
		beam.Parent = base
		filaments[k] = beam
	end
	local marks = {}
	for k = 1, 3 do
		marks[k] = piece("RuneMark", Vector3.new(0.06, 0.06, 0.16), CFrame.new(from), C.rune, Enum.Material.Neon, 1)
	end
	local dir = to - from
	animate(T + 0.25, function(t)
		local head = math.min(t / T, 1)
		a1.WorldPosition = from + dir * head
		local length = dir.Magnitude * head
		local fade = math.clamp((t - T) / 0.25, 0, 1)
		for k, beam in filaments do
			local sign = if k == 1 then 1 else -1
			local wobble = math.sin(t * 18 + k * math.pi) * math.min(length * 0.12, 1.2)
			beam.CurveSize0 = sign * wobble
			beam.CurveSize1 = -sign * wobble
			beam.Transparency = NumberSequence.new(0.15 + fade * 0.85, 0.4 + fade * 0.6)
		end
		for k, mark in marks do
			local f = math.clamp(t / T - (k - 1) * 0.12, 0, 1)
			local p = from + dir * f
			mark.CFrame = CFrame.lookAt(p, p + dir)
			mark.Transparency = if f <= 0 or f >= 1 then 1 else 0.2
		end
	end, function()
		base:Destroy()
		for _, mark in marks do
			mark:Destroy()
		end
	end)
end

-- ---------- C. the ancient water seal ----------
local function segment(model, center, p0, p1, thick, color, name)
	local seg = piece(name, Vector3.new(thick, 0.04, (p1 - p0).Magnitude + 0.03), center * CFrame.lookAt((p0 + p1) / 2, p1), color, Enum.Material.Neon, 1)
	seg.Parent = model
	return seg
end

local function circle(model, center, r, count, thick, color, name)
	local list = {}
	for k = 1, count do
		local a0, a1 = (k - 1) / count * TAU, k / count * TAU
		list[k] = segment(model, center, Vector3.new(math.cos(a0) * r, 0, math.sin(a0) * r), Vector3.new(math.cos(a1) * r, 0, math.sin(a1) * r), thick, color, name)
	end
	return list
end

-- the seal: an original pattern of water rings and a six-pointed star of two triangles, with small glyphs
local function buildSeal(position, r, low)
	local center = CFrame.new(position + Vector3.new(0, 0.12, 0))
	local model = Instance.new("Model")
	model.Name = "WaterSeal"
	local seal = { model = model, center = center }
	seal.outer = circle(model, center, r, if low then 18 else 30, 0.12, C.rune, "SealOuter")
	seal.star = {}
	for _, start in { math.pi / 2, -math.pi / 2 } do
		local corners = {}
		for k = 0, 2 do
			local a = start + k * TAU / 3
			corners[k + 1] = Vector3.new(math.cos(a) * r * 0.78, 0, math.sin(a) * r * 0.78)
		end
		for k = 1, 3 do
			table.insert(seal.star, segment(model, center, corners[k], corners[k % 3 + 1], 0.07, C.glow, "SealStar"))
		end
	end
	seal.inner = circle(model, center, r * 0.42, if low then 10 else 16, 0.06, C.glow, "SealInner")
	seal.glyphs = {}
	if not low then
		for k = 1, 8 do
			local a = k / 8 * TAU + TAU / 16
			local at = Vector3.new(math.cos(a) * r * 0.9, 0, math.sin(a) * r * 0.9)
			local glyph = piece("SealGlyph", Vector3.new(0.24, 0.04, 0.08), center * CFrame.new(at) * CFrame.Angles(0, -a + (k % 2) * 0.8, 0), C.rune, Enum.Material.Neon, 1)
			glyph.Parent = model
			table.insert(seal.glyphs, glyph)
			local dot = piece("SealGlyph", Vector3.new(0.07, 0.04, 0.07), center * CFrame.new(at * 0.93), C.glow, Enum.Material.Neon, 1)
			dot.Parent = model
			table.insert(seal.glyphs, dot)
		end
	end
	model.WorldPivot = center
	model.Parent = holder
	seal.disc = piece("WaterDisc", Vector3.new(0.05, r * 1.7, r * 1.7), center * CFrame.Angles(0, 0, math.rad(90)), C.water, Enum.Material.Glass, 1, Enum.PartType.Cylinder)
	return seal
end

-- draws the seal (outer ring, star, inner ring, glyphs in turn), turns it slowly, fades it from `fadeAt`
local function runSeal(seal, total, fadeAt)
	local function reveal(list, t, a, b, fade)
		local n = math.max(#list, 1)
		for k, p in list do
			local at = a + (b - a) * (k - 1) / n
			p.Transparency = if t >= at then 0.1 + 0.9 * fade else 1
		end
	end
	animate(total, function(t)
		local fade = math.clamp((t - fadeAt) / math.max(total - fadeAt, 0.05), 0, 1)
		reveal(seal.outer, t, 0, 0.18, fade)
		reveal(seal.star, t, 0.12, 0.28, fade)
		reveal(seal.inner, t, 0.18, 0.3, fade)
		reveal(seal.glyphs, t, 0.26, 0.4, fade)
		seal.disc.Transparency = 1 - 0.5 * math.clamp(t / 0.3, 0, 1) * (1 - fade)
		seal.model:PivotTo(seal.center * CFrame.Angles(0, t * S.sealSpin, 0))
	end, function()
		seal.model:Destroy()
		seal.disc:Destroy()
	end)
end

-- thin streams rise from the ring and arc in to the centre
local function arcs(position, r, hold)
	local base = piece("SealStreams", Vector3.one * 0.2, CFrame.new(position), C.glow, Enum.Material.SmoothPlastic, 1)
	local top = Instance.new("Attachment")
	top.Parent = base -- (2027-01-01) first: a world position means nothing before, and the streams ran far across the desert
	top.WorldPosition = position + Vector3.new(0, 0.6, 0)
	local beams = {}
	for k = 1, 4 do
		local a = k / 4 * TAU + math.pi / 4
		local at = Instance.new("Attachment")
		at.Parent = base
		at.WorldCFrame = CFrame.fromMatrix(position + Vector3.new(math.cos(a) * r, 0.1, math.sin(a) * r), Vector3.yAxis, Vector3.xAxis)
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = at, top
		beam.CurveSize0 = 1.4
		beam.Segments = 14
		beam.Width0, beam.Width1 = 0.09, 0.04
		beam.FaceCamera = true
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Color = ColorSequence.new(C.glow, C.orb)
		beam.Transparency = NumberSequence.new(1)
		beam.Parent = base
		beams[k] = beam
	end
	animate(hold + 0.3, function(t)
		local show = math.clamp((t - 0.2) / 0.15, 0, 1) * (1 - math.clamp((t - hold) / 0.3, 0, 1))
		for _, beam in beams do
			beam.Transparency = NumberSequence.new(1 - show * 0.85)
		end
	end, function()
		base:Destroy()
	end)
end

-- ---------- D. the miniature whirlpool ----------
local pending = {} -- { sphere, position, expires }: whirlpool spheres waiting for the server's wave
local function vortex(position, seconds, low)
	FX.sound("Vortex", position)
	local column = piece("Vortex", Vector3.new(0.05, S.vortexWidth, S.vortexWidth), CFrame.new(position), C.orb, Enum.Material.Glass, 0.45, Enum.PartType.Cylinder)
	local core = piece("VortexCore", Vector3.new(0.05, 0.25, 0.25), CFrame.new(position), C.glow, Enum.Material.Neon, 0.25, Enum.PartType.Cylinder)
	local sphere = piece("WaterSphere", Vector3.one * 0.2, CFrame.new(position + Vector3.new(0, 1.3, 0)), C.glow, Enum.Material.Neon, 1, Enum.PartType.Ball)
	local rings = {}
	local perRing = if low then 2 else 4
	for ring = 1, 3 do
		for j = 1, perRing do
			table.insert(rings, { ring = ring, j = j, ball = piece("VortexDroplet", Vector3.one * 0.13, CFrame.new(position), C.glow, Enum.Material.Neon, 0.1, Enum.PartType.Ball) })
		end
	end
	local leafSource = piece("VortexLeaves", Vector3.new(0.8, 0.1, 0.8), CFrame.new(position + Vector3.new(0, 0.2, 0)), C.life, Enum.Material.SmoothPlastic, 1)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = LEAF
	emitter.Color = ColorSequence.new(rgb(170, 255, 140), C.life)
	emitter.Size = NumberSequence.new(0.25, 0.12)
	emitter.Lifetime = NumberRange.new(0.5, 0.8)
	emitter.Speed = NumberRange.new(3, 5)
	emitter.SpreadAngle = Vector2.new(25, 25)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-200, 200)
	emitter.Rate = if low then 5 else 14
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Parent = leafSource
	animate(seconds, function(t)
		local grow = math.min(t / (seconds * 0.45), 1)
		local squeeze = math.clamp((t - seconds * 0.7) / (seconds * 0.3), 0, 1)
		local height = math.max(S.vortexHeight * grow * (1 - squeeze), 0.05)
		local spin = t * 9
		local width = S.vortexWidth * (1 - 0.4 * grow)
		column.Size = Vector3.new(height, width, width)
		column.CFrame = CFrame.new(position + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, spin, math.rad(90))
		core.Size = Vector3.new(height, 0.25, 0.25)
		core.CFrame = column.CFrame
		column.Transparency = 0.45 + 0.4 * squeeze
		for _, d in rings do
			local r = (1.15 - d.ring * 0.2) * (1 - squeeze)
			local a = spin * (1 + d.ring * 0.3) + d.j * TAU / perRing
			local y = (0.35 + d.ring * 0.8) * grow * (1 - squeeze) + 1.3 * squeeze
			d.ball.CFrame = CFrame.new(position + Vector3.new(math.cos(a) * r, y, math.sin(a) * r))
		end
		sphere.Size = Vector3.one * (0.2 + squeeze * 1.1)
		sphere.Transparency = if squeeze > 0 then 0.6 - squeeze * 0.4 else 1
	end, function()
		column:Destroy()
		core:Destroy()
		for _, d in rings do
			d.ball:Destroy()
		end
		emitter.Enabled = false
		emitter:Emit(if low then 3 else 8) -- the leaves are let go
		Debris:AddItem(leafSource, 1.2)
		table.insert(pending, { sphere = sphere, position = position, expires = os.clock() + 0.8 })
		task.delay(0.85, function()
			if sphere.Parent then
				tween(sphere, 0.25, { Transparency = 1 })
				Debris:AddItem(sphere, 0.3)
			end
		end)
	end)
end

local active = {} -- [userId] = whirlpools playing
function FX.awaken(position, radius, hold, who, reduced)
	if not near(position) then
		return
	end
	local low = lowQuality(reduced)
	local r = math.clamp((radius or 8) * S.sealShare, S.sealMin, S.sealMax)
	FX.sound("ImpactSigil", position)
	task.delay(0.3, FX.sound, "SigilRing", position)
	local seal = buildSeal(position, r, low)
	runSeal(seal, hold + 0.9, hold + 0.3)
	if not low then
		arcs(position, r, hold)
	end
	local key = who or 0
	active[key] = (active[key] or 0) + 1
	task.delay(hold + 0.2, function()
		active[key] = math.max((active[key] or 1) - 1, 0)
	end)
	if active[key] > S.maxAwakenings or hold < 0.3 then
		return
	end
	task.delay(0.15, vortex, position, hold - 0.15, low)
end

-- ---------- E. the oasis wave ----------
function FX.wave(position, radius, reduced)
	-- the whirlpool's sphere bursts into the wave
	for index = #pending, 1, -1 do
		local p = pending[index]
		if os.clock() > p.expires or not p.sphere.Parent then
			table.remove(pending, index)
		elseif (p.position - position).Magnitude < 4 then
			tween(p.sphere, 0.2, { Size = Vector3.one * 2.6, Transparency = 1 })
			Debris:AddItem(p.sphere, 0.25)
			table.remove(pending, index)
		end
	end
	if not near(position) then
		return
	end
	FX.sound("OasisWave", position)
	local reach = math.max(radius or 8, 3)
	ripple(position, C.glow, S.waveTime, 1, reach * 2, 0)
	ripple(position, C.turquoise, S.waveTime * 1.5, 1, reach * 1.8, 0.35)
	-- the wet shimmer the wave leaves behind
	local slab = piece("WetShimmer", Vector3.new(reach * 1.7, 0.05, reach * 1.7), CFrame.new(position + Vector3.new(0, 0.12, 0)), C.orb, Enum.Material.SmoothPlastic, 1)
	local wet = Instance.new("Decal")
	wet.Face = Enum.NormalId.Top
	wet.Texture = WET
	wet.Color3 = rgb(70, 190, 210)
	wet.Transparency = 0.45
	wet.Parent = slab
	tween(wet, S.wetTime, { Transparency = 1 }, Enum.EasingStyle.Sine)
	Debris:AddItem(slab, S.wetTime + 0.1)
	local low = lowQuality(reduced)
	droplets(position + Vector3.new(0, 0.4, 0), if low then 6 else 14, 7)
	task.delay(0.25, leaves, position + Vector3.new(0, 0.5, 0), if low then 4 else 10, 5, false) -- droplets become leaf motes
end

-- ---------- F. grass bloom ----------
local lastBloom = 0
function FX.bloom(position, radius, restored, reduced)
	local now = os.clock()
	if now - lastBloom < S.bloomGap or not near(position) then
		return
	end
	lastBloom = now
	local count = math.clamp(math.floor(restored / 4) + 2, 2, if lowQuality(reduced) then 3 else 6)
	for _ = 1, count do
		local a = math.random() * TAU
		local d = math.sqrt(math.random()) * (radius or 8) * 0.75
		local at = position + Vector3.new(math.cos(a) * d, 0.1, math.sin(a) * d)
		for j = 1, 2 do
			local start = CFrame.new(at) * CFrame.Angles(0, a + j * math.pi, math.rad(22))
			local sprout = piece("Sprout", Vector3.new(0.05, 0.05, 0.05), start, C.life, Enum.Material.SmoothPlastic, 0)
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = sprout
			tween(sprout, 0.3, { Size = Vector3.new(0.12, 0.6, 0.3), CFrame = start * CFrame.new(0, 0.3, 0) }, Enum.EasingStyle.Back)
			task.delay(1.1, function()
				if sprout.Parent then
					tween(sprout, 0.4, { Transparency = 1, Size = Vector3.new(0.05, 0.2, 0.1) })
				end
			end)
			Debris:AddItem(sprout, 1.6)
		end
	end
	leaves(position + Vector3.new(0, 0.3, 0), 6 + math.min(restored, 10), 4, false)
	ripple(position, C.life, 0.6, 1, (radius or 8) * 1.2, 0.5) -- a soft green shimmer over the new grass
end

-- ---------- G. water returns to the orb ----------
function FX.returnDroplets(who, reduced)
	local orb = orbOf(who)
	if not orb or not near(orb.Position) then
		return
	end
	FX.sound("WaterReturn", orb.Position)
	local drops = {}
	for k = 1, (if lowQuality(reduced) then 2 else 4) do
		local a = k * TAU / 4 + math.random()
		drops[k] = { ball = trailBall(orb.Position, 0.12), offset = Vector3.new(math.cos(a) * 1.3, -0.4 - math.random() * 0.6, math.sin(a) * 1.3) }
	end
	animate(0.55, function(t)
		local f = t / 0.55
		local e = f * f * (3 - 2 * f)
		for _, d in drops do
			local swirl = CFrame.Angles(0, e * 2.4, 0):VectorToWorldSpace(d.offset)
			d.ball.CFrame = CFrame.new(orb.Position + swirl * (1 - e))
		end
	end, function()
		for _, d in drops do
			d.ball:Destroy()
		end
		local ring = piece("OrbPulse", Vector3.new(0.05, 0.5, 0.5), CFrame.new(orb.Position) * CFrame.Angles(0, 0, math.rad(90)), C.glow, Enum.Material.Neon, 0.4, Enum.PartType.Cylinder)
		tween(ring, 0.3, { Size = Vector3.new(0.05, 1.3, 1.3), Transparency = 1 })
		Debris:AddItem(ring, 0.35)
	end)
end

-- ---------- H. unlock / upgrade ----------
function FX.upgrade(who)
	local character = who.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not near(root.Position) then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local feet = root.Position - Vector3.new(0, (humanoid and humanoid.HipHeight or 2) + root.Size.Y / 2, 0)
	local tool = staffOf(character)
	local orb = tool and tool:FindFirstChild("Muzzle")
	FX.sound("Upgrade", root.Position)
	ripple(feet, C.glow, 0.9, 2, 13, 0.1)
	ripple(feet, C.turquoise, 1.2, 2, 11, 0.4)
	local crystal = tool and tool:FindFirstChild("Staff_Orb")
	if crystal then
		local rest = crystal.Transparency
		tween(crystal, 0.2, { Transparency = 0.9 })
		task.delay(0.25, function()
			tween(crystal, 0.3, { Transparency = 0.2 })
		end)
		task.delay(0.9, function()
			tween(crystal, 0.4, { Transparency = rest })
		end)
	end
	local gem = tool and tool:FindFirstChild("Staff_Gem")
	if gem then
		local color = gem.Color
		task.delay(0.6, function()
			gem.Color = Color3.new(1, 1, 1)
			tween(gem, 0.4, { Color = color })
		end)
	end
	if tool then
		local light = Instance.new("Highlight")
		light.FillColor = C.glow
		light.FillTransparency = 0.7
		light.OutlineColor = C.turquoise
		light.OutlineTransparency = 0.1
		light.DepthMode = Enum.HighlightDepthMode.Occluded
		light.Parent = tool
		tween(light, 1, { FillTransparency = 1, OutlineTransparency = 1 })
		Debris:AddItem(light, 1.1)
	end
	local ribbons = {}
	for k = 1, 3 do
		ribbons[k] = trailBall(feet, 0.16)
	end
	animate(0.9, function(t)
		local f = t / 0.9
		local top = if orb then orb.Position else root.Position + Vector3.new(0, 2, 0)
		for k, ball in ribbons do
			local a = f * TAU * 2 + k * TAU / 3
			local r = 1.3 - f * 1.0
			local y = feet.Y + (top.Y - feet.Y) * f
			ball.CFrame = CFrame.new(Vector3.new(root.Position.X + math.cos(a) * r, y, root.Position.Z + math.sin(a) * r))
		end
	end, function()
		for _, ball in ribbons do
			ball:Destroy()
		end
		local at = if orb then orb.Position else root.Position
		droplets(at, 12, 6)
		leaves(at, 8, 5, false)
	end)
end

-- ---------- I. zone / milestone completion ----------
local lastCompletion = {}
function FX.completion(who)
	local character = who.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not near(root.Position) or os.clock() - (lastCompletion[who] or 0) < S.completionGap then
		return
	end
	lastCompletion[who] = os.clock()
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local feet = root.Position - Vector3.new(0, (humanoid and humanoid.HipHeight or 2) + root.Size.Y / 2, 0)
	FX.sound("Completion", root.Position)
	FX.sound("CompletionChime", root.Position)
	local seal = buildSeal(feet, 6, lowQuality(false))
	runSeal(seal, 2.4, 1.6)
	local column = piece("BlessingColumn", Vector3.new(0.1, 1.6, 1.6), CFrame.new(feet) * CFrame.Angles(0, 0, math.rad(90)), C.orb, Enum.Material.Glass, 0.35, Enum.PartType.Cylinder)
	animate(0.9, function(t)
		local h = 9 * math.min(t / 0.35, 1)
		column.Size = Vector3.new(h, 1.6, 1.6)
		column.CFrame = CFrame.new(feet + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, t * 4, math.rad(90))
	end, function()
		column:Destroy()
		droplets(feet + Vector3.new(0, 8, 0), 24, 8)
		leaves(feet + Vector3.new(0, 8, 0), 30, 5, true) -- the droplets drift down as leaf motes
	end)
	local tool = staffOf(character)
	local orb = tool and tool:FindFirstChild("Muzzle")
	if orb then
		local light = Instance.new("PointLight")
		light.Color = C.glow
		light.Range = 14
		light.Brightness = 6
		light.Parent = orb
		tween(light, 0.9, { Brightness = 0 })
		Debris:AddItem(light, 1)
	end
end

return FX
