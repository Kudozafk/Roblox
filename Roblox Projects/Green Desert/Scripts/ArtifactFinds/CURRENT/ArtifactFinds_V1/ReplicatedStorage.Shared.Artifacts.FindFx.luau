-- FindFx (2027-01-01): what the artifact finds are drawn with, on this screen: the dug hole, cracks of light, broken plates, clods,
-- rings of glyphs, ribbons, beams, sparks and confetti. The meshes are Blender's (Assets.Models.Artifacts.FindProps).
--   local fx = FindFx.scene(power, quality)   fx.<effect>(...)   fx.step(dt) every frame   fx.clear() takes everything away
-- Parts are kept and used again (pool), particles come from a few emitters that are only told how many to throw, and everything a
-- scene borrowed goes back with clear(), however the scene ended.
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(script.Parent:WaitForChild("FindConfig"))
local props = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Models"):WaitForChild("Artifacts"):WaitForChild("FindProps")
local I = Config.Images
local UP = Vector3.yAxis
local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local DUST, CLOD = rgb(214, 172, 118), rgb(150, 104, 60)

local FindFx = {}
local home = Instance.new("Folder")
home.Name = "ArtifactFinds"
home.Parent = workspace
local pool = {} -- [name] = { part, ... } not in use

local function new(class, set, parent)
	local inst = Instance.new(class)
	for key, value in set do
		inst[key] = value
	end
	inst.Parent = parent
	return inst
end
local function keys(...)
	local t, a = {}, { ... }
	for i = 1, #a, 2 do
		table.insert(t, NumberSequenceKeypoint.new(a[i], a[i + 1]))
	end
	return NumberSequence.new(t)
end
local function unseen(name)
	return new("Part", { Name = name, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1, Size = Vector3.one * 0.2 })
end
local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
FindFx.smooth = smooth

