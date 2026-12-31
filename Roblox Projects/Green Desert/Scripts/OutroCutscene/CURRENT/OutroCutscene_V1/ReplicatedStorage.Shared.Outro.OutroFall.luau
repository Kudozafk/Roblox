-- OutroFall: the canyon's waterfall: the old river over the cliff (72 studs), the current under the wooden bridge, and the
-- second, lower step into the lake. The water is the game's own (the oasis's waterfalls: same textures), drawn with beams and
-- mist; the pools themselves are terrain water (OutroLake). build() makes it whole; set() shows it coming, for the film.
local Lake = require(script.Parent:WaitForChild("OutroLake"))
local Fall = {}
Fall.__index = Fall
local V3 = Vector3.new
local clamp, min = math.clamp, math.min
local function id(n)
	return "rbxassetid://" .. n
end
local SHEET, STRAND, FOAM = id(131137280209140), id(106539343224433), id(78625619325083)
local SPRAY, MIST, PUFF, RINGS, RUSH = id(76481125380229), id(116843137502693), id(120705766108952), id(130562343357239), id(9120550276)
local LIP, FOOT, MIDDLE = 101.4, 28.4, -3 -- the edge, the pool, the middle of the edge (studs to the side of the axis)
local DOWN = -Lake.UP

local function curve(...)
	local keys = {}
	for _, k in { ... } do
		table.insert(keys, NumberSequenceKeypoint.new(k[1], k[2]))
	end
	return NumberSequence.new(keys)
end
local function hook(parent, position, axis)
	local a = Instance.new("Attachment")
	a.Parent = parent
	a.WorldCFrame = CFrame.fromMatrix(position, axis, Lake.SIDE)
	return a
end
local function beam(parent, props)
	local b = Instance.new("Beam")
	b.FaceCamera, b.LightInfluence, b.TextureMode = false, 1, Enum.TextureMode.Wrap
	for key, value in props do
		b[key] = value
	end
	b.Parent = parent
	return b
end
local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.LightInfluence, e.LightEmission, e.Rotation = 0.6, 0.15, NumberRange.new(0, 360)
	for key, value in props do
		e[key] = value
	end
	e.Parent = parent
	return e
end
local function volume(parent, name, cframe, size)
	local p = Instance.new("Part")
	p.Name, p.CFrame, p.Size, p.Transparency = name, cframe, size, 1
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Parent = parent
	return p
end
local WHITE = ColorSequence.new(Color3.fromRGB(240, 250, 255))
local TURN = CFrame.fromMatrix(Vector3.zero, Lake.SIDE, Vector3.yAxis) -- a box whose long side lies across the river

