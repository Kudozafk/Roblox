-- RealWater: real-looking water for the screen (water tools, the sprinkler). Water leaves a nozzle as a stream of
-- droplet streaks that follow true ballistic arcs (gravity G) to where it lands; a continuous stream also has a
-- water "rope" (a beam) whose front travels out along the arc and whose tail leaves the nozzle when the pour ends,
-- so it looks like a real jet or pour rather than a line. Where water lands: a splash crown, droplets flung out,
-- and a little mist.
-- Textures: realistic white/pale-blue water drawn for the game (VFX/RealWater in the repo).
--   RealWater.stream(from, to, opts) -> seconds until it lands
--     opts: T (flight seconds), duration (seconds pouring), rate (streaks per second), size {min, max}, spread
--     (degrees), beam (width, or nil for droplets only), beamTexture ("Jet" or "Sheet"), beamSpeed, spray (spray
--     clumps per second), mist (mist puffs per second), drag
--   RealWater.splash(position, scale)   scale 0.5 (a few drops) to 2.5 (a bucketful)
--   RealWater.mist(position, scale)      a drifting mist cloud
--   RealWater.drips(part, seconds)       drips falling from a nozzle (a tool taken in hand)
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")

local RealWater = {}
local G = 60
RealWater.G = G
-- the streak texture is a thin line in a tall square, so its particles are drawn larger than the drop they show;
-- beams are widened likewise so a stream still reads from a camera 15-30 studs away
local STREAK = 2.6
local ROPE = 1.8
local rgb = Color3.fromRGB
local TEX = {
	Jet = "rbxassetid://136156251694540", Sheet = "rbxassetid://85960388715518", Streak = "rbxassetid://86045147520991",
	Spray = "rbxassetid://76481125380229", Mist = "rbxassetid://123191954724263", Foam = "rbxassetid://132746249294531",
	Crown = "rbxassetid://116071698992087",
}
RealWater.TEX = TEX
-- clear water catching the light: near white where it is thin, sky blue where it gathers (readable on pale sand)
local TINT = ColorSequence.new(rgb(220, 240, 255), rgb(120, 186, 240))

local holder = Instance.new("Folder")
holder.Name = "RealWater"
holder.Parent = workspace

local function NS(a, b) return NumberSequence.new(a, b) end
local function NS3(a, b, c) return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(0.5, b), NumberSequenceKeypoint.new(1, c) }) end

local function anchor(position)
	local p = Instance.new("Part")
	p.Name = "Water"
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Position = position
	p.Parent = holder
	return p
end

local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Color = TINT
	e.LightInfluence = 0.7
	e.LightEmission = 0.3
	for k, v in props do
		e[k] = v
	end
	e.Parent = parent
	return e
end

-- the attachment whose up (its emitters' Top) points along `direction`
local function pointing(parent, position, direction)
	local a = Instance.new("Attachment")
	a.Parent = parent
	a.WorldCFrame = CFrame.lookAt(position, position + direction) * CFrame.Angles(-math.pi / 2, 0, 0)
	return a
end

-- ---------- streams ----------
local ropes = {} -- beams whose head and tail travel along their arc
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	for index = #ropes, 1, -1 do
		local r = ropes[index]
		local e = now - r.start
		if e > r.duration + r.T or not r.beam.Parent then
			r.beam:Destroy()
			table.remove(ropes, index)
		else
			local head = math.min(e, r.T)
			local tail = math.clamp(e - r.duration, 0, r.T)
			local function at(t)
				return r.from + r.v0 * t + Vector3.new(0, -0.5 * G * t * t, 0)
			end
			local function vel(t)
				return r.v0 + Vector3.new(0, -G * t, 0)
			end
			r.a0.WorldPosition = at(tail)
			r.a1.WorldPosition = at(head)
			local v0, v1 = vel(tail), vel(head)
			if v0.Magnitude > 0.01 then
				r.a0.Axis = v0.Unit
			end
			if v1.Magnitude > 0.01 then
				r.a1.Axis = v1.Unit
			end
			local span = (head - tail) / 3
			r.beam.CurveSize0 = v0.Magnitude * span
			r.beam.CurveSize1 = -v1.Magnitude * span
		end
	end
end)

