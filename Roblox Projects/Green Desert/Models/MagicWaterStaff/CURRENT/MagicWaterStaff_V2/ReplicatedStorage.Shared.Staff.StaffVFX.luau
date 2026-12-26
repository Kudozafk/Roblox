-- StaffVFX: everything the Verdant Oasis Seal shows, as separate reusable effects. Cosmetic only, on each screen; the
-- server decides what lands where and what turns green.
--   StaffVFX.charge(tool, small)     Charging and FullCharge: returns { set(k), full(), stop(released) }
--   StaffVFX.launch(position)        Launching: the kick of light at the staff as an orb leaves
--   StaffVFX.orb()                   Launching / Hovering / Falling: returns { move(position, stage, share, dt), free() }
--   StaffVFX.impact(ground, radius)  GroundImpact and MagicalSeal: flash, crown of light, beam, turning rune rings, leaves
--   StaffVFX.growth(ground, radius)  VegetationGrowth: the wave that runs out and the shoots that rise behind it
-- Orbs, impacts and growth are taken from pools and put back, so casting makes nothing new once the pools are warm.
-- Leaves are leaf-shaped meshes and leaf pictures. Meshes: ReplicatedStorage.WaterVFX.VerdantSealAssets (from Blender).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local StaffConfig = require(script.Parent.StaffConfig)
local Assets = ReplicatedStorage:WaitForChild("WaterVFX"):WaitForChild("VerdantSealAssets")
local Emitter = require(ReplicatedStorage.WaterVFX:WaitForChild("Modules"):WaitForChild("WaterEmitterConfig"))
local C, TEX, ON = StaffConfig.Colors, StaffConfig.Textures, StaffConfig.Effects

local StaffVFX = {}
StaffVFX.reduced = false -- Features.StaffEffects keeps this at the player's ReducedEffects setting
local TAU = math.pi * 2
local NR, NS, NSK, CS, V3 = NumberRange.new, NumberSequence.new, NumberSequenceKeypoint.new, ColorSequence.new, Vector3.new
local Neon = Enum.Material.Neon
-- How much of each glow is ADDED light. Over sunlit sand, added light only turns everything white, so the glows are mostly
-- laid over the scene as saturated green, with a little added light for sparkle.
local SOFT, LINE = 0.12, 0.3

local folder = Instance.new("Folder")
folder.Name = "VerdantSealFX"
folder.Parent = workspace

-- 1 on a strong device, less on a weak one or with Reduced effects
local function share()
	if StaffVFX.reduced then
		return 0.35
	end
	local ok, q = pcall(Emitter.quality)
	return if ok and q == "LOW" then 0.35 elseif ok and q == "MEDIUM" then 0.65 else 1
