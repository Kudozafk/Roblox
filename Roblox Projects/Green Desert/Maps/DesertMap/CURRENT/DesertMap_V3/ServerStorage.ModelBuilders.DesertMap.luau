-- DesertMap builder (2026-11-29): everything that stands on the map of the owner's reference picture "Desert_map_v1"
-- (the ground itself is ModelBuilders.Terrain). Shared helpers, the lake (waterfalls, pier and gazebo, island, shore),
-- the red rock dressing and the scattered palms, shrubs and rocks. The ruins are ModelBuilders.DesertRuins.
-- Everything goes in Workspace.Map.Landmarks.<Group>. The terrain under a ruin is painted Slate, which Restore
-- counts as no land, so grass never grows under (or counts beneath) a ruin.
-- Usage (Edit): local D = require(this); D.lake(); D.rockDressing(); D.scatter()
local D = {}
local rgb = Color3.fromRGB
local M = Enum.Material
local terrain = workspace.Terrain
local T = require(script.Parent.Terrain:Clone()) -- a fresh copy: Studio's command bar keeps old requires
local WATER = T.WATER
D.T = T

D.STONE = { rgb(222, 192, 146), rgb(208, 176, 130), rgb(196, 162, 118), rgb(232, 206, 166) }
D.ROCK = { rgb(176, 88, 60), rgb(160, 76, 50), rgb(190, 106, 72), rgb(146, 70, 48) }
D.WOOD, D.WOOD_D = rgb(132, 90, 56), rgb(96, 64, 38)
local STONE, ROCK = D.STONE, D.ROCK
local TEX = {
	Sheet = "rbxassetid://85960388715518", Streak = "rbxassetid://86045147520991", Spray = "rbxassetid://76481125380229",
	Mist = "rbxassetid://123191954724263", Foam = "rbxassetid://132746249294531",
	-- the owner's stylised water textures (VFX/WaterTextures on GitHub, ids from WaterFX)
	Ribbon = "rbxassetid://117829316333288", Ring = "rbxassetid://86931219471895", Sparkle = "rbxassetid://118483406354703",
}
D.TEX = TEX

local rng = Random.new(2026)
D.rng = rng
local function pick(t)
	return t[rng:NextInteger(1, #t)]
end
local function rand(a, b)
	return a + (b - a) * rng:NextNumber()
end
D.pick, D.rand = pick, rand

local map = workspace:WaitForChild("Map")
function D.folder(name, parent)
	parent = parent or map
	local f = parent:FindFirstChild(name)
	if not f then
		f = Instance.new("Folder")
		f.Name = name
		f.Parent = parent
	end
	return f
end
function D.landmarks(name)
	local root = D.folder("Landmarks")
	local old = root:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	return D.folder(name, root)
end
local function part(props, parent)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = M.Limestone
	p.Color = STONE[1]
	for k, v in props do
		p[k] = v
	end
	p.Parent = parent
	return p
end
D.part = part
function D.model(name, parent)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end
local model = D.model

local rayT = RaycastParams.new()
rayT.FilterType = Enum.RaycastFilterType.Include
rayT.FilterDescendantsInstances = { terrain }
-- the terrain's height at (x, z) (water counts as ground when `water`), its material and normal
function D.ground(x, z, water)
	rayT.IgnoreWater = not water
	local hit = workspace:Raycast(Vector3.new(x, 400, z), Vector3.new(0, -500, 0), rayT)
	if hit then
		return hit.Position.Y, hit.Material, hit.Normal
	end
	return 0, M.Air, Vector3.yAxis
end
local ground = D.ground

-- stone ground (Slate) under a footprint: Restore counts it as no land
function D.stone(cx, cz, sx, sz)
	local y = ground(cx, cz)
	local r = Region3.new(Vector3.new(cx - sx / 2, y - 14, cz - sz / 2), Vector3.new(cx + sx / 2, y + 40, cz + sz / 2)):ExpandToGrid(4)
	for _, m in { M.Sand, M.Grass, M.LeafyGrass } do
		terrain:ReplaceMaterial(r, 4, m, M.Slate)
	end
end

-- open sand: not water, not rock, not stone, not too steep, not too near a reserved spot
D.reserved = {}
function D.reserve(x, z, r)
	table.insert(D.reserved, { x = x, z = z, r = r })
end
function D.open(x, z, steep)
	if x < T.X0 + 110 or x > T.X1 - 110 or z < T.Z0 + 110 or z > T.Z1 - 110 then
		return false
	end
	for _, r in D.reserved do
		if (x - r.x) ^ 2 + (z - r.z) ^ 2 < r.r * r.r then
			return false
		end
	end
	local y, material, normal = ground(x, z, true)
	if material ~= M.Sand and material ~= M.LeafyGrass and material ~= M.Grass then
		return false
	end
	return normal.Y > (steep or 0.88), y
end

-- a cluster of red sandstone hoodoos, written into the TERRAIN (v4.1, owner: "shouldn't look like blocks stacked on each
-- other"). Each pillar grows out of a flared foot sunk into the ground, rises as slightly offset, tapering bands that
-- alternate sandstone and darker recessed rock (eroded strata), ends in a wider cap rock, and has sand drifted against its
-- windward (west) side. Voxels melt neighbouring pillars and the ground into one formation. Restore counts sandstone and
-- rock as no land. `parent` and `name` are kept for the callers; nothing is made under them.
function D.rocks(parent, name, cx, cz, radius, height, count)
	local made = 0
	for _ = 1, count do
		local a = rand(0, math.pi * 2)
		local d = radius * math.sqrt(rng:NextNumber())
		local x, z = cx + math.cos(a) * d, cz + math.sin(a) * d
		local gy, material = ground(x, z)
		if material ~= M.Air and gy > WATER - 3 then
			made += 1
			local t = 1 - d / radius
			local total = math.max(5, height * (0.35 + 0.65 * t) * rand(0.6, 1.15))
			local r0 = math.max(3, rand(3.5, 7.5) * (0.7 + 0.5 * t))
			terrain:FillBall(Vector3.new(x, gy - r0 * 0.6, z), r0 * 1.45, M.Sandstone)
			local bands = math.max(2, math.floor(total / rand(3.5, 5.5)))
			local bh = total / bands
			local y = gy - 1
			local ox, oz = 0, 0
			for b = 1, bands do
				local taper = 1 - 0.28 * (b - 1) / bands
				local recess = b % 2 == 0
				local r = r0 * taper * (if recess then rand(0.78, 0.88) else rand(0.95, 1.08))
				terrain:FillCylinder(CFrame.new(x + ox, y + bh / 2, z + oz), bh + 0.6, math.max(r, 2.6), if recess then M.Rock else M.Sandstone)
				y += bh
				ox += rand(-0.9, 0.9)
				oz += rand(-0.9, 0.9)
			end
			if total > 8 then
				terrain:FillCylinder(CFrame.new(x + ox, y + 0.6, z + oz), 2, math.max(r0 * 0.85, 2.8), M.Sandstone)
			end
			terrain:FillBall(Vector3.new(x - r0 * 1.1, gy - r0 * 0.75, z + rand(-0.5, 0.5) * r0), r0 * 1.05, M.Sand)
		end
	end
	return made
end

-- ---------- marks (filled by PlaceTemplates when the game starts) ----------
local markProto
local function proto()
	if not markProto then
		local src = map:FindFirstChild("Palm1", true)
		markProto = src and src:Clone() or part({ Name = "Mark", Size = Vector3.new(2, 1, 2), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
		for key in markProto:GetAttributes() do
			markProto:SetAttribute(key, nil)
		end
	end
	return markProto
end
function D.mark(parent, name, template, x, z, scale, y)
	local gy = y or ground(x, z)
	local m = proto():Clone()
	m.Name = name
	m:SetAttribute("Template", template)
	m:SetAttribute("Scale", scale or 1)
	m.CFrame = CFrame.new(x, gy + m.Size.Y / 2, z) * CFrame.Angles(0, rand(0, math.pi * 2), 0)
	m.Parent = parent
	return m
end

-- ---------- the lake ----------
-- three waterfalls from the north cliffs, the island's palms, the pier and gazebo, reeds, shore rocks and palms
local function waterfall(parent, index, x)
	-- walk north from the water to the cliff's lip
	local z = -60
	while T.lakeDist(x, z) < 1 and z > -700 do
		z -= 2
	end
	local shoreZ = z
	local lipZ, lipY = z, ground(x, z)
	for zz = z, z - 160, -2 do
		local y = ground(x, zz)
		if y > lipY + 0.5 then
			lipZ, lipY = zz, y
		elseif lipY > 24 and y < lipY - 1 then
			break
		end
	end
	local fall = model("Waterfall" .. index, parent)
	-- (v5) as in the owner's Havasu references the water now drops sheer down the rock: an undercut plunge bowl is carved
	-- out under the lip (its rim overhangs), the bowl holds a pool, a creek runs from it to the lake when the shore is far,
	-- and a channel cut into the clifftop behind the lip feeds it
	local bowlZ = lipZ + 13
	local bowlTop = lipY - 2.5
	terrain:FillCylinder(CFrame.new(x, (WATER - 5 + bowlTop) / 2, bowlZ), bowlTop - (WATER - 5), 13, M.Air)
	terrain:FillCylinder(CFrame.new(x, WATER - 2.5, bowlZ), 5, 13, M.Water)
	if shoreZ > bowlZ + 8 then
		for zz = bowlZ + 8, shoreZ + 6, 4 do
			local gy = ground(x, zz)
			local w = 12 + 3 * math.noise(zz / 20, x, 7)
			terrain:FillBlock(CFrame.new(x, (WATER - 3 + gy + 3) / 2, zz), Vector3.new(w, gy + 3 - (WATER - 3), 4.6), M.Air)
			terrain:FillBlock(CFrame.new(x, WATER - 1.5, zz), Vector3.new(w, 3, 4.6), M.Water)
		end
	end
	terrain:FillBlock(CFrame.new(x, lipY + 0.5, lipZ - 14), Vector3.new(11, 6, 30), M.Air)
	terrain:FillBlock(CFrame.new(x, lipY - 2.2, lipZ - 14), Vector3.new(11, 1.6, 30), M.Water)
	local topY = lipY - 1.2
	local baseZ = lipZ + 5
	local function anchor(name, pos)
		local p = part({ Name = name, Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(pos), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false }, fall)
		return p
	end
	local top = anchor("Top", Vector3.new(x, topY, lipZ + 0.5))
	local base = anchor("Base", Vector3.new(x, WATER + 0.3, baseZ))
	local a0 = Instance.new("Attachment")
	a0.Parent = top
	local a1 = Instance.new("Attachment")
	a1.Parent = base
	local reach = baseZ - lipZ
	for layer, spec in {
		{ tex = TEX.Sheet, w0 = 10, w1 = 14, speed = 1.6, transp = 0.12, curve = math.min(reach, 4) },
		{ tex = TEX.Ribbon, w0 = 8, w1 = 12, speed = 2.4, transp = 0.22, curve = math.min(reach, 3.5) },
		{ tex = TEX.Streak, w0 = 12, w1 = 17, speed = 1.2, transp = 0.5, curve = math.min(reach, 5) },
	} do
		local beam = Instance.new("Beam")
		beam.Name = "Fall" .. layer
		beam.Attachment0, beam.Attachment1 = a0, a1
		beam.Texture = spec.tex
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureLength = 1
		beam.TextureSpeed = spec.speed
		beam.Width0, beam.Width1 = spec.w0, spec.w1
		beam.CurveSize0 = spec.curve
		beam.CurveSize1 = 0
		beam.FaceCamera = true
		beam.Segments = 24
		beam.LightEmission = 0.25
		beam.LightInfluence = 0.8
		beam.Color = ColorSequence.new(rgb(235, 248, 255), rgb(190, 228, 245))
		beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, spec.transp + 0.1), NumberSequenceKeypoint.new(0.15, spec.transp), NumberSequenceKeypoint.new(0.9, spec.transp), NumberSequenceKeypoint.new(1, 0.8) })
		beam.Parent = top
	end
	-- the beam's first curve point is along the top attachment's X: point it south, over the lip
	a0.WorldCFrame = CFrame.fromMatrix(top.Position, Vector3.new(0, 0, 1), Vector3.new(0, 1, 0))
	a1.WorldCFrame = CFrame.fromMatrix(base.Position, Vector3.new(0, -1, 0), Vector3.new(0, 0, 1))
	local function emitter(at, props)
		local e = Instance.new("ParticleEmitter")
		for k, v in props do
			e[k] = v
		end
		e.Parent = at
		return e
	end
	local splash = Instance.new("Attachment")
	splash.Parent = base
	emitter(splash, {
		Name = "Mist", Texture = TEX.Mist, Rate = 14, Lifetime = NumberRange.new(2.5, 4), Speed = NumberRange.new(4, 9),
		SpreadAngle = Vector2.new(70, 70), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 8), NumberSequenceKeypoint.new(1, 26) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) }), LightEmission = 0.2,
		Color = ColorSequence.new(rgb(245, 250, 255)), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-20, 20),
		Acceleration = Vector3.new(0, 2, 0), Drag = 1,
	})
	emitter(splash, {
		Name = "Spray", Texture = TEX.Spray, Rate = 40, Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(12, 22),
		SpreadAngle = Vector2.new(50, 50), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.5), NumberSequenceKeypoint.new(1, 5) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) }),
		Acceleration = Vector3.new(0, -40, 0), Color = ColorSequence.new(rgb(240, 250, 255)), Rotation = NumberRange.new(0, 360),
	})
	local foam = Instance.new("Attachment")
	foam.Parent = base
	foam.WorldCFrame = CFrame.new(base.Position) * CFrame.Angles(math.rad(90), 0, 0)
	emitter(foam, {
		Name = "Foam", Texture = TEX.Foam, Rate = 6, Lifetime = NumberRange.new(3, 5), Speed = NumberRange.new(0.01),
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 10), NumberSequenceKeypoint.new(1, 24) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) }),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-8, 8), Color = ColorSequence.new(rgb(240, 250, 255)),
	})
	-- the owner's splash ring, spreading on the plunge pool
	emitter(foam, {
		Name = "Rings", Texture = TEX.Ring, Rate = 2.5, Lifetime = NumberRange.new(1.4, 2.2), Speed = NumberRange.new(0.01),
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 4), NumberSequenceKeypoint.new(1, 18) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) }),
		Rotation = NumberRange.new(0, 360), Color = ColorSequence.new(rgb(235, 250, 255)), LightEmission = 0.3,
	})
	local sound = Instance.new("Sound")
	sound.Name = "Rush"
	sound.SoundId = "rbxasset://sounds/action_swim.mp3"
	sound.Looped = true
	sound.Volume = 0.35
	sound.PlaybackSpeed = 0.55
	sound.RollOffMaxDistance = 120
	sound.Playing = true
	sound.Parent = base
	local light = Instance.new("PointLight")
	light.Color = rgb(170, 220, 255)
	light.Range = 24
	light.Brightness = 0.6
	light.Parent = base
	-- wet boulders round the plunge pool (terrain rock, so they merge with the cliff)
	for _ = 1, 5 do
		local a = rand(0, math.pi * 2)
		terrain:FillBall(Vector3.new(x + math.cos(a) * rand(9, 14), WATER - 0.5, bowlZ + math.sin(a) * rand(9, 14)), rand(2, 3.5), M.Rock)
	end
	return fall, lipY, lipZ, shoreZ
