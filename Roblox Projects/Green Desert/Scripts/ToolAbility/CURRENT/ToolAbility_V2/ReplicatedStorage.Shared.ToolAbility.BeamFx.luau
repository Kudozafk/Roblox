-- BeamFx (2027-01-01): the Terraformer's Hydro Beam on this screen.
--   charge(player)        water is drawn into the barrel, a ball of light grows in it, rings spin, and the light around goes dim
--   fire(player, data)    the blast: a white-hot core in a roaring tube of water that widens as it runs along the ground
--   cancel(player)        the charge fizzles out
-- data = { look, points (where it runs along the ground), radius, k (how charged, 0-1) } from AbilityServer. Looks only.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local A = require(script.Parent:WaitForChild("AbilityConfig"))
local Modules = ReplicatedStorage:WaitForChild("WaterVFX"):WaitForChild("Modules")
local Emitter = require(Modules:WaitForChild("WaterEmitterConfig"))
local Impact = require(Modules:WaitForChild("WaterImpactController"))
local B, C, T = A.Beam, A.Colors, A.Textures
local me = Players.LocalPlayer
local FLAT, UP = Vector3.new(1, 0, 1), Vector3.yAxis
local ACROSS = CFrame.Angles(0, math.rad(90), 0) -- a cylinder's long side along the view

local BeamFx = {}
local shows = {} -- [UserId] = the charge or blast being drawn
local holder = Instance.new("Folder")
holder.Name = "HydroBeam"
holder.Parent = workspace

local terrain = RaycastParams.new()
terrain.FilterType = Enum.RaycastFilterType.Include
terrain.FilterDescendantsInstances = { workspace.Terrain }

local function keys(...)
	local t, a = {}, { ... }
	for i = 1, #a, 2 do
		table.insert(t, NumberSequenceKeypoint.new(a[i], a[i + 1]))
	end
	return NumberSequence.new(t)
end
local function new(class, props, parent)
	local inst = Instance.new(class)
	for key, value in props do
		inst[key] = value
	end
	inst.Parent = parent
	return inst
end
local function neon(name, shape, color, transparency)
	return new("Part", { Name = name, Shape = shape, Color = color, Material = Enum.Material.Neon, Transparency = transparency, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Size = Vector3.one * 0.05 }, holder)
end
local function ease(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function reduced()
	return me:GetAttribute("ReducedEffects") == true
end
local function muzzleOf(player)
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	local muzzle = tool and tool:GetAttribute("WaterTool") == B.ToolId and tool:FindFirstChild("Muzzle")
	return muzzle, character and character:FindFirstChild("HumanoidRootPart")
end

-- ---------- the light around goes dim ----------
-- One colour correction for everything going on near this player: it darkens as a charge builds, flashes as the beam leaves and
-- lets the day back in when it is over.
local dim = new("ColorCorrectionEffect", { Name = "HydroDim", Enabled = false }, Lighting)
local shade, flash = 0, 0 -- what is on the screen now
local shake, kick = 0, 0
local function near(at)
	local eye = workspace.CurrentCamera.CFrame.Position
	return 1 - math.clamp(((eye - at).Magnitude - 12) / B.DimRange, 0, 1)
end

-- a flat ring that opens round an axis
local function pulse(at, axis, from, to, seconds, color, transparency)
	local ring = neon("Pulse", Enum.PartType.Cylinder, color, transparency or 0.25)
	ring.Size = Vector3.new(0.06, from, from)
	ring.CFrame = CFrame.lookAt(at, at + axis) * ACROSS
	TweenService:Create(ring, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.02, to, to), Transparency = 1 }):Play()
	task.delay(seconds + 0.05, ring.Destroy, ring)
end

local function stop(userId)
	local show = shows[userId]
	shows[userId] = nil
	if show then
		for _, thing in show.things do
			if thing:IsA("ParticleEmitter") then
				thing.Enabled = false
			end
		end
		for _, thing in show.things do
			if thing:IsA("BasePart") then
				TweenService:Create(thing, TweenInfo.new(0.14), { Transparency = 1 }):Play()
			elseif thing:IsA("Beam") or thing:IsA("Light") then
				thing.Enabled = false
			elseif thing:IsA("Sound") and thing.Parent then
				TweenService:Create(thing, TweenInfo.new(0.15), { Volume = 0 }):Play()
			end
		end
		task.delay(0.9, function()
			for _, thing in show.things do
				thing:Destroy()
			end
		end)
	end
	return show