function Fall.build(parent)
	local model = Instance.new("Model")
	model.Name = "RiverFall"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local self = setmetatable({ model = model, falls = {}, steps = {}, flows = {}, emitters = {} }, Fall)
	local foot = Lake.at(-13, MIDDLE, FOOT)
	local anchor = volume(model, "Foot", CFrame.new(foot) * TURN, V3(40, 2, 9))
	local lip = volume(model, "Lip", CFrame.new(Lake.at(-1, MIDDLE, LIP)) * TURN, V3(36, 1, 3))
	model.PrimaryPart = anchor
	-- ----- the great fall: three lanes, each a sheet, a second sheet and loose strands before it -----
	for i, side in { -14, 0, 14 } do
		local s = MIDDLE + side
		for j, d in {
			{ SHEET, 21, 26, 1.0 - 0.06 * i, 46, { 0, 0.12 }, 0, 10, 0 },
			{ SHEET, 13, 18, 1.35 + 0.05 * i, 33, { 0, 0.42 }, 1.4, 13, 0.15 },
			{ STRAND, 21, 30, 1.8 + 0.08 * i, 30, { 0, 0.30 }, 2.6, 15, 0.3 },
		} do
			local a0 = hook(lip, Lake.at(-1 + 0.3 * j, s + (j - 2) * 2, LIP + 0.2 * j), DOWN)
			local a1 = hook(anchor, Lake.at(-11 - d[7], s + (j - 2) * 1.5, FOOT - 1), V3(0, -1, 0))
			local b = beam(anchor, { Name = "Fall" .. j, Texture = d[1], Attachment0 = a0, Attachment1 = a1, Width0 = d[2], Width1 = d[3], TextureSpeed = d[4], TextureLength = d[5], CurveSize0 = d[8], CurveSize1 = 38, Segments = 26,
				LightEmission = 0.12 + 0.1 * j, ZOffset = d[9], Transparency = curve({ 0, d[6][2] + 0.1 }, { 0.08, d[6][2] - 0.08 }, { 0.85, d[6][2] }, { 1, min(d[6][2] + 0.35, 1) }) })
			table.insert(self.falls, { beam = b, a1 = a1, home = a1.WorldPosition, delay = (i * 0.37 + j * 0.21) % 0.4 })
		end
	end
	-- ----- the second step, into the lake -----
	for i, side in { -27, -7, 13 } do
		for j, d in { { SHEET, 1.1, 22, 0.14, 0 }, { STRAND, 1.6, 17, 0.36, 0.9 } } do
			local a0 = hook(anchor, Lake.at(-117.2 + 0.2 * j, side, Lake.channel(-117) + 0.35 + 0.1 * j), DOWN)
			local a1 = hook(anchor, Lake.at(-126.5 - d[5], side, Lake.LEVEL - 0.4), V3(0, -1, 0))
			local b = beam(anchor, { Name = "Step" .. j, Texture = d[1], Attachment0 = a0, Attachment1 = a1, Width0 = 22, Width1 = 24, TextureSpeed = d[2] + 0.06 * i, TextureLength = d[3], CurveSize0 = 6, CurveSize1 = 8, Segments = 14,
				LightEmission = 0.15 + 0.08 * j, ZOffset = 0.1 * j, Transparency = curve({ 0, d[4] + 0.1 }, { 0.15, d[4] }, { 0.8, d[4] }, { 1, min(d[4] + 0.4, 1) }) })
			table.insert(self.steps, { beam = b, a1 = a1, home = a1.WorldPosition })
		end
	end
	-- ----- foam that runs with the water: above the cliff, down the channel, out into the lake -----
	local function flow(from, to, y0, y1, side, w0, w1, speed, clear)
		local axis = (Lake.at(to, 0, y1) - Lake.at(from, 0, y0)).Unit
		local a0, a1 = hook(anchor, Lake.at(from, side, y0), axis), hook(anchor, Lake.at(to, side, y1), axis)
		local b = beam(anchor, { Name = "Flow", Texture = FOAM, Attachment0 = a0, Attachment1 = a1, Width0 = w0, Width1 = w1, TextureSpeed = speed, TextureLength = 24, Segments = 8, LightEmission = 0.1,
			Transparency = curve({ 0, clear + 0.12 }, { 0.2, clear }, { 0.8, clear }, { 1, clear + 0.12 }) })
		table.insert(self.flows, { beam = b, s = to })
	end
	flow(48, 14, Lake.UPPER + 0.25, Lake.UPPER + 0.25, -2, 30, 34, 0.5, 0.62)
	flow(14, -1.5, Lake.UPPER + 0.25, LIP + 0.3, -3, 36, 40, 0.9, 0.35)
	flow(-13, -34, Lake.channel(-13) + 0.3, Lake.channel(-34) + 0.3, -3, 40, 46, 0.7, 0.2)
	flow(-34, -58, Lake.channel(-34) + 0.3, Lake.channel(-58) + 0.3, -6, 44, 44, 0.8, 0.45)
	flow(-58, -84, Lake.channel(-58) + 0.3, Lake.channel(-84) + 0.3, -6, 44, 46, 0.9, 0.5)
	flow(-84, -117.4, Lake.channel(-84) + 0.3, Lake.channel(-117) + 0.4, -7, 48, 60, 1.0, 0.36)
	flow(-126, -152, Lake.LEVEL + 0.25, Lake.LEVEL + 0.2, -7, 58, 70, 0.45, 0.3)
	flow(-152, -190, Lake.LEVEL + 0.2, Lake.LEVEL + 0.2, -7, 70, 84, 0.25, 0.7)
	-- ----- spray and mist -----
	local function wet(part, k, group)
		local list = {
			emitter(part, { Name = "Spray", Texture = SPRAY, Color = WHITE, Rate = 60 * k, Lifetime = NumberRange.new(0.7, 1.3), Speed = NumberRange.new(16, 30), Size = curve({ 0, 1.6 }, { 0.4, 3.2 }, { 1, 4.6 }), Transparency = curve({ 0, 0.2 }, { 1, 1 }),
				Acceleration = V3(0, -46, 0), SpreadAngle = Vector2.new(46, 46), EmissionDirection = Enum.NormalId.Top }),
			emitter(part, { Name = "Mist", Texture = MIST, Color = ColorSequence.new(Color3.fromRGB(230, 243, 247)), Rate = 12 * k, Lifetime = NumberRange.new(3, 5), Speed = NumberRange.new(4, 11), Size = curve({ 0, 10 }, { 0.5, 24 }, { 1, 36 }),
				Transparency = curve({ 0, 1 }, { 0.15, 0.72 }, { 0.6, 0.85 }, { 1, 1 }), Acceleration = V3(0, 1.4, 0) + DOWN * 1.6, SpreadAngle = Vector2.new(70, 40), Drag = 1, RotSpeed = NumberRange.new(-12, 12), LightInfluence = 1 }),
			emitter(part, { Name = "Foam", Texture = PUFF, Color = WHITE, Rate = 7 * k, Lifetime = NumberRange.new(3, 5), Speed = NumberRange.new(0.01, 0.01), Size = curve({ 0, 10 }, { 1, 26 }), Transparency = curve({ 0, 1 }, { 0.2, 0.4 }, { 1, 1 }),
				Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, RotSpeed = NumberRange.new(-8, 8) }),
			emitter(part, { Name = "Rings", Texture = RINGS, Color = WHITE, Rate = 3 * k, Lifetime = NumberRange.new(1.4, 2.4), Speed = NumberRange.new(0.01, 0.01), Size = curve({ 0, 8 }, { 1, 40 }), Transparency = curve({ 0, 0.4 }, { 1, 1 }),
				Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top }),
		}
		for _, e in list do
			table.insert(self.emitters, { e = e, rate = e.Rate, group = group })
		end
	end
	wet(anchor, 1, "fall")
	self.step = volume(model, "StepFoot", CFrame.new(Lake.at(-128, -7, Lake.LEVEL + 0.4)) * TURN, V3(58, 1, 5))
	wet(self.step, 0.55, "step")
	local rush = Instance.new("Sound")
	rush.Name, rush.SoundId, rush.Volume, rush.Looped = "Rush", RUSH, 0.6, true
	rush.RollOffMinDistance, rush.RollOffMaxDistance = 24, 260
	rush.Parent = anchor
	self.rush = rush
	model.Parent = parent
	return self