end
local function keys(...)
	local a, list = { ... }, {}
	for i = 1, #a, 2 do
		list[#list + 1] = NSK(a[i], a[i + 1])
	end
	return NS(list)
end
local function backOut(t)
	t -= 1
	return 1 + 2.4 * t * t * t + 1.4 * t * t
end
local function mesh(name, color, transparency, parent)
	local p = Assets[name]:Clone()
	p.Color = color
	p.Transparency = transparency or 0
	p.Material = Neon
	p.Parent = parent or folder
	return p
end
local function blank(name, parent)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = V3(0.2, 0.2, 0.2)
	p.Transparency = 1
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Parent = parent or folder
	return p
end
local function at(parent, name, position)
	local a = Instance.new("Attachment")
	a.Name = name
	a.Position = position or Vector3.zero
	a.Parent = parent
	return a
end
local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	e.LightInfluence = 0
	e.LightEmission = 0.8
	for k, v in props do
		e[k] = v
	end
	e.Parent = parent
	return e
end
local function burst(e, count)
	local n = math.max(math.floor(count * share() * StaffConfig.EFFECT_INTENSITY + 0.5), 1)
	e:Emit(n)
end
local LEAF_ALPHA = keys(0, 0, 0.75, 0.05, 1, 1)
local FLUTTER = keys(0, 0, 0.15, 0.6, 0.3, -0.5, 0.45, 0.55, 0.6, -0.4, 0.75, 0.45, 1, 0)
local function leaves(parent, texture, props)
	local base = {
		Name = "Leaves", Texture = texture, Color = CS(C.bright, C.leafDark), LightEmission = 0.25, Transparency = LEAF_ALPHA, Squash = FLUTTER,
		Rotation = NR(0, 360), RotSpeed = NR(-220, 220), Size = keys(0, 0.35, 0.8, 0.42, 1, 0.2),
	}
	for k, v in props do
		base[k] = v
	end
	return emitter(parent, base)
end

-- ---------- one loop runs every living effect ----------
local running = {}
RunService:BindToRenderStep("VerdantSealFX", Enum.RenderPriority.Camera.Value + 5, function(dt)
	for step in running do
		step(dt)
	end
end)

-- a pool: make() builds one, take() hands out a free one (or the oldest working one when `most` are out)
local function newPool(most, make)
	local pool = { free = {}, out = {} }
	function pool.take()
		local item = table.remove(pool.free)
		if not item then
			if #pool.out >= most then
				item = pool.out[1]
				item:free()
				table.remove(pool.free, table.find(pool.free, item))
			else
				item = make()
				item.free = function(self)
					local index = table.find(pool.out, self)
					if index then
						table.remove(pool.out, index)
						running[self.step] = nil
						self:rest()
						table.insert(pool.free, self)
					end
				end
			end
		end
		table.insert(pool.out, item)
		return item
	end
	return pool
end

-- ---------- Charging and FullCharge ----------
local RINGS = { -- size, tilt, turn speed, appears at this share of the charge
	{ 1.00, CFrame.Angles(0.30, 0, 0.12), 3.2, 0.15 }, { 1.28, CFrame.Angles(-0.42, 0, 0.35), -2.4, 0.42 }, { 0.80, CFrame.Angles(0.95, 0, -0.5), 4.4, 0.68 },
}
function StaffVFX.charge(tool, small)
	local muzzle, wood = tool:FindFirstChild("Muzzle"), tool:FindFirstChild("Staff_Wood")
	if not muzzle or not wood or not ON.Charging then
		return nil
	end
	local q = share()
	local scale = if small then 0.72 else 1 -- smaller in the player's own first-person view, so the aim stays clear
	local self = { k = 0, burstAt = nil, alive = true, clock = 0 }
	local orb, water, vein, gem = tool:FindFirstChild("Staff_Orb"), tool:FindFirstChild("Staff_Water"), tool:FindFirstChild("Staff_Veins"), tool:FindFirstChild("Staff_Gem")
	local skin = gem and gem:FindFirstChildOfClass("SurfaceAppearance")
	local low, high = wood:FindFirstChild("EnergyPathLow"), wood:FindFirstChild("EnergyPathHigh")
	local model = Instance.new("Model")
	model.Name = "StaffCharge"
	model.Parent = folder
	local centre = at(muzzle, "ChargePoint")
	local made = { model, centre }

	local glow = emitter(centre, { Name = "OrbGlow", Texture = TEX.SoftGlow, Color = CS(C.glow), LockedToPart = true, Lifetime = NR(0.25), Rate = 14, Size = NS(0), Transparency = keys(0, 1, 0.4, 0.45, 1, 1), LightEmission = SOFT, Speed = NR(0) })
	local halo = emitter(centre, { Name = "OrbHalo", Texture = TEX.EnergyOrb, Color = CS(C.glow), LockedToPart = true, Lifetime = NR(0.3), Rate = 9, Size = NS(0), Transparency = keys(0, 1, 0.5, 0.35, 1, 1), LightEmission = SOFT, Speed = NR(0), RotSpeed = NR(-60, 60), ZOffset = 0.3 })
	local sparks = emitter(centre, { Name = "Sparks", Texture = TEX.Spark, Color = CS(C.bright, C.glow), LightEmission = LINE, Lifetime = NR(0.4, 0.9), Speed = NR(1.2, 3), SpreadAngle = Vector2.new(180, 180), Size = keys(0, 0.16, 1, 0), Drag = 2, Acceleration = V3(0, 1.5, 0) })
	local rise = emitter(wood, { Name = "ShaftEnergy", Texture = TEX.Spark, Color = CS(C.bright, C.glow), LightEmission = LINE, Lifetime = NR(0.5, 0.9), Speed = NR(1.5, 3.2), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(14, 14), Size = keys(0, 0.05, 0.3, 0.13, 1, 0), LockedToPart = true })
	local drift = { leaves(centre, TEX.LeafA, { Lifetime = NR(0.7, 1.2), Speed = NR(1, 2.4), SpreadAngle = Vector2.new(180, 180), Drag = 1.5, Size = keys(0, 0.05, 0.2, 0.26, 0.8, 0.24, 1, 0) }) }
	for _, e in { glow, halo, sparks, rise, drift[1] } do
		table.insert(made, e)
	end
	local flash = emitter(centre, { Name = "Flash", Texture = TEX.RayBurst, Color = CS(C.bright, C.glow), LightEmission = LINE, LockedToPart = true, Speed = NR(0), Lifetime = NR(0.42), Size = keys(0, 0.6, 0.25, 6.5 * scale, 1, 8 * scale), Transparency = keys(0, 0, 0.35, 0.25, 1, 1), Rotation = NR(0, 360), ZOffset = 1 })
	local ring = emitter(centre, { Name = "FlashRing", Texture = TEX.ShockRing, Color = CS(C.bright, C.glow), LightEmission = LINE, LockedToPart = true, Speed = NR(0), Lifetime = NR(0.45), Size = keys(0, 0.4, 1, 7 * scale), Transparency = keys(0, 0.1, 1, 1), ZOffset = 0.8 })
	local thrown = { leaves(centre, TEX.LeafA, { Lifetime = NR(0.8, 1.5), Speed = NR(6, 13), SpreadAngle = Vector2.new(180, 180), Drag = 3.2, Acceleration = V3(0, -3, 0) }), leaves(centre, TEX.LeafB, { Lifetime = NR(0.8, 1.6), Speed = NR(5, 11), SpreadAngle = Vector2.new(180, 180), Drag = 3, Acceleration = V3(0, -3, 0) }) }
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Shadows = C.glow, 0, 6, false
	light.Parent = centre

	-- the energy climbing the shaft: two ribbons that wind past each other and a spiral round them
	local beams = {}
	if low and high then
		for i = 1, 2 do
			local b = Instance.new("Beam")
			b.Name = "ShaftRibbon" .. i
			b.Texture = if i == 1 then TEX.MagicRibbon else TEX.EnergyTrail
			b.Color = CS(C.glow, C.bright)
			b.Width0, b.Width1 = 0.9, 1.1
			b.FaceCamera = true
			b.LightEmission, b.LightInfluence = LINE, 0
			b.TextureMode = Enum.TextureMode.Wrap
			b.TextureLength = if i == 1 then 1.9 else 3
			b.TextureSpeed = if i == 1 then -1.6 else -2.4
			b.Transparency = NS(1)
			b.Attachment0, b.Attachment1 = low, high
			b.Parent = wood
			beams[i] = b
			table.insert(made, b)
		end
	end
	local helix = mesh("Helix", C.glow, 1, model)
	local rings = {}
	for i, r in RINGS do
		if q > 0.5 or i < 3 then
			rings[i] = mesh("OrbitRing", if i == 2 then C.bright else C.glow, 1, model)
		end
	end
	local flying = {}
	for i = 1, math.floor(12 * q) do
		local l = mesh(if i % 3 == 0 then "LeafB" else "LeafA", if i % 2 == 0 then C.leaf else C.glow, 1, model)
		flying[i] = { part = l, a = i * 2.4, h = (i * 0.37) % 1, size = 0.26 + 0.12 * ((i * 0.61) % 1) }
	end

	local RINGSIZE, HELIX = Assets.OrbitRing:GetAttribute("Native"), Assets.Helix:GetAttribute("Native")
	local spin = 0
	self.step = function(dt)
		if not muzzle.Parent then
			self:stop(false)
			return
		end
		self.clock += dt
		local t, k = self.clock, self.k
		local up = self.burstAt and t - self.burstAt or nil -- seconds since full charge
		local fast = if up then 2.3 else 0.5 + 1.1 * k
		local fade = self.fade or 1
		spin += dt * fast
		local frame = muzzle.CFrame
		local parts, frames = {}, {}
		for i, r in RINGS do
			local p = rings[i]
			if p then
				local show = math.clamp((k - r[4]) / 0.2, 0, 1)
				local size = r[1] * scale * (0.5 + 0.5 * show) * (if up then 1 + 0.10 * math.sin(t * 11 + i) + 0.45 * math.exp(-up * 7) else 1)
				p.Size = V3(RINGSIZE.X * size, RINGSIZE.Y * size, RINGSIZE.Z * size)
				p.Transparency = 1 - (if up then 1 else 0.85) * show * fade
				table.insert(parts, p)
				table.insert(frames, frame * CFrame.new(0, (i - 2) * 0.16 * scale, 0) * r[2] * CFrame.Angles(0, spin * r[3], 0))
			end
		end
		-- the spiral runs up the shaft and wraps the orb as the charge grows
		local reach = math.clamp(k * 2.2, 0, 1)
		local tall = 0.6 + 2.9 * reach
		helix.Size = V3(HELIX.X * 0.62, HELIX.Y * tall, HELIX.Z * 0.62)
		helix.Transparency = 1 - 0.72 * reach * fade * (0.8 + 0.2 * math.sin(t * 9))
		table.insert(parts, helix)
		table.insert(frames, frame * CFrame.new(0, -4.0 + tall / 2, 0) * CFrame.Angles(0, -spin * 3.4, 0))
		for i, l in flying do
			local h = (l.h + t * (0.32 + 0.45 * k) * (if up then 1.5 else 1)) % 1
			local r = (0.62 + 0.75 * math.sin(h * math.pi)) * scale * (if up then 1.15 else 1)
			local a = l.a + spin * 2.6 + h * 4
			local seen = math.clamp(k * 1.6 - i / #flying * 0.7, 0, 1) * math.clamp(math.min(h, 1 - h) * 7, 0, 1) * fade
			local s = l.size * scale * (0.4 + 0.6 * seen)
			l.part.Transparency = 1 - seen
			l.part.Size = V3(0.55, 0.35, 1.2) * s
			table.insert(parts, l.part)
			table.insert(frames, frame * CFrame.new(math.cos(a) * r, -3.6 + h * 4.6, math.sin(a) * r) * CFrame.Angles(t * 2.1 + i, -a, math.sin(t * 5 + i) * 0.9))
		end
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)

		local beat = 0.92 + 0.08 * math.sin(t * (8 + 10 * k))
		local g = k * fade
		glow.Size = NS((0.9 + 2.9 * g) * beat * scale)
		halo.Size = NS(math.max(1.7 * g * beat, 0) * (if up then 1.25 else 1) * scale)
		sparks.Rate = (6 + 34 * k + (if up then 26 else 0)) * q * fade
		rise.Rate = (8 + 40 * k) * q * fade
		drift[1].Rate = (2 + 8 * k + (if up then 6 else 0)) * q * fade
		light.Brightness = (0.2 + 1.2 * k + (if up then 0.3 + 2 * math.exp(-up * 6) else 0)) * fade
		light.Range = 6 + 12 * k
		for i, b in beams do
			-- a front of light climbs the shaft, then the whole ribbon stays lit
			local front = math.clamp(k * 2.4, 0.02, 1)
			local lit = 1 - 0.85 * fade
			b.Transparency = if front < 0.97 then keys(0, 0.7 + 0.3 * (1 - fade), front * 0.75, lit, front, 1, 1, 1) else keys(0, 0.8 + 0.2 * (1 - fade), 0.35, lit, 1, 0.1 + 0.9 * (1 - fade))
			b.Width0, b.Width1 = 0.55 + 0.5 * k, 0.7 + 0.9 * k * (if i == 1 then 1 else 0.7)
		end
		-- the staff itself: turquoise turns to green and brightens, its shape never hidden
		local m = math.clamp(k * 1.15, 0, 1) * fade
		if orb then
			orb.Color = C.water:Lerp(C.glow, m)
		end
		if water then
			water.Color = C.waterHeart:Lerp(C.bright, m)
		end
		if vein then
			vein.Color = C.vein:Lerp(C.white, m)
		end
		if skin then
			skin.EmissiveTint = C.gemGlow:Lerp(C.glow, m)
			skin.EmissiveStrength = 1.2 + 2.6 * m
		end
		if self.ending then
			self.fade = math.max(1 - (t - self.ending) / self.endTime, 0)
			if self.fade <= 0 then
				self:destroy()
			end
		end
	end
	function self:set(k)
		self.k = math.clamp(k, 0, 1)
	end
	function self:full()
		if self.burstAt or not self.alive then
			return
		end
		self.k, self.burstAt = 1, self.clock
		if ON.FullCharge then
			flash:Emit(2)
			ring:Emit(1)
			burst(thrown[1], 16)
			burst(thrown[2], 12)
			burst(sparks, 30)
		end
	end
	-- let go (the light drains into the orbs) or cancelled (it just dies away)
	function self:stop(released)
		if self.ending or not self.alive then
			return
		end
		self.ending, self.endTime = self.clock, if released then 0.9 else 0.35
	end
	function self:destroy()
		if not self.alive then
			return
		end
		self.alive = false
		running[self.step] = nil
		if orb and orb.Parent then
			orb.Color, water.Color, vein.Color = C.water, C.waterHeart, C.vein
			if skin then
				skin.EmissiveTint, skin.EmissiveStrength = C.gemGlow, 1.2
			end
		end
		for _, thing in made do
			thing:Destroy()
		end
	end
	running[self.step] = true
	return self
end

-- ---------- Launching: the kick at the staff ----------
local kicks = newPool(6, function()
	local p = blank("LaunchKick")
	local self = { part = p }
	local a = at(p, "Point")
	self.flash = emitter(a, { Name = "Flash", Texture = TEX.RayBurst, Color = CS(C.bright, C.glow), LightEmission = LINE, Speed = NR(0), Lifetime = NR(0.22), Size = keys(0, 1, 1, 4.2), Transparency = keys(0, 0.05, 1, 1), Rotation = NR(0, 360) })
	self.sparks = emitter(a, { Name = "Sparks", Texture = TEX.Spark, Color = CS(C.bright, C.glow), LightEmission = LINE, Speed = NR(8, 18), Lifetime = NR(0.25, 0.55), Drag = 4, SpreadAngle = Vector2.new(38, 38), EmissionDirection = Enum.NormalId.Top, Size = keys(0, 0.2, 1, 0) })
	self.leaf = leaves(a, TEX.LeafB, { Lifetime = NR(0.6, 1.1), Speed = NR(6, 12), SpreadAngle = Vector2.new(50, 50), EmissionDirection = Enum.NormalId.Top, Drag = 3 })
	self.clock = 0
	self.step = function(dt)
		self.clock += dt
		if self.clock > 1.3 then
			self:free()
		end
	end
	self.rest = function() end
	return self
end)
function StaffVFX.launch(position)
	if not ON.Launching then
		return
	end
	local kick = kicks.take()
	kick.clock = 0
	kick.part.CFrame = CFrame.new(position)
	kick.flash:Emit(1)
	burst(kick.sparks, 12)
	burst(kick.leaf, 4)
	running[kick.step] = true
end

-- ---------- the orbs ----------
local FAR = CFrame.new(0, -900, 0)
local orbs = newPool(15, function()
	local p = blank("EnergyOrb")
	local self = { part = p, clock = 0 }
	local a = at(p, "Heart")
	self.core = Instance.new("Part")
	self.core.Name = "OrbCore"
	self.core.Shape = Enum.PartType.Ball
	self.core.Size = Vector3.one * 0.95
	self.core.Color, self.core.Material = C.white, Neon
	self.core.Anchored, self.core.CanCollide, self.core.CanTouch, self.core.CanQuery, self.core.CastShadow = true, false, false, false, false
	self.core.Parent = folder
	self.look = emitter(a, { Name = "Orb", Texture = TEX.EnergyOrb, Color = CS(C.glow), LightEmission = LINE, LockedToPart = true, Speed = NR(0), Lifetime = NR(0.5), Rate = 6, Size = NS(4.6), Transparency = keys(0, 1, 0.3, 0.42, 0.7, 0.42, 1, 1), RotSpeed = NR(40, 90), Rotation = NR(0, 360), ZOffset = 0.6, Enabled = false })
	self.heart = emitter(a, { Name = "Heart", Texture = TEX.SoftGlow, Color = CS(C.white), LightEmission = 0.5, LockedToPart = true, Speed = NR(0), Lifetime = NR(0.4), Rate = 8, Size = NS(2.6), Transparency = keys(0, 1, 0.4, 0.15, 1, 1), ZOffset = 1.2, Enabled = false })
	self.rays = emitter(a, { Name = "Rays", Texture = TEX.RayBurst, Color = CS(C.bright), LightEmission = 0.5, LockedToPart = true, Speed = NR(0), Lifetime = NR(0.5), Rate = 5, Size = NS(4.2), Transparency = keys(0, 1, 0.5, 0.35, 1, 1), Rotation = NR(0, 360), RotSpeed = NR(-120, 120), ZOffset = 1, Enabled = false })
	self.halo = emitter(a, { Name = "Halo", Texture = TEX.SoftGlow, Color = CS(C.glow), LightEmission = SOFT, LockedToPart = true, Speed = NR(0), Lifetime = NR(0.5), Rate = 6, Size = NS(6.4), Transparency = keys(0, 1, 0.5, 0.72, 1, 1), Enabled = false })
	self.sparks = emitter(a, { Name = "Sparks", Texture = TEX.Spark, Color = CS(C.bright, C.glow), LightEmission = LINE, Speed = NR(0.5, 2.5), Lifetime = NR(0.5, 1), SpreadAngle = Vector2.new(180, 180), Size = keys(0, 0.26, 1, 0), Drag = 1, Enabled = false })
	self.leaf = leaves(a, TEX.LeafA, { Lifetime = NR(0.9, 1.6), Speed = NR(0.8, 2.6), SpreadAngle = Vector2.new(180, 180), Acceleration = V3(0, -1.2, 0), Drag = 1, Size = keys(0, 0.1, 0.2, 0.5, 0.8, 0.45, 1, 0), Enabled = false })
	-- the trail it flies on
	local t0, t1 = at(p, "TrailA", V3(0, 0.62, 0)), at(p, "TrailB", V3(0, -0.62, 0))
	self.trail = Instance.new("Trail")
	self.trail.Name = "OrbTrail"
	self.trail.Texture = TEX.EnergyTrail
	self.trail.TextureMode = Enum.TextureMode.Stretch
	self.trail.Color = CS(C.bright, C.glow)
	self.trail.LightEmission, self.trail.LightInfluence = LINE, 0
	self.trail.FaceCamera = true
	self.trail.Lifetime = 0.42
	self.trail.WidthScale = keys(0, 2.2, 0.3, 1.3, 1, 0)
	self.trail.Transparency = keys(0, 0, 0.6, 0.2, 1, 1)
	self.trail.Attachment0, self.trail.Attachment1 = t0, t1
	self.trail.Enabled = false
	self.trail.Parent = p
	-- two ribbons of light that circle it while it floats
	self.ribbons = {}
	for i = 1, 2 do
		local r0, r1 = at(p, "RibbonA" .. i), at(p, "RibbonB" .. i)
		local r = Instance.new("Trail")
		r.Name = "MagicRibbon" .. i
		r.Color = CS(C.bright, C.glow)
		r.LightEmission, r.LightInfluence = LINE, 0
		r.FaceCamera = true
		r.Lifetime = 0.55
		r.WidthScale = keys(0, 1, 1, 0)
		r.Transparency = keys(0, 0.1, 1, 1)
		r.Attachment0, r.Attachment1 = r0, r1
		r.Enabled = false
		r.Parent = p
		self.ribbons[i] = { r0, r1, r }
	end
	self.ring = mesh("OrbitRing", C.bright, 1)
	self.light = Instance.new("PointLight")
	self.light.Color, self.light.Range, self.light.Brightness, self.light.Shadows = C.glow, 16, 0, false
	self.light.Parent = a
	local RING = Assets.OrbitRing:GetAttribute("Native")
	self.step = function() end
	function self:start(position)
		self.clock = math.random() * 5
		self.stage = nil
		self.part.CFrame = CFrame.new(position)
		self.core.CFrame = self.part.CFrame
		for _, e in { self.look, self.heart, self.rays, self.halo, self.sparks, self.leaf } do
			e:Clear()
			e.Enabled = true
		end
		self.trail:Clear()
		self.trail.Enabled = true
		self.look:Emit(1)
		self.full = share() > 0.5
	end
	function self:move(position, stage, u, dt)
		self.clock += dt
		local t, q = self.clock, share()
		if stage ~= self.stage then
			self.stage = stage
			local fall, hover = stage == "Fall", stage == "Hover"
			self.trail.Lifetime = if fall then 0.5 else 0.5
			self.sparks.Rate = (if fall then 46 elseif hover then 12 else 34) * q
			self.leaf.Rate = (if fall then 12 elseif hover then 5 else 9) * q
			for _, r in self.ribbons do
				r[3].Enabled = hover and ON.Hovering and self.full
			end
		end
		local hovering = stage == "Hover"
		local grow = if stage == "Launch" then math.min(0.45 + u * 2, 1) elseif stage == "Fall" then 1 + 0.25 * u else 1 + 0.07 * math.sin(t * 5)
		self.look.Size = NS(4.4 * grow)
		self.core.Size = Vector3.one * (0.95 * grow)
		self.light.Brightness = if self.full then 0.35 * grow else 0
		local base = CFrame.new(position)
		for i, r in self.ribbons do
			local a = t * 6.5 + i * math.pi
			local d = V3(math.cos(a) * 1.75, math.sin(a * 0.7) * 0.8, math.sin(a) * 1.75)
			r[1].Position, r[2].Position = d + V3(0, 0.13, 0), d - V3(0, 0.13, 0)
		end
		local seen = if hovering then math.clamp(math.min(u, 1 - u) * 6, 0, 1) else 0
		self.ring.Transparency = 1 - 0.85 * seen
		self.ring.Size = RING * (1.35 + 0.1 * math.sin(t * 3))
		workspace:BulkMoveTo({ self.part, self.core, self.ring }, { base, base, if seen > 0 then base * CFrame.Angles(0.35 * math.sin(t * 1.3), t * 2.4, 0.4) else FAR }, Enum.BulkMoveMode.FireCFrameChanged)
	end
	function self:rest()
		for _, e in { self.look, self.heart, self.rays, self.halo, self.sparks, self.leaf, self.trail } do
			e.Enabled = false
		end
		for _, e in { self.look, self.heart, self.rays, self.halo } do
			e:Clear()
		end
		for _, r in self.ribbons do
			r[3].Enabled = false
		end
		self.light.Brightness = 0
		self.core.CFrame, self.ring.CFrame = FAR, FAR
	end
	return self
end)
function StaffVFX.orb(position)
	local orb = orbs.take()
	orb:start(position)
	return orb
end

-- ---------- GroundImpact and MagicalSeal ----------
-- `ground`: a CFrame on the ground, its up the ground's own slope
local SEAL = { { "SealOuter", 1, 0.55, C.glow, 0 }, { "SealMid", 1, -0.9, C.bright, 0.05 }, { "SealInner", 1, 1.6, C.white, 0.10 } }
local impacts = newPool(10, function()
	local p = blank("SealImpact")
	local self = { part = p, clock = 0 }
	local a, top = at(p, "Ground", V3(0, 0.3, 0)), at(p, "BeamTop", V3(0, 36, 0))
	self.at = a
	self.flash = emitter(a, { Name = "ImpactFlash", Texture = TEX.RayBurst, Color = CS(C.bright, C.glow), LightEmission = LINE, Speed = NR(0), Lifetime = NR(0.34), Size = keys(0, 3, 0.3, 11, 1, 13), Transparency = keys(0, 0, 0.35, 0.4, 1, 1), Rotation = NR(0, 360), ZOffset = 2 })
	self.glow = emitter(a, { Name = "ImpactGlow", Texture = TEX.SoftGlow, Color = CS(C.bright, C.glow), LightEmission = SOFT, Speed = NR(0), Lifetime = NR(0.7), Size = keys(0, 4, 0.2, 10, 1, 8), Transparency = keys(0, 0.35, 0.3, 0.72, 1, 1), ZOffset = 1 })
	self.pool = emitter(a, { Name = "GroundGlow", Texture = TEX.SoftGlow, Color = CS(C.glow), LightEmission = SOFT, Speed = NR(0.02), EmissionDirection = Enum.NormalId.Top, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Lifetime = NR(2.2), Transparency = keys(0, 0.35, 0.1, 0.12, 0.65, 0.4, 1, 1) })
	self.crown = emitter(a, { Name = "LightCrown", Texture = TEX.LightCrown, Color = CS(C.bright, C.glow), LightEmission = LINE, Speed = NR(0.01), Lifetime = NR(0.4, 0.6), Size = keys(0, 3, 0.25, 9, 1, 7), Transparency = keys(0, 0, 0.5, 0.15, 1, 1), Orientation = Enum.ParticleOrientation.FacingCameraWorldUp, ZOffset = 0.5 })
	self.shock = emitter(a, { Name = "ShockRing", Texture = TEX.ShockRing, Color = CS(C.bright, C.glow), LightEmission = LINE, Speed = NR(0.02), EmissionDirection = Enum.NormalId.Top, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Lifetime = NR(0.75), Transparency = keys(0, 0, 0.6, 0.45, 1, 1) })
	self.sparks = emitter(a, { Name = "Sparks", Texture = TEX.Spark, Color = CS(C.bright, C.glow), LightEmission = LINE, Speed = NR(12, 34), Lifetime = NR(0.5, 1.1), SpreadAngle = Vector2.new(62, 62), EmissionDirection = Enum.NormalId.Top, Acceleration = V3(0, -32, 0), Drag = 1.4, Size = keys(0, 0.42, 1, 0) })
	local throw = { Lifetime = NR(1.2, 2.3), Speed = NR(12, 26), SpreadAngle = Vector2.new(58, 58), EmissionDirection = Enum.NormalId.Top, Drag = 2.2, Acceleration = V3(0, -7, 0), Size = keys(0, 0.4, 0.2, 0.72, 0.85, 0.6, 1, 0) }
	self.leafA, self.leafB = leaves(a, TEX.LeafA, throw), leaves(a, TEX.LeafB, throw)
	self.motes = emitter(a, { Name = "RisingMotes", Texture = TEX.Spark, Color = CS(C.bright, C.glow), LightEmission = LINE, Speed = NR(2, 6), Lifetime = NR(0.8, 1.6), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(8, 8), Size = keys(0, 0, 0.2, 0.24, 1, 0) })
	self.beams = {}
	for i = 1, 2 do
		local b = Instance.new("Beam")
		b.Name = "SkyBeam" .. i
		b.Texture = if i == 1 then TEX.LightColumn else TEX.MagicRibbon
		b.Color = CS(C.glow)
		b.LightEmission, b.LightInfluence = LINE, 0
		b.FaceCamera = true
		b.TextureMode = Enum.TextureMode.Wrap
		b.TextureLength = if i == 1 then 16 else 9
		b.TextureSpeed = -2.2
		b.Transparency = keys(0, 0, 0.6, 0.12, 1, 1)
		b.Attachment0, b.Attachment1 = a, top
		b.Enabled = false
		b.Parent = p
		self.beams[i] = b
	end
	self.light = Instance.new("PointLight")
	self.light.Color, self.light.Range, self.light.Brightness, self.light.Shadows = C.glow, 26, 0, false
	self.light.Parent = a
	self.spikes = mesh("BurstSpikes", C.bright, 1)
	self.seals = {}
	for i, s in SEAL do
		self.seals[i] = mesh(s[1], s[4], 1)
	end
	local SPIKES = Assets.BurstSpikes:GetAttribute("Native")
	self.step = function(dt)
		self.clock += dt
		local t = self.clock
		-- the sky beam: up in a blink, then thins away
		local w = if t < 0.08 then t / 0.08 else math.max(1 - (t - 0.08) / 0.95, 0) ^ 1.3
		for i, b in self.beams do
			b.Enabled = w > 0.01 and (i == 1 or self.rich)
			b.Width0 = w * (if i == 1 then 3.4 else 4.4)
			b.Width1 = w * (if i == 1 then 2.2 else 3)
		end
		self.light.Brightness = if self.rich then 2.6 * math.exp(-t * 4) + 0.7 * math.clamp(2.2 - t, 0, 1) else 0
		-- the crown of light spikes
		local h = if t < 0.10 then backOut(t / 0.10) else math.max(1 - (t - 0.10) / 0.42, 0)
		self.spikes.Transparency = if h > 0 then 0.15 + 0.85 * math.clamp((t - 0.14) / 0.38, 0, 1) else 1
		self.spikes.Size = V3(SPIKES.X * (2.2 + t * 5), math.max(SPIKES.Y * 5.4 * h, 0.05), SPIKES.Z * (2.2 + t * 5))
		self.spikes.CFrame = if h > 0 then self.ground * CFrame.new(0, self.spikes.Size.Y / 2 - 0.1, 0) * CFrame.Angles(0, self.turn, 0) else FAR
		-- the seal opens ring by ring, turns both ways, then closes from the outside in
		for i, s in SEAL do
			local part = self.seals[i]
			local open = math.clamp((t - s[5]) / 0.34, 0, 1)
			local close = math.clamp((t - 1.75 - (i - 1) * 0.12) / 0.55, 0, 1)
			local size = self.radius * (if open < 1 then backOut(open) else 1) * (1 - 0.25 * close * close)
			local native = Assets[s[1]]:GetAttribute("Native")
			part.Size = V3(math.max(native.X * size, 0.05), 0.12, math.max(native.Z * size, 0.05))
			part.Transparency = if t < s[5] or not ON.MagicalSeal then 1 else math.clamp(0.02 + close + 0.10 * math.sin(t * 9 + i), 0, 1)
			local turnBy = s[3] * (t * 1.1 + 1.5 * (1 - math.exp(-t * 3)))
			part.CFrame = if close < 1 then self.ground * CFrame.new(0, 0.16 + i * 0.05, 0) * CFrame.Angles(0, self.turn + turnBy, 0) else FAR
		end
		self.motes.Rate = (if t < 1.7 then 30 else 0) * self.share
		if t > 2.7 then
			self:free()
		end
	end
	function self:rest()
		self.motes.Rate = 0
		self.light.Brightness = 0
		for _, b in self.beams do
			b.Enabled = false
		end
		for _, thing in { self.spikes, table.unpack(self.seals) } do
			thing.Transparency = 1
			thing.CFrame = FAR
		end
	end
	self:rest()
	return self
end)
function StaffVFX.impact(ground, radius)
	if not ON.GroundImpact then
		return
	end
	local hit = impacts.take()
	hit.clock = 0
	hit.ground, hit.radius, hit.turn = ground, radius * 0.84, math.random() * TAU
	hit.share = share()
	hit.rich = hit.share > 0.5
	hit.part.CFrame = ground
	hit.at.WorldCFrame = CFrame.new(ground.Position + V3(0, 0.3, 0))
	hit.shock.Size = keys(0, 1.5, 0.5, radius * 1.7, 1, radius * 2.35)
	hit.motes.Shape, hit.motes.ShapeStyle = Enum.ParticleEmitterShape.Disc, Enum.ParticleEmitterShapeStyle.Volume
	hit.flash:Emit(2)
	hit.glow:Emit(1)
	hit.crown:Emit(if hit.rich then 3 else 1)
	hit.pool.Size = keys(0, radius * 0.6, 0.08, radius * 1.9, 1, radius * 2)
	hit.pool:Emit(1)
	hit.shock:Emit(if hit.rich then 2 else 1)
	burst(hit.sparks, 40)
	burst(hit.leafA, 22)
	burst(hit.leafB, 18)
	running[hit.step] = true
end

-- ---------- VegetationGrowth: the wave of green ----------
local groundOnly = RaycastParams.new()
groundOnly.FilterType = Enum.RaycastFilterType.Include
groundOnly.FilterDescendantsInstances = { workspace.Terrain }
local KINDS = { "SproutGrass", "SproutLeaves", "SproutGrass", "SproutBud" }
local SHOOTS = 20
local growths = newPool(10, function()
	local self = { clock = 0, shoots = {} }
	self.part = blank("GrowthWave")
	self.wave = mesh("OrbitRing", C.glow, 1)
	self.puffs = {}
	local a = at(self.part, "Centre", V3(0, 0.4, 0))
	self.dust = leaves(a, TEX.LeafB, { Lifetime = NR(0.7, 1.3), Speed = NR(10, 16), SpreadAngle = Vector2.new(180, 8), EmissionDirection = Enum.NormalId.Front, Drag = 1.6, Acceleration = V3(0, 3, 0) })
	self.pulse = emitter(a, { Name = "GreenPulse", Texture = TEX.SoftGlow, Color = CS(C.glow), LightEmission = 0.6, Speed = NR(0.02), EmissionDirection = Enum.NormalId.Top, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Lifetime = NR(1.3), Transparency = keys(0, 1, 0.25, 0.62, 1, 1) })
	for i = 1, SHOOTS do
		local kind = KINDS[(i - 1) % #KINDS + 1]
		local s = mesh(kind, if i % 3 == 0 then C.leafDark else C.leaf, 1)
		s.Material = Enum.Material.SmoothPlastic
		self.shoots[i] = { part = s, native = Assets[kind]:GetAttribute("Native") }
	end
	local RING = Assets.OrbitRing:GetAttribute("Native")
	self.step = function(dt)
		self.clock += dt
		local t = self.clock
		local u = math.clamp(t / self.seconds, 0, 1)
		local r = self.radius * (1 - (1 - u) ^ 1.8)
		self.wave.Size = V3(RING.X * math.max(r, 0.1), 0.5 * (1 - u) + 0.05, RING.Z * math.max(r, 0.1))
		self.wave.Transparency = if u < 1 then 0.1 + 0.9 * u ^ 2.5 else 1
		self.wave.CFrame = if u < 1 then self.ground * CFrame.new(0, 0.35, 0) * CFrame.Angles(0, t * 1.4, 0) else FAR
		for i = 1, self.count do
			local s = self.shoots[i]
			local age = t - s.at
			if age > 0 then
				-- it pushes out of the ground with a little bounce, sways, and sinks away once the real grass stands
				local g = if age < 0.5 then backOut(age / 0.5) else 1 - math.clamp((t - 2.7 - i * 0.03) / 0.6, 0, 1)
				if g > 0.02 then
					s.part.Transparency = 0
					s.part.Size = V3(s.native.X * (0.45 + 0.55 * g), s.native.Y * g, s.native.Z * (0.45 + 0.55 * g)) * s.size
					local sway = math.sin(t * 2.4 + i) * 0.07 + math.exp(-age * 3) * math.sin(age * 16) * 0.16
					s.part.CFrame = s.cf * CFrame.Angles(sway, 0, sway * 0.6) * CFrame.new(0, s.part.Size.Y / 2 - 0.05, 0)
				else
					s.part.Transparency = 1
				end
			end
		end
		if t > 4 then
			self:free()
		end
	end
	function self:rest()
		self.wave.Transparency, self.wave.CFrame = 1, FAR
		for _, s in self.shoots do
			s.part.Transparency, s.part.CFrame = 1, FAR
		end
	end
	self:rest()
	return self
end)
function StaffVFX.growth(ground, radius, seconds)
	if not ON.VegetationGrowth then
		return
	end
	local g = growths.take()
	g.clock = 0
	g.ground, g.radius, g.seconds = ground, radius, seconds or 0.8
	g.count = math.floor(SHOOTS * math.max(share(), 0.4))
	g.part.CFrame = CFrame.new(ground.Position)
	g.pulse.Size = keys(0, 2, 0.6, radius * 2, 1, radius * 2.2)
	g.pulse:Emit(1)
	burst(g.dust, 22)
	for i = 1, g.count do
		local s = g.shoots[i]
		-- a sunflower pattern: even all over the patch, the outer ones later
		local far = math.sqrt((i - 0.3) / g.count)
		local a = i * 2.39996 + g.ground.X
		local spot = ground.Position + V3(math.cos(a), 0, math.sin(a)) * far * radius * 0.92
		local hit = workspace:Raycast(spot + V3(0, 14, 0), V3(0, -40, 0), groundOnly)
		s.at = far * g.seconds * 0.9 + 0.04
		s.size = 1.5 + 0.9 * ((i * 0.618) % 1)
		s.cf = CFrame.new(if hit then hit.Position else spot) * CFrame.Angles(0, a * 3, 0)
		s.part.Transparency, s.part.CFrame = 1, FAR
	end
	running[g.step] = true
end

-- the ground under a point: a CFrame lying on its slope
function StaffVFX.ground(position)
	local hit = workspace:Raycast(position + V3(0, 12, 0), V3(0, -44, 0), groundOnly)
	local p, up = position, Vector3.yAxis
	if hit then
		p = hit.Position
		-- the slope over the whole seal, not of one bump under its middle
		local r, sum = 4, Vector3.zero
		local corners = {}
		for i = 1, 4 do
			local a = i / 4 * TAU
			local h = workspace:Raycast(p + V3(math.cos(a) * r, 12, math.sin(a) * r), V3(0, -30, 0), groundOnly)
			corners[i] = if h then h.Position else p + V3(math.cos(a) * r, 0, math.sin(a) * r)
			sum += corners[i]
		end
		up = (corners[1] - corners[3]):Cross(corners[2] - corners[4])
		up = if up.Y < 0 then -up.Unit else up.Unit
		p = V3(p.X, math.max(p.Y, sum.Y / 4), p.Z)
	end
	local right = up:Cross(Vector3.zAxis).Unit
	return CFrame.fromMatrix(p, right, up)
end

-- builds the first few of each pool ahead of the first cast (called when a staff is first seen)
local warmed = false
function StaffVFX.warm()
	if warmed then
		return
	end
	warmed = true
	for _, pool in { orbs, impacts, growths } do
		local got = {}
		for i = 1, StaffConfig.Spell.projectileCount do
			got[i] = pool.take()
			task.wait()
		end
		for _, item in got do
			item:free()
		end
	end
	local list = {}
	for _, id in TEX do
		local d = Instance.new("Decal")
		d.Texture = id
		table.insert(list, d)
	end
	pcall(function()
		game:GetService("ContentProvider"):PreloadAsync(list)
	end)
end

return StaffVFX
