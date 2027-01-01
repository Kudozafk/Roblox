-- IntroStage: the intro cutscene's set, built on this screen only, far from the map (IntroConfig.Origin): the green land,
-- its temples and what the storm leaves of them, the dunes that bury it, the water, plants, palms, rocks, the storm wall and the buildings that go up. One folder holds
-- all of it; destroying the folder takes the set away. The two lands' heights are the same sums as the Blender meshes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Models = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Models")
local Vegetation = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Water"):WaitForChild("Vegetation"))
local Config = require(script.Parent:WaitForChild("IntroConfig"))
local Ruins = require(script.Parent:WaitForChild("IntroRuins"))

local Stage = {}
Stage.__index = Stage
local sin, cos, sqrt, exp, floor, clamp = math.sin, math.cos, math.sqrt, math.exp, math.floor, math.clamp
local O = Config.Origin

-- ---------- the shape of the land ----------
local function sm(a, b, x)
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
Stage.smooth = sm
local function edge(x, z)
	local r = sqrt(x * x + z * z)
	return r, 34 * sm(120, 300, r) * (0.72 + 0.28 * sin(math.atan2(z, x) * 5 + 0.8))
end
function Stage.meadow(x, z)
	local r, e = edge(x, z)
	return (0.45 + 0.55 * sm(45, 110, r)) * (2.2 * sin(x * 0.035 + 0.6) * cos(z * 0.031) + 1.3 * sin(x * 0.071 + z * 0.052)) + e - 5.2 * exp(-(x * x + z * z) / 264.5)
end
local function ridge(u)
	local f = u - floor(u)
	return if f < 0.72 then sm(0, 0.72, f) else 1 - sm(0.72, 1, f)
end
function Stage.dunes(x, z)
	local r, e = edge(x, z)
	return 5 + (0.16 + 0.84 * sm(48, 105, r)) * (8.5 * ridge((x + 7 * sin(z * 0.034)) * 0.0135 + 0.2) + 4.5 * ridge((x * 0.55 + z + 9 * sin(x * 0.027)) * 0.017 + 0.45) + 1.2 * sin(z * 0.06 + x * 0.03)) + e * 0.85 - 6.4 * exp(-(x * x + z * z) / 312.5)
end
Stage.Strike = Vector3.new(24.5, 0, 28.5) -- where his staff meets the ground
Stage.MeadowWater, Stage.DuneWater = -2.0, 2.4 -- the water's height in each land
Stage.DuneMiddle, Stage.MeadowMiddle = 23.3987, 15.9271 -- the meshes' centres

-- ---------- a thing that can be moved, sized and hidden as one ----------
local Prop = {}
Prop.__index = Prop
function Stage.prop(source, parent, frame, scale)
	local model = source:Clone()
	local pivot = model:GetPivot()
	local self = setmetatable({ parts = {}, rel = {}, size = {}, frames = {}, frame = frame, scale = scale or 1, now = nil, model = model, parent = parent }, Prop)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanTouch, d.CanQuery = true, false, false, false
			table.insert(self.parts, d)
			table.insert(self.rel, pivot:ToObjectSpace(d.CFrame))
			table.insert(self.size, d.Size)
		end
	end
	self:set(frame, 1)
	return self
end
-- grow: 0..1 of its full size (0 takes it off the stage)
function Prop:set(frame, grow)
	if grow <= 0.01 then
		if self.model.Parent then
			self.model.Parent = nil
		end
		self.now = 0
		return
	end
	local k = self.scale * grow
	for i, rel in self.rel do
		self.frames[i] = frame * CFrame.new(rel.Position * k) * rel.Rotation
	end
	if self.now ~= grow then
		for i, part in self.parts do
			part.Size = self.size[i] * k
		end
		self.now = grow
	end
	workspace:BulkMoveTo(self.parts, self.frames, Enum.BulkMoveMode.FireCFrameChanged)
	if self.model.Parent ~= self.parent then
		self.model.Parent = self.parent
	end
end

