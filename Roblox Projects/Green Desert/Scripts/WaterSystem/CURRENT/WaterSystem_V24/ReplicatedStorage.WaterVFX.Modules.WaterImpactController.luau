-- WaterImpactController (2026-12-06, owner brief "Universal Water VFX & SFX System"): the ONE ground-impact effect
-- every water tool uses, on each screen (cosmetic only; the server decides what turns green). Where water hits the
-- ground, in five layers, all time-based (WaterEmitterConfig.Timing), sized by the tool's profile:
--   A  central splash   a clear splash crown (Blender mesh, Glass) rises, its jets and beads up, then sinks and
--                       spreads; thin tendrils fling out; droplets of mixed sizes shoot away
--   B  outward splash   a thin ring of water runs out over the sand, low spray skims outward
--   C  droplets         streak particles in two sizes plus a few mesh droplets on real arcs that land and splash
--   D  ground moisture  a dark damp patch spreads under it, catches a few glints, lingers, then dries
--   E  final spread     ripples spread and fade, tiny drops settle; the settle sound plays
-- WaterImpactController.splash(position, opts)
--   opts.profile  a WaterEmitterConfig profile name or table (default Jug)
--   opts.scale    size of this hit (0.5 a few drops ... 2.6 a bucketful), opts.strength (default the profile's)
--   opts.source   who made it (sound ducking per source), opts.sound (false: silent satellite splash)
-- Meshes come from ReplicatedStorage.WaterVFX (SplashAssets / DropletAssets / RippleAssets); until they are there a
-- particle splash (RealWater) stands in. Parts are pooled; splashes over the quality's maxImpacts, or far from the
-- camera, play a cheap version; everything cleans itself up.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local eyeOf = require(game:GetService("ReplicatedStorage").Shared:WaitForChild("SkyView"):WaitForChild("Eye")) -- (2026-12-31) the camera, or the player in the sky view
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.WaterVFX.Modules.WaterEmitterConfig)
local Audio = require(ReplicatedStorage.WaterVFX.Modules.WaterAudioController)
local RealWater = require(ReplicatedStorage.Shared.Water.RealWater)

local Impact = {}
local G = RealWater.G or 60
local T = Config.Timing
local L = Config.Look

local holder = workspace:FindFirstChild("ActiveWaterEffects")
if not holder then
	holder = Instance.new("Folder")
	holder.Name = "ActiveWaterEffects"
	holder.Parent = workspace
end

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { workspace.Terrain }

local function NS(...)
	local list, points = { ... }, {}
	for i = 1, #list, 2 do
		table.insert(points, NumberSequenceKeypoint.new(list[i], list[i + 1]))
	end
	return NumberSequence.new(points)
end
local function easeOut(x)
	x = math.clamp(x, 0, 1)
	return 1 - (1 - x) * (1 - x)
end

-- ---------- assets ----------
local templates = {} -- [name] = MeshPart, with its unit size (width 1)
local function template(name)
	local found = templates[name]
	if found ~= nil then
		return found or nil
	end
	local root = ReplicatedStorage:FindFirstChild("WaterVFX")
	local part = root and root:FindFirstChild(name, true)
	if part and part:IsA("MeshPart") then
		local s = part.Size
		templates[name] = { part = part, unit = s / math.max(s.X, s.Z, 0.001) }
		return templates[name]
	end
	return nil -- not cached: the assets may arrive later
end
function Impact.ready()
	return template("Splash_Medium") ~= nil
end

local pools = {} -- [name] = { free parts }
local POOL_MAX = 16
local inUse = 0 -- splash meshes alive now (Quality maxParts)
local function take(name)
	local pool = pools[name]
	if pool and #pool > 0 then
		local part = table.remove(pool)
		part.Parent = holder
		part:SetAttribute("Counted", true)
		inUse += 1
		return part
	end
	local t = template(name)
	if not t then
		return nil
	end
	local part = t.part:Clone()
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = Enum.Material.Glass
	part.Color = L.waterColor
	part.Reflectance = 0.08
	part:SetAttribute("PoolName", name)
	for _, child in part:GetChildren() do
		if not child:IsA("SurfaceAppearance") then
			child:Destroy()
		end
	end
	part.Parent = holder
	part:SetAttribute("Counted", true)
	inUse += 1
	return part