-- ---------- what is kept ----------
local MAKE = {
	Ring = function() -- a flat ring of light
		local part = unseen("Ring")
		local face = new("SurfaceGui", { Name = "Face", Face = Enum.NormalId.Top, LightInfluence = 0, Brightness = 2, CanvasSize = Vector2.new(256, 256) }, part)
		new("ImageLabel", { Name = "Image", BackgroundTransparency = 1, Image = I.Ring, Size = UDim2.fromScale(1, 1) }, face)
		return part
	end,
	Wave = function() -- a low wall of light that runs outward over the ground: two half circles
		local part = unseen("Wave")
		local a, b = new("Attachment", { Name = "A" }, part), new("Attachment", { Name = "B" }, part)
		for k = 1, 2 do
			new("Beam", { Name = "Half" .. k, Attachment0 = a, Attachment1 = b, FaceCamera = true, Segments = 28, Texture = I.Glow, TextureMode = Enum.TextureMode.Stretch, TextureLength = 0.25, TextureSpeed = 0, LightEmission = 0.6, LightInfluence = 0, Brightness = 2 }, part):SetTextureOffset(0.375)
		end
		return part
	end,
	Pillar = function() -- a column of light
		local part = unseen("Pillar")
		local a, b = new("Attachment", { Name = "A" }, part), new("Attachment", { Name = "B" }, part)
		for k = 1, 2 do
			new("Beam", { Name = "Light" .. k, Attachment0 = a, Attachment1 = b, FaceCamera = true, Segments = 12, Texture = I.Glow, TextureMode = Enum.TextureMode.Wrap, TextureSpeed = 0, LightEmission = 1, LightInfluence = 0, Brightness = if k == 1 then 2 else 3 }, part)
		end
		return part
	end,
	Pit = function() -- what one sees down the hole
		return new("Part", { Name = "Pit", Shape = Enum.PartType.Cylinder, Color = rgb(52, 32, 18), Material = Enum.Material.Ground, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
	end,
	Glint = function() -- a star that flares up
		local part = unseen("Glint")
		local board = new("BillboardGui", { Name = "Board", LightInfluence = 0, Brightness = 3, AlwaysOnTop = false, Size = UDim2.fromScale(1, 1) }, part)
		for k = 1, 2 do
			new("ImageLabel", { Name = "Star" .. k, BackgroundTransparency = 1, Image = if k == 1 then I.Star else I.Glow, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) }, board)
		end
		return part
	end,
}
local function take(name)
	local free = pool[name]
	local part = free and table.remove(free)
	if not part then
		part = if MAKE[name] then MAKE[name]() else props:WaitForChild(name):Clone()
		part:SetAttribute("Full", part.Size)
	end
	part.Parent = home
	return part
end
local function give(name, part)
	part.Parent = nil
	pool[name] = pool[name] or {}
	table.insert(pool[name], part)
end
-- a prop where its modelled middle is at `at`, this many times its size (a number, or a Vector3)
local function place(part, at, scale)
	scale = if type(scale) == "number" then Vector3.one * scale else scale or Vector3.one
	local rel = part:GetAttribute("Rel") or CFrame.identity
	part.Size = part:GetAttribute("Full") * scale
	part.CFrame = at * CFrame.new(rel.Position * scale) * rel.Rotation
end
FindFx.place = place

-- the emitters: two holders (the ground and the artifact), made once
local kit
local function emitters()
	if kit and kit.ground.Parent then
		return kit
	end
	local ground, air = unseen("FindGround"), unseen("FindAir")
	ground.Size = Vector3.new(2.4, 0.2, 2.4)
	local function emitter(parent, set)
		set.Enabled, set.Rate = false, 0
		return new("ParticleEmitter", set, parent)
	end
	kit = { ground = ground, air = air, papers = {} }
	kit.dust = emitter(ground, { Texture = I.Smoke, Color = ColorSequence.new(DUST, rgb(236, 204, 156)), LightEmission = 0, LightInfluence = 1, Lifetime = NumberRange.new(0.7, 1.6), Speed = NumberRange.new(3, 10), SpreadAngle = Vector2.new(78, 78), Drag = 3, EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, 1.2, 0),
		Size = keys(0, 0.8, 1, 3.4), Transparency = keys(0, 0.35, 0.5, 0.6, 1, 1), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40) })
	kit.grit = emitter(ground, { Texture = I.Glow, Color = ColorSequence.new(CLOD, rgb(206, 158, 98)), LightEmission = 0, LightInfluence = 0.7, Lifetime = NumberRange.new(0.5, 1.1), Speed = NumberRange.new(8, 20), SpreadAngle = Vector2.new(44, 44), Acceleration = Vector3.new(0, -40, 0), EmissionDirection = Enum.NormalId.Top, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.42, 0.25), NumberSequenceKeypoint.new(1, 0.2) }) })
	kit.stars = emitter(air, { Texture = I.Star, LightEmission = 1, LightInfluence = 0, Lifetime = NumberRange.new(0.6, 1.5), SpreadAngle = Vector2.new(180, 180), Drag = 2.4, Acceleration = Vector3.new(0, -5, 0), Size = keys(0, 0.15, 0.15, 0.75, 1, 0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90) })
	kit.streaks = emitter(air, { Texture = I.Glow, LightEmission = 1, LightInfluence = 0, Lifetime = NumberRange.new(0.25, 0.6), SpreadAngle = Vector2.new(180, 180), Drag = 3.5, Orientation = Enum.ParticleOrientation.VelocityParallel, Size = keys(0, 0.45, 1, 0.05), Squash = keys(0, 2.4, 1, 3) })
	kit.inward = emitter(air, { Texture = I.Glow, LightEmission = 1, LightInfluence = 0, Lifetime = NumberRange.new(0.45, 0.8), Speed = NumberRange.new(7, 11), Shape = Enum.ParticleEmitterShape.Sphere, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, Orientation = Enum.ParticleOrientation.VelocityParallel, Size = keys(0, 0, 0.3, 0.35, 1, 0.05), Squash = keys(0, 1.5, 1, 2.4) })
	kit.motes = emitter(ground, { Texture = I.Star, LightEmission = 1, LightInfluence = 0, Lifetime = NumberRange.new(1.2, 2.4), Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(8, 8), EmissionDirection = Enum.NormalId.Top, Size = keys(0, 0, 0.3, 0.4, 1, 0), Drag = 0.6 })
	ground.Parent, air.Parent = home, home
	return kit