end

-- ---------- charging ----------
function BeamFx.charge(player)
	stop(player.UserId)
	local muzzle, root = muzzleOf(player)
	if not muzzle or not root then
		return
	end
	local less = if reduced() then 0.35 else 1
	local show = { player = player, kind = "charge", started = os.clock(), k = 0, rings = {}, things = {} }
	local function keep(thing)
		table.insert(show.things, thing)
		return thing
	end
	show.ball = keep(neon("ChargeBall", Enum.PartType.Ball, C.white, 0))
	show.halo = keep(neon("ChargeHalo", Enum.PartType.Ball, C.cyan, 0.55))
	show.light = keep(new("PointLight", { Color = C.bright, Range = 6, Brightness = 0, Shadows = false }, show.ball))
	-- two rings of light turning round the barrel's mouth
	for i = 1, 2 do
		local a, b = new("Attachment", {}, show.halo), new("Attachment", {}, show.halo)
		show.rings[i] = { a = a, b = b, way = if i == 1 then 1 else -1.35, tilt = if i == 1 then 0.35 else -0.5 }
		for half = 1, 2 do
			show.rings[i][half] = keep(new("Beam", { Attachment0 = if half == 1 then a else b, Attachment1 = if half == 1 then b else a, Width0 = 0.16, Width1 = 0.16, FaceCamera = true, Segments = 18, Texture = T.Streaks, TextureLength = 2, TextureSpeed = 3, TextureMode = Enum.TextureMode.Static,
				LightEmission = 1, LightInfluence = 0, Color = ColorSequence.new(C.white, C.cyan), Transparency = NumberSequence.new(0.1) }, show.halo))
		end
	end
	-- water drawn in from the air
	show.inward = keep(new("ParticleEmitter", { Texture = T.Spark, Color = ColorSequence.new(C.white, C.cyan), LightEmission = 1, LightInfluence = 0, Rate = 0, Lifetime = NumberRange.new(0.28, 0.5), Speed = NumberRange.new(9, 15), Shape = Enum.ParticleEmitterShape.Sphere, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, Orientation = Enum.ParticleOrientation.VelocityParallel, Size = keys(0, 0, 0.3, 0.42, 1, 0.1), Squash = keys(0, 1.2, 1, 2), Transparency = keys(0, 1, 0.25, 0.1, 1, 0.2), LockedToPart = true }, nil))
	show.pull = keep(neon("ChargePull", Enum.PartType.Ball, C.cyan, 1))
	show.pull.Size = Vector3.one * 5.5
	show.inward.Parent = show.pull
	-- a circle of light on the ground under the player, and sand lifting off it
	local feet = workspace:Raycast(root.Position, Vector3.new(0, -14, 0), terrain)
	show.feet = if feet then feet.Position + UP * 0.15 else root.Position - UP * 3
	show.sand = keep(new("ParticleEmitter", { Texture = T.Spark, Color = ColorSequence.new(C.bright, C.blue), LightEmission = 1, LightInfluence = 0, Rate = 0, Lifetime = NumberRange.new(0.5, 1), Speed = NumberRange.new(2, 6), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(6, 6),
		Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, Size = keys(0, 0.28, 1, 0), Transparency = keys(0, 0.2, 1, 1), Acceleration = Vector3.new(0, 7, 0) }, nil))
	show.plate = keep(neon("ChargeGround", Enum.PartType.Block, C.cyan, 1))
	show.plate.Size, show.plate.CFrame = Vector3.new(7, 0.3, 7), CFrame.new(show.feet)
	show.sand.Parent = show.plate
	show.less = less
	show.sound = A.sound("Charge", muzzle)
	keep(show.sound)
	show.lastRing = 0
	shows[player.UserId] = show
end