end
local function give(part)
	if not part then
		return
	end
	if part:GetAttribute("Counted") then
		part:SetAttribute("Counted", nil)
		inUse = math.max(inUse - 1, 0)
	end
	local name = part:GetAttribute("PoolName") or part.Name
	pools[name] = pools[name] or {}
	if #pools[name] < POOL_MAX then
		part.Parent = nil
		table.insert(pools[name], part)
	else
		part:Destroy()
	end
end

-- plain parts for the wet patch and the anchors that hold particle emitters
local function plainPart(name)
	local pool = pools[name]
	if pool and #pool > 0 then
		local part = table.remove(pool)
		part.Parent = holder
		return part
	end
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.new(1, 0.05, 1)
	p:SetAttribute("PoolName", name)
	p.Parent = holder
	return p
end

-- ---------- the update loop: every live piece steps here, by time ----------
local live = {}
local impacts = 0
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	for i = #live, 1, -1 do
		local ok, alive = pcall(live[i], now)
		if not ok or not alive then
			table.remove(live, i)
		end
	end
end)
local function run(step)
	table.insert(live, step)
end

-- a frame lying on the ground with this normal, turned `yaw` about it
local function onGround(at, normal, yaw)
	local side = normal:Cross(Vector3.zAxis)
	if side.Magnitude < 0.01 then
		side = normal:Cross(Vector3.xAxis)
	end
	side = side.Unit
	local back = side:Cross(normal).Unit
	return CFrame.fromMatrix(at, side, normal, back) * CFrame.Angles(0, yaw or 0, 0)
end

local function groundAt(position)
	local hit = workspace:Raycast(position + Vector3.new(0, 6, 0), Vector3.new(0, -16, 0), groundParams)
	if hit then
		return hit.Position, hit.Normal
	end
	return position, Vector3.yAxis
end

-- ---------- particle anchor (one per impact) ----------
local EMITTERS = { "Droplets", "BigDroplets", "Skim", "Mist", "Settle", "Glints" }
local function anchorAt(cf)
	local a = plainPart("ImpactAnchor")
	a.Size = Vector3.new(0.2, 0.2, 0.2)
	a.CFrame = cf
	local up = a:FindFirstChild("Up")
	if not up then
		up = Instance.new("Attachment")
		up.Name = "Up"
		up.Parent = a
		for _, name in EMITTERS do
			local e = Instance.new("ParticleEmitter")
			e.Name = name
			e.Rate = 0
			e.EmissionDirection = Enum.NormalId.Top
			e.Color = ColorSequence.new(Color3.fromRGB(230, 245, 255), Color3.fromRGB(150, 205, 245))
			e.LightInfluence = 0.7
			e.LightEmission = 0.25
			e.Parent = up
		end
	end
	return a, up
end

local function emit(up, name, props, count)
	if count < 1 then
		return
	end
	local e = up[name]
	for k, v in props do
		e[k] = v
	end
	e:Emit(math.floor(count))
end

-- ---------- layers ----------
local function crownLayer(cf, width, height, meshName, baseT)
	local part = take(meshName)
	if not part then
		return false
	end
	local unit = template(meshName).unit
	local full = Vector3.new(unit.X * width, unit.Y * width * height, unit.Z * width)
	local start = os.clock()
	local function place(sx, sy)
		local size = Vector3.new(full.X * sx, math.max(full.Y * sy, 0.05), full.Z * sx)
		part.Size = size
		part.CFrame = cf * CFrame.new(0, size.Y / 2 - 0.05, 0)
	end
	place(0.55, 0.2)
	part.Transparency = baseT
	run(function(now)
		local t = now - start
		if t < T.crownRise then
			local k = easeOut(t / T.crownRise)
			place(0.55 + 0.45 * k, 0.2 + 0.8 * k)
			return true
		end
		local u = (t - T.crownRise) / T.crownFall
		if u >= 1 then
			give(part)
			return false
		end
		place(1 + 0.2 * u, 1 - 0.5 * u * u)
		part.Transparency = baseT + (1 - baseT) * u ^ 1.3
		return true
	end)
	return true
end