end

local function pier(parent)
	-- from the hub's beach out towards the island, with a gazebo deck at the end
	-- (v4) from the west shore, east into the channel between the palm islet and the hub island
	local from = Vector3.new(-330, 0, -40)
	local dir = Vector3.new(1, 0, 0)
	-- the shore: the first spot from the hub where the ground meets the water
	local shore = from
	for s = 0, 200, 2 do
		local p = from + dir * s
		if ground(p.X, p.Z) < WATER + 0.4 then
			shore = p
			break
		end
	end
	local deckY = WATER + 3.2
	local LENGTH, WIDTH = 84, 10
	local start = shore - dir * 14
	local yaw = math.atan2(-dir.X, -dir.Z)
	local frame = CFrame.new(start.X, deckY, start.Z) * CFrame.Angles(0, yaw, 0) -- looking along the pier (-Z)
	local m = model("Pier", parent)
	-- planks across the walkway, a hair apart
	for i = 0, LENGTH - 1 do
		part({ Name = "Plank", Size = Vector3.new(WIDTH, 0.5, 0.92), CFrame = frame * CFrame.new(rand(-0.15, 0.15), rand(-0.05, 0.05), -(i + 0.5)), Material = M.WoodPlanks, Color = if i % 7 == 3 then D.WOOD_D else D.WOOD }, m)
	end
	-- joists and posts down to the lake bed
	for _, sx in { -WIDTH / 2 + 0.6, WIDTH / 2 - 0.6 } do
		part({ Name = "Joist", Size = Vector3.new(0.8, 0.8, LENGTH), CFrame = frame * CFrame.new(sx, -0.65, -LENGTH / 2), Material = M.Wood, Color = D.WOOD_D }, m)
		for i = 0, LENGTH, 8 do
			local p = (frame * CFrame.new(sx, 0, -i)).Position
			local bed = ground(p.X, p.Z)
			local h = deckY - bed + 2
			part({ Name = "Post", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, 1.2, 1.2), CFrame = CFrame.new(p.X, bed - 2 + h / 2, p.Z) * CFrame.Angles(0, 0, math.pi / 2), Material = M.Wood, Color = D.WOOD_D }, m)
			if i >= 14 then
				part({ Name = "RailPost", Size = Vector3.new(0.5, 3.2, 0.5), CFrame = frame * CFrame.new(sx, 1.85, -i), Material = M.Wood, Color = D.WOOD_D }, m)
			end
		end
		part({ Name = "Rail", Size = Vector3.new(0.4, 0.4, LENGTH - 14), CFrame = frame * CFrame.new(sx, 3.3, -(14 + LENGTH) / 2), Material = M.Wood, Color = D.WOOD }, m)
	end
	-- the deck and the gazebo
	local S = 26
	local deck = frame * CFrame.new(0, 0, -LENGTH - S / 2 + 1)
	for i = 0, S - 1 do
		part({ Name = "DeckPlank", Size = Vector3.new(0.92, 0.5, S), CFrame = deck * CFrame.new(-S / 2 + i + 0.5, rand(-0.05, 0.05), 0), Material = M.WoodPlanks, Color = if i % 6 == 2 then D.WOOD_D else D.WOOD }, m)
	end
	for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		local p = (deck * CFrame.new(c[1] * (S / 2 - 1), 0, c[2] * (S / 2 - 1))).Position
		local bed = ground(p.X, p.Z)
		local h = deckY - bed + 2
		part({ Name = "Post", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, 1.4, 1.4), CFrame = CFrame.new(p.X, bed - 2 + h / 2, p.Z) * CFrame.Angles(0, 0, math.pi / 2), Material = M.Wood, Color = D.WOOD_D }, m)
	end
	local G = 16 -- the gazebo's square
	local H = 11
	for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		part({ Name = "GazeboPost", Size = Vector3.new(1.2, H, 1.2), CFrame = deck * CFrame.new(c[1] * (G / 2 - 0.6), H / 2 + 0.25, c[2] * (G / 2 - 0.6)), Material = M.Wood, Color = D.WOOD_D }, m)
	end
	for _, side in { 0, 1, 2, 3 } do
		local rot = deck * CFrame.Angles(0, side * math.pi / 2, 0)
		part({ Name = "Beam", Size = Vector3.new(G + 1, 1, 1), CFrame = rot * CFrame.new(0, H + 0.2, G / 2 - 0.6), Material = M.Wood, Color = D.WOOD_D }, m)
		if side ~= 2 then
			part({ Name = "Bench", Size = Vector3.new(G - 3, 0.6, 2), CFrame = rot * CFrame.new(0, 1.9, G / 2 - 1.8), Material = M.WoodPlanks, Color = D.WOOD }, m)
			part({ Name = "Railing", Size = Vector3.new(G - 1.2, 0.4, 0.4), CFrame = rot * CFrame.new(0, 3.6, G / 2 - 0.6), Material = M.Wood, Color = D.WOOD }, m)
		end
	end
	-- the pyramid roof: four corner wedges meeting at the top (a corner wedge's peak is its +X, -Z top corner)
	local R, RH = G + 4, 6
	local roofBase = deck * CFrame.new(0, H + 0.7 + RH / 2, 0)
	for _, q in { { -1, 1, 0 }, { 1, 1, 90 }, { 1, -1, 180 }, { -1, -1, 270 } } do
		local w = Instance.new("CornerWedgePart")
		w.Name = "Roof"
		w.Anchored = true
		w.Size = Vector3.new(R / 2, RH, R / 2)
		w.CFrame = roofBase * CFrame.new(q[1] * R / 4, 0, q[2] * R / 4) * CFrame.Angles(0, math.rad(q[3]), 0)
		w.Material = M.WoodPlanks
		w.Color = rgb(118, 74, 44)
		w.Parent = m
	end
	part({ Name = "Finial", Shape = Enum.PartType.Ball, Size = Vector3.new(1.2, 1.2, 1.2), CFrame = roofBase * CFrame.new(0, RH / 2 + 0.4, 0), Material = M.Wood, Color = D.WOOD_D }, m)
	local lamp = part({ Name = "Lantern", Size = Vector3.new(1, 1.4, 1), CFrame = deck * CFrame.new(0, H - 1, 0), Material = M.Neon, Color = rgb(255, 196, 120) }, m)
	local l = Instance.new("PointLight")
	l.Color = rgb(255, 190, 120)
	l.Range = 22
	l.Brightness = 1.2
	l.Parent = lamp
	return m, shore
end

-- (v5) rebuilds only the three waterfalls
function D.falls()
	local root = D.folder("Lake", D.folder("Landmarks"))
	local info = {}
	for _, c in root:GetChildren() do
		if c.Name:match("^Waterfall") then
			c:Destroy()
		end
	end
	for i, x in { -300, -110, 200 } do
		local _, lipY, lipZ, shoreZ = waterfall(root, i, x)
		table.insert(info, ("fall %d x=%d lip y=%.0f z=%.0f shore z=%.0f"):format(i, x, lipY, lipZ, shoreZ))
	end
	return table.concat(info, "\n")
end

function D.lake()
	local root = D.landmarks("Lake")
	local info = {}
	for i, x in { -300, -110, 200 } do
		local _, lipY, lipZ, shoreZ = waterfall(root, i, x)
		table.insert(info, ("fall %d x=%d lip y=%.0f z=%.0f shore z=%.0f"):format(i, x, lipY, lipZ, shoreZ))
	end
	local _, shore = pier(root)
	table.insert(info, ("pier shore %d,%d"):format(shore.X, shore.Z))
	-- palms, bushes, reeds and shore rocks
	local marks = D.folder("LakeMarks", root)
	local oasis = map:FindFirstChild("Oasis")
	local reeds = {}
	local shoreRocks = {}
	if oasis then
		for _, c in oasis:GetChildren() do
			if c.Name:match("^Reeds") then
				table.insert(reeds, c)
			elseif c.Name:match("^ShoreRock") then
				table.insert(shoreRocks, c)
			end
		end
	end
	local decor = D.folder("Shore", root)
	local palms, bushes, nreeds, nrocks = 0, 0, 0, 0
	local I = T.ISLAND
	-- round the lake: walk the shore line at many angles from the lake's middle
	for step = 0, 359, 2 do
		local a = math.rad(step + rand(-0.8, 0.8))
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local c = Vector3.new(10, 0, 20)
		local s = 0
		while T.lakeDist(c.X + dir.X * s, c.Z + dir.Z * s) < 1 and s < 600 do
			s += 2
		end
		local edge = c + dir * s
		-- reeds in the shallows
		if #reeds > 0 and rng:NextNumber() < 0.35 then
			local p = edge - dir * rand(1, 5)
			local r = pick(reeds):Clone()
			nreeds += 1
			r.Name = "Reeds" .. nreeds
			r:PivotTo(CFrame.new(p.X, WATER - 0.4, p.Z) * CFrame.Angles(0, rand(0, 6.28), 0))
			r.Parent = decor
		end
		if #shoreRocks > 0 and rng:NextNumber() < 0.3 then
			local p = edge + dir * rand(-2, 4)
			local r = pick(shoreRocks):Clone()
			nrocks += 1
			r.Name = "ShoreRock" .. nrocks
			r:PivotTo(CFrame.new(p.X, ground(p.X, p.Z, true) + 0.2, p.Z) * CFrame.Angles(0, rand(0, 6.28), 0))
			r:ScaleTo(rand(0.8, 1.8))
			r.Parent = decor
		end
		-- palms and bushes on the bank, in clumps as in the reference
		if math.noise(step / 25, 3.3, 9) > -0.25 then
			for _ = 1, rng:NextInteger(0, 2) do
				local p = edge + dir * rand(6, 34) + Vector3.new(rand(-5, 5), 0, rand(-5, 5))
				local ok, y = D.open(p.X, p.Z, 0.8)
				if ok and y > WATER + 0.6 then
					if rng:NextNumber() < 0.6 then
						palms += 1
						D.mark(marks, "LakePalm" .. palms, "PalmTree", p.X, p.Z, rand(0.8, 1.45), y)
					else
						bushes += 1
						D.mark(marks, "LakeBush" .. bushes, "OasisBush", p.X, p.Z, rand(0.9, 1.6), y)
					end
				end
			end
		end
	end
	-- the hub island: palms round its rim (the middle stays open for the tent, spawn and board, and the bridge end is
	-- kept clear by reserve), and a full grove on the palm islet
	for index, isl in T.ISLANDS do
	for _ = 1, (if index == 1 then 80 else 30) do
		local a = rand(0, 6.28)
		local d = if index == 1 then rand(0.6, 0.97) else math.sqrt(rng:NextNumber()) * 0.95
		local x, z = isl.x + math.cos(a) * isl.rx * d, isl.z + math.sin(a) * isl.rz * d
		local ok, y = D.open(x, z, 0.8)
		if ok and y > WATER + 0.8 then
			if rng:NextNumber() < 0.55 then
				palms += 1
				D.mark(marks, "LakePalm" .. palms, "PalmTree", x, z, rand(0.85, 1.5), y)
			else
				bushes += 1
				D.mark(marks, "LakeBush" .. bushes, "OasisBush", x, z, rand(0.9, 1.7), y)
			end
			D.reserve(x, z, 4)
		end
	end
	end
	D.islandRocks()
	table.insert(info, ("palms %d bushes %d reeds %d shore rocks %d"):format(palms, bushes, nreeds, nrocks))
	return table.concat(info, "\n")
end

-- rock shelves round the hub island's edge (terrain hoodoos), so it reads as rock and sand rather than a platform
function D.islandRocks()
	local I = T.ISLAND
	local edge = nil
	for k = 1, 22 do
		local a = (k + rand(-0.35, 0.35)) / 22 * math.pi * 2
		local off = math.abs((a - T.BRIDGE.dir + math.pi) % (2 * math.pi) - math.pi)
		if off > math.rad(30) then
			local d = rand(0.92, 1.12)
			D.rocks(edge, "IslandRock" .. k, I.x + math.cos(a) * I.rx * d, I.z + math.sin(a) * I.rz * d, rand(6, 11), rand(5, 11), rng:NextInteger(2, 4))
		end
	end
end

-- ---------- red rock dressing: blocky layered stones round every massif's foot and on its top ----------
function D.rockDressing()
	local root = D.landmarks("Rocks")
	local clusters = 0
	for _, m in T.MASSIFS do
		local a = math.rad(m.rot or 0)
		local perimeter = math.pi * (m.rx + m.rz)
		local P = math.clamp(math.floor(perimeter / 26), 6, 40)
		for k = 1, P do
			local t = (k + rand(-0.3, 0.3)) / P * math.pi * 2
			local d = rand(0.86, 1.02)
			local lx, lz = math.cos(t) * m.rx * d, math.sin(t) * m.rz * d
			local x = m.x + lx * math.cos(a) + lz * math.sin(a)
			local z = m.z - lx * math.sin(a) + lz * math.cos(a)
			if T.lakeDist(x, z) > 0.98 then
				D.rocks(root, m.id .. "Foot" .. k, x, z, rand(7, 13), math.min(m.h * 0.55, 30), rng:NextInteger(2, 3))
				clusters += 1
			end
		end
		for k = 1, math.clamp(math.floor(m.rx * m.rz / 2600), 1, 14) do
			local t, d = rand(0, 6.28), math.sqrt(rng:NextNumber()) * 0.6
			local lx, lz = math.cos(t) * m.rx * d, math.sin(t) * m.rz * d
			local x = m.x + lx * math.cos(a) + lz * math.sin(a)
			local z = m.z - lx * math.sin(a) + lz * math.cos(a)
			if not (m.id == "Canyon" and ((x - T.PIT.x) / T.PIT.rx) ^ 2 + ((z - T.PIT.z) / T.PIT.rz) ^ 2 < 1.9) then
				D.rocks(root, m.id .. "Top" .. k, x, z, rand(10, 18), math.min(m.h * 0.4, 22), rng:NextInteger(2, 4))
				clusters += 1
			end
		end
		task.wait()
	end
	local n = #root:GetDescendants()
	return ("rocks: %d clusters, %d instances"):format(clusters, n)
end

-- ---------- the hub (v4): spawn, tent, leaderboard, villager and refill on the central island; camel at the landing ----------
local BD = Vector3.new(math.cos(T.BRIDGE.dir), 0, math.sin(T.BRIDGE.dir)) -- along the bridge, island -> landing
local BP = Vector3.new(-BD.Z, 0, BD.X) -- across it
local IC = Vector3.new(T.ISLAND.x, 0, T.ISLAND.z)
D.HUB, D.BD, D.BP = IC, BD, BP
local function bottomOf(object)
	local low = math.huge
	for _, p in (if object:IsA("BasePart") then { object } else object:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local s = p.Size / 2
			local cf = p.CFrame
			local ext = math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z
			low = math.min(low, cf.Position.Y - ext)
		end
	end
	-- (2026-12-05) all parts invisible (a hidden spring before it is found): measure them anyway. Returning math.huge
	-- here sent the five area springs to -inf (parked at y = -1,000,000, where nobody could find them).
	if low == math.huge then
		for _, p in (if object:IsA("BasePart") then { object } else object:GetDescendants()) do
			if p:IsA("BasePart") then
				local s = p.Size / 2
				local cf = p.CFrame
				local ext = math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z
				low = math.min(low, cf.Position.Y - ext)
			end
		end
	end
	if low == math.huge then
		return ground(object:GetPivot().X, object:GetPivot().Z) -- nothing to measure: leave its height alone
	end
	return low
end
-- moves an object (keeping its turn) so it stands at (x, z) with its bottom `sink` studs into the ground
function D.place(object, x, z, sink)
	local pivot = object:GetPivot()
	local gy = ground(x, z)
	local shift = Vector3.new(x, 0, z) - Vector3.new(pivot.X, 0, pivot.Z)
	object:PivotTo(pivot + shift)
	local low = bottomOf(object)
	object:PivotTo(object:GetPivot() + Vector3.new(0, gy - (sink or 0) - low, 0))
	return gy
end
-- the tent faces the bridge with the spawn just in front of its entrance; the leaderboard stands beside the bridge's
-- island end facing the people coming over it; the villager by the tent; the refill spot in the shallows on the far side
function D.hub()
	local out = {}
	local face = CFrame.lookAt(Vector3.zero, BD).Rotation -- the spawn looks out towards the bridge
	local tentFace = CFrame.lookAt(Vector3.zero, -BD).Rotation -- the tent's counter side is its +Z: towards the bridge
	local tentAt = IC - BD * 22
	local function put(p, what)
		table.insert(out, ("%s (%.0f, %.0f, %.0f)"):format(what, p.X, p.Y, p.Z))
	end
	local spawn = workspace:FindFirstChild("SpawnLocation")
	if spawn then
		local p = IC - BD * 3
		local gy = ground(p.X, p.Z)
		spawn.CFrame = CFrame.new(p.X, gy + spawn.Size.Y / 2 + 0.05, p.Z) * face
		put(spawn.Position, "spawn")
	end
	local market = map:FindFirstChild("Market")
	local tent = market and market:FindFirstChild("GP_MedievalMarketTent")
	if tent then
		local gy = ground(tentAt.X, tentAt.Z)
		tent.CFrame = CFrame.new(tentAt.X, gy + tent.Size.Y / 2, tentAt.Z) * tentFace
		put(tent.Position, "tent")
	end
	local villager = market and market:FindFirstChild("DesertVillager")
	if villager and tent then
		-- behind the counter, as ModelBuilders.DesertVillager.place stands him
		villager:PivotTo(tent.CFrame * CFrame.new(-8.3, -0.15, 1.6) * CFrame.Angles(0, math.pi, 0))
		put(villager:GetPivot().Position, "villager")
	end
	-- where the leaderboard script builds the board (its front faces along the spot's LookVector)
	local spot = map:FindFirstChild("LeaderboardSpot")
		or part({ Name = "LeaderboardSpot", Size = Vector3.new(2, 1, 2), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false }, map)
	local lp = IC + BD * 64 + BP * 32
	local ly = ground(lp.X, lp.Z)
	spot.CFrame = CFrame.lookAt(Vector3.new(lp.X, ly + 0.5, lp.Z), Vector3.new(lp.X, ly + 0.5, lp.Z) + (BD - BP * 0.7).Unit)
	put(spot.Position, "leaderboard")
	local gameplay = workspace:FindFirstChild("Gameplay")
	local source = gameplay and gameplay:FindFirstChild("PondWaterSource", true)
	if source then
		local s = 50
		while s < 300 and ground(IC.X - BP.X * s, IC.Z - BP.Z * s) > WATER - 1.5 do
			s += 2
		end
		local p = IC - BP * (s + 4)
		source.CFrame = CFrame.new(p.X, WATER + 1, p.Z) * source.CFrame.Rotation
		put(source.Position, "refill")
	end
	D.reserve(IC.X, IC.Z, 50)
	D.reserve(tentAt.X, tentAt.Z, 26)
	D.reserve(lp.X, lp.Z, 14)
	return table.concat(out, "\n")
end

-- ---------- the stone bridge (v4): island -> landing, 32 studs wide, on piers with stepped (corbelled) arches ----------
local SANDSTONE = { rgb(189, 137, 97), rgb(199, 161, 126), rgb(210, 164, 124), rgb(178, 128, 90) } -- BD8961 C7A17E D2A47C
local WET = rgb(96, 67, 51) -- 604333
function D.bridge()
	local root = D.landmarks("Bridge")
	local m = model("StoneBridge", root)
	local W = T.BRIDGE.width
	local a = IC + BD * 64 -- on the island's flat top, so the deck meets level ground
	local s = 80
	-- off the island, then across the water to the far shore
	while s < 500 and ground(IC.X + BD.X * s, IC.Z + BD.Z * s) > WATER - 0.5 do
		s += 2
	end
	while s < 500 and ground(IC.X + BD.X * s, IC.Z + BD.Z * s) < WATER + 0.6 do
		s += 2
	end
	local b = IC + BD * (s + 24)
	local len = (b - a).Magnitude
	local DECK = WATER + 8
	local ya, yb = ground(a.X, a.Z), ground(b.X, b.Z)
	local function deckY(t)
		local y = DECK
		if t < 22 then
			y = ya + (DECK - ya) * T.smooth(0, 22, t)
		elseif t > len - 30 then
			y = yb + (DECK - yb) * T.smooth(len, len - 30, t)
		end
		return y
	end
	local function at(t, y)
		local p = a + BD * t
		return Vector3.new(p.X, y or deckY(t), p.Z)
	end
	local function stone(props)
		props.Material = props.Material or M.Sandstone
		props.Color = props.Color or pick(SANDSTONE)
		return part(props, m)
	end
	-- the deck: 8-stud segments following the ramps, four paving strips each, parapets with breaks, a string course
	local SEG = 8
	local n = math.ceil(len / SEG)
	for i = 0, n - 1 do
		local t0, t1 = i * SEG, math.min(len, (i + 1) * SEG)
		local p0, p1 = at(t0), at(t1)
		local L = (p1 - p0).Magnitude
		local cf = CFrame.lookAt((p0 + p1) / 2, p1)
		for k = 0, 3 do
			stone({ Name = "Paving", Size = Vector3.new(7.04, 2, L + 0.04), CFrame = cf * CFrame.new(-10.5 + k * 7, -1 + rand(0, 0.06), 0) })
		end
		local ends = i == 0 or i == n - 1
		for _, side in { -1, 1 } do
			local x = side * (W / 2 - 1)
			local r = rng:NextNumber()
			if ends or r > 0.07 then
				local h = if not ends and r < 0.2 then rand(1.2, 2.2) else 3.2
				stone({ Name = "Parapet", Size = Vector3.new(2, h, L + 0.02), CFrame = cf * CFrame.new(x, h / 2, 0) })
				if h > 3 then
					stone({ Name = "Coping", Size = Vector3.new(2.6, 0.6, L - 0.2), CFrame = cf * CFrame.new(x, h + 0.3, 0) * CFrame.Angles(0, 0, rand(-0.02, 0.02)), Color = SANDSTONE[3] })
				end
			else
				-- a fallen stretch: its blocks lie on the deck's edge and in the water below
				for _ = 1, 2 do
					local fx = side * (W / 2 - rand(2, 4))
					stone({ Name = "Rubble", Size = Vector3.new(rand(1.4, 2.4), rand(1, 1.8), rand(1.6, 3)), CFrame = cf * CFrame.new(fx, 0.6, rand(-2, 2)) * CFrame.Angles(rand(-0.3, 0.3), rand(0, 3), rand(-0.3, 0.3)), CanCollide = false })
				end
				local below = (cf * CFrame.new(side * (W / 2 + 3), 0, 0)).Position
				stone({ Name = "FallenBlock", Size = Vector3.new(2.4, 2, 3.4), CFrame = CFrame.new(below.X, ground(below.X, below.Z) + 0.6, below.Z) * CFrame.Angles(rand(-0.4, 0.4), rand(0, 3), rand(-0.4, 0.4)), Color = WET, Material = M.Slate, CanCollide = false })
			end
			stone({ Name = "StringCourse", Size = Vector3.new(1.2, 1.2, L + 0.02), CFrame = cf * CFrame.new(side * (W / 2 - 0.3), -2.4, 0), Color = SANDSTONE[4] })
		end
	end
	-- piers every 24 studs where there is water under the deck, with cutwaters and corbelled arch steps
	local piers = 0
	for t = 24, len - 12, 24 do
		local p = at(t)
		local bed = ground(p.X, p.Z)
		if bed < WATER + 1 then
			piers += 1
			local top = p.Y - 2
			local base = bed - 2
			local wetTop = WATER + 1.2
			local function block(name, y0, y1, len2, color, material)
				stone({ Name = name, Size = Vector3.new(W - 2, y1 - y0, len2), CFrame = CFrame.lookAt(Vector3.new(p.X, (y0 + y1) / 2, p.Z), Vector3.new(p.X, (y0 + y1) / 2, p.Z) + BD), Color = color, Material = material })
			end
			block("PierWet", base, wetTop, 6, WET, M.Slate)
			block("Pier", wetTop, top - 2.6, 6)
			block("Corbel", top - 2.6, top - 1.3, 12, SANDSTONE[4])
			block("Corbel", top - 1.3, top, 19)
			for _, side in { -1, 1 } do
				local c = Vector3.new(p.X, 0, p.Z) + BP * side * (W / 2 + 1.5)
				local w = Instance.new("WedgePart")
				w.Name = "Cutwater"
				w.Anchored = true
				w.Size = Vector3.new(6, wetTop + 2 - base, 3)
				w.CFrame = CFrame.lookAt(Vector3.new(c.X, (base + wetTop + 2) / 2, c.Z), Vector3.new(c.X, (base + wetTop + 2) / 2, c.Z) + BP * side)
				w.Material = M.Slate
				w.Color = WET
				w.Parent = m
			end
		end
	end
	-- abutments sunk into the island and the landing, with boulders round their feet
	for _, t in { 6, len - 8 } do
		local p = at(t)
		local gy = ground(p.X, p.Z)
		stone({ Name = "Abutment", Size = Vector3.new(W + 2, p.Y - 2 - (gy - 4), 14), CFrame = CFrame.lookAt(Vector3.new(p.X, (p.Y - 2 + gy - 4) / 2, p.Z), Vector3.new(p.X, (p.Y - 2 + gy - 4) / 2, p.Z) + BD), Color = SANDSTONE[4] })
		for _, side in { -1, 1 } do
			local q = Vector3.new(p.X, 0, p.Z) + BP * side * (W / 2 + 9)
			D.rocks(root, "BridgeFoot", q.X, q.Z, 5, 5, 3)
		end
	end
	-- bronze braziers flanking both ends
	for _, t in { 3, len - 3 } do
		for _, side in { -1, 1 } do
			local p = at(t) + BP * side * (W / 2 + 2)
			local gy = math.min(ground(p.X, p.Z), p.Y)
			local postH = p.Y + 3.5 - gy
			stone({ Name = "BrazierPost", Size = Vector3.new(2.8, postH, 2.8), CFrame = CFrame.new(p.X, gy + postH / 2 - 0.5, p.Z), Color = SANDSTONE[2] })
			local bowl = part({ Name = "Brazier", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 3.6, 3.6), CFrame = CFrame.new(p.X, gy + postH + 0.1, p.Z) * CFrame.Angles(0, 0, math.pi / 2), Material = M.Metal, Color = rgb(140, 98, 52) }, m)
			local fire = Instance.new("Fire")
			fire.Size = 3
			fire.Heat = 6
			fire.Color = rgb(255, 150, 60)
			fire.SecondaryColor = rgb(255, 210, 120)
			fire.Parent = bowl
			local l = Instance.new("PointLight")
			l.Color = rgb(255, 170, 90)
			l.Range = 22
			l.Brightness = 1.1
			l.Parent = bowl
		end
	end
	-- sand blown onto the deck at both ends
	for _, t in { 4, 10, len - 5, len - 12 } do
		local p0 = at(t)
		local cf = CFrame.lookAt(p0, at(t + 1))
		for _, side in { -1, 1 } do
			if rng:NextNumber() < 0.75 then
				local w = Instance.new("WedgePart")
				w.Name = "SandDrift"
				w.Anchored = true
				w.CanCollide = false
				w.Size = Vector3.new(rand(4, 7), rand(0.5, 1), rand(5, 9))
				w.CFrame = cf * CFrame.new(side * (W / 2 - 2 - w.Size.X / 2), w.Size.Y / 2, 0) * CFrame.Angles(0, if side > 0 then -math.pi / 2 else math.pi / 2, 0)
				w.Material = M.Sand
				w.Color = rgb(217, 166, 111)
				w.Parent = m
			end
		end
	end
	for t = 0, len, 10 do
		local p = at(t)
		D.reserve(p.X, p.Z, W / 2 + 8)
	end
	D.reserve(b.X, b.Z, 34)
	D.LANDING = b
	local camel = b + BD * 16 + BP * 26
	return ("bridge %.0f studs, %d segments, %d piers, %d parts; island end (%.0f,%.0f,%.0f) landing (%.0f,%.0f,%.0f); camel spot (%.0f, %.0f)"):format(
		len, n, piers, #m:GetChildren(), a.X, ya, a.Z, b.X, yb, b.Z, camel.X, camel.Z)
end

-- the nearest open spot to (x, z), searching outwards
function D.openNear(x, z, steep)
	for r = 0, 120, 6 do
		for k = 0, math.max(0, math.floor(r / 3)) do
			local a = k / math.max(1, math.floor(r / 3) + 1) * math.pi * 2
			local px, pz = x + math.cos(a) * r, z + math.sin(a) * r
			local ok = D.open(px, pz, steep)
			if ok then
				return px, pz
			end
		end
	end
	return x, z
end

-- each area's hidden spring, cairn and landmark, moved to its new spot
D.AREA_SPOTS = {
	PondBasin = { spring = Vector2.new(-235, 135), landmark = Vector2.new(420, 300) },
	LavenderDunes = { spring = Vector2.new(-430, -630), landmark = Vector2.new(-470, -500) },
	BirchHollow = { spring = Vector2.new(875, -545), landmark = Vector2.new(860, -150) },
	PineRidge = { spring = Vector2.new(-515, 320), landmark = Vector2.new(-870, 420) },
	SunflowerMeadow = { spring = Vector2.new(225, 495), landmark = Vector2.new(110, 420) },
}
function D.areas()
	local out = {}
	local areas = map:FindFirstChild("Areas")
	for id, spot in D.AREA_SPOTS do
		local folder = areas and areas:FindFirstChild(id)
		if folder then
			local sx, sz = D.openNear(spot.spring.X, spot.spring.Y, 0.9)
			local lx, lz = D.openNear(spot.landmark.X, spot.landmark.Y, 0.85)
			local spring = folder:FindFirstChild("HiddenSpring")
			local cairn = folder:FindFirstChild("Cairn")
			local landmark = folder:FindFirstChild("Landmark")
			if spring then
				D.place(spring, sx, sz, 1)
			end
			if cairn then
				D.place(cairn, sx + 11, sz + 3, 0.3)
			end
			if landmark then
				D.place(landmark, lx, lz, 0.6)
			end
			D.reserve(sx, sz, 18)
			D.reserve(lx, lz, 26)
			table.insert(out, ("%s spring %d,%d landmark %d,%d"):format(id, sx, sz, lx, lz))
		end
	end
	return table.concat(out, "\n")
end

-- reserve what already stands, so the scatter keeps clear of it
function D.reserveBuilt()
	local root = map:FindFirstChild("Landmarks")
	if root then
		for _, group in root:GetChildren() do
			if group.Name ~= "Rocks" then
				for _, m in group:GetChildren() do
					if m:IsA("Model") then
						local children = if m.Name == "Colonnade" or m.Name == "District" or m.Name == "RoundPlaza" then m:GetChildren() else { m }
						for _, piece in children do
							if piece:IsA("Model") or piece:IsA("BasePart") then
								local cf, size
								if piece:IsA("Model") then
									cf, size = piece:GetBoundingBox()
								else
									cf, size = piece.CFrame, piece.Size
								end
								-- a long piece (a row of columns, a street) is reserved as a chain of small circles
								local long, short = math.max(size.X, size.Z), math.min(size.X, size.Z)
								local axis = if size.X >= size.Z then cf.RightVector else cf.LookVector
								local r = short / 2 + 6
								local steps = math.max(0, math.floor((long - short) / (r * 1.5)))
								for s = 0, steps do
									local t = if steps == 0 then 0 else (s / steps - 0.5) * (long - short)
									D.reserve(cf.X + axis.X * t, cf.Z + axis.Z * t, r)
								end
							end
						end
					end
				end
			end
		end
	end
	D.reserve(D.HUB.X, D.HUB.Z, 75)
	D.reserve(-700, -790, 160)
end

-- ---------- the scatter: desert palms (to be watered), cacti, dry shrubs and rocks over the open dunes ----------
function D.scatter()
	D.reserveBuilt()
	local oasis = D.folder("Oasis")
	local marks = D.folder("Marks", oasis)
	local out = {}
	-- the old pond's marks and decor are gone with the pond
	for _, c in marks:GetChildren() do
		if c.Name:match("^Palm%d+$") or c.Name:match("^Bush%d+$") then
			c:Destroy()
		end
	end
	local reeds, shoreRocks, shrubs, rocks = {}, {}, {}, {}
	for _, c in oasis:GetChildren() do
		if c.Name:match("^Reeds") then
			table.insert(reeds, c)
		elseif c.Name:match("^ShoreRock") then
			table.insert(shoreRocks, c)
		elseif c.Name:match("^DryShrub") then
			table.insert(shrubs, c)
		elseif c.Name:match("^DesertRock") then
			table.insert(rocks, c)
		end
	end
	for _, c in reeds do
		c:Destroy()
	end
	for _, c in shoreRocks do
		c:Destroy()
	end
	local function randomOpen(steep, minLake)
		for _ = 1, 200 do
			local x, z = rand(T.X0 + 120, T.X1 - 120), rand(T.Z0 + 120, T.Z1 - 120)
			if T.lakeDist(x, z) > (minLake or 1.5) then
				local ok, y = D.open(x, z, steep)
				if ok then
					return x, z, y
				end
			end
		end
	end
	-- desert palms in clumps by the ruins and rocks (Palm<n>: Waterable trees that start dry)
	local clumps = {
		{ -860, -640 }, { -560, -880 }, { -540, -700 }, { -860, -940 }, { -700, -610 }, { -940, -800 },
		{ 380, -720 }, { 760, -820 }, { 870, -330 }, { 610, -180 }, { 420, -360 }, { 800, -660 },
		{ -960, -60 }, { -640, -120 }, { -560, 160 }, { -760, 330 }, { -1000, 240 }, { -420, 330 },
		{ 420, 520 }, { 760, 820 }, { 330, 760 }, { 900, 470 },
		{ -70, -820 }, { 640, -1010 }, { 60, 520 }, { -300, 520 }, { -200, -560 }, { 300, -520 },
	}
	local palms = 0
	for _, c in clumps do
		for _ = 1, rng:NextInteger(1, 3) do
			local x, z = D.openNear(c[1] + rand(-14, 14), c[2] + rand(-14, 14), 0.86)
			local ok, y = D.open(x, z, 0.86)
			if ok then
				palms += 1
				D.mark(marks, "Palm" .. palms, "PalmTree", x, z, rand(0.8, 1.35), y)
				D.reserve(x, z, 5)
			end
		end
	end
	table.insert(out, "desert palms " .. palms)
	-- cacti: the existing marks move to open sand away from the lake
	local cacti = 0
	for _, c in marks:GetChildren() do
		if c.Name:match("Cactus") then
			local x, z, y = randomOpen(0.88, 1.8)
			if x then
				c.CFrame = CFrame.new(x, y + c.Size.Y / 2, z) * CFrame.Angles(0, rand(0, 6.28), 0)
				cacti += 1
			end
		end
	end
	table.insert(out, "cacti moved " .. cacti)
	-- dry shrubs (Waterable plants) and desert rocks: the old ones move, and copies fill out the dunes
	local function spread(list, prefix, total, sink)
		if #list == 0 then
			return 0
		end
		local protos = table.clone(list)
		for i = #list + 1, total do
			local c = pick(protos):Clone()
			c.Name = prefix .. i
			c.Parent = oasis
			table.insert(list, c)
		end
		local placed = 0
		for _, c in list do
			local x, z = randomOpen(0.85, 1.3)
			if x then
				c:PivotTo(CFrame.new(c:GetPivot().Position) * CFrame.Angles(0, rand(0, 6.28), 0))
				D.place(c, x, z, sink)
				placed += 1
			end
		end
		return placed
	end
	table.insert(out, "dry shrubs " .. spread(shrubs, "DryShrub", 30, 0.3))
	table.insert(out, "desert rocks " .. spread(rocks, "DesertRock", 45, 0.8))
	return table.concat(out, "\n")
end

-- ---------- v5: life on the oasis: glints on the open water, ripples lapping every shore, lily pads, more reeds ----------
local function clearOfPaths(x, z)
	-- keep the bridge and the pier clear
	local rel = Vector3.new(x - IC.X, 0, z - IC.Z)
	if math.abs(rel:Dot(BP)) < 28 and rel:Dot(BD) > 40 and rel:Dot(BD) < 360 then
		return false
	end
	return not (x < -150 and x > -300 and math.abs(z + 40) < 24)
end
function D.shoreLife()
	local root = D.landmarks("OasisLife")
	local out = {}
	local function emitterOn(parent, props)
		local e = Instance.new("ParticleEmitter")
		for k, v in props do
			e[k] = v
		end
		e.Parent = parent
		return e
	end
	-- glints: 48-stud boxes over open water only, each sparkling from its top face
	local glints = 0
	for gx = -400, 400, 48 do
		for gz = -240, 300, 48 do
			local water = true
			for _, c in { { 0, 0 }, { 20, 20 }, { -20, 20 }, { 20, -20 }, { -20, -20 } } do
				local _, m = ground(gx + c[1], gz + c[2], true)
				if m ~= M.Water then
					water = false
				end
			end
			if water then
				glints += 1
				local p = part({ Name = "Glints", Size = Vector3.new(48, 0.2, 48), CFrame = CFrame.new(gx, WATER + 0.3, gz), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false }, root)
				emitterOn(p, {
					Name = "Glint", Texture = TEX.Sparkle, Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
					EmissionDirection = Enum.NormalId.Top, Rate = 2.2, Lifetime = NumberRange.new(0.35, 0.8), Speed = NumberRange.new(0.1),
					Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 1.6), NumberSequenceKeypoint.new(1, 0) }),
					LightEmission = 1, LightInfluence = 0.2, Color = ColorSequence.new(rgb(255, 250, 225)), Rotation = NumberRange.new(0, 360),
				})
			end
		end
	end
	-- ripples lapping the shore: the owner's splash ring, lying flat, at the water's edge all round (lake, island, islet)
	local anchor = part({ Name = "RippleAnchor", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(IC.X, WATER, IC.Z), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false }, root)
	local ripples = 0
	local function ripple(p)
		ripples += 1
		local a = Instance.new("Attachment")
		a.Parent = anchor
		a.WorldCFrame = CFrame.new(p.X, WATER + 0.15, p.Z)
		emitterOn(a, {
			Name = "Ripple", Texture = TEX.Ring, Rate = 0.45, Lifetime = NumberRange.new(2.4, 3.6), Speed = NumberRange.new(0.01),
			Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 13) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) }),
			Rotation = NumberRange.new(0, 360), Color = ColorSequence.new(rgb(225, 248, 245)), LightEmission = 0.15,
		})
	end
	local function ringAround(cx, cz, inside, outside, step)
		-- walk out from (cx, cz) to where the water's edge is, at every `step` degrees
		for deg = 0, 359, step do
			local d = Vector3.new(math.cos(math.rad(deg)), 0, math.sin(math.rad(deg)))
			local lastWater
			for s = inside, outside, 2 do
				local _, m = ground(cx + d.X * s, cz + d.Z * s, true)
				if m == M.Water then
					lastWater = s
				elseif lastWater then
					break
				end
			end
			if lastWater then
				local p = Vector3.new(cx + d.X * (lastWater - 2), 0, cz + d.Z * (lastWater - 2))
				if clearOfPaths(p.X, p.Z) then
					ripple(p)
				end
			end
		end
	end
	ringAround(IC.X, IC.Z, 120, 600, 5) -- the outer shore, seen from the island
	-- the island's and the islet's own shores: walk inwards from the water
	for index, isl in T.ISLANDS do
		for deg = 0, 359, if index == 1 then 8 else 20 do
			local d = Vector3.new(math.cos(math.rad(deg)), 0, math.sin(math.rad(deg)))
			local far = math.max(isl.rx, isl.rz) * 1.5
			for s = far, 0, -2 do
				local x, z = isl.x + d.X * s, isl.z + d.Z * s
				local _, m = ground(x, z, true)
				if m ~= M.Water then
					local p = Vector3.new(isl.x + d.X * (s + 3), 0, isl.z + d.Z * (s + 3))
					if clearOfPaths(p.X, p.Z) then
						ripple(p)
					end
					break
				end
			end
		end
	end
	-- lily pads in calm, shallow water near the shores (1-3 studs deep), in small rafts
	local pads, rafts = 0, 0
	local tries = 0
	while rafts < 26 and tries < 4000 do
		tries += 1
		local x, z = rand(-390, 400), rand(-230, 290)
		local top, m = ground(x, z, true)
		local bed = ground(x, z, false)
		if m == M.Water and top - bed > 1 and top - bed < 3.2 and clearOfPaths(x, z) then
			rafts += 1
			local raft = model("LilyPads", root)
			for _ = 1, rng:NextInteger(3, 7) do
				local px, pz = x + rand(-6, 6), z + rand(-6, 6)
				local d = rand(2.2, 4.2)
				pads += 1
				part({ Name = "Pad", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, d, d), CFrame = CFrame.new(px, WATER + 0.06, pz) * CFrame.Angles(0, rand(0, 6.28), math.pi / 2), Material = M.SmoothPlastic, Color = pick({ rgb(74, 122, 54), rgb(92, 140, 62), rgb(66, 110, 50) }), CanCollide = false, CanQuery = false }, raft)
				if rng:NextNumber() < 0.3 then
					part({ Name = "Flower", Shape = Enum.PartType.Ball, Size = Vector3.new(0.9, 0.7, 0.9), CFrame = CFrame.new(px + rand(-0.4, 0.4), WATER + 0.35, pz + rand(-0.4, 0.4)), Material = M.SmoothPlastic, Color = pick({ rgb(255, 196, 210), rgb(255, 250, 238), rgb(255, 214, 120) }), CanCollide = false, CanQuery = false }, raft)
				end
			end
		end
	end
	-- more reeds, in clumps along the green shore band
	local shore = map.Landmarks.Lake:FindFirstChild("Shore")
	local protos = {}
	if shore then
		for _, c in shore:GetChildren() do
			if c.Name:match("^Reeds") and #protos < 4 then
				table.insert(protos, c)
			end
		end
	end
	local reeds = 0
	if #protos > 0 then
		for deg = 0, 359, 4 do
			if math.noise(deg / 30, 2.2, 61) > -0.2 then
				local d = Vector3.new(math.cos(math.rad(deg)), 0, math.sin(math.rad(deg)))
				local lastWater
				for s = 120, 600, 2 do
					local _, m = ground(IC.X + d.X * s, IC.Z + d.Z * s, true)
					if m == M.Water then
						lastWater = s
					elseif lastWater then
						break
					end
				end
				if lastWater then
					for _ = 1, rng:NextInteger(1, 3) do
						local s = lastWater - rand(0, 6)
						local p = Vector3.new(IC.X + d.X * s + rand(-3, 3), 0, IC.Z + d.Z * s + rand(-3, 3))
						if clearOfPaths(p.X, p.Z) then
							reeds += 1
							local r = pick(protos):Clone()
							r.Name = "Reeds"
							r:PivotTo(CFrame.new(p.X, WATER - 0.4, p.Z) * CFrame.Angles(0, rand(0, 6.28), 0))
							r:ScaleTo(rand(0.9, 1.4))
							r.Parent = root
						end
					end
				end
			end
		end
	end
	table.insert(out, ("glint fields %d, shore ripples %d, lily pads %d in %d rafts, reeds %d"):format(glints, ripples, pads, rafts, reeds))
	return table.concat(out, "\n")