end

-- ---------- one scene ----------
function FindFx.scene(look, power, quality)
	local q = Config.Quality[quality] or Config.Quality.MEDIUM
	power *= q.share
	local fx, set = { power = power, quality = q }, emitters()
	local held, tasks, flying = {}, {}, {}
	local lamps = 0
	local own = {} -- made for this scene only
	set.ground.Parent, set.air.Parent = home, home

	local function count(n)
		return math.max(1, math.floor(n * power + 0.5))
	end
	local function borrow(name)
		local part = take(name)
		held[part] = name
		return part
	end
	local function back(part)
		if held[part] then
			give(held[part], part)
			held[part] = nil
		end
	end
	-- fn(u from 0 to 1, dt) every frame for `seconds`; then finish()
	local function over(seconds, fn, finish)
		table.insert(tasks, { at = 0, seconds = seconds, fn = fn, finish = finish })
		fn(0, 0)
	end
	fx.over, fx.borrow, fx.back = over, borrow, back

	function fx.step(dt)
		for i = #tasks, 1, -1 do
			local t = tasks[i]
			t.at += dt
			t.fn(math.min(t.at / t.seconds, 1), dt)
			if t.at >= t.seconds then
				table.remove(tasks, i)
				if t.finish then
					t.finish()
				end
			end
		end
		local slow = fx.slow or 1
		for i = #flying, 1, -1 do -- clods and shards on their way
			local f = flying[i]
			local d = dt * slow
			f.life -= d
			f.speed += Vector3.new(0, -52 * d, 0)
			local at = f.cf.Position + f.speed * d
			if at.Y < f.floor then
				at = Vector3.new(at.X, f.floor, at.Z)
				f.speed = Vector3.new(f.speed.X * 0.45, -f.speed.Y * 0.28, f.speed.Z * 0.45)
				f.spin *= 0.4
			end
			f.cf = CFrame.new(at) * CFrame.fromAxisAngle(f.axis, f.spin * d) * f.cf.Rotation
			place(f.part, f.cf, f.size * smooth(f.life / 0.5))
			if f.life <= 0 then
				back(f.part)
				table.remove(flying, i)
			end
		end
	end

	-- ground: what comes out of it
	function fx.ground(at)
		set.ground.CFrame = CFrame.new(at + UP * 0.3)
	end
	function fx.dust(n)
		set.dust:Emit(count(n))
		set.grit:Emit(count(n * 1.1))
	end
	-- glow: a colour, for holes with light in them
	function fx.hole(at, size, seconds, glow)
		local hole, pit = borrow("Hole"), borrow("Pit")
		pit.Size, pit.CFrame = Vector3.new(0.12, 3.1 * size, 3.1 * size), at * CFrame.new(0, 0.04, 0) * CFrame.Angles(0, 0, math.pi / 2)
		pit.Material, pit.Color = if glow then Enum.Material.Neon else Enum.Material.Ground, glow or rgb(52, 32, 18)
		if glow then
			over(2.6, function(u)
				pit.Color = glow:Lerp(rgb(46, 26, 16), smooth((u - 0.45) / 0.55))
			end)
		end
		place(hole, at, size)
		over(0.16, function(u)
			place(hole, at, Vector3.new(size, size * (0.3 + 0.7 * smooth(u)), size))
		end)
		fx.filling = function() -- when it is over, the sand runs back in
			held[hole], held[pit] = nil, nil
			task.spawn(function()
				task.wait(seconds or 5)
				local t = 0
				while t < 1.2 do
					t += RunService.RenderStepped:Wait()
					pit.CFrame -= UP * 0.01
					place(hole, at * CFrame.new(0, -0.7 * t / 1.2, 0), Vector3.new(size, size * math.max(1 - t / 1.2, 0.02), size))
				end
				give("Hole", hole)
				give("Pit", pit)
			end)
		end
	end
	-- n pieces of earth thrown up; names: which props. They fall by the scene's own clock (fx.slow), so they can hang in the air.
	function fx.throw(at, n, speed, names, color)
		for i = 1, math.clamp(count(n), 2, 30) do
			local part = borrow(names[math.random(#names)])
			if color then
				part.Color = if type(color) == "table" then color[math.random(#color)] else color
			end
			local a, lift = math.random() * 6.283, 0.55 + math.random() * 0.45
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			table.insert(flying, {
				part = part, cf = CFrame.new(at + out * (0.4 + math.random() * 0.8) + UP * 0.3) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), speed = out * speed * (0.25 + math.random() * 0.35) + UP * speed * lift, axis = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5).Unit, spin = 4 + math.random() * 9,
				floor = at.Y + 0.1, size = 0.55 + math.random() * 0.65, life = 1.5 + math.random() * 0.9,
			})
		end
	end
	-- cracks of light that run out from the hole, each lying on the ground it crosses
	function fx.cracks(at, n, seconds, color, stay, ground)
		n = math.clamp(math.floor(n * math.max(power, 0.5) + 0.5), 4, n)
		for i = 1, n do
			local part = borrow("Crack" .. (i % 3 + 1))
			part.Color, part.Transparency = color, 0
			local a = (i + math.random() * 0.5) / n * math.pi * 2
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local from, to = ground(at + out * 1.5), ground(at + out * 5.2)
			local cf = CFrame.lookAt(from + UP * 0.1, to + UP * 0.1)
			local size, wait = 0.75 + math.random() * 0.45, math.random() * 0.35
			over(seconds, function(u)
				local k = smooth((u - wait) / (1 - wait))
				place(part, cf, Vector3.new(size * (0.4 + 0.6 * k), 1, size * math.max(k, 0.02)))
				part.Transparency = 0.1 + 0.25 * math.random() * (1 - k)
			end)
			task.delay(stay, function()
				if held[part] then
					over(1.2, function(u)
						part.Transparency = 0.1 + 0.9 * u
					end, function()
						back(part)
					end)
				end
			end)
		end
	end
	-- plates of crust that tip up round the hole
	function fx.plates(at, n, seconds, ground)
		n = math.clamp(math.floor(n * math.max(power, 0.5) + 0.5), 3, n)
		for i = 1, n do
			local part = borrow("Plate" .. (i % 3 + 1))
			local a = (i + math.random() * 0.4) / n * math.pi * 2
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local r, tip, size = 1.9 + math.random() * 0.7, 0.45 + math.random() * 0.4, 0.7 + math.random() * 0.45
			local low = ground(at + out * r)
			over(seconds, function(u)
				local k = smooth(u * 1.6 - math.random() * 0.06)
				place(part, CFrame.lookAt(low + UP * (-0.25 + 0.5 * k), low + UP * (-0.25 + 0.5 * k) + out) * CFrame.Angles(tip * k, 0, 0), size)
			end)
			task.delay(6, function()
				if held[part] then
					local from = part.CFrame
					over(1, function(u)
						part.CFrame = from + UP * -0.9 * u
					end, function()
						back(part)
					end)
				end
			end)
		end
	end

	-- light
	function fx.ring(at, color, size, seconds)
		local part = borrow("Ring")
		local image = part.Face.Image
		image.ImageColor3 = color
		over(seconds, function(u)
			local k = 1 - (1 - u) ^ 2.2
			part.Size = Vector3.new(0.6 + size * k, 0.05, 0.6 + size * k)
			part.CFrame = CFrame.new(at + UP * 0.3)
			image.ImageTransparency = u * u
		end, function()
			back(part)
		end)
	end
	function fx.wave(at, color, size, seconds)
		local part = borrow("Wave")
		part.CFrame = CFrame.new(at + UP * 0.9)
		for _, half in { part.Half1, part.Half2 } do
			half.Color = ColorSequence.new(color)
		end
		over(seconds or 0.75, function(u)
			local r = (1 + size * (1 - (1 - u) ^ 2.6)) / 2
			part.A.CFrame = CFrame.new(r, 0, 0) * CFrame.Angles(0, -math.pi / 2, 0)
			part.B.CFrame = CFrame.new(-r, 0, 0) * CFrame.Angles(0, -math.pi / 2, 0)
			for side, half in { part.Half1, part.Half2 } do
				local bow = r * 4 / 3 * (if side == 1 then 1 else -1) -- so much makes a half circle of it
				half.CurveSize0, half.CurveSize1 = bow, -bow
				half.Width0, half.Width1 = 0.4 + 2.6 * (1 - u), 0.4 + 2.6 * (1 - u)
				half.Transparency = NumberSequence.new(0.1 + 0.9 * u * u)
			end
		end, function()
			back(part)
		end)
		fx.ring(at, color, size * 1.15, (seconds or 0.75) * 1.1)
	end
	-- from = at the foot, or from the sky down with `falls`
	-- at: a place, or a function that gives one
	function fx.pillar(at, color, core, width, seconds, height, falls)
		local part = borrow("Pillar")
		local a, b, wide, thin = part.A, part.B, part.Light1, part.Light2
		a.Position, b.Position = Vector3.zero, UP * height
		wide.Color, thin.Color = ColorSequence.new(color), ColorSequence.new(core)
		for _, light in { wide, thin } do -- only the middle of the soft round picture, so it is as bright all the way up
			light.TextureLength = height * 4
			light:SetTextureOffset(0.375)
		end
		over(seconds, function(u)
			part.CFrame = CFrame.new(if type(at) == "function" then at() else at)
			local open = if falls then smooth(u * seconds / 0.5) else smooth(u / 0.12)
			local shut = 1 - smooth((u - 0.85) / 0.15)
			local beat = 1 + 0.07 * math.sin(os.clock() * 21)
			if falls then
				a.Position = UP * height * (1 - open)
			end
			local w = width * shut * beat * (if falls then 1 else open)
			wide.Width0, wide.Width1, thin.Width0, thin.Width1 = w, w * (if falls then 0.55 else 1.5), w * 0.35, w * (if falls then 0.2 else 0.5)
			local tip = if falls and open < 1 then 1 else 0 -- soft at the end that comes down
			wide.Transparency = keys(0, math.max(if falls then 0.2 else 0.35, tip), 0.12, if falls then 0.2 else 0.37, 0.5, if falls then 0.25 else 0.45, 1, 1)
			thin.Transparency = keys(0, math.max(if falls then 0 else 0.15, tip), 0.12, if falls then 0 else 0.2, 0.6, if falls then 0.1 else 0.4, 1, 1)
		end, function()
			back(part)
		end)
	end
	function fx.glint(where, color, size)
		local part = borrow("Glint")
		local board = part.Board
		board.Star1.ImageColor3, board.Star2.ImageColor3 = WHITE, color
		over(0.55, function(u)
			part.CFrame = CFrame.new(where())
			local k = math.sin(math.pi * u ^ 0.6)
			board.Size = UDim2.fromScale(size * (0.2 + k), size * (0.2 + k))
			board.Star1.Rotation = 40 * u
			board.Star1.ImageTransparency, board.Star2.ImageTransparency = 1 - k, 1 - 0.7 * k
		end, function()
			back(part)
		end)
	end
	function fx.lamp(where, color, range, brightness)
		if lamps >= q.lights then
			return
		end
		lamps += 1
		local part = unseen("FindLamp")
		local light = new("PointLight", { Color = color, Range = range, Brightness = 0, Shadows = false }, part)
		part.Parent = home
		table.insert(own, part)
		over(0.3, function(u)
			light.Brightness = brightness * u
		end)
		over(60, function()
			part.CFrame = CFrame.new(where())
		end)
		return light
	end

	-- a soft light on the finder for the scenes that play at night
	function fx.fill(where, color, range, brightness)
		local part = unseen("FindFill")
		local light = new("PointLight", { Color = color, Range = range, Brightness = 0, Shadows = false }, part)
		part.Parent = home
		table.insert(own, part)
		over(60, function(u)
			part.CFrame = CFrame.new(where())
			light.Brightness = brightness * math.min(u * 75, 1)
		end)
	end

	-- ribbons and rings round the artifact
	local function spinning(name, where, color, size, seconds, speed, tilt, fadeIn)
		local part = borrow(name)
		part.Color = color
		over(seconds, function(u, dt)
			local k = smooth(u * seconds / (fadeIn or 0.35)) * (1 - smooth((u * seconds - (seconds - 0.4)) / 0.4))
			local turn = os.clock() * speed
			place(part, CFrame.new(where()) * tilt * CFrame.Angles(0, turn, 0), Vector3.new(size, 0.55, size) * (0.35 + 0.65 * k))
			part.Transparency = 1 - 0.9 * k
		end, function()
			back(part)
		end)
		return part
	end
	function fx.swirl(at, color, second, seconds)
		for i = 1, if q.trails > 1 then 2 else 1 do
			local part = borrow("Swirl")
			part.Color = if i == 1 then color else second
			over(seconds, function(u)
				local k = smooth(u / 0.35)
				place(part, at * CFrame.new(0, u * 1.2, 0) * CFrame.Angles(0, -(u * 9 + i * 1.57), 0), Vector3.new(0.75 + 0.15 * i, 0.15 + 0.85 * k, 0.75 + 0.15 * i))
				part.Transparency = 0.12 + 0.88 * smooth((u - 0.6) / 0.4)
			end, function()
				back(part)
			end)
		end
	end
	function fx.halo(where, color, second, seconds)
		spinning("Halo", where, color, 1.05, seconds, 3.2, CFrame.Angles(0.28, 0, 0.12))
		if q.trails > 1 then
			spinning("Crest", where, second, 1.16, seconds, -2.3, CFrame.Angles(-0.2, 0, 0.34))
		end
	end
	-- three rings of glyphs under the finder, turning against each other; fx.glyphsAway() lets them go
	function fx.glyphs(at, colors, heights)
		local away = false
		for i = 1, if q.trails > 1 then 3 else 2 do
			local part = borrow("GlyphRing" .. i)
			part.Color = colors[i]
			local out, clock = 1, 0
			over(60, function(_, dt)
				clock += dt
				out = math.clamp(out + (if away then dt / 0.9 else -dt / 0.8), 0, 1)
				local k = smooth(clock / (0.7 + i * 0.25))
				place(part, CFrame.new(at + UP * (heights[i] * k + 0.12 * math.sin(clock * 1.7 + i))) * CFrame.Angles(0.07 * (i - 1) * k, 0, -0.05 * (i - 1) * k) * CFrame.Angles(0, clock * (if i % 2 == 0 then -0.55 else 0.42) + i, 0), Vector3.new(0.4 + 0.6 * k, 1, 0.4 + 0.6 * k))
				part.Color = colors[i]:Lerp(WHITE, 0.14 + 0.14 * math.sin(clock * 3 + i * 2))
				part.Transparency = 0.08 + 0.92 * out
			end)
		end
		fx.glyphsAway = function()
			away = true
		end
	end
	-- ribbons of light behind it
	function fx.trail(where, colors)
		if not fx.tracer then
			local part = unseen("FindTracer")
			part.Parent = home
			table.insert(own, part)
			fx.tracer = { part = part, trails = {} }
			for i = 1, q.trails do
				local wide = ({ 0.65, 0.36, 0.2 })[i]
				local a, b = new("Attachment", { Position = Vector3.new(0, wide + (i - 1) * 0.35, 0) }, part), new("Attachment", { Position = Vector3.new(0, -wide + (i - 1) * 0.35, 0) }, part)
				fx.tracer.trails[i] = new("Trail", { Attachment0 = a, Attachment1 = b, Lifetime = ({ 0.95, 0.75, 1.15 })[i], FaceCamera = true, LightEmission = 1, LightInfluence = 0, Brightness = 1.1, Texture = I.Streaks, TextureLength = 7, TextureMode = Enum.TextureMode.Static, Color = ColorSequence.new(WHITE:Lerp(colors[i], 0.85), colors[i]), Transparency = keys(0, 0.3, 0.5, 0.5, 1, 1), WidthScale = keys(0, 1, 1, 0.15), Enabled = false }, part)
			end
			over(60, function()
				part.CFrame = CFrame.new(where())
			end)
		end
		for _, t in fx.tracer.trails do
			t.Enabled = true
		end
	end
	function fx.trailOff()
		for _, t in if fx.tracer then fx.tracer.trails else {} do
			t.Enabled = false
		end
	end

	-- sparks and paper
	local function colored(emitter, color, second)
		emitter.Color = ColorSequence.new(second or WHITE, color)
	end
	function fx.air(at)
		set.air.CFrame = CFrame.new(at)
	end
	function fx.sparks(n, speed, color, second)
		colored(set.stars, color, WHITE)
		set.stars.Speed = NumberRange.new(speed * 0.3, speed)
		set.stars:Emit(count(n))
		colored(set.streaks, color, second)
		set.streaks.Speed = NumberRange.new(speed * 0.9, speed * 1.7)
		set.streaks:Emit(count(n * 0.5))
	end
	function fx.gather(where, seconds, color)
		colored(set.inward, color)
		local owed = 0
		over(seconds, function(u, dt)
			set.air.CFrame = CFrame.new(where())
			set.air.Size = Vector3.one * 7
			owed += dt * 70 * power * (0.3 + u)
			if owed >= 1 then
				set.inward:Emit(math.floor(owed))
				owed %= 1
			end
		end, function()
			set.air.Size = Vector3.one * 0.2
		end)
	end
	function fx.motes(seconds, color)
		colored(set.motes, color)
		local owed = 0
		over(seconds, function(_, dt)
			owed += dt * 16 * power
			if owed >= 1 then
				set.motes:Emit(math.floor(owed))
				owed %= 1
			end
		end)
	end
	-- paper that flutters down; two corners throw it in, so it never covers the finder
	function fx.confetti(places, n, speed, colors)
		for c, color in colors do
			local bits = set.papers[c]
			if not bits then
				local part = unseen("FindPaper" .. c)
				bits = new("ParticleEmitter", { Texture = I.Paper, LightEmission = 0.15, LightInfluence = 0.25, Enabled = false, Rate = 0, Lifetime = NumberRange.new(1.8, 3.4), SpreadAngle = Vector2.new(24, 24), Drag = 2.3, Acceleration = Vector3.new(0, -11, 0), EmissionDirection = Enum.NormalId.Top, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-260, 260),
					Size = keys(0, 0.34, 0.85, 0.3, 1, 0), Squash = keys(0, 0, 0.12, 2, 0.25, -0.5, 0.38, 2, 0.5, -0.5, 0.63, 2, 0.75, -0.5, 0.88, 2, 1, 0) }, part)
				set.papers[c] = bits
			end
			bits.Parent.Parent = home
			bits.Color = ColorSequence.new(color)
			bits.Speed = NumberRange.new(speed * 0.55, speed * 1.25)
			local corner = places[c % #places + 1]
			bits.Parent.CFrame = corner
			bits:Emit(math.max(1, math.floor(n * power / #colors + 0.5)))
		end
	end

	-- whatever is still there goes back
	function fx.clear()
		table.clear(tasks)
		table.clear(flying)
		for part, name in table.clone(held) do
			part.Transparency = if name == "Hole" or name == "Pit" or string.match(name, "^Plate") or string.match(name, "^Clod") then 0 elseif MAKE[name] then 1 else part.Transparency
			give(name, part)
		end
		table.clear(held)
		for _, thing in own do
			Debris:AddItem(thing, if thing.Name == "FindTracer" then 1.3 else 0)
		end
		table.clear(own)
		for _, bits in set.papers do -- paper in the air may still come down
			bits.Enabled = false
		end
	end
	-- the same, but what glows fades first
	function fx.fade(seconds)
		fx.trailOff()
		if fx.glyphsAway then
			fx.glyphsAway()
		end
		local link
		local t = 0
		link = RunService.RenderStepped:Connect(function(dt)
			t += dt
			fx.step(dt)
			if t > seconds then
				link:Disconnect()
				fx.clear()
			end
		end)
	end
	return fx
end

return FindFx