local function tendrilLayer(cf, width, count, strength)
	for i = 1, count do
		local name = if i % 2 == 0 then "Tendril_B" else "Tendril_A"
		local part = take(name)
		if not part then
			return
		end
		local unit = template(name).unit
		local length = width * (0.35 + 0.25 * math.random()) * math.clamp(strength, 0.5, 1.4)
		local full = unit * length
		local yaw = (i / count) * math.pi * 2 + math.random() * 0.8
		local lift = math.rad(10 + math.random() * 25)
		local start = os.clock()
		local base = cf * CFrame.Angles(0, yaw, 0)
		run(function(now)
			local t = (now - start) / T.tendrilLife
			if t >= 1 then
				give(part)
				return false
			end
			local grow = easeOut(t / 0.25)
			local droop = lift - math.rad(55) * t * t -- flung up, then falling
			local size = full * Vector3.new(0.3 + 0.7 * grow, 1, 1)
			part.Size = size
			part.CFrame = base * CFrame.Angles(0, 0, droop) * CFrame.new(size.X / 2 + width * 0.18 * (0.6 + t), size.Y * 0.2, 0)
			part.Transparency = 0.25 + 0.75 * math.max(0, (t - 0.45) / 0.55)
			return true
		end)
	end
end

local function dropletLayer(cf, width, count, strength, sizes)
	for i = 1, count do
		local part = take("Droplet_Tear")
		if not part then
			return
		end
		local unit = template("Droplet_Tear").unit
		local r = sizes[1] + (sizes[2] - sizes[1]) * math.random()
		part.Size = unit * (r * 2.2)
		part.Transparency = 0.2
		local yaw = math.random() * math.pi * 2
		local out = cf:VectorToWorldSpace(Vector3.new(math.cos(yaw), 0, math.sin(yaw)))
		local speed = (7 + 6 * math.random()) * math.sqrt(math.max(strength, 0.3))
		local v0 = out * speed * 0.45 + cf.UpVector * speed
		local p0 = cf.Position + out * width * 0.3 + cf.UpVector * 0.4
		local floorY = cf.Position.Y - 0.3
		local start = os.clock()
		run(function(now)
			local t = now - start
			local v = v0 + Vector3.new(0, -G * t, 0)
			local p = p0 + v0 * t + Vector3.new(0, -0.5 * G * t * t, 0)
			if p.Y < floorY or t > 1.2 then
				give(part)
				return false
			end
			local up = if v.Magnitude > 0.01 then v.Unit else Vector3.yAxis
			local right = up:Cross(Vector3.zAxis)
			if right.Magnitude < 0.01 then
				right = up:Cross(Vector3.xAxis)
			end
			part.CFrame = CFrame.fromMatrix(p, right.Unit, up)
			return true
		end)
	end
end

-- a ring of water running out over the ground (layer B), or a ripple (layer E)
local function ringLayer(cf, from, to, life, startT, thick, delay)
	task.delay(delay or 0, function()
		local part = take("Ripple_Ring")
		local unit
		if part then
			unit = template("Ripple_Ring").unit
		else
			part = plainPart("RingStandIn")
			part.Shape = Enum.PartType.Cylinder
			part.Material = Enum.Material.Glass
			part.Color = L.ringColor
		end
		local start = os.clock()
		run(function(now)
			local u = (now - start) / life
			if u >= 1 then
				if unit then
					give(part)
				else
					part.Transparency = 1
					give(part)
				end
				return false
			end
			local w = from + (to - from) * easeOut(u)
			if unit then
				part.Size = Vector3.new(unit.X * w, math.max(unit.Y * w, thick), unit.Z * w)
				part.CFrame = cf * CFrame.new(0, 0.06, 0)
			else
				part.Size = Vector3.new(0.04, w, w)
				part.CFrame = cf * CFrame.new(0, 0.05, 0) * CFrame.Angles(0, 0, math.pi / 2)
			end
			part.Transparency = startT + (1 - startT) * u
			return true
		end)
	end)
end