-- ---------- a building that goes up piece by piece ----------
local Build = {}
Build.__index = Build
function Stage.building(source, parent, frame, starts, seconds)
	local model = source:Clone()
	local pivot = model:GetPivot()
	local self = setmetatable({ pieces = {}, parent = parent, starts = starts, seconds = seconds, done = false }, Build)
	for _, child in model:GetChildren() do
		local piece = { child = child, parts = {}, home = {}, frames = {} }
		local low = math.huge
		local function take(d)
			if d:IsA("BasePart") then
				d.Anchored, d.CanCollide, d.CanTouch, d.CanQuery = true, false, false, false
				table.insert(piece.parts, d)
				table.insert(piece.home, frame * pivot:ToObjectSpace(d.CFrame))
				low = math.min(low, d.Position.Y)
			end
		end
		take(child)
		for _, d in child:GetDescendants() do
			take(d)
		end
		if #piece.parts > 0 then
			piece.low = low
			table.insert(self.pieces, piece)
		end
		child.Parent = nil
	end
	table.sort(self.pieces, function(a, b)
		return a.low < b.low
	end)
	model:Destroy()
	return self
end
function Build:update(t)
	if self.done or t < self.starts then
		return
	end
	local n = #self.pieces
	for i, piece in self.pieces do
		local u = clamp((t - self.starts - (i - 1) / n * self.seconds * 0.75) / (self.seconds * 0.25), 0, 1)
		if u > 0 and piece.u ~= u then
			piece.u = u
			local lift = Vector3.new(0, 7 * (1 - u) ^ 2, 0)
			for k, home in piece.home do
				piece.frames[k] = home + lift
			end
			workspace:BulkMoveTo(piece.parts, piece.frames, Enum.BulkMoveMode.FireCFrameChanged)
			piece.child.Parent = self.parent
		end
	end
	self.done = t > self.starts + self.seconds + 0.2
end
function Build:destroy()
	for _, piece in self.pieces do
		piece.child:Destroy()
	end
end

-- ---------- building the set ----------
local function folder(name, parent)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end
local function at(x, y, z)
	return CFrame.new(O.X + x, O.Y + y, O.Z + z)
end
Stage.at = at

local pause = 0
local function breathe() -- the set is built a few milliseconds a frame
	if os.clock() - pause > 0.012 then
		task.wait()
		pause = os.clock()
	end
end

-- one plant from the restored ground's own library
local library
local function plant(parent, name, x, y, z, yaw, scale)
	library = library or Vegetation.library()
	local source = library and library:FindFirstChild(name)
	if not source then
		return nil
	end
	local p = source:Clone()
	local size = (source:GetAttribute("BaseSize") or source.Size) * scale
	p.Size = size
	p.CFrame = at(x, y + size.Y / 2 - 0.1, z) * CFrame.Angles(0, yaw, 0)
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Parent = parent
	return { part = p, size = size, x = x, y = y, z = z, yaw = yaw }
end
-- 0..1 of its full size, standing on its place
function Stage.grow(item, amount)
	local s = item.size * math.max(amount, 0.02)
	item.part.Size = s
	item.part.CFrame = at(item.x, item.y + s.Y / 2 - 0.1, item.z) * CFrame.Angles(0, item.yaw, 0)
end

-- the map's own ruins, whole before the storm and ruined after it, on the same spots: x, z, turn, how deep they stand in the
-- grass and in the sand, and when the storm takes them
Stage.Places = {
	{ name = "Temple1", x = -90, z = -80, yaw = 0.42, green = 7.5, sand = 9.5, falls = 38.5, seconds = 6 },
	{ name = "Temple2", x = 80, z = -72, yaw = -0.5, green = 7.5, sand = 9, falls = 31.4, seconds = 5 },
	{ name = "Columns", x = -38, z = 1, yaw = -0.10, green = 0.6, sand = 2.2, falls = 38.6, seconds = 4.6 },
	{ name = "Arch", x = -31, z = 26, yaw = math.pi / 2, green = 7, sand = 9.5 },
	{ name = "House1", x = -104, z = -14, yaw = 0.5, green = 1.6, sand = 2.6, falls = 37, seconds = 1 },
	{ name = "House2", x = 88, z = 14, yaw = 1.2, green = 1.6, sand = 2.6, falls = 31.2, seconds = 1 },
	{ name = "House3", x = 28, z = -52, yaw = 0.1, green = 1.6, sand = 2.6, falls = 34, seconds = 1 },
}
Stage.Colosseum = { x = -4, z = -188, yaw = -2.23, green = -5, sand = -3 } -- turned so its broken side looks here
local function clear(x, z) -- no plants inside the buildings
	for _, p in Stage.Places do
		local reach = if p.name == "Temple1" then 36 elseif p.name == "Temple2" then 28 elseif p.name == "Columns" then 0 elseif p.name == "Arch" then 0 else 14
		if (x - p.x) ^ 2 + (z - p.z) ^ 2 < reach * reach then
			return false
		end
	end
	return true
