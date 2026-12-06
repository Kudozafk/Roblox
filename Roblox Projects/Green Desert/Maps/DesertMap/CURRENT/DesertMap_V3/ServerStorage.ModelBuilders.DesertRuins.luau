-- DesertRuins builder (2026-11-29): the ruins of the reference picture "Desert_map_v1", built with DesertMap's helpers.
--   amphitheatre: the colosseum on the north-west plateau (arena, 11 rows of seats, a two-storey arcade, a fallen side)
--   eastCity: a long colonnade, temples, houses, stairs and the round sunken plaza (north-east)
--   westCity: a temple on its terrace, two long colonnaded streets, a gate arch, houses and stairs (west)
--   quarry: the south-east canyon's quarry pit (cut blocks, a ruined wall, scattered stones)
-- Every piece is its own Model under Workspace.Map.Landmarks.<Group>; the ground under each is painted Slate.
-- Usage (Edit): local R = require(this); R.amphitheatre(D) ... (D = require(DesertMap))
local R = {}
local M = Enum.Material
local rgb = Color3.fromRGB

local function kit(D)
	return D.part, D.rand, D.pick, D.rng, D.STONE, D.ground, D.model
end

-- ---------- pieces ----------
-- a column of drums on a base; broken ones are short with drums fallen beside them. Returns its top and whether whole.
function R.column(D, parent, x, z, height, r, broken, baseY)
	local part, rand, pick, rng, STONE, ground, model = kit(D)
	local gy = baseY or ground(x, z)
	local g = model("Column", parent)
	part({ Name = "Plinth", Size = Vector3.new(r * 3.42, 1.2, r * 3.42), CFrame = CFrame.new(x, gy - 1.35, z) * CFrame.Angles(0, rand(-0.07, 0.07), 0), Color = STONE[3] }, g)
	part({ Name = "Base", Size = Vector3.new(r * 2.9, 2.2, r * 2.9), CFrame = CFrame.new(x, gy + 0.1, z), Color = STONE[2] }, g)
	part({ Name = "Torus", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.9, r * 2.5, r * 2.5), CFrame = CFrame.new(x, gy + 1.6, z) * CFrame.Angles(0, 0, math.pi / 2), Color = STONE[1] }, g)
	local h = if broken then height * rand(0.18, 0.7) else height
	local drums = math.max(1, math.floor(h / 4.5))
	local dh = h / drums
	local y = gy + 2
	for i = 1, drums do
		local d = r * 2 * (1 - 0.1 * i / drums)
		part({ Name = "Drum", Shape = Enum.PartType.Cylinder, Size = Vector3.new(dh + 0.02, d, d), CFrame = CFrame.new(x, y + dh / 2, z) * CFrame.Angles(0, rand(0, 6.28), math.pi / 2), Color = pick(STONE) }, g)
		y += dh
	end
	if not broken then
		local td = r * 2 * 0.9
		part({ Name = "Necking", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.7, td * 1.08, td * 1.08), CFrame = CFrame.new(x, y - 0.9, z) * CFrame.Angles(0, 0, math.pi / 2), Color = STONE[2] }, g)
		part({ Name = "Echinus", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, r * 2.3, r * 2.3), CFrame = CFrame.new(x, y + 0.5, z) * CFrame.Angles(0, 0, math.pi / 2), Color = STONE[2] }, g)
		part({ Name = "Abacus", Size = Vector3.new(r * 3, 1, r * 3), CFrame = CFrame.new(x, y + 1.5, z), Color = STONE[1] }, g)
		y += 2
	else
		for _ = 1, rng:NextInteger(1, 3) do
			local a, dd = rand(0, 6.28), rand(r * 2.2, r * 7)
			local fx, fz = x + math.cos(a) * dd, z + math.sin(a) * dd
			part({ Name = "FallenDrum", Shape = Enum.PartType.Cylinder, Size = Vector3.new(rand(3.5, 5), r * 1.9, r * 1.9), CFrame = CFrame.new(fx, ground(fx, fz) + r * 0.8, fz) * CFrame.Angles(0, a, 0) * CFrame.Angles(rand(0, 6.28), 0, 0), Color = pick(STONE) }, g)
		end
	end
	D.stone(x, z, r * 4, r * 4)
	return y, not broken, g
end

-- a beam (architrave and frieze) from one column top to another
function R.beam(D, parent, a, b, depth)
	local part, rand, pick, rng, STONE = kit(D)
	local mid = (a + b) / 2
	local len = (b - a).Magnitude + depth * 0.7
	local cf = CFrame.lookAt(mid, b) * CFrame.Angles(0, math.pi / 2, 0)
	part({ Name = "Architrave", Size = Vector3.new(len, 2.4, depth), CFrame = cf * CFrame.new(0, 1.2, 0), Color = STONE[2] }, parent)
	part({ Name = "Frieze", Size = Vector3.new(len, 2, depth * 0.9), CFrame = cf * CFrame.new(0, 3.4, 0), Color = pick(STONE) }, parent)
	part({ Name = "Cornice", Size = Vector3.new(len + 0.8, 0.8, depth + 1.2), CFrame = cf * CFrame.new(0, 4.8, 0), Color = STONE[4] }, parent)
end

-- a ruined house: floor and broken walls with a doorway
function R.house(D, parent, x, z, w, d, yaw, maxH, baseY)
	local part, rand, pick, rng, STONE, ground, model = kit(D)
	local g = model("House", parent)
	local gy = baseY or ground(x, z)
	local cf = CFrame.new(x, gy, z) * CFrame.Angles(0, yaw, 0)
	part({ Name = "Floor", Size = Vector3.new(w, 3, d), CFrame = cf * CFrame.new(0, -1.1, 0), Color = STONE[3] }, g)
	local door = rng:NextInteger(1, 4)
	local seed = rand(0, 100)
	for si, s in { { w, d / 2, 0 }, { w, -d / 2, 0 }, { d, w / 2, 90 }, { d, -w / 2, 90 } } do
		local len, off, rot = s[1], s[2], s[3]
		local sf = cf * CFrame.Angles(0, math.rad(rot), 0) * CFrame.new(0, 0, off)
		local n = math.max(1, math.floor(len / 3.5))
		local sl = len / n
		for i = 0, n - 1 do
			local xx = -len / 2 + sl * (i + 0.5)
			if not (si == door and math.abs(xx) < 2.6) then
				local k = math.clamp(0.45 + 0.95 * math.noise(seed + i * 0.33, si * 1.7, 5), 0.08, 1)
				local h = maxH * k
				part({ Name = "Wall", Size = Vector3.new(sl + 0.04, h + 1, 1.8), CFrame = sf * CFrame.new(xx, h / 2 - 0.1, 0), Color = pick(STONE) }, g)
			end
		end
	end
	-- a couple of fallen blocks
	for _ = 1, rng:NextInteger(1, 3) do
		local p = cf * CFrame.new(rand(-w / 2 - 4, w / 2 + 4), 0, rand(-d / 2 - 4, d / 2 + 4))
		part({ Name = "Block", Size = Vector3.new(rand(2, 3.5), rand(1.5, 2.5), rand(2, 3.5)), CFrame = CFrame.new(p.X, ground(p.X, p.Z) + 0.7, p.Z) * CFrame.Angles(rand(-0.3, 0.3), rand(0, 3), rand(-0.3, 0.3)), Color = pick(STONE) }, g)
	end
	if not baseY then
		local s = math.max(w, d) + 6
		D.stone(x, z, s, s)
	end
	return g