-- the damp patch (layer D). Water landing on a patch that is still damp keeps that one wet (and a little bigger)
-- instead of stacking another (holding the sprayer makes one wet area, not twenty patches).
local wetLive = {} -- { position, width, refresh = function(width) }
local function wetLayer(cf, width)
	for _, w in wetLive do
		if (w.position - cf.Position).Magnitude < math.max(w.width, width, 3.5) * 0.6 then
			w.refresh(width)
			return
		end
	end
	local part = plainPart("WetPatch")
	local texture = Config.Textures.WetPatch
	local decal = part:FindFirstChild("Wet")
	if texture ~= "" then
		part.Shape = Enum.PartType.Block
		part.Transparency = 1
		if not decal then
			decal = Instance.new("Decal")
			decal.Name = "Wet"
			decal.Face = Enum.NormalId.Top
			decal.Parent = part
		end
		decal.Texture = texture
		decal.Color3 = L.wetColor
	else
		part.Shape = Enum.PartType.Cylinder
		part.Material = Enum.Material.SmoothPlastic
		part.Color = L.wetColor
	end
	local lift = 0.03 + math.random() * 0.03 -- overlapping patches do not flicker
	local yaw = math.random() * math.pi * 2
	local start = os.clock()
	local total = T.wetGrow + T.wetHold + T.wetFade
	local entry = { position = cf.Position, width = width }
	function entry.refresh(more)
		local t = os.clock() - start
		if t > T.wetGrow then
			start = os.clock() - T.wetGrow -- back to fully wet, holding
		end
		width = math.min(math.max(width, more) * 1.05, entry.width * 1.6)
	end
	table.insert(wetLive, entry)
	run(function(now)
		local t = now - start
		if t >= total then
			table.remove(wetLive, table.find(wetLive, entry))
			if decal then
				decal.Transparency = 1
			end
			part.Transparency = 1
			give(part)
			return false
		end
		local w = width * (0.6 + 0.4 * easeOut(t / T.wetGrow))
		local fade = math.max(0, (t - T.wetGrow - T.wetHold) / T.wetFade)
		if decal then
			part.Size = Vector3.new(w, 0.05, w)
			part.CFrame = cf * CFrame.Angles(0, yaw, 0) * CFrame.new(0, lift, 0)
			decal.Transparency = L.wetTransparency + (1 - L.wetTransparency) * fade
		else
			part.Size = Vector3.new(0.04, w, w)
			part.CFrame = cf * CFrame.new(0, lift, 0) * CFrame.Angles(0, 0, math.pi / 2)
			part.Transparency = 0.55 + 0.45 * fade
		end
		return true
	end)
end