end

-- ---------- v5.3: refill anywhere along the oasis: one WaterSource with a RefillPoint all round every shore ----------
-- (Water.Sources gives each RefillPoint its own prompt; the client shows only the nearest)
function D.oasisRefill()
	local gameplay = workspace:FindFirstChild("Gameplay")
	local old = gameplay:FindFirstChild("OasisWater", true)
	if old then
		old:Destroy()
	end
	local src = part({ Name = "OasisWater", Size = Vector3.new(2, 1, 2), CFrame = CFrame.new(IC.X, WATER - 3, IC.Z), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false }, gameplay:FindFirstChild("WaterSources") or gameplay) -- (streaming) the persistent holder
	src:SetAttribute("SourceName", "Oasis")
	src:SetAttribute("RefillDistance", 16)
	local n = 0
	local function point(p)
		n += 1
		local a = Instance.new("Attachment")
		a.Name = "RefillPoint"
		a.Parent = src
		a.WorldPosition = Vector3.new(p.X, WATER + 1.5, p.Z)
	end
	-- the outer shore, walked from the island at every 2.5 degrees (about every 12 studs of shore)
	for deg = 0, 359.9, 2.5 do
		local d = Vector3.new(math.cos(math.rad(deg)), 0, math.sin(math.rad(deg)))
		local lastWater
		for s = 100, 640, 2 do
			local _, m = ground(IC.X + d.X * s, IC.Z + d.Z * s, true)
			if m == M.Water then
				lastWater = s
			elseif lastWater then
				break
			end
		end
		if lastWater then
			point(Vector3.new(IC.X + d.X * (lastWater - 1), 0, IC.Z + d.Z * (lastWater - 1)))
		end
	end
	-- the island's and the islet's shores
	for index, isl in T.ISLANDS do
		for deg = 0, 359.9, if index == 1 then 5 else 14 do
			local d = Vector3.new(math.cos(math.rad(deg)), 0, math.sin(math.rad(deg)))
			for s = math.max(isl.rx, isl.rz) * 1.5, 0, -2 do
				local _, m = ground(isl.x + d.X * s, isl.z + d.Z * s, true)
				if m ~= M.Water then
					point(Vector3.new(isl.x + d.X * (s + 2), 0, isl.z + d.Z * (s + 2)))
					break
				end
			end
		end
	end
	game:GetService("CollectionService"):AddTag(src, "WaterSource")
	return ("oasis refill points: %d (reach %d studs each)"):format(n, 16)