function RealWater.stream(from, to, o)
	local T = o.T or 0.4
	local duration = o.duration or 0.3
	local v0 = (to - from) / T + Vector3.new(0, 0.5 * G * T, 0)
	local base = anchor(from)
	local nozzle = pointing(base, from, v0)
	local size = o.size or { 0.15, 0.25 }
	local streaks = emitter(nozzle, {
		Name = "Streaks", Texture = TEX.Streak, Orientation = Enum.ParticleOrientation.VelocityParallel,
		EmissionDirection = Enum.NormalId.Top, Speed = NumberRange.new(v0.Magnitude * 0.97, v0.Magnitude * 1.03),
		SpreadAngle = Vector2.new(o.spread or 3, o.spreadY or o.spread or 3), Acceleration = Vector3.new(0, -G, 0),
		Drag = o.drag or 0, Lifetime = NumberRange.new(T * 0.95, T * 1.05), Rate = o.rate or 80,
		Size = NumberSequence.new(size[1] * STREAK, size[2] * STREAK), Transparency = NS3(0.05, 0.15, 0.85),
	})
	local extras = { streaks }
	if o.spray then
		table.insert(extras, emitter(nozzle, {
			Name = "Spray", Texture = TEX.Spray, EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(v0.Magnitude * 0.85, v0.Magnitude), SpreadAngle = Vector2.new((o.spread or 3) * 1.6, (o.spreadY or o.spread or 3) * 1.6),
			Acceleration = Vector3.new(0, -G, 0), Drag = o.drag or 0, Lifetime = NumberRange.new(T * 0.9, T),
			Rate = o.spray, Size = NS(size[2] * 4, size[2] * 7), Transparency = NS3(0.45, 0.6, 1),
			Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90),
		}))
	end
	if o.mist then
		table.insert(extras, emitter(nozzle, {
			Name = "Mist", Texture = TEX.Mist, EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(v0.Magnitude * 0.3, v0.Magnitude * 0.6), SpreadAngle = Vector2.new(14, 14), Drag = 3,
			Acceleration = Vector3.new(0, -4, 0), Lifetime = NumberRange.new(0.8, 1.3), Rate = o.mist,
			Size = NS(1.2, 4), Transparency = NS3(0.8, 0.86, 1), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-20, 20),
		}))
	end
	if o.beam then
		local a0 = Instance.new("Attachment")
		a0.Parent = base
		a0.WorldPosition = from
		local a1 = Instance.new("Attachment")
		a1.Parent = base
		a1.WorldPosition = from
		local beam = Instance.new("Beam")
		beam.Attachment0 = a0
		beam.Attachment1 = a1
		beam.Texture = TEX[o.beamTexture or "Jet"]
		beam.TextureMode = Enum.TextureMode.Wrap
		beam.TextureLength = o.beamTexture == "Sheet" and 4 or 2.5
		beam.TextureSpeed = o.beamSpeed or 3
		beam.Width0 = o.beam * ROPE
		beam.Width1 = o.beam * ROPE * (o.beamSpread or 1.4)
		beam.FaceCamera = true
		beam.Segments = 16
		beam.Color = TINT
		beam.LightEmission = 0.3
		beam.LightInfluence = 0.75
		beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.85, 0.2), NumberSequenceKeypoint.new(1, 0.6) })
		beam.Parent = base
		table.insert(ropes, { beam = beam, a0 = a0, a1 = a1, from = from, v0 = v0, T = T, duration = duration, start = os.clock() })
	end
	task.delay(duration, function()
		for _, e in extras do
			e.Enabled = false
		end
	end)
	Debris:AddItem(base, duration + T + 1.5)
	return T
end

-- ---------- where water lands ----------
function RealWater.splash(position, scale)
	scale = scale or 1
	local base = anchor(position + Vector3.new(0, 0.15, 0))
	local up = pointing(base, position + Vector3.new(0, 0.15, 0), Vector3.new(0, 1, 0))
	emitter(up, {
		Name = "Crown", Texture = TEX.Crown, Rate = 0, EmissionDirection = Enum.NormalId.Top, Speed = NumberRange.new(0.5, 1.5),
		Lifetime = NumberRange.new(0.28, 0.42), Size = NS(scale * 1.1, scale * 2.2), Transparency = NS3(0.2, 0.4, 1),
	}):Emit(math.max(1, math.floor(scale * 2)))
	emitter(up, {
		Name = "Flung", Texture = TEX.Streak, Rate = 0, Orientation = Enum.ParticleOrientation.VelocityParallel,
		EmissionDirection = Enum.NormalId.Top, Speed = NumberRange.new(5 * math.sqrt(scale), 11 * math.sqrt(scale)),
		SpreadAngle = Vector2.new(55, 55), Acceleration = Vector3.new(0, -G, 0), Lifetime = NumberRange.new(0.35, 0.55),
		Size = NS((0.12 + 0.06 * scale) * STREAK, (0.2 + 0.08 * scale) * STREAK), Transparency = NS3(0.2, 0.35, 1),
	}):Emit(math.floor(6 + 8 * scale))
	emitter(up, {
		Name = "Mist", Texture = TEX.Mist, Rate = 0, EmissionDirection = Enum.NormalId.Top, Speed = NumberRange.new(0.5, 2),
		SpreadAngle = Vector2.new(70, 70), Drag = 2, Lifetime = NumberRange.new(0.8, 1.4), Size = NS(scale * 1.4, scale * 3.4),
		Transparency = NS3(0.8, 0.86, 1), Rotation = NumberRange.new(0, 360),
	}):Emit(math.max(1, math.floor(scale * 1.5)))
	Debris:AddItem(base, 2)
end

function RealWater.mist(position, scale)
	local base = anchor(position)
	local up = pointing(base, position, Vector3.new(0, 1, 0))
	emitter(up, {
		Name = "Mist", Texture = TEX.Mist, Rate = 0, EmissionDirection = Enum.NormalId.Top, Speed = NumberRange.new(0.3, 1.2),
		SpreadAngle = Vector2.new(90, 90), Drag = 1.5, Lifetime = NumberRange.new(1.2, 2), Size = NS(scale * 2, scale * 4.5),
		Transparency = NS3(0.82, 0.88, 1), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-15, 15),
	}):Emit(math.max(1, math.floor(scale * 2)))
	Debris:AddItem(base, 2.5)
end

function RealWater.drips(part, seconds)
	local a = Instance.new("Attachment")
	a.Name = "Drips"
	a.Parent = part
	local e = emitter(a, {
		Name = "Drips", Texture = TEX.Streak, Orientation = Enum.ParticleOrientation.VelocityParallel,
		EmissionDirection = Enum.NormalId.Bottom, Speed = NumberRange.new(0.5, 1.5), SpreadAngle = Vector2.new(8, 8),
		Acceleration = Vector3.new(0, -G, 0), Lifetime = NumberRange.new(0.45, 0.6), Rate = 9, Size = NS(0.12 * STREAK, 0.18 * STREAK),
		Transparency = NS3(0.2, 0.3, 1),
	})
	task.delay(seconds, function()
		e.Enabled = false
	end)
	Debris:AddItem(a, seconds + 1)
end

return RealWater