local function stepCharge(show, dt, now)
	local muzzle, root = muzzleOf(show.player)
	if not muzzle or not root then
		stop(show.player.UserId)
		return 0
	end
	local held = now - show.started
	local k = math.clamp(held / B.ChargeTime, 0, 1)
	show.k = k
	local at = muzzle.Position
	local flicker = 1 + math.sin(now * 41) * 0.06 + math.sin(now * 67) * 0.05 * k
	local size = (0.15 + 0.85 * k ^ 1.5) * flicker * (if show.player == me and me:GetAttribute("ThirdPerson") ~= true then 0.6 else 1)
	show.ball.Size, show.ball.CFrame = Vector3.one * size, CFrame.new(at)
	show.halo.Size, show.halo.CFrame = Vector3.one * size * 1.9, CFrame.lookAt(at, at + muzzle.CFrame.LookVector)
	show.light.Range, show.light.Brightness = 8 + 20 * k, 0.6 + 3.4 * k * flicker
	show.pull.CFrame = CFrame.new(at)
	show.inward.Rate = (18 + 120 * k) * show.less
	show.sand.Rate = (8 + 50 * k) * show.less
	for _, ring in show.rings do
		local r = 0.75 + 0.75 * k
		local spin = CFrame.Angles(0, 0, now * (3 + 9 * k) * ring.way) * CFrame.Angles(ring.tilt, 0, 0)
		ring.a.CFrame = spin * CFrame.new(0, r, 0)
		ring.b.CFrame = spin * CFrame.new(0, -r, 0) * CFrame.Angles(0, 0, math.pi)
		for half = 1, 2 do
			local beam = ring[half]
			beam.CurveSize0, beam.CurveSize1 = r * 1.34, r * -1.34
			beam.Width0, beam.Width1 = 0.1 + 0.22 * k, 0.1 + 0.22 * k
		end
	end
	if now - show.lastRing > 0.55 - 0.33 * k then -- circles running in over the ground, quicker and quicker
		show.lastRing = now
		pulse(show.feet, UP, 1.5, 7 + 6 * k, 0.5, C.cyan, 0.45)
		if k >= 1 and not (show.player == me and me:GetAttribute("ThirdPerson") ~= true) then
			pulse(at, muzzle.CFrame.LookVector, 1, 3.4, 0.25, C.bright, 0.3)
		end
	end
	return (0.25 + 0.75 * ease(k)) * ease(held / 0.3) * near(root.Position)
end