end

-- ---------- v5: the dried waterfall canyon's details: overhanging lips, debris, sediment fans, the tier-1 guard ----------
local function rimAt(th, r0, r1)
	-- walks outwards along angle th from r0 to r1 and returns the top edge of the steepest cliff met (position, inward)
	local C = T.CANYON
	local a = math.rad(th)
	local d = Vector3.new(math.cos(a), 0, math.sin(a))
	local ys, best, bestI = {}, 0, nil
	local n = math.floor((r1 - r0) / 2)
	for i = 0, n do
		ys[i] = ground(C.x + d.X * (r0 + i * 2), C.z + d.Z * (r0 + i * 2))
		if i > 0 and ys[i] - ys[i - 1] > best then
			best, bestI = ys[i] - ys[i - 1], i
		end
	end
	if not bestI then
		return nil
	end
	local i = bestI
	while i < n and ys[i + 1] - ys[i] > 0.5 do
		i += 1
	end
	local r = r0 + i * 2
	return Vector3.new(C.x + d.X * r, ys[i], C.z + d.Z * r), -d, r
end
function D.canyonDetail()
	local root = D.landmarks("Canyon")
	local C = T.CANYON
	local out = {}
	local function overhang(th, r0, r1, width)
		local p, inward = rimAt(th, r0, r1)
		if not p then
			return false
		end
		local rot = CFrame.lookAt(Vector3.zero, inward).Rotation -- -Z along inward (over the drop), X along the rim
		terrain:FillBlock(CFrame.new(p + inward * 4 + Vector3.new(0, -1.4, 0)) * rot, Vector3.new(width, 4.4, 12), M.Sandstone)
		terrain:FillBlock(CFrame.new(p - inward * 3 + Vector3.new(0, -10.5, 0)) * rot, Vector3.new(width - 6, 9, 12), M.Air)
		return true, p
	end
	local lips = 0
	-- tier 1's rim: the three spill lips (wide) and more overhangs between
	for _, s in { { 45, 50 }, { -5, 24 }, { 62, 24 }, { 88, 20 }, { 106, 16 }, { -20, 16 } } do -- (none on the stairs, 8..28)
		if overhang(s[1], C.r2 - 40, C.r2 + 40, s[2]) then
			lips += 1
		end
	end
	-- the basin rim (tier 2's inner cliff): the spill lips and a few more (none on the ramp, 78..132)
	for _, s in { { 45, 40 }, { -5, 18 }, { 22, 16 }, { -36, 18 } } do -- (none at the stair gullies, 142 / -55)
		if overhang(s[1], C.rb - 40, C.rb + 40, s[2]) then
			lips += 1
		end
	end
	table.insert(out, "overhanging lips " .. lips)
	-- sediment fans under the future falls, and broken rock along the feet of the cliffs
	local debris = 0
	for _, s in C.spills do
		local a = math.rad(s.th)
		for _, r in (if s.t1only then { C.r2 - 12 } else { C.r2 - 12, C.rb - 12 }) do
			local x, z = C.x + math.cos(a) * r, C.z + math.sin(a) * r
			local gy = ground(x, z)
			terrain:FillBall(Vector3.new(x, gy - 6, z), 10, M.Ground)
			terrain:FillBall(Vector3.new(x - math.cos(a) * 8, gy - 6.5, z - math.sin(a) * 8), 8, M.Ground)
		end
	end
	for th = -70, 135, 11 do
		local onRamp = th > 76 and th < 134
		local nearSpill = false
		for _, s in C.spills do
			if math.abs(T.angDiff(th, s.th)) < 9 then
				nearSpill = true
			end
		end
		local a = math.rad(th + rand(-3, 3))
		local nearStairs = false
		for _, sth in C.cutStairs or {} do
			if math.abs(T.angDiff(th, sth)) < 10 then
				nearStairs = true
			end
		end
		if not onRamp and not nearSpill and not nearStairs then
			local r = C.rb - 10
			debris += D.rocks(nil, "Debris", C.x + math.cos(a) * r, C.z + math.sin(a) * r, 8, 5, 2)
		end
		if th > C.corner[1] + 4 and th < C.corner[2] - 4 and not nearSpill and not (th > 2 and th < 34) then
			local r = C.r2 - 9
			debris += D.rocks(nil, "Debris", C.x + math.cos(a) * r, C.z + math.sin(a) * r, 7, 6, 2)
		end
	end
	table.insert(out, "debris pillars " .. debris)
	-- (v5.1) tier 1 is reachable by the ruined stairs now, so there is no guard wall; the old code is kept but disabled
	do
		table.insert(out, "tier 1 open (stairs); no guard wall")
		return table.concat(out, "\n")
	end
	local guard = D.folder("Tier1Guard", root)
	local function wall(p0, p1)
		local y0, y1 = (ground(p0.X, p0.Z)), (ground(p1.X, p1.Z))
		local low = math.min(y0, y1) - 6
		local high = math.max(y0, y1) + 40
		local mid = Vector3.new((p0.X + p1.X) / 2, (low + high) / 2, (p0.Z + p1.Z) / 2)
		part({ Name = "Guard", Size = Vector3.new(2, high - low, (p1 - p0).Magnitude + 2), CFrame = CFrame.lookAt(mid, Vector3.new(p1.X, mid.Y, p1.Z)), Transparency = 1, CanCollide = true, CanQuery = false, CanTouch = false }, guard)
	end
	local function at(th, r)
		return Vector3.new(C.x + math.cos(math.rad(th)) * r, 0, C.z + math.sin(math.rad(th)) * r)
	end
	local prev
	for th = C.corner[1] + 2, C.corner[2] - 2, 5 do
		local _, r2 = T.canyonRims(th, at(th, C.r2).X, at(th, C.r2).Z)
		local p = at(th, r2 + 14)
		if prev then
			wall(prev, p)
		end
		prev = p
	end
	for _, th in { C.corner[1] + 2, C.corner[2] - 2 } do
		local _, r2 = T.canyonRims(th, at(th, C.r2).X, at(th, C.r2).Z)
		local last = at(th, r2 + 14)
		for r = r2 + 44, 480, 30 do
			local p = at(th, r)
			if p.X > T.X1 - 2 or p.Z > T.Z1 - 2 then
				p = Vector3.new(math.min(p.X, T.X1 - 2), 0, math.min(p.Z, T.Z1 - 2))
				wall(last, p)
				break
			end
			wall(last, p)
			last = p
		end
	end
	table.insert(out, "tier-1 guard segments " .. #guard:GetChildren())
	return table.concat(out, "\n")
end

-- ---------- v5.1: the old ruined stairs up tier 1's cliff (owner), cut into the rock north-east of the ravine ----------
local STEP = { rgb(206, 170, 126), rgb(194, 156, 112), rgb(214, 182, 140), rgb(186, 146, 104) }
function D.canyonStairs()
	local root = D.folder("Canyon", D.folder("Landmarks"))
	local old = root:FindFirstChild("RuinStairs")
	if old then
		old:Destroy()
	end
	local m = model("RuinStairs", root)
	local C = T.CANYON
	local a0, a1 = C.stairs[1], C.stairs[2]
	local rise = C.h1 - C.h2
	local n = math.floor(rise / 1.05)
	local function polar(th, dr)
		local x, z = C.x + math.cos(math.rad(th)) * C.r2, C.z + math.sin(math.rad(th)) * C.r2
		local _, r2 = T.canyonRims(th, x, z)
		local r = r2 + 4 + (dr or 0)
		return Vector3.new(C.x + math.cos(math.rad(th)) * r, 0, C.z + math.sin(math.rad(th)) * r), Vector3.new(-math.sin(math.rad(th)), 0, math.cos(math.rad(th)))
	end
	local p0, p1 = polar(a0 - 3, -12), polar(a1 + 1.5) -- tier 2's floor beside the foot; the shelf at the top
	local y0 = (ground(p0.X, p0.Z))
	local y1 = (ground(p1.X, p1.Z))
	local broken = 0
	local prevTop = y0
	for i = 0, n - 1 do
		local th = a0 + (a1 - a0) * (i + 0.5) / n
		local p, tan = polar(th)
		-- each step sits on the cut shelf right under it, rising evenly (0.6 .. 1.4 per step)
		local top = math.clamp((ground(p.X, p.Z)) + 0.4, prevTop + 0.6, prevTop + 1.4)
		prevTop = top
		local cf = CFrame.lookAt(Vector3.new(p.X, top - 1.5, p.Z), Vector3.new(p.X + tan.X, top - 1.5, p.Z + tan.Z))
		local stepLen = (math.pi * (C.r2 + 4) * (a1 - a0) / 180) / n + 0.25
		if i % 7 == 3 and i > 1 and i < n - 2 then
			-- a worn step: its inner end has broken away (the walkable part stays 10 wide), the piece lies below
			broken += 1
			part({ Name = "Step", Size = Vector3.new(10, 3, stepLen), CFrame = cf * CFrame.new(2, 0, 0), Material = M.Sandstone, Color = pick(STEP) }, m)
			part({ Name = "Rubble", Size = Vector3.new(rand(2, 3.5), rand(1.2, 2), rand(1.6, 2.4)), CFrame = cf * CFrame.new(-8, -rand(3, 6), 0) * CFrame.Angles(rand(-0.5, 0.5), rand(0, 3), rand(-0.5, 0.5)), Material = M.Sandstone, Color = pick(STEP), CanCollide = false }, m)
		else
			part({ Name = "Step", Size = Vector3.new(14 - rand(0, 0.6), 3, stepLen), CFrame = cf * CFrame.new(rand(-0.2, 0.2), rand(-0.04, 0.04), 0), Material = M.Sandstone, Color = pick(STEP) }, m)
		end
		-- the low wall on the open (tier 2) side, broken in places
		if rng:NextNumber() > 0.18 then
			local wh = if rng:NextNumber() < 0.3 then rand(0.8, 1.8) else rand(2.6, 3.4)
			part({ Name = "Parapet", Size = Vector3.new(1.8, wh + 1.5, stepLen + 0.1), CFrame = cf * CFrame.new(-7.8, 1.5 + (wh + 1.5) / 2 - 1.5, 0), Material = M.Sandstone, Color = STEP[4] }, m)
		end
		-- wind-blown sand caught on some steps against the cliff
		if rng:NextNumber() < 0.22 then
			local w = Instance.new("WedgePart")
			w.Name = "SandDrift"
			w.Anchored = true
			w.CanCollide = false
			w.Size = Vector3.new(rand(3, 5), rand(0.4, 0.9), stepLen)
			w.CFrame = cf * CFrame.new(7 - w.Size.X / 2, 1.5 + w.Size.Y / 2, 0) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0, -math.pi / 2, 0)
			w.Material = M.Sand
			w.Color = rgb(226, 168, 86)
			w.Parent = m
		end
	end
	-- landings at both ends, and a ruined gateway of columns at each
	local R = require(game:GetService("ServerStorage").ModelBuilders.DesertRuins:Clone())
	for _, e in { { a0 - 2.2, y0, true }, { a1 + 2.2, y1, false } } do
		local p, tan = polar(e[1])
		part({ Name = "Landing", Size = Vector3.new(16, 2, 10), CFrame = CFrame.lookAt(Vector3.new(p.X, e[2] - 0.8, p.Z), Vector3.new(p.X + tan.X, e[2] - 0.8, p.Z + tan.Z)), Material = M.Sandstone, Color = STEP[2] }, m)
		-- the gateway's columns stand on solid ground: on tier 2 beside the bottom, on tier 1 beside the top
		local out = (p - Vector3.new(C.x, 0, C.z)).Unit
		for _, side in { -1, 1 } do
			local q = p + out * (if e[3] then -9.5 else 10.5) + tan * side * 5
			R.column(D, m, q.X, q.Z, rand(14, 18), 1.6, side == 1 and e[3])
		end
	end
	return ("ruined stairs: %d steps (%d worn), %.0f -> %.0f, %d parts"):format(n, broken, y0, y1, #m:GetDescendants())
end

-- ---------- v5.2: a ruined sandstone arch (piers with bases and capitals, a ring of voussoirs, an entablature) ----------
-- `at` is the ground point under the middle of the opening, `dir` the way through it; broken = a collapsed side
function D.ruinArch(parent, at, dir, span, pierH, broken)
	local m = model("RuinArch", parent)
	local gy = (ground(at.X, at.Z))
	local frame = CFrame.lookAt(Vector3.new(at.X, gy, at.Z), Vector3.new(at.X + dir.X, gy, at.Z + dir.Z)) -- X across
	local R = span / 2 + 1.3
	local D2 = 5.5
	local function stone(props)
		props.Material = props.Material or M.Sandstone
		props.Color = props.Color or pick(STEP)
		return part(props, m)
	end
	local STEPC = STEP
	for _, side in { -1, 1 } do
		local px = side * (span / 2 + 2.2)
		local pg = (ground((frame * CFrame.new(px, 0, 0)).X, (frame * CFrame.new(px, 0, 0)).Z)) - gy
		local h = pierH - pg + 2
		local cut = broken and side == 1
		local ph = if cut then h * rand(0.45, 0.65) else h
		stone({ Name = "Plinth", Size = Vector3.new(6.4, 2, D2 + 1.6), CFrame = frame * CFrame.new(px, pg + 0.4, 0) })
		stone({ Name = "Pier", Size = Vector3.new(4.4, ph, D2), CFrame = frame * CFrame.new(px, pg - 2 + ph / 2, 0) })
		-- carved bands up the pier
		for y = pg + 4, pg - 2 + ph - 2, 5 do
			stone({ Name = "Band", Size = Vector3.new(4.8, 0.6, D2 + 0.4), CFrame = frame * CFrame.new(px, y, 0), Color = STEPC[4] })
		end
		if not cut then
			stone({ Name = "Capital", Size = Vector3.new(5.6, 1.2, D2 + 1), CFrame = frame * CFrame.new(px, pierH + 0.6, 0), Color = STEPC[3] })
		else
			-- the fallen half: blocks and drums lying round its foot
			for _ = 1, 5 do
				stone({ Name = "Rubble", Size = Vector3.new(rand(2, 4.4), rand(1.4, 2.6), rand(2, 4)), CFrame = frame * CFrame.new(px + rand(-4, 7), pg + rand(0.3, 1.2), rand(-6, 6)) * CFrame.Angles(rand(-0.6, 0.6), rand(0, 3), rand(-0.6, 0.6)), CanCollide = false })
			end
		end
	end
	-- the arch ring
	local N = 13
	for k = 0, N - 1 do
		local a = math.pi * (k + 0.5) / N
		local skip = broken and a < math.pi * 0.55 -- the side that fell
		if not skip then
			local len = math.pi * (R + 1.3) / N + 0.15
			stone({ Name = if k == math.floor(N / 2) then "Keystone" else "Voussoir", Size = Vector3.new(2.6, len, D2 + (if k == math.floor(N / 2) then 0.8 else 0)), CFrame = frame * CFrame.new(math.cos(a) * (R + 1.3), pierH + 1.2 + math.sin(a) * (R + 1.3), 0) * CFrame.Angles(0, 0, a) })
		end
	end
	-- the entablature over it (broken off on the fallen side)
	local w = span + 10
	local ox = 0
	if broken then
		w *= 0.55
		ox = -(span + 10) * 0.225
	end
	local ty = pierH + 1.2 + R + 2.6
	-- solid masonry over each haunch, outside the ring, up to the architrave
	for _, side in { -1, 1 } do
		if not (broken and side == 1) then
			local hx = side * (R + 1.3 + 2.8)
			stone({ Name = "Spandrel", Size = Vector3.new(5.6, R * 0.75, D2 - 0.6), CFrame = frame * CFrame.new(hx, pierH + 1.2 + R * 0.62, 0) })
		end
	end
	stone({ Name = "Architrave", Size = Vector3.new(w, 2, D2 + 0.6), CFrame = frame * CFrame.new(ox, ty, 0), Color = STEPC[2] })
	stone({ Name = "Cornice", Size = Vector3.new(w + 1, 1, D2 + 1.6), CFrame = frame * CFrame.new(ox, ty + 1.5, 0), Color = STEPC[3] })
	return m
end

-- ---------- v5.2: ruined stairs straight up a stair gully (Terrain CANYON.cutStairs) from the basin to tier 2 ----------
function D.canyonCutStairs()
	local root = D.folder("Canyon", D.folder("Landmarks"))
	for _, c in root:GetChildren() do
		if c.Name == "GullyStairs" then
			c:Destroy()
		end
	end
	local C = T.CANYON
	local out = {}
	for _, sth in C.cutStairs do
		local m = model("GullyStairs", root)
		local a = math.rad(sth)
		local d = Vector3.new(math.cos(a), 0, math.sin(a)) -- outwards: up the stairs
		local rbs = T.canyonRims(sth, C.x + d.X * C.rb, C.z + d.Z * C.rb)
		local r0, r1 = rbs - 4, rbs + 86
		local at = function(r)
			return Vector3.new(C.x + d.X * r, 0, C.z + d.Z * r)
		end
		local stepLen = 1.9
		local n = math.floor((r1 - r0) / stepLen)
		local prevTop = (ground(at(r0 - 2).X, at(r0 - 2).Z))
		local worn = 0
		for i = 0, n - 1 do
			local p = at(r0 + (i + 0.5) * stepLen)
			local top = math.clamp((ground(p.X, p.Z)) + 0.4, prevTop + 0.3, prevTop + 1.3)
			prevTop = top
			local cf = CFrame.lookAt(Vector3.new(p.X, top - 1.5, p.Z), Vector3.new(p.X + d.X, top - 1.5, p.Z + d.Z))
			if i % 6 == 2 and i > 1 and i < n - 2 then
				worn += 1
				part({ Name = "Step", Size = Vector3.new(10.5, 3, stepLen + 0.1), CFrame = cf * CFrame.new(if i % 12 == 2 then 1.6 else -1.6, 0, 0), Material = M.Sandstone, Color = pick(STEP) }, m)
			else
				part({ Name = "Step", Size = Vector3.new(14 - rand(0, 0.6), 3, stepLen + 0.1), CFrame = cf * CFrame.new(rand(-0.2, 0.2), rand(-0.04, 0.04), 0), Material = M.Sandstone, Color = pick(STEP) }, m)
			end
			-- broken side walls, and sand drifted into the corners
			for _, side in { -1, 1 } do
				if rng:NextNumber() > 0.25 then
					local wh = if rng:NextNumber() < 0.35 then rand(0.6, 1.6) else rand(2.2, 3.2)
					part({ Name = "SideWall", Size = Vector3.new(1.6, wh + 1.5, stepLen + 0.12), CFrame = cf * CFrame.new(side * 7.8, (wh + 1.5) / 2, 0), Material = M.Sandstone, Color = STEP[4] }, m)
				end
			end
			if rng:NextNumber() < 0.15 then
				local sx = if rng:NextNumber() < 0.5 then -1 else 1
				local w = Instance.new("WedgePart")
				w.Name = "SandDrift"
				w.Anchored = true
				w.CanCollide = false
				w.Size = Vector3.new(rand(2.5, 4), rand(0.4, 0.8), stepLen)
				w.CFrame = cf * CFrame.new(sx * (6.8 - w.Size.X / 2), 1.5 + w.Size.Y / 2, 0) * CFrame.Angles(0, if sx > 0 then -math.pi / 2 else math.pi / 2, 0)
				w.Material = M.Sand
				w.Color = rgb(226, 168, 86)
				w.Parent = m
			end
		end
		-- a monumental arch at the foot (whole), a broken one at the top
		D.ruinArch(m, at(r0 - 7), d, 18, 15, false)
		D.ruinArch(m, at(r1 + 5), d, 18, 12, true)
		table.insert(out, ("stairs at %d deg: %d steps (%d worn), %.0f -> %.0f"):format(sth, n, worn, (ground(at(r0 - 2).X, at(r0 - 2).Z)), prevTop))
	end
	return table.concat(out, "\n")
end

-- ---------- v5.2: the oasis waterfalls, rebuilt: a sheer slot cut into the cliff right at the lake's edge ----------
-- Each fall drops down the slot's back wall straight into water that is part of the lake, fed by a gully on top.
function D.oasisFalls(restore)
	local root = D.folder("Lake", D.folder("Landmarks"))
	for _, c in root:GetChildren() do
		if c.Name:match("^Waterfall") then
			c:Destroy()
		end
	end
	local info = {}
	for i, x in { -300, -110, 200 } do
		local z = -60
		while T.lakeDist(x, z) < 1 and z > -700 do
			z -= 2
		end
		local shoreZ = z
		if restore then
			-- put the cliff back as the terrain builder makes it (removes the old bowl, creek and clifftop pool)
			T.patch(x - 48, shoreZ - 180, x + 48, shoreZ + 24, function(px, pz)
				return math.abs(px - x) < 46 and pz < shoreZ + 20 and pz > shoreZ - 178
			end)
		end
		-- the back wall: where the cliff has risen 22 studs above the water, no more than 60 studs in
		local backZ = shoreZ - 60
		for zz = shoreZ, shoreZ - 60, -2 do
			if (ground(x, zz)) > WATER + 22 then
				backZ = zz
				break
			end
		end
		-- the clifftop height just behind, then cut the slot back to where the cliff has reached (nearly) that height, so
		-- the back wall is a sheer face from the lip to the water and the water falls right in front of it
		local topY = 0
		for zz = backZ - 2, backZ - 30, -2 do
			topY = math.max(topY, (ground(x, zz)))
		end
		for zz = backZ, backZ - 30, -2 do
			if (ground(x, zz)) >= topY - 4 then
				backZ = zz
				break
			end
		end
		topY = (ground(x, backZ - 2))
		-- the slot, open to the sky, flaring towards the lake, its floor under water that joins the lake
		local mouth = math.max(shoreZ + 6, backZ + 42) -- always a real plunge pool, opening wide onto the lake
		for zz = backZ, mouth, 3 do
			local t = (zz - backZ) / math.max(mouth - backZ, 1)
			local w = 26 + 24 * t + 3 * math.noise(zz / 14, x / 50, 3) -- wide from the back wall to the mouth, so the plunge pool shows
			local gy = math.max((ground(x - w / 2, zz)), (ground(x, zz)), (ground(x + w / 2, zz)))
			terrain:FillBlock(CFrame.new(x, (WATER - 4 + gy + 8) / 2, zz + 1.5), Vector3.new(w, gy + 8 - (WATER - 4), 3.4), M.Air)
			terrain:FillBlock(CFrame.new(x, WATER - 2, zz + 1.5), Vector3.new(w, 4, 3.4), M.Water)
		end
		-- (owner: "the falls come out of nowhere, make a small pond as a source")
		-- a spring-fed pond on the clifftop, a stream from it to the lip, and a rock sill the water spills over. The water
		-- stops 12 studs short of the cliff face: terrain water within a couple of voxels of a drop drapes a sheet down the
		-- face, so the last stretch over the rock sill to the lip is a flat flowing ribbon instead.
		local sillTop = math.floor((topY - 2) / 4) * 4 -- on a voxel boundary
		local surf = sillTop + 1.2 -- the stream runs just above the sill, so it spills over it rather than dropping
		local PR = 13
		local pc = Vector3.new(x + rand(-5, 5), 0, backZ - 12 - 18 - PR)
		local rimMin = math.huge
		for a = 0, 330, 30 do
			local r = math.rad(a)
			rimMin = math.min(rimMin, (ground(pc.X + math.cos(r) * (PR + 4), pc.Z + math.sin(r) * (PR + 4))))
		end
		local pondSurf = surf + math.clamp(rimMin - 1.2 - surf, 0, 2)
		local upright = CFrame.identity -- FillCylinder's axis is the CFrame's Y axis already
		-- a bank all round (raises the land where it dips), a mud bed, then open the bowl and fill it
		terrain:FillCylinder(CFrame.new(pc.X, pondSurf - 4, pc.Z) * upright, 10.4, PR + 5, M.Sandstone)
		terrain:FillCylinder(CFrame.new(pc.X, pondSurf - 6.5, pc.Z) * upright, 2, PR, M.Mud)
		terrain:FillCylinder(CFrame.new(pc.X, pondSurf + 11, pc.Z) * upright, 22, PR, M.Air)
		terrain:FillCylinder(CFrame.new(pc.X, pondSurf - 2.75, pc.Z) * upright, 5.5, PR - 3, M.Air)
		terrain:FillCylinder(CFrame.new(pc.X, pondSurf - 1.5, pc.Z) * upright, 3, PR, M.Water)
		terrain:FillCylinder(CFrame.new(pc.X, pondSurf - 3.5, pc.Z) * upright, 4, PR - 3, M.Water)
		-- the stream: banked channel from the pond's edge to 12 studs behind the lip
		local s0 = pc + Vector3.new(0, 0, PR - 2)
		local s1 = Vector3.new(x, 0, backZ - 12)
		local sDir = (s1 - s0).Unit
		local sRot = CFrame.lookAt(Vector3.zero, sDir).Rotation
		local sLen = (s1 - s0).Magnitude
		-- one pass per layer, so a later step's bank never overwrites an earlier step's water
		local steps = {}
		for d = 0, sLen, 2 do
			local t = d / math.max(sLen, 1)
			local p = s0 + sDir * d + Vector3.new(math.noise(d / 9, x / 30, 5) * 1.5, 0, 0)
			table.insert(steps, { p = p, sy = pondSurf + (surf - pondSurf) * t, gy = (ground(p.X, p.Z)) })
		end
		for _, s in steps do
			terrain:FillBlock(CFrame.new(s.p.X, s.sy - 3.5, s.p.Z) * sRot, Vector3.new(21, 9, 3), M.Sandstone) -- low banks, so the stream shows from the side
		end
		for _, s in steps do
			local hi = math.max(s.gy, s.sy) + 8
			terrain:FillBlock(CFrame.new(s.p.X, (s.sy - 4 + hi) / 2, s.p.Z) * sRot, Vector3.new(12, hi - (s.sy - 4), 3), M.Air) -- 3 voxels wide, or it renders as a thread
			-- and lay the ground either side back down to just above the banks
			terrain:FillBlock(CFrame.new(s.p.X, (s.sy + 1.5 + hi) / 2, s.p.Z) * sRot, Vector3.new(24, hi - (s.sy + 1.5), 3), M.Air)
		end
		for _, s in steps do
			terrain:FillBlock(CFrame.new(s.p.X, s.sy - 4.7, s.p.Z) * sRot, Vector3.new(12, 1.4, 3), M.Mud)
		end
		for _, s in steps do
			terrain:FillBlock(CFrame.new(s.p.X, s.sy - 2, s.p.Z) * sRot, Vector3.new(12, 4, 3), M.Water) -- 4 deep: thinner water than a voxel doesn't render
		end
		-- re-open the pond where the stream's first banks reached into it
		terrain:FillCylinder(CFrame.new(pc.X, pondSurf + 9, pc.Z), 26, PR, M.Air)
		terrain:FillCylinder(CFrame.new(pc.X, pondSurf - 3, pc.Z), 6, PR - 3, M.Air)
		terrain:FillCylinder(CFrame.new(pc.X, pondSurf - 2, pc.Z), 4, PR, M.Water)
		terrain:FillCylinder(CFrame.new(pc.X, pondSurf - 3.5, pc.Z), 4, PR - 3, M.Water)
		-- a second lobe so the pond isn't a perfect circle
		local lobe = pc + Vector3.new((if rng:NextNumber() < 0.5 then -1 else 1) * PR * 0.75, 0, -PR * 0.35)
		terrain:FillCylinder(CFrame.new(lobe.X, pondSurf - 4, lobe.Z), 10.4, PR * 0.6 + 5, M.Sandstone)
		terrain:FillCylinder(CFrame.new(lobe.X, pondSurf + 9, lobe.Z), 26, PR * 0.6, M.Air)
		terrain:FillCylinder(CFrame.new(lobe.X, pondSurf - 2, lobe.Z), 4, PR * 0.6, M.Water)
		terrain:FillCylinder(CFrame.new(pc.X, pondSurf + 9, pc.Z), 26, PR, M.Air)
		terrain:FillCylinder(CFrame.new(pc.X, pondSurf - 2, pc.Z), 4, PR, M.Water)
		-- the last stretch: a smooth rock sill from the stream's end to the lip, a shallow notch over it
		-- (the sill top sits on a voxel boundary, or partial voxels leave a rock hump above the water line)
		local sillLen = 13
		-- (smooth terrain renders the rock ~1.5 above where it is filled to, so fill it to 1 below the voxel line)
		terrain:FillBlock(CFrame.new(x, (sillTop - 1 + topY + 8) / 2, backZ - sillLen / 2 + 0.5), Vector3.new(12, topY + 8 - (sillTop - 1), sillLen + 1), M.Air)
		terrain:FillBlock(CFrame.new(x, sillTop - 5, backZ - sillLen / 2), Vector3.new(16, 8, sillLen), M.Rock)
		-- the pond's surroundings: green banks, boulders, a bubbling spring
		terrain:ReplaceMaterial(Region3.new(Vector3.new(pc.X - PR - 10, pondSurf - 4, pc.Z - PR - 10), Vector3.new(pc.X + PR + 10, pondSurf + 6, pc.Z + PR + 10)):ExpandToGrid(4), 4, M.Sand, M.LeafyGrass)
		terrain:ReplaceMaterial(Region3.new(Vector3.new(pc.X - PR - 10, pondSurf - 4, pc.Z - PR - 10), Vector3.new(pc.X + PR + 10, pondSurf + 6, pc.Z + PR + 10)):ExpandToGrid(4), 4, M.Sandstone, M.Grass)
		for k = 1, 7 do
			local a = math.rad(k * 51 + rand(-12, 12))
			if math.sin(a) < 0.8 then -- keep the stream's outlet (+Z) clear
				terrain:FillBall(Vector3.new(pc.X + math.cos(a) * (PR + 1.5), pondSurf, pc.Z + math.sin(a) * (PR + 1.5)), rand(1.6, 3.2), M.Rock)
			end
		end
		local pond = model("WaterfallSource" .. i, root)
		local spring = part({ Name = "Spring", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(pc.X, pondSurf + 0.1, pc.Z - 3), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false }, pond)
		local sp = Instance.new("Attachment")
		sp.Parent = spring
		sp.WorldCFrame = CFrame.new(spring.Position) * CFrame.Angles(math.rad(90), 0, 0)
		-- (2026-11-30) a refill source: points round the pond's rim lead the refill marker here (Water.Sources and the
		-- client's refill prompt work from any terrain water anyway)
		spring:SetAttribute("SourceName", "Spring Pond")
		spring:SetAttribute("RefillDistance", 14)
		for k = 0, 11 do
			local a = k / 12 * math.pi * 2
			local rp = Instance.new("Attachment")
			rp.Name = "RefillPoint"
			rp.Parent = spring
			rp.WorldPosition = Vector3.new(pc.X + math.cos(a) * (PR + 1), pondSurf + 1, pc.Z + math.sin(a) * (PR + 1))
		end
		game:GetService("CollectionService"):AddTag(spring, "WaterSource")
		local function emitTo(props)
			local e = Instance.new("ParticleEmitter")
			for k, v in props do
				e[k] = v
			end
			e.Parent = sp
		end
		emitTo({ Name = "SpringRings", Texture = TEX.Ring, Rate = 1.6, Lifetime = NumberRange.new(2, 3), Speed = NumberRange.new(0.01), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 10) }), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) }), Color = ColorSequence.new(rgb(235, 250, 255)), LightEmission = 0.3 })
		emitTo({ Name = "SpringGlint", Texture = TEX.Sparkle, Rate = 3, Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(0.01), SpreadAngle = Vector2.new(0, 0), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.5, 1.4), NumberSequenceKeypoint.new(1, 0) }), Transparency = NumberSequence.new(0.2), LightEmission = 0.8, Color = ColorSequence.new(rgb(255, 255, 240)) })
		-- flat flowing ribbons (a non-camera-facing beam's width runs along its attachments' Y axis, so Y is set
		-- sideways to lay them flat): faint ripples along the stream, and a clear sheet of water over the sill to the lip
		local function flatBeam(name, from, to, w0, w1, transp, speed, tex)
			local dir = (to - from) * Vector3.new(1, 0, 1)
			dir = if dir.Magnitude > 0.01 then dir.Unit else Vector3.new(0, 0, 1)
			local side = Vector3.new(0, 1, 0):Cross(dir).Unit
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Parent, a1.Parent = spring, spring
			a0.WorldCFrame = CFrame.fromMatrix(from, dir, side)
			a1.WorldCFrame = CFrame.fromMatrix(to, dir, side)
			local b = Instance.new("Beam")
			b.Name = name
			b.Attachment0, b.Attachment1 = a0, a1
			b.Texture = tex
			b.TextureMode = Enum.TextureMode.Wrap
			b.TextureLength = 6
			b.TextureSpeed = speed
			b.Width0, b.Width1 = w0, w1
			b.FaceCamera = false
			b.Segments = 8
			b.LightEmission = 0.15
			b.LightInfluence = 1
			b.Color = ColorSequence.new(rgb(225, 245, 255), rgb(200, 235, 250))
			b.Transparency = transp
			b.Parent = spring
			return b
		end
		flatBeam("StreamFlow", Vector3.new(s0.X, pondSurf + 0.1, s0.Z), Vector3.new(s1.X, surf + 0.1, s1.Z), 8, 9, NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.55), NumberSequenceKeypoint.new(1, 0.45) }), 1, TEX.Ribbon)
		flatBeam("SillWater", Vector3.new(s1.X, surf + 1.1, s1.Z - 1), Vector3.new(x, sillTop + 1.65, backZ + 0.5), 10, 9, NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.2, 0.15), NumberSequenceKeypoint.new(1, 0.1) }), 2.2, TEX.Sheet)
		flatBeam("SillRipple", Vector3.new(s1.X, surf + 1.18, s1.Z - 1), Vector3.new(x, sillTop + 1.75, backZ + 0.5), 8.5, 8, NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 0.45) }), 3, TEX.Ribbon)
		-- wet rock round the foot
		for _ = 1, 4 do
			terrain:FillBall(Vector3.new(x + (if rng:NextNumber() < 0.5 then -1 else 1) * rand(11, 15), WATER - 1, backZ + rand(6, 14)), rand(1.8, 3), M.Rock)
		end
		-- the water: beams down the back wall, mist, spray, foam and rings in the pool, sound, a soft light
		local fall = model("Waterfall" .. i, root)
		local function anchor(name, pos)
			return part({ Name = name, Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(pos), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false }, fall)
		end
		-- the fall starts on the stream, spills over the sill and arcs out over the lip
		local top = anchor("Top", Vector3.new(x, sillTop + 1.6, backZ + 0.5))
		local base = anchor("Base", Vector3.new(x, WATER + 0.25, backZ + 9))
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = top, base
		for layer, spec in {
			{ tex = TEX.Sheet, w0 = 8, w1 = 15, speed = 1.6, transp = 0.1 }, -- starts the width of the stream at the sill
			{ tex = TEX.Ribbon, w0 = 7, w1 = 13, speed = 2.4, transp = 0.2 },
			{ tex = TEX.Streak, w0 = 9, w1 = 18, speed = 1.2, transp = 0.5 },
		} do
			local beam = Instance.new("Beam")
			beam.Name = "Fall" .. layer
			beam.Attachment0, beam.Attachment1 = a0, a1
			beam.Texture = spec.tex
			beam.TextureMode = Enum.TextureMode.Stretch
			beam.TextureLength = 1
			beam.TextureSpeed = spec.speed
			beam.Width0, beam.Width1 = spec.w0, spec.w1
			beam.CurveSize0, beam.CurveSize1 = 2, 0
			beam.FaceCamera = true
			beam.Segments = 20
			beam.LightEmission = 0.25
			beam.LightInfluence = 0.8
			beam.Color = ColorSequence.new(rgb(235, 248, 255), rgb(190, 228, 245))
			beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, spec.transp + 0.1), NumberSequenceKeypoint.new(0.15, spec.transp), NumberSequenceKeypoint.new(0.92, spec.transp), NumberSequenceKeypoint.new(1, 0.8) })
			beam.Parent = top
		end
		a0.WorldCFrame = CFrame.fromMatrix(top.Position, Vector3.new(0, 0, 1), Vector3.new(0, 1, 0))
		a1.WorldCFrame = CFrame.fromMatrix(base.Position, Vector3.new(0, -1, 0), Vector3.new(0, 0, 1))
		local fx = Instance.new("Attachment")
		fx.Parent = base
		local function emit(at, props)
			local e = Instance.new("ParticleEmitter")
			for k, v in props do
				e[k] = v
			end
			e.Parent = at
		end
		emit(fx, { Name = "Mist", Texture = TEX.Mist, Rate = 14, Lifetime = NumberRange.new(2.5, 4), Speed = NumberRange.new(4, 9), SpreadAngle = Vector2.new(70, 70), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 8), NumberSequenceKeypoint.new(1, 26) }), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) }), LightEmission = 0.2, Color = ColorSequence.new(rgb(245, 250, 255)), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-20, 20), Acceleration = Vector3.new(0, 2, 0), Drag = 1 })
		emit(fx, { Name = "Spray", Texture = TEX.Spray, Rate = 40, Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(12, 22), SpreadAngle = Vector2.new(50, 50), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.5), NumberSequenceKeypoint.new(1, 5) }), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) }), Acceleration = Vector3.new(0, -40, 0), Color = ColorSequence.new(rgb(240, 250, 255)), Rotation = NumberRange.new(0, 360) })
		local flat = Instance.new("Attachment")
		flat.Parent = base
		flat.WorldCFrame = CFrame.new(base.Position + Vector3.new(0, 0, 3)) * CFrame.Angles(math.rad(90), 0, 0)
		emit(flat, { Name = "Foam", Texture = TEX.Foam, Rate = 6, Lifetime = NumberRange.new(3, 5), Speed = NumberRange.new(0.01), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 10), NumberSequenceKeypoint.new(1, 22) }), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) }), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-8, 8), Color = ColorSequence.new(rgb(240, 250, 255)) })
		emit(flat, { Name = "Rings", Texture = TEX.Ring, Rate = 2.5, Lifetime = NumberRange.new(1.4, 2.2), Speed = NumberRange.new(0.01), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 4), NumberSequenceKeypoint.new(1, 18) }), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) }), Rotation = NumberRange.new(0, 360), Color = ColorSequence.new(rgb(235, 250, 255)), LightEmission = 0.3 })
		local sound = Instance.new("Sound")
		sound.Name = "Rush"
		sound.SoundId = "rbxasset://sounds/action_swim.mp3"
		sound.Looped = true
		sound.Volume = 0.35
		sound.PlaybackSpeed = 0.55
		sound.RollOffMaxDistance = 120
		sound.Playing = true
		sound.Parent = base
		local light = Instance.new("PointLight")
		light.Color = rgb(170, 220, 255)
		light.Range = 24
		light.Brightness = 0.6
		light.Parent = base
		table.insert(info, ("fall %d x=%d: drop %.0f studs, back wall z=%d, shore z=%d"):format(i, x, topY - WATER, backZ, shoreZ))
	end
	return table.concat(info, "\n")
