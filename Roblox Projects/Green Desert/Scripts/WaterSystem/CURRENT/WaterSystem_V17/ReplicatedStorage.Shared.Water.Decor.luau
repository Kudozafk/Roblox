-- Decor: the look of a restored 4x4 cell, shared by the server and the screen. Every cell's look comes from its own
-- seed (zone and cell key), so it is the same every time it is built: on any screen, after streaming out and back in,
-- and on any server. The server plants the bushes and trees (Restore, Decor.plan); each screen builds the grass,
-- flowers, ferns, lavender and sunflowers near its camera (GroundDecor, Decor.build). Shapes made of parts: smooth,
-- rounded leaves and petals (SpecialMesh spheres) in fresh greens and bright colours, over the terrain's own grass.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Water.Config)
local Vegetation = require(ReplicatedStorage.Shared.Water.Vegetation)

local Decor = {}

local settings = Config.Restore
local CELL = 4
Decor.CELL = CELL
Decor.KEY = 4096 -- a cell's key is column * KEY + row
local BALL, CYLINDER = Enum.PartType.Ball, Enum.PartType.Cylinder
local PLASTIC = Enum.Material.SmoothPlastic

local function part(parent, name, size, cframe, color, shape, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.Grass
	if shape then
		p.Shape = shape
	end
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Parent = parent
	return p
end

local rgb = Color3.fromRGB
local TAU = math.pi * 2
local GREENS = { rgb(110, 190, 70), rgb(140, 206, 86), rgb(92, 168, 62), rgb(168, 214, 100), rgb(80, 156, 66) }
local STEM, LEAF = rgb(84, 150, 60), rgb(96, 170, 70)
local TIP = rgb(206, 232, 130)

-- A smooth, rounded part: a sphere mesh stretched to its size (leaves, blades, petals, caps).
local function ellipsoid(parent, name, size, cframe, color)
	local p = part(parent, name, size, cframe, color, nil, PLASTIC)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

-- A sprig of grass: 3 or 4 slim blades leaning out from one root, in one of a few fresh greens.
local function sprig(parent, rng, base, kind)
	local blades = rng:NextInteger(3, 4)
	local tall = kind.height[1] + rng:NextNumber() * (kind.height[2] - kind.height[1])
	local green = GREENS[rng:NextInteger(1, #GREENS)]
	local turn = rng:NextNumber() * TAU
	for index = 1, blades do
		local height = tall * (0.6 + rng:NextNumber() * 0.5)
		local lean = math.rad(10 + rng:NextNumber() * 24)
		local cf = base * CFrame.Angles(0, turn + index / blades * TAU, 0) * CFrame.Angles(lean, 0, 0) * CFrame.new(0, height / 2, 0)
		ellipsoid(parent, "Blade", Vector3.new(0.15, height, 0.06), cf, green:Lerp(TIP, rng:NextNumber() * 0.3))
	end
end

-- A clover: three round leaves, now and then a little white or pink bloom.
local function clover(parent, rng, base)
	local green = rgb(70, 150, 70):Lerp(rgb(110, 186, 84), rng:NextNumber())
	local h = 0.3 + rng:NextNumber() * 0.2
	local turn = rng:NextNumber() * TAU
	for index = 0, 2 do
		local cf = base * CFrame.Angles(0, turn + index * TAU / 3, 0) * CFrame.new(0, h, -0.17) * CFrame.Angles(math.rad(-8), 0, 0)
		ellipsoid(parent, "Leaf", Vector3.new(0.32, 0.06, 0.34), cf, green)
	end
	if rng:NextNumber() < 0.4 then
		ellipsoid(parent, "Bloom", Vector3.new(0.2, 0.24, 0.2), base * CFrame.new(0, h + 0.26, 0), if rng:NextNumber() < 0.5 then rgb(250, 250, 245) else rgb(245, 165, 205))
	end
end

-- A broad-leaved plant: 4 or 5 leaves rising from the ground in a rosette.
local function leafy(parent, rng, base)
	local green = GREENS[rng:NextInteger(1, #GREENS)]
	local leaves = rng:NextInteger(4, 5)
	local turn = rng:NextNumber() * TAU
	for index = 1, leaves do
		local length = 0.65 + rng:NextNumber() * 0.4
		local rise = math.rad(30 + rng:NextNumber() * 25)
		local cf = base * CFrame.Angles(0, turn + index / leaves * TAU, 0) * CFrame.Angles(rise, 0, 0) * CFrame.new(0, 0.04, -length / 2)
		ellipsoid(parent, "Leaf", Vector3.new(0.32, 0.07, length), cf, green:Lerp(TIP, (index % 2) * 0.22))
	end
end

-- A small mushroom: a cream stalk and a red, orange or brown cap (the red ones spotted white).
local CAPS = { rgb(220, 60, 50), rgb(236, 140, 50), rgb(150, 100, 64) }
local function mushroom(parent, rng, base)
	local h = 0.22 + rng:NextNumber() * 0.15
	part(parent, "Stalk", Vector3.new(0.11, h, 0.11), base * CFrame.new(0, h / 2, 0), rgb(240, 230, 205), nil, PLASTIC)
	local which = rng:NextInteger(1, #CAPS)
	local cap = base * CFrame.new(0, h + 0.03, 0)
	ellipsoid(parent, "Cap", Vector3.new(0.4, 0.22, 0.4), cap, CAPS[which])
	if which == 1 then
		for index = 0, 2 do
			ellipsoid(parent, "Spot", Vector3.new(0.07, 0.05, 0.07), cap * CFrame.Angles(0, index * TAU / 3, 0) * CFrame.new(0, 0.08, -0.1), rgb(255, 250, 240))
		end
	end
end

-- (2026-12-06, owner: "add different flower/plant variation while growing") three more small plants:
-- seed-head grass (tall stems with pale wheat-like tips), a dandelion clock (a white puff on a stem) and a
-- succulent rosette (thick pointed leaves, sometimes a pink tip).
local function seedHeads(parent, rng, base)
	local stems = rng:NextInteger(3, 5)
	for index = 1, stems do
		local h = 1.2 + rng:NextNumber() * 0.7
		local cf = base * CFrame.Angles(0, index / stems * TAU + rng:NextNumber(), 0) * CFrame.Angles(math.rad(6 + rng:NextNumber() * 14), 0, 0)
		part(parent, "Stem", Vector3.new(0.06, h, 0.06), cf * CFrame.new(0, h / 2, 0), rgb(150, 170, 80), nil, PLASTIC)
		ellipsoid(parent, "Seeds", Vector3.new(0.14, 0.42, 0.14), cf * CFrame.new(0, h + 0.15, 0), rgb(226, 206, 140))
	end
end

local function dandelion(parent, rng, base)
	local h = 0.7 + rng:NextNumber() * 0.4
	part(parent, "Stem", Vector3.new(0.06, h, 0.06), base * CFrame.new(0, h / 2, 0), STEM, nil, PLASTIC)
	local puff = ellipsoid(parent, "Puff", Vector3.new(0.42, 0.42, 0.42), base * CFrame.new(0, h + 0.1, 0), rgb(250, 250, 244))
	puff.Transparency = 0.15
	for index = 0, 3 do
		ellipsoid(parent, "Leaf", Vector3.new(0.16, 0.05, 0.5), base * CFrame.Angles(0, index * TAU / 4, 0) * CFrame.new(0, 0.05, -0.25), LEAF)
	end
end

local function succulent(parent, rng, base)
	local green = rgb(110, 168, 130):Lerp(rgb(140, 190, 110), rng:NextNumber())
	local tip = if rng:NextNumber() < 0.5 then rgb(230, 130, 150) else green
	local turn = rng:NextNumber() * TAU
	for ring = 1, 2 do
		local leaves = if ring == 1 then 6 else 4
		for index = 1, leaves do
			local rise = math.rad(if ring == 1 then 20 else 50)
			local cf = base * CFrame.Angles(0, turn + (index + ring * 0.5) / leaves * TAU, 0) * CFrame.Angles(rise, 0, 0) * CFrame.new(0, 0.12, -0.2 / ring)
			ellipsoid(parent, "Leaf", Vector3.new(0.2, 0.12, 0.46 / ring), cf, green:Lerp(tip, (ring - 1) * 0.6))
		end
	end
end

-- Flowers: four kinds, each in the area's colours.
local function stem(parent, base, height)
	part(parent, "Stem", Vector3.new(0.07, height, 0.07), base * CFrame.new(0, height / 2, 0), STEM, nil, PLASTIC)
end

local function daisy(parent, rng, base, color)
	local h = 0.7 + rng:NextNumber() * 0.5
	stem(parent, base, h)
	local head = base * CFrame.new(0, h, 0) * CFrame.Angles(math.rad(rng:NextNumber() * 20), rng:NextNumber() * TAU, 0)
	for index = 0, 4 do
		ellipsoid(parent, "Petal", Vector3.new(0.17, 0.05, 0.32), head * CFrame.Angles(0, index * TAU / 5, 0) * CFrame.new(0, 0, -0.19), color)
	end
	ellipsoid(parent, "Centre", Vector3.new(0.17, 0.1, 0.17), head * CFrame.new(0, 0.03, 0), rgb(255, 200, 60))
end

local function tulip(parent, rng, base, color)
	local h = 0.75 + rng:NextNumber() * 0.45
	stem(parent, base, h)
	ellipsoid(parent, "Leaf", Vector3.new(0.17, 0.6, 0.06), base * CFrame.Angles(0, rng:NextNumber() * TAU, math.rad(22)) * CFrame.new(0, 0.3, 0), LEAF)
	ellipsoid(parent, "Cup", Vector3.new(0.32, 0.42, 0.32), base * CFrame.new(0, h + 0.15, 0), color)
end

local function bells(parent, rng, base, color)
	local h = 0.85 + rng:NextNumber() * 0.4
	stem(parent, base, h)
	for index = 1, 3 do
		local side = if index % 2 == 0 then 0.12 else -0.12
		ellipsoid(parent, "Bell", Vector3.new(0.17, 0.2, 0.17), base * CFrame.new(side, h - (index - 1) * 0.22, 0), color)
	end
end

local function poppy(parent, rng, base, color)
	local h = 0.6 + rng:NextNumber() * 0.4
	stem(parent, base, h)
	local head = base * CFrame.new(0, h, 0)
	ellipsoid(parent, "Petals", Vector3.new(0.48, 0.14, 0.48), head, color)
	ellipsoid(parent, "Centre", Vector3.new(0.15, 0.12, 0.15), head * CFrame.new(0, 0.06, 0), rgb(52, 36, 30))
end

local FLOWERS = { daisy, tulip, bells, poppy }
local function flower(parent, rng, base, colors)
	FLOWERS[rng:NextInteger(1, #FLOWERS)](parent, rng, base, colors[rng:NextInteger(1, #colors)])
end

local function fern(parent, rng, base)
	local color = Color3.fromRGB(60, 135, 70)
	for index = 0, 5 do
		local cf = base * CFrame.Angles(0, math.rad(index * 60 + rng:NextNumber() * 20), 0) * CFrame.new(0, 0.55, -0.85) * CFrame.Angles(math.rad(35), 0, 0)
		part(parent, "Frond", Vector3.new(0.55, 0.07, 1.9), cf, color)
	end
end

local function lavender(parent, rng, base)
	local green = Color3.fromRGB(80, 130, 60)
	local purple = Color3.fromRGB(150, 100, 215)
	for _ = 1, 6 do
		local height = 1.1 + rng:NextNumber() * 0.5
		local cf = base * CFrame.Angles(0, rng:NextNumber() * math.pi * 2, 0) * CFrame.Angles(math.rad(8 + rng:NextNumber() * 14), 0, 0)
		part(parent, "Stem", Vector3.new(0.08, height, 0.08), cf * CFrame.new(0, height / 2, 0), green)
		part(parent, "Bloom", Vector3.new(0.28, 0.7, 0.28), cf * CFrame.new(0, height + 0.2, 0), purple, nil, PLASTIC)
	end
end

local function sunflower(parent, rng, base)
	local height = 2.2 + rng:NextNumber() * 0.8
	part(parent, "Stem", Vector3.new(0.14, height, 0.14), base * CFrame.new(0, height / 2, 0), Color3.fromRGB(70, 130, 50))
	local head = base * CFrame.new(0, height, 0) * CFrame.Angles(math.rad(-12), math.rad(rng:NextNumber() * 360), 0) * CFrame.Angles(0, math.rad(90), 0)
	part(parent, "Petals", Vector3.new(0.12, 1.4, 1.4), head, Color3.fromRGB(255, 205, 40), CYLINDER, PLASTIC)
	part(parent, "Centre", Vector3.new(0.2, 0.75, 0.75), head * CFrame.new(-0.08, 0, 0), Color3.fromRGB(95, 60, 30), CYLINDER, PLASTIC)
end

local DECOR = { fern = fern, lavender = lavender, sunflower = sunflower }
local DECOR_ORDER = { "fern", "lavender", "sunflower" }
local DEFAULT_DECOR = { fern = 1, lavender = 1 }
local TREES = { "Olive", "Acacia", "Cypress" } -- (2026-12-30) desert trees; the same order as before, so saved worlds keep theirs in place
local BUSHES = { "Bush", "BerryBush" }

local function seed(zoneIndex, key)
	return key + zoneIndex * 1000003
end

-- The centre of a cell.
function Decor.centre(zone, key)
	local column, row = key // Decor.KEY, key % Decor.KEY
	return zone.min.X + (column + 0.5) * CELL, zone.min.Y + (row + 0.5) * CELL
end

-- What else grows in a cell besides grass: "Tree" or "Bush" (with the model name and its offset in the cell),
-- "decor" (a fern, lavender or sunflower, chosen in Decor.build), or nil.
function Decor.plan(zoneIndex, key, style)
	local rng = Random.new(seed(zoneIndex, key) + 7)
	local treeChance = style.treeChance or settings.TreeChance
	local bushChance = style.bushChance or settings.BushChance
	local decorChance = style.decorChance or settings.DecorChance
	local roll = rng:NextNumber()
	local ox, oz = (rng:NextNumber() - 0.5) * (CELL - 0.6), (rng:NextNumber() - 0.5) * (CELL - 0.6)
	if roll < treeChance then
		local list = style.trees or TREES
		return "Tree", list[rng:NextInteger(1, #list)], ox, oz
	elseif roll < treeChance + bushChance then
		local list = style.bushes or BUSHES
		return "Bush", list[rng:NextInteger(1, #list)], ox, oz
	elseif roll < treeChance + bushChance + decorChance then
		return "decor"
	end
	return nil
end

-- Builds a cell's grass and flowers (and its fern, lavender or sunflower) into `parent`, standing at height y.
function Decor.build(parent, zoneIndex, key, cx, cz, y, style)
	-- (2026-12-06) the Blender wildflower meadow (Vegetation) once its library is imported; the part grass below is the
	-- fallback until then
	if Vegetation.ready() then
		Vegetation.build(parent, seed(zoneIndex, key), zoneIndex, cx, cz, y, style)
		return
	end
	local rng = Random.new(seed(zoneIndex, key))
	local function spot()
		return CFrame.new(cx + (rng:NextNumber() - 0.5) * (CELL - 0.6), y - 0.05, cz + (rng:NextNumber() - 0.5) * (CELL - 0.6))
	end
	-- Grass: sprigs of one kind, chosen by smooth noise so the kinds meet in natural drifts (the terrain's own grass
	-- covers the ground between them).
	local kinds = style.grass or { 1, 2, 3 }
	local noise = math.noise(cx / 60, cz / 60, zoneIndex * 7.3)
	local kind = settings.Grass[kinds[math.clamp(math.floor((noise + 0.5) * #kinds) + 1, 1, #kinds)]]
	for _ = 1, kind.tufts do
		if rng:NextNumber() < 0.7 then
			sprig(parent, rng, spot(), kind)
		end
	end
	-- Now and then a clover, a broad-leaved plant or a mushroom.
	local extra = rng:NextNumber()
	if extra < 0.14 then
		clover(parent, rng, spot())
	elseif extra < 0.24 then
		leafy(parent, rng, spot())
	elseif extra < 0.26 then
		mushroom(parent, rng, spot())
	elseif extra < 0.33 then
		seedHeads(parent, rng, spot())
	elseif extra < 0.37 then
		dandelion(parent, rng, spot())
	elseif extra < 0.41 then
		succulent(parent, rng, spot())
	end
	if rng:NextNumber() < (style.flowerChance or settings.FlowerChance) then
		local colors = style.flowers or settings.FlowerColors
		for _ = 1, rng:NextInteger(1, 3) do
			flower(parent, rng, spot(), colors)
		end
	end
	if Decor.plan(zoneIndex, key, style) == "decor" then
		local weights = style.decor or DEFAULT_DECOR
		local sum = 0
		for _, name in DECOR_ORDER do
			sum += weights[name] or 0
		end
		local chosen = rng:NextNumber() * sum
		for _, name in DECOR_ORDER do
			chosen -= weights[name] or 0
			if chosen <= 0 and (weights[name] or 0) > 0 then
				DECOR[name](parent, rng, spot())
				break
			end
		end
	end
end

-- Cells travel to the screens packed 6 bytes each: zone index (1 byte) and key (3 bytes), then height in tenths of a
-- stud (signed 2 bytes).
Decor.PACKED = 6
function Decor.pack(cells)
	local buf = buffer.create(#cells * Decor.PACKED)
	for index, cell in cells do
		local at = (index - 1) * Decor.PACKED
		buffer.writeu32(buf, at, cell[1] * 16777216 + cell[2])
		buffer.writei16(buf, at + 4, math.clamp(math.round(cell[3] * 10), -32768, 32767))
	end
	return buf
end

function Decor.unpack(buf, each)
	for at = 0, buffer.len(buf) - Decor.PACKED, Decor.PACKED do
		local word = buffer.readu32(buf, at)
		each(word // 16777216, word % 16777216, buffer.readi16(buf, at + 4) / 10)
	end
end

return Decor
