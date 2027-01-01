-- OutroLake: the canyon's river and lake (bottom right of the map) as terrain water. The ground is never changed: only the
-- water in it, from a map of 4 x 4 columns made from the terrain (L the lake, C the channel under the bridge, U the river
-- above the cliff). The server fills it for good when the outro has been watched (OutroServer); in the film each screen fills
-- it by itself, as slowly as the picture wants.
local Lake = {}
Lake.__index = Lake
local CELL = 4
local X0, Z0 = 540, 500 -- the first column's corner
local MASK = "118./46.4L68./37.16L65./31.26L61./29.29L60./28.31L59./27.33L58./25.39L54./24.41L53./23.43L52./22.45L51./21.48L49./21.49L48./20.51L47./19.53L46./19.56L43./18.57L43./17.61L40./17.62L39./15.64L39./15.64L39./14.64L40./14.64L40./14.60L44./13.60L45./12.61L45./12.61L45./11.63L44./8.66L44./8.66L44./8.67L43./8.74L36./8.74L36./8.74L36./8.74L36./7.75L36./7.75L36./7.66L5.4L36./7.65L46./7.65L46./7.5L1.59L46./8.3L3.57L47./14.57L47./15.56L47./16.55L47./17.54L47./17.54L47./18.53L47./19.50L49./19.49L50./20.48L50./21.48L49./22.48L48./23.48L47./24.48L46./25.48L45./26.48L44./29.35L1.10L43./32.33L1.9L43./38.16L3.8L2.8L43./41.9L8.8L2.5L8.2C35./59.7L14.4C2.2C30./59.8L12.10C29./60.8L10.11C29./60.8L9.13C28./61.8L7.15C27./61.8L6.17C26./61.8L5.20C24./62.7L5.21C23./63.6L5.22C22./64.4L5.24C21./73.25C20./74.25C19./74.26C18./73.28C17./74.28C16./76.27C15./77.26C15./78.25C15./79.24C15./79.23C16./80.14C1.6C11.1U5./81.19C11.2U5./82.17C2.2U7.3U5./83.15C2.4U5.4U5./84.13C2.6U3.5U5./85.11C2.8U1.7U4./86.9C2.17U4./87.7C2.18U4./89.3C3.19U4./96.18U4./97.17U4./98.16U4./99.15U4./99.15U4./99.16U3./99.16U3./99.16U3./99.17U2./100.17U1./100.17U1./100.18U/100.18U/100.18U/100.18U/100.17U1./101.10U7." -- each row: how many columns, then their letter
Lake.LEVEL = 10.6
Lake.UPPER = 101.3
-- the river's axis: from the cliff's edge (EDGE) down to the lake. s: studs from the edge, below 0 is downstream
Lake.EDGE = Vector3.new(936, 0, 836)
Lake.UP = Vector3.new(math.sqrt(0.5), 0, math.sqrt(0.5)) -- upstream, away from the lake
Lake.SIDE = Vector3.new(math.sqrt(0.5), 0, -math.sqrt(0.5))
local PROFILE = { { -119, 24.4 }, { -112, 24.6 }, { -82, 25.6 }, { -60, 27.4 }, { -50, 28.4 }, { -30, 29.4 }, { 0, 29.4 } }
-- the channel's water level at s
function Lake.channel(s)
	for i = 2, #PROFILE do
		local a, b = PROFILE[i - 1], PROFILE[i]
		if s <= b[1] then
			return a[2] + (b[2] - a[2]) * math.clamp((s - a[1]) / (b[1] - a[1]), 0, 1)
		end
	end
	return PROFILE[#PROFILE][2]
end
function Lake.at(s, side, y)
	return Lake.EDGE + Lake.UP * s + Lake.SIDE * side + Vector3.new(0, y, 0)
end

local BOXES = { L = { -8, 12 }, C = { 16, 32 }, U = { 92, 104 } } -- the heights each part lives in
local columns -- [letter] = { x0, z0, nx, nz, y0, ny, list = { ix, iz, s } }
local covered -- [column key] = letter
local function read()
	if columns then
		return
	end
	columns, covered = {}, {}
	local all = { L = {}, C = {}, U = {} }
	for row, text in string.split(MASK, "/") do
		local x = 0
		for count, letter in text:gmatch("(%d+)(%D)") do
			for _ = 1, tonumber(count) do
				if letter ~= "." then
					table.insert(all[letter], { x, row - 1 })
					covered[x * 1000 + row - 1] = letter
				end
				x += 1
			end
		end
	end
	for letter, list in all do
		local ax, bx, az, bz = math.huge, 0, math.huge, 0
		for _, c in list do
			ax, bx, az, bz = math.min(ax, c[1]), math.max(bx, c[1]), math.min(az, c[2]), math.max(bz, c[2])
		end
		local y0, y1 = BOXES[letter][1], BOXES[letter][2]
		local box = { x0 = X0 + ax * CELL, z0 = Z0 + az * CELL, nx = bx - ax + 1, nz = bz - az + 1, y0 = y0, ny = (y1 - y0) / CELL, list = {} }
		for _, c in list do
			local wx, wz = X0 + (c[1] + 0.5) * CELL - Lake.EDGE.X, Z0 + (c[2] + 0.5) * CELL - Lake.EDGE.Z
			table.insert(box.list, { c[1] - ax + 1, c[2] - az + 1, wx * Lake.UP.X + wz * Lake.UP.Z })
		end
		box.region = Region3.new(Vector3.new(box.x0, y0, box.z0), Vector3.new(box.x0 + box.nx * CELL, y1, box.z0 + box.nz * CELL))
		columns[letter] = box
	end
end

-- the letter of the water over (x, z) when all is full, or nil
function Lake.over(x, z)
	read()
	return covered[(x - X0) // CELL * 1000 + (z - Z0) // CELL]
end
-- is a thing standing at (x, y, z) under the lake or the river when they are full?
function Lake.drowns(x, y, z)
	local letter = Lake.over(x, z)
	if letter == "L" then
		return y < Lake.LEVEL - 0.3
	elseif letter == "C" then
		return y < 29
	end
	return letter == "U" and y < Lake.UPPER - 0.3
end

local function write(letter, level) -- level(s) -> the height of the water there
	local box = columns[letter]
	local liquid = table.create(box.nx)
	for ix = 1, box.nx do
		local plane = table.create(box.ny)
		for iy = 1, box.ny do
			plane[iy] = table.create(box.nz, 0)
		end
		liquid[ix] = plane
	end
	for _, c in box.list do
		local top = level(c[3])
		if top then
			local plane = liquid[c[1]]
			for iy = 1, box.ny do
				local part = (top - (box.y0 + (iy - 1) * CELL)) / CELL
				if part <= 0.01 then
					break
				end
				plane[iy][c[2]] = math.min(part, 1)
			end
		end
	end
	workspace.Terrain:WriteVoxelChannels(box.region, CELL, { LiquidOccupancy = liquid })
end

-- lake: the lake's level (nil: dry). front: how far down the channel the river has come (s; nil: dry). upper: 0..1
function Lake.set(lake, front, upper)
	read()
	write("L", function()
		return lake
	end)
	Lake.river(front, upper)
end
function Lake.lake(level)
	read()
	write("L", function()
		return level
	end)
end
function Lake.river(front, upper)
	read()
	write("C", function(s)
		if not front or s < front then
			return nil
		end
		return Lake.channel(s) - 3 * math.clamp(1 - (s - front) / 14, 0, 1) -- the first water is shallow
	end)
	write("U", function()
		return if upper and upper > 0 then 96.5 + (Lake.UPPER - 96.5) * upper else nil
	end)
end
function Lake.fill()
	Lake.set(Lake.LEVEL, -200, 1)
end
function Lake.dry()
	Lake.set(nil, nil, nil)
end
return Lake