-- ---------- the blast ----------
function BeamFx.fire(player, data)
	local charged = stop(player.UserId)
	local muzzle, root = muzzleOf(player)
	local points = data.points
	if not points or #points == 0 then
		return
	end
	local k = data.k or 1
	local show = { player = player, kind = "fire", started = os.clock() + B.FireDelay, data = data, k = k, things = {}, wide = 0.95 + 0.85 * k, less = if reduced() then 0.35 else 1, origin = if muzzle then muzzle.Position elseif root then root.Position else points[1] + UP * 3, splash = 0, ring = 0, lit = 0 }
	local function keep(thing)
		table.insert(show.things, thing)
		return thing
	end
	show.core, show.shell, show.aura = keep(neon("BeamCore", Enum.PartType.Cylinder, Color3.fromRGB(176, 236, 255), 0)), keep(neon("BeamShell", Enum.PartType.Cylinder, Color3.fromRGB(40, 158, 255), 0.42)), keep(neon("BeamAura", Enum.PartType.Cylinder, Color3.fromRGB(10, 84, 255), 0.72))
	show.flash, show.hit = keep(neon("BeamFlash", Enum.PartType.Ball, Color3.fromRGB(120, 214, 255), 0)), keep(neon("BeamHit", Enum.PartType.Ball, C.bright, 0.25))
	show.nearLight, show.farLight = keep(new("PointLight", { Color = C.bright, Range = 30, Brightness = 5, Shadows = false }, show.flash)), keep(new("PointLight", { Color = C.cyan, Range = 42, Brightness = 5, Shadows = false }, show.hit))
	-- the water round it: streaks racing down its length, foam that opens like a fan toward the ground, and two ribbons that wind
	local from = keep(new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one * 0.2, Name = "BeamFrom" }, holder))
	local to = keep(new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one * 0.2, Name = "BeamTo" }, holder))
	show.from, show.to = from, to
	local a, b = new("Attachment", {}, from), new("Attachment", {}, to)
	local function skin(props)
		props.Attachment0, props.Attachment1, props.LightInfluence = a, b, 0
		return keep(new("Beam", props, from))
	end
	show.skins = {
		{ skin({ Texture = T.Streaks, TextureLength = 30, TextureSpeed = -3.4, LightEmission = 0.55, FaceCamera = true, Segments = 6, Color = ColorSequence.new(C.bright, C.cyan), Transparency = keys(0, 0.15, 0.8, 0.3, 1, 0.7) }), 2.6, 8 },
		{ skin({ Texture = T.Foam, TextureLength = 34, TextureSpeed = -3, LightEmission = 0.3, FaceCamera = true, Segments = 6, ZOffset = -0.5, Color = ColorSequence.new(C.blue, C.cyan), Transparency = keys(0, 0.3, 0.7, 0.35, 1, 0.75) }), 3.6, 15 },
		{ skin({ Texture = T.Streaks, TextureLength = 20, TextureSpeed = -5, LightEmission = 0.8, FaceCamera = true, Segments = 6, ZOffset = 0.6, Color = ColorSequence.new(C.bright, C.white), Transparency = keys(0, 0.45, 1, 0.65) }), 1.4, 4 },
	}
	show.winds = {}
	for i = 1, 4 do
		local wa, wb = new("Attachment", {}, from), new("Attachment", {}, to)
		show.winds[i] = { wa, wb, keep(new("Beam", { Attachment0 = wa, Attachment1 = wb, Width0 = 0.3, Width1 = 0.9, FaceCamera = true, Segments = 24, LightEmission = 1, LightInfluence = 0, Texture = T.Streaks, TextureLength = 9, TextureSpeed = -6, Color = ColorSequence.new(C.white, C.cyan), Transparency = keys(0, 0.2, 1, 0.6) }, from)) }
	end
	-- drops thrown off along it and up from where it lands
	show.spray = keep(new("ParticleEmitter", { Texture = T.Spark, Color = ColorSequence.new(C.white, C.cyan), LightEmission = 0.9, LightInfluence = 0, Rate = 0, Lifetime = NumberRange.new(0.3, 0.65), Speed = NumberRange.new(18, 40), SpreadAngle = Vector2.new(22, 22), EmissionDirection = Enum.NormalId.Front, Acceleration = Vector3.new(0, -50, 0),
		Orientation = Enum.ParticleOrientation.VelocityParallel, Size = keys(0, 0.5, 1, 0), Squash = keys(0, 2, 1, 2), Transparency = keys(0, 0, 1, 0.6) }, from))
	show.crown = keep(new("ParticleEmitter", { Texture = T.Spark, Color = ColorSequence.new(C.white, C.cyan), LightEmission = 0.8, LightInfluence = 0, Rate = 0, Lifetime = NumberRange.new(0.5, 1), Speed = NumberRange.new(24, 52), SpreadAngle = Vector2.new(58, 58), EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, -75, 0),
		Orientation = Enum.ParticleOrientation.VelocityParallel, Size = keys(0, 0.9, 1, 0.1), Squash = keys(0, 1.5, 1, 2.2), Transparency = keys(0, 0, 1, 0.5) }, to))
	show.mist = keep(new("ParticleEmitter", { Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(C.bright, C.white), LightEmission = 0.5, Rate = 0, Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(8, 20), SpreadAngle = Vector2.new(80, 80), EmissionDirection = Enum.NormalId.Top, Drag = 2,
		Size = keys(0, 2, 1, 9), Transparency = keys(0, 0.55, 0.5, 0.8, 1, 1), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-50, 50) }, to))
	show.leaves = keep(new("ParticleEmitter", { Texture = T.Leaf, Color = ColorSequence.new(C.leaf, Color3.fromRGB(40, 160, 50)), LightEmission = 0.25, Rate = 0, Lifetime = NumberRange.new(0.9, 1.7), Speed = NumberRange.new(10, 24), SpreadAngle = Vector2.new(55, 55), EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, -16, 0),
		Drag = 1.5, Size = keys(0, 0.3, 0.3, 0.8, 1, 0.2), Transparency = keys(0, 0, 0.7, 0.1, 1, 1), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-260, 260) }, to))
	show.charged = charged ~= nil
	for _, thing in { show.core, show.shell, show.aura, show.flash, show.hit } do
		thing.Transparency = 1
	end
	shows[player.UserId] = show
end