end

-- steps that follow the ground from one spot to another
function R.stairs(D, parent, x0, z0, x1, z1, width, yTo)
	local part, rand, pick, rng, STONE, ground, model = kit(D)
	local g = model("Stairs", parent)
	local from, to = Vector3.new(x0, 0, z0), Vector3.new(x1, 0, z1)
	local dir = (to - from).Unit
	local len = (to - from).Magnitude
	local n = math.max(2, math.floor(len / 2.4))
	local y0 = ground(x0, z0)
	local y1 = yTo or ground(x1, z1)
	for i = 0, n - 1 do
		local t = (i + 0.5) / n
		local p = from + dir * (len * t)
		local top = math.max(ground(p.X, p.Z) + 0.3, y0 + (y1 - y0) * (i + 1) / n)
		local cf = CFrame.lookAt(Vector3.new(p.X, top - 3, p.Z), Vector3.new(p.X + dir.X, top - 3, p.Z + dir.Z))
		part({ Name = "Step", Size = Vector3.new(width, 6, len / n + 0.15), CFrame = cf, Color = if i % 2 == 0 then STONE[1] else STONE[2] }, g)
	end
	local mid = (from + to) / 2
	D.stone(mid.X, mid.Z, math.abs(to.X - from.X) + width + 4, math.abs(to.Z - from.Z) + width + 4)
	return g
end

