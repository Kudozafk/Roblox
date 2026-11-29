-- Decor: the look of a restored 4x4 cell, shared by the server and the screen. Every cell's look comes from its own
-- seed (zone and cell key), so it is the same every time it is built: on any screen, after streaming out and back in,
-- and on any server. The server plants the bushes and trees (Restore, Decor.plan); each screen builds the grass,
-- flowers, ferns, lavender and sunflowers near its camera (GroundDecor, Decor.build). Placeholder shapes made of parts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Water.Config)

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

local function tuft(parent, rng, base, kind)
	local height = kind.height[1] + rng:NextNumber() * (kind.height[2] - kind.height[1])
	local color = kind.color:Lerp(Color3.fromRGB(55, 115, 40), rng:NextNumber() * 0.5)
	local cf = base * CFrame.new(0, height / 2 - 0.05, 0) * CFrame.Angles(0, rng:NextNumber() * math.pi, 0)
	for index = 0, 1 do
		part(parent, "Blade", Vector3.new(kind.width, height, 0.07), cf * CFrame.Angles(0, index * math.pi / 2, 0), color)
	end
end

local function flower(parent, rng, base, colors)
	local height = 0.8 + rng:NextNumber() * 0.7
	part(parent, "Stem", Vector3.new(0.1, height, 0.1), base * CFrame.new(0, height / 2, 0), Color3.fromRGB(70, 130, 50))
	part(parent, "Petals", Vector3.new(0.6, 0.6, 0.6), base * CFrame.new(0, height + 0.1, 0), colors[rng:NextInteger(1, #colors)], BALL, PLASTIC)
	part(parent, "Centre", Vector3.new(0.28, 0.28, 0.28), base * CFrame.new(0, height + 0.35, 0), Color3.fromRGB(255, 214, 70), BALL, PLASTIC)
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
local TREES = { "Oak", "Birch", "Pine" }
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
	local rng = Random.new(seed(zoneIndex, key))
	local function spot()
		return CFrame.new(cx + (rng:NextNumber() - 0.5) * (CELL - 0.6), y - 0.05, cz + (rng:NextNumber() - 0.5) * (CELL - 0.6))
	end
	-- Grass: patches of one kind, chosen by smooth noise so the kinds meet in natural drifts.
	local kinds = style.grass or { 1, 2, 3 }
	local noise = math.noise(cx / 60, cz / 60, zoneIndex * 7.3)
	local kind = settings.Grass[kinds[math.clamp(math.floor((noise + 0.5) * #kinds) + 1, 1, #kinds)]]
	for _ = 1, kind.tufts do
		tuft(parent, rng, spot(), kind)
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