-- where the beam meets the ground after `u` of its way (0-1)
local function along(points, u)
	local x = u * (#points - 1)
	local i = math.clamp(math.floor(x) + 1, 1, math.max(#points - 1, 1))
	return points[i]:Lerp(points[math.min(i + 1, #points)], math.clamp(x - (i - 1), 0, 1))
end

local function stepFire(show, dt, now)
	local t = now - show.started
	local root = select(2, muzzleOf(show.player))
	local centre = if root then root.Position else show.origin
	if t < 0 then
		return near(centre)
	end
	if not show.began then
		show.began = true
		local closeness = near(centre)
		flash, kick = math.max(flash, closeness * show.wide), math.max(kick, closeness)
		shake = math.max(shake, closeness * (0.7 + 0.5 * show.k))
		A.sound("Blast", show.origin, 1.04 - 0.08 * show.k)
	end
	local life = B.FireTime
	if t > life then
		stop(show.player.UserId)
		return 0
	end
	local muzzle = muzzleOf(show.player)
	if muzzle then
		show.origin = muzzle.Position
	end
	local points = show.data.points
	local origin, hit = show.origin, along(points, ease(math.min(t / B.Travel, 1)))
	-- thick at once, trembling, thin at the end
	local wide = show.wide * ease(t / 0.07) * (1 - ease((t - (life - 0.28)) / 0.28)) * (1 + 0.09 * math.sin(now * 53) + 0.06 * math.sin(now * 31))
	local way = hit - origin
	local length = math.max(way.Magnitude, 0.5)
	local look = CFrame.lookAt(origin, hit)
	-- in first person the barrel is right before the eye: no ball and no rings there, or they would hide the beam
	local inView = show.player == me and me:GetAttribute("ThirdPerson") ~= true
	local middle = look * CFrame.new(0, 0, -length / 2) * ACROSS
	local slim = wide * (if inView then 0.42 else 1) -- and the tube itself is slimmer there: its near end is a flat disc
	show.core.Size, show.shell.Size, show.aura.Size = Vector3.new(length, slim * 1.1, slim * 1.1), Vector3.new(length, slim * 2.3, slim * 2.3), Vector3.new(length, slim * 3.9, slim * 3.9)
	show.core.CFrame, show.shell.CFrame, show.aura.CFrame = middle, middle, middle
	show.core.Transparency, show.shell.Transparency, show.aura.Transparency = 0, 0.3, if inView then 0.86 else 0.68
	show.flash.Transparency, show.hit.Transparency = 0.4, 0.4
	show.flash.Size, show.flash.CFrame = Vector3.one * wide * (if inView then 0.9 else 1.7 + 0.3 * math.sin(now * 47)), CFrame.new(origin)
	show.hit.Size, show.hit.CFrame = Vector3.one * wide * (3.6 + 0.5 * math.sin(now * 39)), CFrame.new(hit)
	show.nearLight.Brightness, show.farLight.Brightness = 1.6 * wide, 2.6 * wide
	show.from.CFrame, show.to.CFrame = look, CFrame.new(hit) * look.Rotation
	show.to.CFrame = CFrame.new(hit + UP * 0.5)
	for _, skin in show.skins do
		skin[1].Width0, skin[1].Width1 = skin[2] * slim, skin[3] * wide
	end
	-- the ribbons wind round it: each bows out sideways, and the bow turns
	for i, wind in show.winds do
		local turn = now * 15 + i * math.pi / 2
		local out = look:VectorToWorldSpace(Vector3.new(math.cos(turn), math.sin(turn), 0))
		local face = CFrame.fromMatrix(Vector3.zero, (look.LookVector * 0.55 + out).Unit, UP)
		wind[1].WorldCFrame = CFrame.new(origin) * face
		wind[2].WorldCFrame = CFrame.new(hit) * CFrame.fromMatrix(Vector3.zero, (look.LookVector * 0.55 - out).Unit, UP)
		local bow = math.min(length * 0.16, 7) * wide
		wind[3].CurveSize0, wind[3].CurveSize1 = bow, -bow * 0.8
	end
	local live = wide / show.wide
	show.spray.Rate, show.crown.Rate, show.mist.Rate, show.leaves.Rate = 130 * live * show.less, 190 * live * show.less, 26 * live * show.less, 46 * live * show.less
	-- where it lands: the game's own splash, rings over the sand, a wet glow left behind
	if now - show.splash > (if show.less < 1 then 0.2 else 0.075) then
		show.splash = now
		local profile = Emitter.profileFor(B.ToolId)
		Impact.splash(hit, { profile = profile, scale = 2.7 * show.wide, source = show.player.UserId, sound = false })
		pulse(hit + UP * 0.3, UP, 3, show.data.radius * 2.3, 0.5, C.cyan, 0.5)
	end
	if now - show.ring > 0.09 then
		show.ring = now
		if not inView then
			pulse(origin + look.LookVector * 0.8, look.LookVector, wide * 1.5, wide * 5.5, 0.24, C.bright, 0.4)
		end
		local s = (now * 1.7) % 1
		if not inView or s > 0.3 then
			pulse(origin + way * s, look.LookVector, wide * 2, wide * 4.6, 0.2, C.cyan, 0.6)
		end
	end
	if not show.burst and t >= B.Travel then -- the far end: it bursts
		show.burst = true
		local profile = Emitter.profileFor(B.ToolId)
		Impact.splash(hit, { profile = profile, scale = 5.5 * show.wide, source = show.player.UserId, sound = true })
		for i = 0, 2 do
			task.delay(i * 0.09, pulse, hit + UP * (0.4 + i * 1.6), UP, 4, show.data.radius * (4 - i * 0.8), 0.7, if i == 1 then C.white else C.cyan, 0.35)
		end
		local dome = neon("BeamDome", Enum.PartType.Ball, C.cyan, 0.45)
		dome.Size, dome.CFrame = Vector3.one * 4, CFrame.new(hit)
		TweenService:Create(dome, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.one * show.data.radius * 2.6, Transparency = 1 }):Play()
		task.delay(0.6, dome.Destroy, dome)
		show.crown:Emit(math.floor(90 * show.less))
		show.leaves:Emit(math.floor(60 * show.less))
		show.mist:Emit(math.floor(20 * show.less))
	end
	shake = math.max(shake, near(centre) * 0.5 * live)
	kick = math.max(kick, near(centre) * 0.8 * live)
	return near(centre) * 0.5 * live
end

function BeamFx.cancel(player)
	local show = shows[player.UserId]
	if show and show.kind == "charge" then
		stop(player.UserId)
	end
end
-- the view opens for a moment (the Water Dash uses it too)
function BeamFx.nudge(amount)
	kick = math.max(kick, amount)
end
-- how charged this player's beam looks here (0-1), or nil
function BeamFx.charging(userId)
	local show = shows[userId]
	return if show and show.kind == "charge" then show.k else nil
end

-- ---------- every frame ----------
RunService.PreRender:Connect(function(dt)
	local now = os.clock()
	local want = 0
	for _, show in shows do
		want = math.max(want, if show.kind == "charge" then stepCharge(show, dt, now) else stepFire(show, dt, now))
	end
	shade += (want - shade) * (1 - math.exp(-dt * (if want > shade then 7 else 4)))
	flash *= math.exp(-dt * 13)
	if shade < 0.004 and flash < 0.004 then
		if dim.Enabled then
			dim.Enabled = false
			shade, flash = 0, 0
		end
		return
	end
	dim.Enabled = true
	dim.Brightness = -0.05 * shade + 0.2 * flash
	dim.Contrast = 0.14 * shade + 0.1 * flash
	dim.Saturation = 0.08 * shade
	dim.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(96, 122, 186), shade * 0.85)
end)

-- the view shakes and opens a little while the beam roars (after the camera has taken its place)
local widened = 0
RunService:BindToRenderStep("HydroBeamView", Enum.RenderPriority.Camera.Value + 3, function(dt)
	shake *= math.exp(-dt * 6)
	kick *= math.exp(-dt * 5)
	local camera = workspace.CurrentCamera
	local before = widened
	widened += ((if reduced() then 0 else kick * 9) - widened) * math.min(dt * 12, 1)
	if widened < 0.03 then
		widened = 0
	end
	if widened ~= before then
		camera.FieldOfView += widened - before
	end
	if shake > 0.01 and not reduced() and camera.CameraType == Enum.CameraType.Custom then
		local t = os.clock() * 34
		camera.CFrame *= CFrame.Angles(math.noise(t, 1) * 0.045 * shake, math.noise(t, 7) * 0.045 * shake, math.noise(t, 13) * 0.05 * shake)
	end
end)

return BeamFx