end

local PATCHES = { "Patch_A_GrassOnly_1", "Patch_A_GrassOnly_2", "Patch_B_GrassFlowers_1", "Patch_B_GrassFlowers_2", "Patch_C_FlowerVariety_1", "Patch_C_FlowerVariety_2", "Patch_D_TallGrass_1", "Patch_E_MostlyFlowers_1", "Patch_F_LeafFlowerMix_1", "Patch_F_LeafFlowerMix_2" }
local FLOWERS = { "Flower_Daisy", "Flower_Buttercup", "Flower_Poppy", "Flower_Cosmos", "Flower_LupineSpike", "Flower_Aster" }

local function waterDisc(parent, y)
	local p = Instance.new("Part")
	p.Name = "Water"
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(0.4, 46, 46)
	p.Material = Enum.Material.Glass
	p.Color = Color3.fromRGB(44, 158, 170)
	p.Transparency, p.Reflectance = 0.3, 0.12
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.CFrame = at(0, y - 0.2, 0) * CFrame.Angles(0, 0, math.pi / 2)
	p.Parent = parent
	return p
end

-- kit: what the server handed over. light: true on phones and with Reduced Effects (fewer plants).
function Stage.new(kit, light)
	pause = os.clock()
	local self = setmetatable({}, Stage)
	local root = folder("IntroStage", nil)
	self.folder = root
	local rng = Random.new(29)

	-- the green land
	local green = folder("Green", root)
	self.green = green
	local meadow = kit.Meadow:Clone()
	meadow.CFrame = at(0, Stage.MeadowMiddle, 0)
	meadow.Parent = green
	self.pond = waterDisc(green, Stage.MeadowWater)
	local function open(x, z) -- not in the pond, not under the walkers' feet
		return x * x + z * z > 19.5 ^ 2 and not (math.abs(z - 26) < 2.6 and x > -60 and x < 26) and clear(x, z) and not (math.abs(x + 31) < 5 and math.abs(math.abs(z - 26) - 11.5) < 5)
	end
	local step = if light then 7.5 else 5
	for x = -66, 54, step do
		for z = 2, 62, step do
			local px, pz = x + rng:NextNumber(-1.6, 1.6), z + rng:NextNumber(-1.6, 1.6)
			if open(px, pz) then
				plant(green, PATCHES[rng:NextInteger(1, #PATCHES)], px, Stage.meadow(px, pz), pz, rng:NextNumber(0, 6.28), rng:NextNumber(1, 1.35) * step / 5)
				breathe()
			end
		end
	end
	for i = 1, if light then 90 else 330 do
		local a, r = rng:NextNumber(0, 6.28), 24 + 150 * rng:NextNumber() ^ 0.8
		local px, pz = cos(a) * r, sin(a) * r
		if open(px, pz) and not (px > -66 and px < 54 and pz > 2 and pz < 62) then
			plant(green, PATCHES[rng:NextInteger(1, #PATCHES)], px, Stage.meadow(px, pz), pz, a * 7, 1.8 + r / 60)
			breathe()
		end
	end
	-- flowers that open where Soalar walks: x is when they open
	self.bloom = {}
	for i = 1, if light then 26 else 54 do
		local px = -46 + i / (if light then 26 else 54) * 70 + rng:NextNumber(-0.6, 0.6)
		local pz = 26 + (if i % 2 == 0 then 1 else -1) * rng:NextNumber(1.2, 3.4)
		local item = plant(green, FLOWERS[rng:NextInteger(1, #FLOWERS)], px, Stage.meadow(px, pz), pz, rng:NextNumber(0, 6.28), rng:NextNumber(1, 1.5))
		if item then
			Stage.grow(item, 0)
			table.insert(self.bloom, item)
		end
	end
	-- the ring of life that runs out from his staff when it strikes: near things first
	self.burst = {}
	for i = 1, if light then 40 else 110 do
		local a = i * 2.39996
		local r = 2.5 + 17 * sqrt(i / (if light then 40 else 110))
		local px, pz = Stage.Strike.X + cos(a) * r, Stage.Strike.Z + sin(a) * r
		if px * px + pz * pz > 20 ^ 2 then
			local item = plant(green, if i % 5 == 0 then PATCHES[rng:NextInteger(3, #PATCHES)] else FLOWERS[rng:NextInteger(1, #FLOWERS)], px, Stage.meadow(px, pz), pz, a * 3, rng:NextNumber(1.2, 1.9))
			if item then
				item.far = r
				Stage.grow(item, 0)
				table.insert(self.burst, item)
			end
			breathe()
		end
	end
	-- palms (they bend in the storm), bushes, and the far trees
	self.palms = {}
	for _, p in { { -26, 2, 1 }, { 21, -12, 1.1 }, { -14, -24, 1.2 }, { 12, -27, 0.95 }, { 34, 2, 1.15 }, { -66, 48, 1.1 }, { 58, 50, 1.2 }, { -58, 4, 1.25 } } do
		local frame = at(p[1], Stage.meadow(p[1], p[2]) - 0.4, p[2]) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
		table.insert(self.palms, Stage.prop(if rng:NextNumber() < 0.5 then kit.PalmA else kit.PalmB, green, frame, p[3]))
		breathe()
	end
	for i, p in { { -58, -44 }, { -84, 104 }, { 52, -40 }, { 92, 74 }, { -34, -88 }, { 30, -92 }, { 112, -14 }, { -118, 24 }, { -4, 118 }, { -100, 62 }, { 118, -60 }, { -136, -50 } } do
		Stage.prop(if i % 2 == 0 then kit.PalmA else kit.PalmB, green, at(p[1], Stage.meadow(p[1], p[2]) - 0.5, p[2]) * CFrame.Angles(0, i * 1.9, 0), 1 + 0.12 * (i % 4))
		breathe()
	end

	-- the storm
	self.walls = {}
	for i = 1, 2 do
		local wall = kit.StormWall:Clone()
		wall.Size *= Vector3.new(9, 14, 5)
		wall.Color = if i == 1 then Color3.fromRGB(255, 214, 160) else Color3.fromRGB(232, 178, 124)
		wall.Material = Enum.Material.Fabric -- no shine: it is dust
		wall.Parent = nil
		self.walls[i] = wall
	end
	self.dunes = kit.Dunes:Clone()
	self.dunes.Parent = nil

	-- far cliffs, seen in both lands
	for _, r in { { "GD_Mesa1", -230, 24, -160, 0.6, 1.5 }, { "GD_Mesa1", 210, 22, -190, 2.4, 1.7 }, { "GD_WaveRock1", -250, 24, 120, 1.2, 2 }, { "GD_Mesa1", 250, 24, 130, 1.1, 1.4 } } do
		local rock = kit[r[1]]:Clone()
		rock.Size *= r[6]
		rock.CFrame = at(r[2], r[3], r[4]) * CFrame.Angles(0, r[5], 0)
		rock.Parent = root
	end

	-- the buildings: whole ones in the green land, the map's ruins kept back for after the storm
	self.falls, self.ruins = {}, folder("Ruins", nil)
	for _, p in Stage.Places do
		local ruin = kit.Ruins:FindFirstChild(p.name)
		if ruin and not (light and p.name:find("House")) then
			local made = Ruins.whole(ruin)
			local turn = CFrame.Angles(0, p.yaw, 0)
			local foot = at(p.x, Stage.meadow(p.x, p.z) - p.green, p.z) * turn
			local move = foot * ruin.WorldPivot:Inverse()
			made.still:PivotTo(foot)
			made.still.Parent = green
			breathe()
			for i, piece in made.falls do
				local frame = move * piece.WorldPivot
				local prop = Stage.prop(piece, green, frame, 1)
				piece:Destroy()
				local s = i / #made.falls
				table.insert(self.falls, { prop = prop, home = frame, when = p.falls + p.seconds * s + rng:NextNumber(-0.3, 0.3), way = rng:NextNumber(-0.7, 0.7), crown = prop.model.Name == "Crown" or prop.model.Name == "Beam", house = prop.model.Name == "House" })
				breathe()
			end
			local copy = ruin:Clone()
			copy:PivotTo(at(p.x, Stage.dunes(p.x, p.z) - p.sand, p.z) * turn)
			copy.Parent = self.ruins
			breathe()
		end
	end
	local c = Stage.Colosseum
	for _, name in { "ColosseumWhole", "ColosseumRuin" } do
		local copy = kit[name]:Clone()
		local y = if name == "ColosseumWhole" then Stage.meadow(c.x, c.z + 60) - c.green else Stage.dunes(c.x, c.z + 60) - c.sand
		copy:PivotTo(at(c.x, y, c.z) * CFrame.Angles(0, c.yaw, 0))
		copy.Parent = if name == "ColosseumWhole" then green else self.ruins
	end
	breathe()

	-- what the villagers plant and build, on the dunes, waiting off stage
	local home = folder("Home", root)
	self.home = home
	self.water = waterDisc(nil, Stage.DuneWater)
	self.shoots = {}
	for i = 1, if light then 60 else 120 do
		local a = i * 2.39996
		local r = 19.5 + 17 * sqrt(i / (if light then 60 else 120)) + rng:NextNumber(-1, 1)
		local px, pz = cos(a) * r, sin(a) * r
		if px < -4 and pz > 12 then -- the last cameras look through here
			continue
		end
		local item = plant(home, PATCHES[rng:NextInteger(1, #PATCHES)], px, Stage.dunes(px, pz), pz, a * 3, rng:NextNumber(1, 1.4))
		if item then
			item.when = 61.6 + 5.6 * i / (if light then 60 else 120)
			item.part.Parent = nil
			table.insert(self.shoots, item)
			breathe()
		end
	end
	self.newPalms = {}
	for i, p in { { -23, -4, 0.95 }, { 24, 4, 1 }, { 15, -21, 1.1 }, { -15, -22, 0.9 }, { 37, 20, 1.05 }, { 29, -14, 1.15 } } do
		local prop = Stage.prop(if i % 2 == 0 then kit.PalmA else kit.PalmB, home, at(p[1], Stage.dunes(p[1], p[2]) - 0.4, p[2]) * CFrame.Angles(0, i * 1.7, 0), p[3])
		prop:set(prop.frame, 0)
		prop.when = 64.5 + i * 0.55
		table.insert(self.newPalms, prop)
	end
	local function ground(x, z)
		return Stage.dunes(x, z)
	end
	self.buildings = {
		Stage.building(kit.Shrine, home, at(0, ground(0, -25) - 0.15, -25) * CFrame.Angles(0, kit.Shrine:GetAttribute("Turn") or 0, 0), 68.2, 1.5),
		Stage.building(Models.MedievalMarketTent, home, at(-50, ground(-50, -30) + (kit:GetAttribute("TentLift") or 0), -30) * CFrame.Angles(0, -math.rad(58) + (kit:GetAttribute("TentTurn") or 0), 0), 69.6, 2.2),
		Stage.building(kit.TreasureTent, home, at(47, ground(47, -24) + (kit:GetAttribute("TreasureLift") or 0), -24) * CFrame.Angles(0, math.rad(52) + (kit:GetAttribute("TreasureTurn") or 0), 0), 71.2, 2.2),
	}
	breathe()
	for i, p in { { -14, -29 }, { 33, 6 }, { -27, -14 }, { 14, -29 } } do
		local torch = Stage.prop(kit.Torch, home, at(p[1], ground(p[1], p[2]) - 0.1, p[2]), 1)
		torch:set(torch.frame, 0)
		torch.when = 72.6 + i * 0.12
		table.insert(self.newPalms, torch)
	end
	root.Parent = workspace
	return self
end

-- the storm's cut: the green land is gone for good
function Stage:bury()
	if self.green then
		self.green:Destroy()
		self.green = nil
		for _, wall in self.walls do
			wall:Destroy()
		end
		self.dunes.CFrame = at(0, Stage.DuneMiddle, 0)
		self.dunes.Parent = self.folder
		self.ruins.Parent = self.folder
	end
end
function Stage:destroy()
	for _, fall in self.falls do
		fall.prop.model:Destroy()
	end
	for _, thing in { self.water, self.dunes, self.ruins, self.walls[1], self.walls[2] } do
		thing:Destroy()
	end
	for _, item in self.shoots do
		item.part:Destroy()
	end
	for _, b in self.buildings do
		b:destroy()
	end
	for _, list in { self.newPalms, self.palms } do
		for _, prop in list do
			prop.model:Destroy()
		end
	end
	self.folder:Destroy()
end
return Stage