end

-- fall: 0..1, how far the first water has dropped. front: how far down the channel it is (s). step: 0..1 over the second edge
-- top: 0..1, the river above the edge
function Fall:set(top, fall, front, step)
	for _, f in self.falls do
		local u = clamp(fall * 1.12 - f.delay * 0.3, 0, 1)
		f.beam.Enabled = u > 0.01
		local start = f.beam.Attachment0.WorldPosition
		f.a1.WorldPosition = V3(start.X + (f.home.X - start.X) * min(1, u * 1.6), start.Y - 1 + (f.home.Y - start.Y + 1) * u, start.Z + (f.home.Z - start.Z) * min(1, u * 1.6))
		f.beam.CurveSize1 = 38 * u
	end
	for _, f in self.steps do
		f.beam.Enabled = step > 0.01
		local start = f.beam.Attachment0.WorldPosition
		f.a1.WorldPosition = start:Lerp(f.home, step)
		f.beam.CurveSize1 = 8 * step
	end
	for i, f in self.flows do
		f.beam.Enabled = if i <= 2 then top > 0.6 else front <= f.s + 6 and fall >= 1 and (f.s > -125 or step >= 1)
	end
	for _, e in self.emitters do
		local on = if e.group == "fall" then (if fall >= 0.9 then 1 else 0) else (if step >= 0.9 then 1 else 0)
		e.e.Rate = e.rate * on
	end
end
function Fall:destroy()
	self.model:Destroy()
end
return Fall