-- a temple: stepped podium, a ring of columns (some broken, some with their beams) and a ruined inner room
function R.temple(D, parent, x, z, w, d, yaw, colH, brokenShare)
	local part, rand, pick, rng, STONE, ground, model = kit(D)
	local g = model("Temple", parent)
	local gy = ground(x, z)
	local cf = CFrame.new(x, gy, z) * CFrame.Angles(0, yaw, 0)
	for s = 0, 3 do
		local grow = (3 - s) * 2.2
		local top = 1.2 * (s + 1)
		part({ Name = "Podium", Size = Vector3.new(w + grow, top + 8, d + grow), CFrame = cf * CFrame.new(0, top - (top + 8) / 2, 0), Color = STONE[(s % 3) + 1] }, g)
	end
	local floorY = gy + 4.8
	local tops = {}
	local nx, nz = math.max(2, math.floor(w / 8.5) + 1), math.max(2, math.floor(d / 8.5) + 1)
	local ring = {}
	for i = 0, nx - 1 do
		table.insert(ring, Vector2.new(-w / 2 + 2.5 + (w - 5) * i / (nx - 1), -d / 2 + 2.5))
	end
	for j = 1, nz - 1 do
		table.insert(ring, Vector2.new(w / 2 - 2.5, -d / 2 + 2.5 + (d - 5) * j / (nz - 1)))
	end
	for i = nx - 2, 0, -1 do
		table.insert(ring, Vector2.new(-w / 2 + 2.5 + (w - 5) * i / (nx - 1), d / 2 - 2.5))
	end
	for j = nz - 2, 1, -1 do
		table.insert(ring, Vector2.new(-w / 2 + 2.5, -d / 2 + 2.5 + (d - 5) * j / (nz - 1)))
	end
	for i, p in ring do
		local wp = cf * CFrame.new(p.X, 0, p.Y)
		local top, whole = R.column(D, g, wp.X, wp.Z, colH, 1.7, rng:NextNumber() < brokenShare, floorY)
		tops[i] = whole and Vector3.new(wp.X, top, wp.Z) or false
	end
	for i = 1, #ring do
		local a, b = tops[i], tops[i % #ring + 1]
		if a and b and rng:NextNumber() < 0.8 then
			R.beam(D, g, a, b, 3.6)
		end
	end
	R.house(D, g, x, z, w * 0.5, d * 0.55, yaw, colH * 0.55, floorY)
	-- the front stairs
	local front = cf * CFrame.new(0, 0, -d / 2 - 4)
	local s = math.max(w, d) + 14
	D.stone(x, z, s, s)
	return g, front
end

-- a colonnaded street from (x0, z0) to (x1, z1): two rows of columns, beams on the standing runs, paving between
function R.colonnade(D, parent, x0, z0, x1, z1, gap, spacing, colH, brokenShare)
	local part, rand, pick, rng, STONE, ground, model = kit(D)
	local g = model("Colonnade", parent)
	local from, to = Vector3.new(x0, 0, z0), Vector3.new(x1, 0, z1)
	local len = (to - from).Magnitude
	local dir = (to - from).Unit
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local n = math.floor(len / spacing)
	for _, sgn in { -1, 1 } do
		local prev
		local row = model("Row", g)
		for i = 0, n do
			local p = from + dir * (i * spacing) + side * (sgn * gap / 2)
			local top, whole = R.column(D, row, p.X, p.Z, colH, 1.6, rng:NextNumber() < brokenShare)
			local here = whole and Vector3.new(p.X, top, p.Z) or nil
			if prev and here and math.abs(prev.Y - here.Y) < 3 and rng:NextNumber() < 0.75 then
				R.beam(D, row, prev, here, 3.4)
			end
			prev = here
		end
	end
	-- paving, a slab every 4 studs with gaps where it has broken up
	local pave = model("Paving", g)
	for i = 0, math.floor(len / 4) do
		for j = -1, 1 do
			if rng:NextNumber() < 0.82 then
				local p = from + dir * (i * 4 + 2) + side * (j * (gap - 4) / 3)
				local y = ground(p.X, p.Z)
				part({ Name = "Slab", Size = Vector3.new((gap - 4) / 3 - 0.2, 2, 3.8), CFrame = CFrame.lookAt(Vector3.new(p.X, y - 0.6, p.Z), Vector3.new(p.X + dir.X, y - 0.6, p.Z + dir.Z)) * CFrame.Angles(rand(-0.02, 0.02), 0, rand(-0.02, 0.02)), Color = pick(STONE) }, pave)
			end
		end
		if i % 3 == 0 then
			local p = from + dir * (i * 4 + 2)
			D.stone(p.X, p.Z, gap + 4, gap + 4)
		end
	end
	return g
end

-- an arch: two piers, a round arch of stones and an attic on top
function R.arch(D, parent, x, z, yaw, span, height, depth)
	local part, rand, pick, rng, STONE, ground, model = kit(D)
	local g = model("Arch", parent)
	local gy = ground(x, z)
	local cf = CFrame.new(x, gy, z) * CFrame.Angles(0, yaw, 0)
	local pw = 7
	local spring = height - span / 2 - 4
	for _, s in { -1, 1 } do
		part({ Name = "Pier", Size = Vector3.new(pw, height + 4, depth), CFrame = cf * CFrame.new(s * (span / 2 + pw / 2), (height + 4) / 2 - 3, 0), Color = STONE[2] }, g)
		part({ Name = "Impost", Size = Vector3.new(pw + 1, 1, depth + 1), CFrame = cf * CFrame.new(s * (span / 2 + pw / 2), spring, 0), Color = STONE[4] }, g)
	end
	local hw = span / 2
	local strips = 11
	for i = 0, strips - 1 do
		local xx = -hw + span * (i + 0.5) / strips
		local edge = math.max(math.abs(xx) - span / strips / 2, 0)
		local bottom = spring + math.sqrt(hw * hw - edge * edge)
		part({ Name = "Voussoir", Size = Vector3.new(span / strips + 0.05, height - bottom, depth), CFrame = cf * CFrame.new(xx, (bottom + height) / 2, 0), Color = pick(STONE) }, g)
	end
	part({ Name = "Attic", Size = Vector3.new(span + pw * 2 + 2, 4, depth + 1), CFrame = cf * CFrame.new(0, height + 2, 0), Color = STONE[1] }, g)
	part({ Name = "Cornice", Size = Vector3.new(span + pw * 2 + 3.5, 1, depth + 2.4), CFrame = cf * CFrame.new(0, height + 0.3, 0), Color = STONE[4] }, g)
	D.stone(x, z, span + pw * 2 + 6, span + pw * 2 + 6)
	return g
end

-- ---------- the amphitheatre ----------
function R.amphitheatre(D)
	local part, rand, pick, rng, STONE, ground, model = kit(D)
	local root = D.landmarks("Amphitheatre")
	local AX, AZ = -700, -790
	local gy = ground(AX, AZ)
	local N = 44
	local R0 = 50
	local TIERS, DEPTH, RISE = 11, 7, 3.2
	local wallIn = R0 + 3 + TIERS * DEPTH
	local WALL_T, WALL_H = 8, 46
	local gateA = math.atan2(-66 - AZ, 16 - AX)
	local ruinA = gateA + math.pi * 0.8
	local h = math.pi / N
	local function diff(a, b)
		return math.abs((a - b + math.pi) % (2 * math.pi) - math.pi)
	end
	local function at(a, r, y)
		local p = Vector3.new(AX + math.cos(a) * r, y, AZ + math.sin(a) * r)
		return CFrame.lookAt(p, p + Vector3.new(math.cos(a), 0, math.sin(a)))
	end
	-- the arena's packed sand, darker than the desert
	local arena = Region3.new(Vector3.new(AX - R0, gy - 8, AZ - R0), Vector3.new(AX + R0, gy + 8, AZ + R0)):ExpandToGrid(4)
	workspace.Terrain:ReplaceMaterial(arena, 4, M.Sand, M.Ground)
	local count = 0
	for i = 0, N - 1 do
		local a = (i + 0.5) / N * math.pi * 2
		local seg = model("Bay" .. i, root)
		local gate = diff(a, gateA) < 0.11
		local ruin = diff(a, ruinA)
		local keepTiers = TIERS
		if ruin < 0.7 then
			keepTiers = math.floor(TIERS * (0.15 + 0.85 * (ruin / 0.7) ^ 1.5))
		end
		-- the podium wall round the arena
		if not gate then
			part({ Name = "Podium", Size = Vector3.new(2 * (R0 + 3) * math.tan(h) + 0.3, 7, 3), CFrame = at(a, R0 + 1.5, gy + 1.5), Color = STONE[3] }, seg)
		end
		-- the seats: each row a solid step
		if not gate then
			for k = 0, keepTiers - 1 do
				local rin = R0 + 3 + k * DEPTH
				local top = gy + 4 + (k + 1) * RISE
				local bottom = gy - 3
				part({ Name = "Seats", Size = Vector3.new(2 * (rin + DEPTH) * math.tan(h) + 0.3, top - bottom, DEPTH), CFrame = at(a, rin + DEPTH / 2, (top + bottom) / 2), Color = if (k + i) % 2 == 0 then STONE[1] else STONE[4] }, seg)
				part({ Name = "SeatLip", Size = Vector3.new(2 * (rin + DEPTH) * math.tan(h) + 0.3, 0.6, 1.2), CFrame = at(a, rin + 0.6, top + 0.3), Color = STONE[2] }, seg)
			end
		else
			-- the gate's paved passage through the seats
			part({ Name = "Passage", Size = Vector3.new(2 * wallIn * math.tan(h) + 0.3, 2, wallIn - R0 + WALL_T), CFrame = at(a, (R0 + wallIn + WALL_T) / 2, gy - 0.7), Color = STONE[3] }, seg)
		end
		-- the outer arcade: a pier at the bay's start, two storeys of arches, the attic
		local rc = wallIn + WALL_T / 2
		local b = i / N * math.pi * 2
		local chord = 2 * rc * math.sin(h)
		local pierH = if ruin < 0.75 then WALL_H * (0.2 + 0.8 * (ruin / 0.75)) * rand(0.6, 1) else WALL_H
		part({ Name = "Pier", Size = Vector3.new(4.4, pierH + 3, WALL_T + 1), CFrame = at(b, rc, gy - 3 + (pierH + 3) / 2), Color = STONE[2] }, seg)
		local bay = at(a, rc, gy)
		local hw = (chord - 4.4) / 2
		local levels = { { rect = 13, band = 24 }, { rect = 31, band = 42 } }
		for li, lv in levels do
			if lv.band <= pierH + 1 then
				local strips = 7
				for s = 0, strips - 1 do
					local xx = -hw + 2 * hw * (s + 0.5) / strips
					local edge = math.max(math.abs(xx) - hw / strips, 0)
					local bottom = lv.rect + math.sqrt(math.max(hw * hw - edge * edge, 0))
					part({ Name = "Arch", Size = Vector3.new(2 * hw / strips + 0.05, lv.band - bottom, WALL_T), CFrame = bay * CFrame.new(xx, (bottom + lv.band) / 2, 0), Color = pick(STONE) }, seg)
				end
				part({ Name = "Ledge", Size = Vector3.new(chord + 0.4, 1, WALL_T + 1.4), CFrame = bay * CFrame.new(0, lv.band + 0.5, 0), Color = STONE[4] }, seg)
			end
		end
		if pierH >= WALL_H - 0.5 then
			part({ Name = "Attic", Size = Vector3.new(chord + 0.4, WALL_H - 42.5, WALL_T), CFrame = bay * CFrame.new(0, (42.5 + WALL_H) / 2 + 0.5, 0), Color = STONE[1] }, seg)
		end
		-- rubble where it fell
		if ruin < 0.8 then
			for _ = 1, rng:NextInteger(3, 7) do
				local r = rand(R0 + 10, wallIn + 40)
				local aa = a + rand(-h, h)
				local x, z = AX + math.cos(aa) * r, AZ + math.sin(aa) * r
				local s = rand(2.5, 6)
				part({ Name = "Rubble", Size = Vector3.new(s, s * rand(0.5, 0.9), s * rand(0.7, 1.3)), CFrame = CFrame.new(x, ground(x, z) + s * 0.3, z) * CFrame.Angles(rand(-0.5, 0.5), rand(0, 3), rand(-0.5, 0.5)), Color = pick(STONE) }, seg)
			end
		end
		-- stone under it all
		for r = R0, wallIn + WALL_T, 8 do
			D.stone(AX + math.cos(a) * (r + 4), AZ + math.sin(a) * (r + 4), 12, 12)
		end
		count += #seg:GetChildren()
		if i % 4 == 3 then
			task.wait()
		end
	end
	D.reserve(AX, AZ, wallIn + 22)
	return ("amphitheatre: %d parts, gate at %d deg"):format(count, math.deg(gateA))
end

-- ---------- the east city ----------
function R.eastCity(D)
	local part, rand, pick, rng, STONE, ground, model = kit(D)
	local root = D.landmarks("EastCity")
	-- the long colonnade along the north terrace, and a second, shorter one below it
	R.colonnade(D, root, 420, -790, 700, -760, 20, 13, 26, 0.25)
	R.colonnade(D, root, 380, -620, 560, -640, 18, 12, 22, 0.4)
	-- temples
	R.temple(D, root, 640, -560, 34, 52, math.rad(-8), 24, 0.35)
	R.temple(D, root, 430, -470, 26, 38, math.rad(12), 20, 0.5)
	-- the round plaza: rings of steps down to a paved floor, a red stone disc in the middle, a ring of columns
	local PX, PZ = 720, -260
	local plaza = model("RoundPlaza", root)
	local py = ground(PX, PZ)
	local rings = { { r0 = 0, r1 = 34, top = py + 0.2 }, { r0 = 34, r1 = 38, top = py + 1.2 }, { r0 = 38, r1 = 42, top = py + 2.2 }, { r0 = 42, r1 = 46, top = py + 3.2 }, { r0 = 46, r1 = 52, top = py + 4.2 } }
	for ri, ring in rings do
		if ring.r0 == 0 then
			part({ Name = "Floor", Shape = Enum.PartType.Cylinder, Size = Vector3.new(6, ring.r1 * 2 + 1, ring.r1 * 2 + 1), CFrame = CFrame.new(PX, ring.top - 3, PZ) * CFrame.Angles(0, 0, math.pi / 2), Color = STONE[3] }, plaza)
		else
			local N = 40
			for i = 0, N - 1 do
				local a = (i + 0.5) / N * math.pi * 2
				local rc = (ring.r0 + ring.r1) / 2
				local p = Vector3.new(PX + math.cos(a) * rc, ring.top - 4, PZ + math.sin(a) * rc)
				part({ Name = "Step", Size = Vector3.new(2 * ring.r1 * math.tan(math.pi / N) + 0.2, 8, ring.r1 - ring.r0), CFrame = CFrame.lookAt(p, p + Vector3.new(math.cos(a), 0, math.sin(a))), Color = if ri % 2 == 0 then STONE[1] else STONE[2] }, plaza)
			end
		end
	end
	part({ Name = "Disc", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 22, 22), CFrame = CFrame.new(PX, py + 0.55, PZ) * CFrame.Angles(0, 0, math.pi / 2), Material = M.Slate, Color = rgb(150, 82, 56) }, plaza)
	part({ Name = "DiscRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 25, 25), CFrame = CFrame.new(PX, py + 0.45, PZ) * CFrame.Angles(0, 0, math.pi / 2), Color = STONE[4] }, plaza)
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		R.column(D, plaza, PX + math.cos(a) * 56, PZ + math.sin(a) * 56, 20, 1.5, rng:NextNumber() < 0.45)
	end
	D.stone(PX, PZ, 124, 124)
	-- stairs between the terraces
	R.stairs(D, root, 560, -690, 560, -735, 16)
	R.stairs(D, root, 690, -380, 700, -330, 14)
	R.stairs(D, root, 720, -470, 770, -470, 12)
	-- houses over the main terrace and round the plaza
	local spots = 0
	for _ = 1, 400 do
		if spots >= 24 then
			break
		end
		local x, z = rand(340, 900), rand(-720, -180)
		local ok = D.open(x, z, 0.93)
		local far = (x - PX) ^ 2 + (z - PZ) ^ 2 > 75 ^ 2 and (x - 640) ^ 2 + (z + 560) ^ 2 > 50 ^ 2 and (x - 430) ^ 2 + (z + 470) ^ 2 > 40 ^ 2
		if ok and far then
			spots += 1
			R.house(D, root, x, z, rand(12, 26), rand(12, 22), rand(-0.3, 0.3), rand(6, 14))
			D.reserve(x, z, 22)
		end
	end
	D.reserve(PX, PZ, 66)
	D.reserve(560, -775, 160)
	D.reserve(640, -560, 45)
	D.reserve(430, -470, 36)
	local n = 0
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return ("east city: %d parts, %d houses"):format(n, spots)
end

-- ---------- the west city ----------
function R.westCity(D)
	local part, rand, pick, rng, STONE, ground, model = kit(D)
	local root = D.landmarks("WestCity")
	-- the great temple on its terrace, and a smaller one on the upper terrace
	R.temple(D, root, -790, 20, 44, 66, math.rad(-14), 30, 0.3)
	R.temple(D, root, -905, -205, 26, 36, math.rad(6), 20, 0.45)
	-- two long colonnaded streets running down to the east, as in the reference
	R.colonnade(D, root, -990, 120, -470, 250, 22, 13, 24, 0.3)
	R.colonnade(D, root, -930, 300, -560, 380, 18, 12, 20, 0.45)
	-- the gate arch where the street meets the open desert, and one on the upper terrace
	R.arch(D, root, -455, 252, math.rad(-76), 16, 32, 8)
	R.arch(D, root, -820, -120, math.rad(10), 12, 24, 6)
	-- stairs up to the temple terrace
	R.stairs(D, root, -700, 75, -742, 63, 18)
	R.stairs(D, root, -785, 130, -778, 92, 16)
	R.stairs(D, root, -860, -150, -870, -120, 12)
	-- houses
	local spots = 0
	for _ = 1, 400 do
		if spots >= 26 then
			break
		end
		local x, z = rand(-1000, -420), rand(-320, 420)
		local ok = D.open(x, z, 0.93)
		local far = (x + 790) ^ 2 + (z - 20) ^ 2 > 55 ^ 2 and (x + 905) ^ 2 + (z + 205) ^ 2 > 36 ^ 2
		if ok and far then
			-- not on a street
			local onStreet = false
			for _, s in { { -990, 120, -470, 250, 20 }, { -930, 300, -560, 380, 18 } } do
				local a, b = Vector2.new(s[1], s[2]), Vector2.new(s[3], s[4])
				local p = Vector2.new(x, z)
				local t = math.clamp((p - a):Dot(b - a) / (b - a):Dot(b - a), 0, 1)
				if (a + (b - a) * t - p).Magnitude < s[5] + 16 then
					onStreet = true
				end
			end
			if not onStreet then
				spots += 1
				R.house(D, root, x, z, rand(12, 28), rand(12, 24), rand(-0.4, 0.4), rand(6, 15))
				D.reserve(x, z, 22)
			end
		end
	end
	D.reserve(-790, 20, 60)
	D.reserve(-905, -205, 40)
	for _, s in { { -990, 120, -470, 250 }, { -930, 300, -560, 380 } } do
		for t = 0, 1, 0.1 do
			D.reserve(s[1] + (s[3] - s[1]) * t, s[2] + (s[4] - s[2]) * t, 24)
		end
	end
	local n = 0
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return ("west city: %d parts, %d houses"):format(n, spots)
end

-- ---------- a district: blocks of ruined houses and low walls on a loose street grid, filling a city's terraces ----------
function R.district(D, groupName, x0, z0, x1, z1, spacing, share, yaw)
	local part, rand, pick, rng, STONE, ground, model = kit(D)
	local root = D.folder(groupName, D.folder("Landmarks"))
	local block = model("District", root)
	D.reserveBuilt()
	local houses, walls = 0, 0
	local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
	local rot = CFrame.Angles(0, yaw, 0)
	for gx = x0, x1, spacing do
		for gz = z0, z1, spacing do
			-- the grid, turned with the city, a little loose
			local p = Vector3.new(cx, 0, cz) + rot * Vector3.new(gx - cx + rand(-5, 5), 0, gz - cz + rand(-5, 5))
			if rng:NextNumber() < share then
				local w, d = rand(14, spacing - 8), rand(12, spacing - 10)
				local ok = D.open(p.X, p.Z, 0.9)
				if ok then
					R.house(D, block, p.X, p.Z, w, d, yaw + rand(-0.06, 0.06), rand(4, 13))
					D.reserve(p.X, p.Z, math.max(w, d) / 2 + 4)
					houses += 1
				end
			elseif rng:NextNumber() < 0.5 then
				-- a lone stretch of wall or a column stump
				local ok = D.open(p.X, p.Z, 0.9)
				if ok then
					local g = model("Wall", block)
					local len = rand(8, 22)
					local cf = CFrame.new(p.X, ground(p.X, p.Z), p.Z) * CFrame.Angles(0, yaw + (if rng:NextNumber() < 0.5 then 0 else math.pi / 2), 0)
					local n = math.max(1, math.floor(len / 3.5))
					local seed = rand(0, 50)
					for i = 0, n - 1 do
						local h = 7 * math.clamp(0.4 + math.noise(seed + i * 0.4, 2, 2), 0.1, 1)
						part({ Name = "Wall", Size = Vector3.new(len / n + 0.04, h + 1, 1.8), CFrame = cf * CFrame.new(-len / 2 + len / n * (i + 0.5), h / 2 - 0.4, 0), Color = pick(STONE) }, g)
					end
					D.stone(p.X, p.Z, len + 4, len + 4)
					walls += 1
				end
			end
		end
		task.wait()
	end
	return ("%s district: %d houses, %d walls"):format(groupName, houses, walls)
end

-- ---------- the quarry ----------
function R.quarry(D)
	local part, rand, pick, rng, STONE, ground, model = kit(D)
	local root = D.landmarks("Quarry")
	local P = D.T.PIT
	local CUTSTONE = { rgb(186, 104, 72), rgb(170, 92, 62), rgb(200, 120, 84) }
	-- stacks of cut blocks on the pit floor
	for s = 1, 9 do
		local a, d = rand(0, 6.28), rand(0.15, 0.75)
		local x, z = P.x + math.cos(a) * P.rx * d, P.z + math.sin(a) * P.rz * d
		local y = ground(x, z)
		local stack = model("CutBlocks" .. s, root)
		local yaw = rand(0, 3)
		local cf = CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0)
		for layer = 0, rng:NextInteger(1, 3) do
			for i = 0, rng:NextInteger(1, 3) do
				if rng:NextNumber() < 0.85 then
					part({ Name = "Block", Size = Vector3.new(6, 3, 4), CFrame = cf * CFrame.new(i * 6.2 - 6, layer * 3 + 1.4, rand(-0.3, 0.3)) * CFrame.Angles(0, rand(-0.06, 0.06), 0), Material = M.Sandstone, Color = pick(CUTSTONE) }, stack)
				end
			end
		end
		D.stone(x, z, 24, 24)
	end
	-- a ruined wall along the north rim, and a lone gate frame
	R.house(D, root, P.x - 40, P.z - P.rz * 0.6, 40, 14, 0.1, 10)
	R.house(D, root, P.x + 70, P.z + P.rz * 0.4, 22, 18, -0.3, 8)
	R.arch(D, root, P.x - P.rx * 0.8, P.z, math.rad(90), 10, 20, 5)
	-- loose stones and chips
	for _ = 1, 50 do
		local a, d = rand(0, 6.28), math.sqrt(rng:NextNumber()) * 0.95
		local x, z = P.x + math.cos(a) * P.rx * d, P.z + math.sin(a) * P.rz * d
		local s = rand(1.5, 4.5)
		part({ Name = "Stone", Size = Vector3.new(s, s * 0.7, s * rand(0.8, 1.4)), CFrame = CFrame.new(x, ground(x, z) + s * 0.25, z) * CFrame.Angles(rand(-0.4, 0.4), rand(0, 3), rand(-0.4, 0.4)), Material = M.Sandstone, Color = pick(CUTSTONE) }, root)
	end
	D.reserve(P.x, P.z, 40)
	return "quarry done"
end

-- ---------- v5.3: THE COLOSSEUM (owner's Rome references) -- replaces the old amphitheatre ----------
-- An ellipse (A x B) of 72 bays. Facade: three arcades (piers, engaged half-columns with bases and capitals -- plainer
-- below, richer above --, arch rings of voussoirs, filled haunches, an entablature band between storeys), then the attic
-- (a wall with pilasters, small windows in alternate bays, a cornice). Behind the arches: vaulted corridors (ceiling slabs)
-- and an inner wall in shadow. Inside: 12 rows of seating with entrance gaps, the podium wall, and the exposed hypogeum
-- in the arena with part of a wooden floor. The side facing away from the oasis has collapsed down to the first storey,
-- with a raking broken edge and rubble at its foot, as in Rome. Travertine: Limestone with uneven, weathered colours.
local TRAV = { rgb(201, 158, 116), rgb(212, 172, 130), rgb(190, 146, 106), rgb(180, 138, 100), rgb(222, 190, 150), rgb(196, 152, 108) }
local TRAV_DARK = rgb(146, 110, 80)
local function angDiff(a, b)
	return (a - b + 180) % 360 - 180
end
function R.colosseum(D)
	local part, rand, pick, rng, STONE, ground, model = kit(D)
	local root = D.landmarks("Amphitheatre")
	local CX, CZ = -700, -790
	local gy = (ground(CX, CZ))
	local A, B = 140, 116
	local FACE = 48 -- the long axis points at the oasis (world angle, atan2(dz, dx))
	local COLLAPSE = FACE + 180 -- the fallen side faces away from it
	local base = CFrame.new(CX, gy, CZ) * CFrame.Angles(0, -math.rad(FACE), 0)
	local N = 72
	local DEPTH = 6
	local PIER = 3.2
	local LEVELS = { { y0 = 0, top = 13.4, cap = 1.0 }, { y0 = 15.8, top = 28.2, cap = 1.15 }, { y0 = 30.6, top = 43, cap = 1.35 } }
	local ATTIC = 45.4
	local TOP = 58.6
	local function P(t)
		return Vector3.new(A * math.cos(t), 0, B * math.sin(t))
	end
	local function stone(props, parent)
		props.Material = props.Material or M.Limestone
		if not props.Color then
			props.Color = if rng:NextNumber() < 0.14 then TRAV_DARK else pick(TRAV)
		end
		-- (owner: "glitching textures") neighbouring blocks overlap at their joints; a tiny random size difference keeps
		-- their faces from lying in exactly the same plane, which is what made them flicker (z-fighting)
		if props.Size and props.Shape == nil then
			props.Size += Vector3.new(rand(0.02, 0.09), rand(0.02, 0.09), rand(0.02, 0.09))
		end
		return part(props, parent)
	end
	-- the inner ring: solid in shadow behind standing arcades; where the outer ring has fallen it shows its own arches
	local function innerWall(bay, F, L, chord, arched)
		local h = L.top - L.y0 + 2.4
		local w = chord * 0.92
		if not arched then
			stone({ Name = "InnerWall", Size = Vector3.new(w, h, 2.4), CFrame = F * CFrame.new(0, L.y0 + h / 2, DEPTH + 9.6), Color = TRAV_DARK }, bay)
			return
		end
		local pw = w * 0.18 -- (owner: taller, wider, walk-in arches)
		for _, side in { -1, 1 } do
			stone({ Name = "InnerPier", Size = Vector3.new(pw, h, 2.6), CFrame = F * CFrame.new(side * (w / 2 - pw / 2), L.y0 + h / 2, DEPTH + 9.6) }, bay)
		end
		local ow = w - 2 * pw
		local spring = L.top - ow / 2 - 0.5
		for k = 0, 4 do
			local a = math.pi * (k + 0.5) / 5
			stone({ Name = "InnerVoussoir", Size = Vector3.new(1.1, math.pi * (ow / 2 + 0.5) / 5 + 0.15, 2.6), CFrame = F * CFrame.new(math.cos(a) * (ow / 2 + 0.5), spring + math.sin(a) * (ow / 2 + 0.5), DEPTH + 9.6) * CFrame.Angles(0, 0, a) }, bay)
		end
		stone({ Name = "InnerLintel", Size = Vector3.new(w, L.top + 2.4 - (spring + ow / 2 + 0.6), 2.6), CFrame = F * CFrame.new(0, (L.top + 2.4 + spring + ow / 2 + 0.6) / 2, DEPTH + 9.6) }, bay)
	end
	local parts = 0
	local collapsedBays = 0
	for i = 0, N - 1 do
		local bay = model("Bay" .. i, root)
		local t0, t1 = math.pi * 2 * i / N, math.pi * 2 * (i + 1) / N
		local p0, p1, pm = P(t0), P(t1), P((t0 + t1) / 2)
		local chord = (p1 - p0).Magnitude
		local u = (p1 - p0).Unit
		local n = Vector3.new(u.Z, 0, -u.X) -- outwards
		local F = base * CFrame.lookAt(pm, pm + n) -- X along the facade, -Z outwards, +Z inwards
		local tp = P(t0 - 0.5 * (t1 - t0))
		local np = (n + Vector3.new((p0 - tp).Unit.Z, 0, -(p0 - tp).Unit.X)).Unit
		local F0 = base * CFrame.lookAt(p0, p0 + np) -- at the pier between this bay and the last
		-- how much still stands here: the far side has fallen to the first storey, with a raking edge
		local wpos = base:PointToWorldSpace(pm) - Vector3.new(CX, gy, CZ)
		local phi = math.deg(math.atan2(wpos.Z, wpos.X))
		local off = math.abs(angDiff(phi, COLLAPSE))
		local standTo = TOP + 5
		if off < 62 then
			local s = math.clamp((off - 34) / 28, 0, 1)
			standTo = 15.8 + (TOP - 15.8) * s ^ 1.3 + rand(-3, 3)
			collapsedBays += 1
		end
		local r = (chord - PIER) / 2
		for li, L in LEVELS do
			if L.top + 2.4 <= standTo then
				-- pier with its engaged half-column, base and capital
				stone({ Name = "Pier", Size = Vector3.new(PIER, L.top - L.y0 + 0.05, DEPTH), CFrame = F0 * CFrame.new(0, L.y0 + (L.top - L.y0) / 2, DEPTH / 2 - 0.5) }, bay)
				stone({ Name = "Column", Shape = Enum.PartType.Cylinder, Size = Vector3.new(L.top - L.y0 - 2.2, 2.2, 2.2), CFrame = F0 * CFrame.new(0, L.y0 + (L.top - L.y0) / 2 - 0.1, -0.85) * CFrame.Angles(0, 0, math.pi / 2) }, bay)
				stone({ Name = "ColumnBase", Size = Vector3.new(2.9, 0.9, 1.9), CFrame = F0 * CFrame.new(0, L.y0 + 0.45, -0.85) }, bay)
				stone({ Name = "Capital", Size = Vector3.new(2.9 * L.cap, 1.0 * L.cap, 1.9 * L.cap), CFrame = F0 * CFrame.new(0, L.top - 0.55 * L.cap, -0.85) }, bay)
				-- the arch: a ring of voussoirs through the wall, haunches filled to the band
				local spring = L.top - r - 1.4
				for k = 0, 6 do
					local a = math.pi * (k + 0.5) / 7
					stone({ Name = if k == 3 then "Keystone" else "Voussoir", Size = Vector3.new(1.4, math.pi * (r + 0.7) / 7 + 0.15, DEPTH - 0.2), CFrame = F * CFrame.new(math.cos(a) * (r + 0.7), spring + math.sin(a) * (r + 0.7), DEPTH / 2 - 0.5) * CFrame.Angles(0, 0, a) }, bay)
				end
				for _, side in { -1, 1 } do
					local hy0 = spring + 0.86 * r
					stone({ Name = "Haunch", Size = Vector3.new(r * 0.44 + 0.7, L.top - hy0, DEPTH - 0.4), CFrame = F * CFrame.new(side * (r * 0.78 + 0.35), (hy0 + L.top) / 2, DEPTH / 2 - 0.5) }, bay)
				end
				-- the entablature band, and its lip
				stone({ Name = "Band", Size = Vector3.new(chord + 0.3, 2.4, DEPTH + 1.2), CFrame = F * CFrame.new(0, L.top + 1.2, DEPTH / 2 - 1.1) }, bay)
				stone({ Name = "BandLip", Size = Vector3.new(chord + 0.4, 0.5, DEPTH + 2), CFrame = F * CFrame.new(0, L.top + 2.45, DEPTH / 2 - 1.5), Color = TRAV[5] }, bay)
				-- behind: the vaulted corridor's ceiling and the inner wall, in shadow
				-- the corridor ceiling is the floor of the corridor above, flush with the next storey and the top seats
				stone({ Name = "Vault", Size = Vector3.new(chord + 0.2, 2.4, 9.4), CFrame = F * CFrame.new(0, L.top + 1.2, DEPTH + 4.5), Color = TRAV_DARK }, bay)
				-- the two main gates (ends of the long axis): the ground-floor inner wall is open into the arena
				local gate = li == 1 and (i == 0 or i == N - 1 or i == N / 2 - 1 or i == N / 2)
				if not gate then
					innerWall(bay, F, L, chord, true) -- (owner: open arches) the inner ring is arched all round, so they show through
				end
			elseif L.y0 < standTo then
				-- the broken storey: a stump of the pier and of the inner wall
				local h = math.max(2, (standTo - L.y0) * rand(0.45, 1))
				stone({ Name = "BrokenPier", Size = Vector3.new(PIER, h, DEPTH), CFrame = F0 * CFrame.new(0, L.y0 + h / 2, DEPTH / 2 - 0.5) * CFrame.Angles(0, 0, rand(-0.03, 0.03)) }, bay)
				if li <= 2 then
					-- (the inner ring stands two storeys high all round, as in Rome)
					innerWall(bay, F, L, chord, true)
				end
			end
		end
		-- the attic storey
		if TOP <= standTo then
			stone({ Name = "Attic", Size = Vector3.new(chord + 0.1, TOP - ATTIC - 1.6, 3.4), CFrame = F * CFrame.new(0, ATTIC + (TOP - ATTIC - 1.6) / 2, 1.2) }, bay)
			stone({ Name = "Pilaster", Size = Vector3.new(2.1, TOP - ATTIC - 2, 0.8), CFrame = F0 * CFrame.new(0, ATTIC + (TOP - ATTIC - 2) / 2, -0.85) }, bay)
			if i % 2 == 0 then
				stone({ Name = "Window", Size = Vector3.new(2.3, 3.6, 0.5), CFrame = F * CFrame.new(0, ATTIC + 6.2, -0.35), Color = rgb(58, 44, 34), Material = M.Slate }, bay)
			end
			for _, cx in { -chord / 4, chord / 4 } do
				stone({ Name = "Corbel", Size = Vector3.new(0.9, 0.9, 1.2), CFrame = F * CFrame.new(cx, TOP - 2.4, -0.9) }, bay)
			end
			stone({ Name = "Cornice", Size = Vector3.new(chord + 0.5, 1.6, 4.8), CFrame = F * CFrame.new(0, TOP - 0.8, 1.0), Color = TRAV[5] }, bay)
		elseif off < 62 then
			-- fallen masonry at the foot of a collapsed bay
			for _ = 1, rng:NextInteger(2, 4) do
				stone({ Name = "Rubble", Size = Vector3.new(rand(2, 5), rand(1.5, 3), rand(2, 4.5)), CFrame = F * CFrame.new(rand(-5, 5), rand(0.4, 1.4), rand(-14, -3)) * CFrame.Angles(rand(-0.5, 0.5), rand(0, 3), rand(-0.5, 0.5)), CanCollide = false }, bay)
			end
		end
		-- the stepped plinth all round
		stone({ Name = "Plinth", Size = Vector3.new(chord + 0.3, 1.4, 10), CFrame = F * CFrame.new(0, -0.45, 2.6), Color = TRAV[4] }, bay)
		parts += #bay:GetChildren()
		if i % 4 == 3 then
			task.wait()
		end
	end
	-- the cavea: 12 rows of seats from the podium up to the inner wall, with entrance gaps
	local cavea = model("Cavea", root)
	local Aa, Ba = 64, 44
	local Ai, Bi = A - 16.9, B - 16.9 -- the top row reaches the inner wall
	local ROWS, S = 12, 48
	for k = 0, ROWS - 1 do
		local f0, f1 = k / ROWS, (k + 1) / ROWS
		local top = 5.5 + (LEVELS[3].y0 - 5.5) * (k + 1) / ROWS -- the top row is level with the third storey's corridor
		for j = 0, S - 1 do
			local gateway = j == 0 or j == S - 1 or j == S / 2 or j == S / 2 - 1 -- the gate passages, all the way down
			if not (k >= 2 and j % 12 == 0) and not gateway then
				local t0, t1 = math.pi * 2 * j / S, math.pi * 2 * (j + 1) / S
				local tm = (t0 + t1) / 2
				local fm = (f0 + f1) / 2
				local ra, rb = Aa + (Ai - Aa) * fm, Ba + (Bi - Ba) * fm
				local q0 = Vector3.new(ra * math.cos(t0), 0, rb * math.sin(t0))
				local q1 = Vector3.new(ra * math.cos(t1), 0, rb * math.sin(t1))
				local qm = Vector3.new(ra * math.cos(tm), 0, rb * math.sin(tm))
				local inner = Vector3.new((Aa + (Ai - Aa) * f0) * math.cos(tm), 0, (Ba + (Bi - Ba) * f0) * math.sin(tm))
				local outer = Vector3.new((Aa + (Ai - Aa) * f1) * math.cos(tm), 0, (Ba + (Bi - Ba) * f1) * math.sin(tm))
				local depth = (outer - inner).Magnitude + 0.2
				local uu = (q1 - q0).Unit
				local nn = Vector3.new(uu.Z, 0, -uu.X)
				local h = top - (if rng:NextNumber() < 0.08 then rand(1, 2.5) else 0)
				stone({ Name = "Seats", Size = Vector3.new((q1 - q0).Magnitude + 0.25, h + 1, depth), CFrame = base * CFrame.lookAt(qm, qm + nn) * CFrame.new(0, (h - 1) / 2, 0), Color = pick({ TRAV[1], TRAV[2], TRAV[4], TRAV[6] }) }, cavea)
			end
		end
		task.wait()
	end
	-- the podium wall round the arena, open at both ends of the long axis
	for j = 0, S - 1 do
		if j ~= 0 and j ~= S / 2 and j ~= S - 1 and j ~= S / 2 - 1 then
			local t0, t1 = math.pi * 2 * j / S, math.pi * 2 * (j + 1) / S
			local q0, q1 = Vector3.new(Aa * math.cos(t0), 0, Ba * math.sin(t0)), Vector3.new(Aa * math.cos(t1), 0, Ba * math.sin(t1))
			local qm = (q0 + q1) / 2
			local uu = (q1 - q0).Unit
			stone({ Name = "Podium", Size = Vector3.new((q1 - q0).Magnitude + 0.2, 6.5, 2.2), CFrame = base * CFrame.lookAt(qm, qm + Vector3.new(uu.Z, 0, -uu.X)) * CFrame.new(0, 2.75, 0.6), Color = TRAV[3] }, cavea)
		end
	end
	-- the hypogeum: the arena floor is gone over the middle, showing the walls of the passages below
	local hyp = model("Hypogeum", root)
	local hl, hw = 96, 40
	workspace.Terrain:FillBlock(base * CFrame.new(0, -3.5, 0), Vector3.new(hl + 4, 7, hw + 4), M.Air)
	workspace.Terrain:FillBlock(base * CFrame.new(0, -8, 0), Vector3.new(hl + 6, 3, hw + 6), M.Ground)
	for z = -hw / 2, hw / 2, 5 do
		stone({ Name = "PassageWall", Size = Vector3.new(hl, 6.6, 1.4), CFrame = base * CFrame.new(0, -3.4, z), Color = pick({ TRAV[3], TRAV[4], TRAV_DARK }), Material = M.Brick }, hyp)
	end
	for x = -hl / 2, hl / 2, 16 do
		stone({ Name = "CrossWall", Size = Vector3.new(1.4, 6.6, hw), CFrame = base * CFrame.new(x, -3.4, 0), Color = TRAV_DARK, Material = M.Brick }, hyp)
	end
	-- part of the arena floor rebuilt in timber over one end (as in Rome), with a rail
	for x = hl / 2 - 30, hl / 2 - 0.5, 1.05 do
		part({ Name = "FloorPlank", Size = Vector3.new(1.08, 0.45, hw + 4), CFrame = base * CFrame.new(x, -0.2, 0), Material = M.WoodPlanks, Color = pick({ rgb(126, 92, 60), rgb(112, 80, 52), rgb(138, 104, 70) }) }, hyp)
	end
	part({ Name = "FloorBeam", Size = Vector3.new(30, 1.2, 1.2), CFrame = base * CFrame.new(hl / 2 - 15, -1, -hw / 2 - 1.4), Material = M.Wood, Color = rgb(86, 62, 40) }, hyp)
	-- stone ground (no grass) only under the building's ellipse
	for k = 0, 59 do
		local a = math.pi * 2 * k / 60
		for _, s in { 1, 0.75, 0.5, 0.25, 0 } do
			local w = base:PointToWorldSpace(Vector3.new((A + 10) * s * math.cos(a), 0, (B + 10) * s * math.sin(a)))
			D.stone(w.X, w.Z, 30, 30)
		end
	end
	return ("colosseum: %d bays (%d collapsed), %d facade parts, %d seats, %d hypogeum parts; height %.0f"):format(N, collapsedBays, parts, #cavea:GetChildren(), #hyp:GetChildren(), TOP)
end

return R