-- ---------- one impact ----------
function Impact.splash(position, opts)
	opts = opts or {}
	local profile = opts.profile
	if type(profile) ~= "table" then
		profile = Config.Profiles[profile or "Jug"] or Config.Profiles.Jug
	end
	local scale = opts.scale or 1
	local strength = (opts.strength or profile.impactStrength) * math.clamp(scale, 0.5, 1.6)
	local _, q = Config.quality()
	local distance = (eyeOf() - position).Magnitude
	if opts.sound ~= false then
		Audio.impact(profile, position, strength, opts.source)
		task.delay(T.crownRise + 0.25, Audio.settle, position, strength, opts.source)
	end
	if distance > 240 then
		return -- too far to see
	end
	local ground, normal = groundAt(position)
	local cf = onGround(ground, normal, math.random() * math.pi * 2)
	local width = (2 * scale * profile.splashRadius + 0.6)
	local cheap = impacts >= q.maxImpacts or distance > 140 or not Impact.ready() or inUse >= q.maxParts
	-- satellites, and splashes while many meshes are alive, keep to the crown and the ground layers
	local lite = opts.sound == false or inUse >= q.maxParts * 0.7
	impacts += 1
	task.delay(T.crownRise + T.crownFall, function()
		impacts -= 1
	end)

	-- D: the damp patch under everything (cheap splashes too, it is what the eye reads as "water hit the sand")
	if q.wet then
		wetLayer(cf, width * (0.85 + 0.35 * math.sqrt(profile.waterVolume)))
	end
	if cheap then
		RealWater.splash(ground, scale)
		return
	end

	-- A: the central splash
	local names = profile.splash
	local meshName = "Splash_" .. names[math.random(1, #names)]
	crownLayer(cf, width, profile.splashHeight * (0.85 + 0.3 * math.random()) * math.clamp(0.8 + 0.25 * strength, 0.8, 1.3), meshName, L.waterTransparency)
	local tendrils = if lite then 0 else math.min(q.tendrils, math.floor(q.tendrils * math.clamp(strength, 0, 1) + 0.5))
	if tendrils > 0 then
		tendrilLayer(cf, width, tendrils, strength)
	end
	-- C: droplets
	local a, up = anchorAt(cf * CFrame.new(0, 0.25, 0))
	local sizes = profile.dropletSize
	local n = profile.dropletCount * q.droplets * math.clamp(scale, 0.5, 1.5)
	local speed = math.sqrt(math.max(strength, 0.2))
	emit(up, "Droplets", {
		Texture = Config.Textures.Streak, Orientation = Enum.ParticleOrientation.VelocityParallel,
		Speed = NumberRange.new(6 * speed, 13 * speed), SpreadAngle = Vector2.new(50, 50), Acceleration = Vector3.new(0, -G, 0),
		Lifetime = NumberRange.new(T.dropletLife[1], T.dropletLife[2]), Size = NS(0, sizes[1] * 2.6, 1, sizes[1] * 1.6),
		Transparency = NS(0, 0.1, 0.6, 0.3, 1, 1),
	}, n)
	emit(up, "BigDroplets", {
		Texture = Config.Textures.Streak, Orientation = Enum.ParticleOrientation.VelocityParallel,
		Speed = NumberRange.new(4 * speed, 9 * speed), SpreadAngle = Vector2.new(35, 35), Acceleration = Vector3.new(0, -G, 0),
		Lifetime = NumberRange.new(0.5, 0.75), Size = NS(0, sizes[2] * 2.6, 1, sizes[2] * 2),
		Transparency = NS(0, 0.05, 0.7, 0.2, 1, 1),
	}, n * 0.35)
	if q.meshDroplets > 0 and not lite then
		dropletLayer(cf, width, math.min(q.meshDroplets, math.floor(q.meshDroplets * math.clamp(strength, 0.3, 1) + 0.5)), strength, sizes)
	end
	-- B: outward ring and low spray skimming the sand
	ringLayer(cf, width * 0.45, width * (1.05 + 0.25 * strength), T.ringLife, 0.25, 0.05, 0)
	emit(up, "Skim", {
		Texture = Config.Textures.Spray, Speed = NumberRange.new(3 * speed, 7 * speed), SpreadAngle = Vector2.new(82, 82),
		Acceleration = Vector3.new(0, -G * 0.6, 0), Drag = 2, Lifetime = NumberRange.new(0.3, 0.5),
		Size = NS(0, width * 0.12, 1, width * 0.22), Transparency = NS(0, 0.45, 1, 1), Rotation = NumberRange.new(0, 360),
	}, 4 + 6 * q.droplets * math.clamp(strength, 0.4, 1.4))
	local mist = profile.mistDensity * q.mist
	emit(up, "Mist", {
		Texture = Config.Textures.Mist, Speed = NumberRange.new(0.5, 2), SpreadAngle = Vector2.new(70, 70), Drag = 2,
		Lifetime = NumberRange.new(0.8, 1.4), Size = NS(0, width * 0.35, 1, width * 0.8), Transparency = NS(0, 0.82, 1, 1),
		Rotation = NumberRange.new(0, 360), Acceleration = Vector3.new(0, 0.5, 0),
	}, mist * 3)
	-- E: ripples and settling drops, glints on the wet sand
	local ripples = if lite then 1 else math.clamp(math.floor(q.ripples * math.clamp(profile.waterVolume, 0.5, 1.4) + 0.5), 1, q.ripples + 1)
	for i = 1, ripples do
		ringLayer(cf, width * 0.3, width * (0.9 + 0.2 * i), T.rippleLife, 0.55, 0.03, T.crownRise + T.rippleGap * i)
	end
	task.delay(T.crownRise + 0.2, function()
		emit(up, "Settle", {
			Texture = Config.Textures.Streak, Orientation = Enum.ParticleOrientation.VelocityParallel,
			Speed = NumberRange.new(1.5, 4), SpreadAngle = Vector2.new(30, 30), Acceleration = Vector3.new(0, -G, 0),
			Lifetime = NumberRange.new(0.2, 0.35), Size = NS(0, sizes[1] * 1.8, 1, sizes[1]), Transparency = NS(0, 0.2, 1, 1),
		}, 3 + 4 * q.droplets)
		emit(up, "Glints", {
			Texture = Config.Textures.Glint, Speed = NumberRange.new(0, 0), Lifetime = NumberRange.new(0.25, 0.45),
			Size = NS(0, 0, 0.4, 0.35, 1, 0), LightEmission = 1, Shape = Enum.ParticleEmitterShape.Disc,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, Rotation = NumberRange.new(0, 90),
		}, q.glints)
	end)
	task.delay(2, function()
		give(a)
	end)
end

return Impact