end

-- ---------- v5: the old wooden bridge across the ravine in tier 2 (a timber trestle) ----------
local TIMBER = { rgb(122, 88, 58), rgb(108, 78, 50), rgb(136, 104, 72), rgb(150, 128, 100) }
local TIMBER_D = rgb(76, 54, 36)
function D.canyonBridge()
	local root = D.folder("Canyon", D.folder("Landmarks"))
	local old = root:FindFirstChild("WoodenBridge")
	if old then
		old:Destroy()
	end
	local m = model("WoodenBridge", root)
	local C = T.CANYON
	local a = math.rad(C.ravine)
	local mid = Vector3.new(C.x + math.cos(a) * 206, 0, C.z + math.sin(a) * 206)
	local tan = Vector3.new(-math.sin(a), 0, math.cos(a))
	-- the ravine's two edges along the crossing line
	local sL, sR
	for s = 0, -70, -1 do
		local p = mid + tan * s
		if ground(p.X, p.Z) > C.h2 - 6 then
			sL = s
			break
		end
	end
	for s = 0, 70, 1 do
		local p = mid + tan * s
		if ground(p.X, p.Z) > C.h2 - 6 then
			sR = s
			break
		end
	end
	if not sL or not sR then
		return "no ravine edges found"
	end
	local A, B = mid + tan * (sL - 10), mid + tan * (sR + 10)
	local gA, gB = ground(A.X, A.Z), ground(B.X, B.Z)
	local deck = math.max(gA, gB) + 0.25
	local L = (B - A).Magnitude
	local W = 16
	local frame = CFrame.lookAt(Vector3.new(A.X, deck, A.Z), Vector3.new(B.X, deck, B.Z)) -- -Z runs A -> B
	-- raise the ground under both ends to the deck, so the approach is flush
	for _, e in { { A, gA, 1 }, { B, gB, -1 } } do
		if deck - e[2] > 0.3 then
			terrain:FillBlock(CFrame.new(e[1].X, deck - 2.5, e[1].Z) * frame.Rotation * CFrame.new(0, 0, e[3] * 2), Vector3.new(W + 6, 5, 14), M.Sandstone)
		end
	end
	-- planks across, butted with no gaps, slightly irregular
	local planks = math.ceil(L)
	for i = 0, planks - 1 do
		local c = if i % 9 == 4 then TIMBER[4] elseif i % 13 == 7 then TIMBER_D else pick({ TIMBER[1], TIMBER[2], TIMBER[3] })
		part({ Name = "Plank", Size = Vector3.new(W + rand(0, 0.8), 0.45, 1.04), CFrame = frame * CFrame.new(rand(-0.3, 0.3), -0.22 + rand(-0.03, 0.03), -(i + 0.5)) * CFrame.Angles(0, rand(-0.025, 0.025), 0), Material = M.WoodPlanks, Color = c }, m)
	end
	-- three stringers under the planks
	for _, sx in { -6, 0, 6 } do
		part({ Name = "Stringer", Size = Vector3.new(1.3, 1.4, L), CFrame = frame * CFrame.new(sx, -1.15, -L / 2), Material = M.Wood, Color = TIMBER_D }, m)
	end
	-- trestle bents down to the ravine floor, braced
	local bents = 0
	for s = 8, L - 8, 11 do
		local c = frame * CFrame.new(0, 0, -s)
		local floorY = math.min((ground((c * CFrame.new(-7, 0, 0)).X, (c * CFrame.new(-7, 0, 0)).Z)), (ground((c * CFrame.new(7, 0, 0)).X, (c * CFrame.new(7, 0, 0)).Z)))
		if deck - floorY > 5 then
			bents += 1
			local h = deck - 1.85 - (floorY - 1.5)
			for _, px in { -7, 7 } do
				part({ Name = "Post", Size = Vector3.new(1.4, h, 1.4), CFrame = c * CFrame.new(px, -1.85 - h / 2, 0) * CFrame.Angles(0, 0, math.rad(px > 0 and -3 or 3)), Material = M.Wood, Color = pick(TIMBER) }, m)
				terrain:FillBall((c * CFrame.new(px, 0, 0)).Position * Vector3.new(1, 0, 1) + Vector3.new(0, floorY, 0), 2.5, M.Rock)
			end
			part({ Name = "Cap", Size = Vector3.new(17, 1.1, 1.6), CFrame = c * CFrame.new(0, -2.4, 0), Material = M.Wood, Color = TIMBER_D }, m)
			-- X braces between the posts, every 9 studs down
			for y0 = 3, h - 4, 9 do
				local top, bot = -2.9 - y0, -2.9 - math.min(y0 + 9, h - 1)
				local dy = top - bot
				local len = math.sqrt(dy * dy + 14 * 14)
				local ang = math.atan2(dy, 14)
				for _, sgn in { 1, -1 } do
					part({ Name = "Brace", Size = Vector3.new(len, 0.5, 0.8), CFrame = c * CFrame.new(0, (top + bot) / 2, sgn * 0.5) * CFrame.Angles(0, 0, sgn * ang), Material = M.Wood, Color = pick(TIMBER), CanCollide = false }, m)
				end
			end
		end
	end
	-- handrails: timber posts and a top rail, with a sagging rope below
	for _, side in { -1, 1 } do
		local x = side * (W / 2 - 0.4)
		local prev
		for s = 0, L, 6 do
			local sp = math.min(s, L)
			part({ Name = "RailPost", Size = Vector3.new(0.8, 3.8, 0.8), CFrame = frame * CFrame.new(x, 1.7, -sp) * CFrame.Angles(rand(-0.04, 0.04), 0, rand(-0.04, 0.04)), Material = M.Wood, Color = TIMBER_D }, m)
			if prev then
				local p0, p1 = frame * CFrame.new(x, 1.6, -prev), frame * CFrame.new(x, 1.6, -sp)
				local sag = (frame * CFrame.new(x, 1.15, -(prev + sp) / 2)).Position
				for _, seg in { { p0.Position, sag }, { sag, p1.Position } } do
					local len = (seg[2] - seg[1]).Magnitude
					part({ Name = "Rope", Shape = Enum.PartType.Cylinder, Size = Vector3.new(len, 0.28, 0.28), CFrame = CFrame.lookAt((seg[1] + seg[2]) / 2, seg[2]) * CFrame.Angles(0, math.pi / 2, 0), Material = M.Fabric, Color = rgb(150, 120, 80), CanCollide = false }, m)
				end
			end
			prev = sp
		end
		part({ Name = "TopRail", Size = Vector3.new(0.55, 0.5, L), CFrame = frame * CFrame.new(x, 3.6, -L / 2), Material = M.Wood, Color = TIMBER[2] }, m)
	end
	-- the ends: a sill log sunk into the rock, and rock piled at the corners
	for _, s in { 0.6, L - 0.6 } do
		part({ Name = "Sill", Shape = Enum.PartType.Cylinder, Size = Vector3.new(W + 3, 1.6, 1.6), CFrame = frame * CFrame.new(0, -1, -s), Material = M.Wood, Color = TIMBER_D }, m)
		for _, side in { -1, 1 } do
			local q = (frame * CFrame.new(side * (W / 2 + 3), 0, -s)).Position
			D.rocks(nil, "BridgeFoot", q.X, q.Z, 3, 3, 2)
		end
	end
	return ("wooden bridge %.0f long, %d wide, deck at %.1f, %d bents, %d parts; ends (%.0f,%.0f) (%.0f,%.0f)"):format(L, W, deck, bents, #m:GetChildren(), A.X, A.Z, B.X, B.Z)
end

return D
