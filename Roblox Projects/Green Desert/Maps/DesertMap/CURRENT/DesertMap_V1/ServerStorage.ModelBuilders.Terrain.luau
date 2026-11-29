-- Terrain builder v3 (2026-11-29): the desert laid out from the owner's reference picture "Desert_map_v1", at the map's
-- size (Config.Restore zone -1080..1052 x -1172..960). Picture pixel (px, py) -> X = (px - 690) * 1.65, Z = (py - 600) * 1.65 - 50.
--   Middle: a big lake (water level WATER) with an island, red cliffs along its north shore (3 waterfalls, built by
--     the DesertMap builder) and small rock outcrops round it; the hub (spawn, market) on the flat south-east shore.
--   North-west: the amphitheatre's raised plateau, ringed by rocks.  North and north-east: two red buttes.
--   East and west: the two ruined cities, on flat terraces.  South-east: a layered red plateau with a quarry pit.
--   Everywhere else: orange dunes; red cliffs close the map all round.
-- v4 (2026-11-29, master brief): the lake grows south (about 784 x 524), the spawn hub moves onto a big central island
-- (ISLAND) with a small palm islet by the falls, and a stone bridge (DesertMap) runs south-east to the Landing flat.
-- Usage (Edit): local T = require(this); T.clear(); for row = 0, T.ROWS - 1 do T.row(row) end
--   or, to rewrite only part of the map and keep everything else (the stone under the ruins):
--   T.patch(x0, z0, x1, z1, function(x, z) return <rewrite this column?> end)
local T = {}
local X0, X1, Z0, Z1 = -1080, 1052, -1172, 960
local V = 4
local CHUNK = 32
local YMIN = -40
local WATER = 2
local PATCH_TOP = 260 -- a patch reads and rewrites the terrain from YMIN up to here
T.X0, T.X1, T.Z0, T.Z1, T.WATER = X0, X1, Z0, Z1, WATER
T.COLS = math.ceil((X1 - X0) / V / CHUNK)
T.ROWS = math.ceil((Z1 - Z0) / V / CHUNK)

local function smooth(a, b, x)
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local function fbm(x, z, scale, octaves, seed)
	local sum, amp, freq, norm = 0, 1, 1, 0
	for i = 1, octaves do
		sum += amp * math.noise(x / scale * freq, z / scale * freq, seed + i * 17.31)
		norm += amp
		amp *= 0.5
		freq *= 2.03
	end
	return sum / norm
end
T.smooth, T.fbm = smooth, fbm

-- the lake: a union of ellipses with a wobbly shore
local LAKE = {
	{ x = -40, z = -90, rx = 250, rz = 150 },
	{ x = 200, z = -30, rx = 200, rz = 135 },
	{ x = -265, z = -130, rx = 120, rz = 85 },
	{ x = 40, z = 125, rx = 260, rz = 165 },
}
-- the hub island (flat top for the tent, spawn and leaderboard) and a palm islet below the west falls
local ISLAND = { x = 20, z = 25, rx = 130, rz = 95, h = 6 }
local ISLANDS = { ISLAND, { x = -175, z = -120, rx = 50, rz = 32, h = 4 } }
T.LAKE, T.ISLAND, T.ISLANDS = LAKE, ISLAND, ISLANDS
-- the bridge: from the island's flat top south-east to the Landing
T.BRIDGE = { dir = math.rad(35), width = 32 }
function T.islandDist(x, z, island)
	local I = island or ISLAND
	return math.sqrt(((x - I.x) / I.rx) ^ 2 + ((z - I.z) / I.rz) ^ 2) + 0.1 * math.noise(x / 30, z / 30, 71)
end
function T.lakeDist(x, z)
	local d = math.huge
	for _, e in LAKE do
		d = math.min(d, math.sqrt(((x - e.x) / e.rx) ^ 2 + ((z - e.z) / e.rz) ^ 2))
	end
	return d + 0.06 * math.noise(x / 45, z / 45, 61)
end

-- flat ground: x, z, r (flat), blend (studs to the natural ground), h
local FLATS = {
	{ id = "Landing", x = 300, z = 222, r = 55, blend = 50, h = 4 },
	{ id = "Amphitheatre", x = -700, z = -790, r = 205, blend = 55, h = 22 },
	{ id = "EastColonnade", x = 560, z = -770, r = 120, blend = 70, h = 14 },
	{ id = "EastMain", x = 520, z = -490, r = 160, blend = 70, h = 11 },
	{ id = "EastPlaza", x = 720, z = -260, r = 110, blend = 70, h = 8 },
	{ id = "EastSide", x = 810, z = -470, r = 80, blend = 60, h = 12 },
	{ id = "WestUpper", x = -900, z = -200, r = 110, blend = 60, h = 11 },
	{ id = "WestTemple", x = -780, z = 30, r = 150, blend = 65, h = 14 },
	{ id = "WestLower", x = -640, z = 260, r = 140, blend = 65, h = 9 },
	{ id = "WestGate", x = -470, z = 80, r = 80, blend = 55, h = 9 },
}
T.FLATS = FLATS
-- red rock massifs (layered sandstone): x, z, rx, rz, h, rot (degrees)
local MASSIFS = {
	-- the lake's north cliffs
	{ id = "CliffW", x = -305, z = -300, rx = 130, rz = 80, h = 50 },
	{ id = "CliffNW", x = -110, z = -345, rx = 145, rz = 90, h = 62 },
	{ id = "Peak", x = 40, z = -425, rx = 130, rz = 110, h = 100 },
	{ id = "CliffNE", x = 215, z = -295, rx = 135, rz = 80, h = 58 },
	{ id = "CliffE", x = 375, z = -205, rx = 90, rz = 75, h = 42 },
	-- outcrops round the lake
	{ id = "RockE", x = 440, z = -110, rx = 60, rz = 45, h = 34, rot = 20 },
	{ id = "RockSE", x = 470, z = 60, rx = 50, rz = 40, h = 28 },
	{ id = "RockS1", x = -285, z = 95, rx = 60, rz = 40, h = 26, rot = -15 },
	{ id = "RockS2", x = -170, z = 150, rx = 50, rz = 35, h = 20 },
	{ id = "RockSW", x = -440, z = 0, rx = 55, rz = 45, h = 24 },
	{ id = "RockW", x = -450, z = -260, rx = 45, rz = 45, h = 30 },
	-- buttes
	{ id = "ButteN", x = -70, z = -935, rx = 150, rz = 85, h = 70, rot = 5 },
	{ id = "ButteNE", x = 640, z = -930, rx = 145, rz = 75, h = 62, rot = -8 },
	-- round the amphitheatre
	{ id = "AmphiRockW", x = -935, z = -690, rx = 55, rz = 50, h = 42 },
	{ id = "AmphiRockS", x = -800, z = -585, rx = 60, rz = 45, h = 34 },
	{ id = "AmphiRockE", x = -490, z = -700, rx = 45, rz = 55, h = 36 },
	{ id = "AmphiRockNE", x = -515, z = -900, rx = 50, rz = 45, h = 30 },
	{ id = "AmphiRockN", x = -700, z = -1010, rx = 70, rz = 45, h = 32 },
	-- in and round the cities
	{ id = "EastRockW", x = 170, z = -690, rx = 55, rz = 45, h = 32 },
	{ id = "EastRockE", x = 905, z = -620, rx = 50, rz = 45, h = 30 },
	{ id = "WestRockS", x = -1000, z = 350, rx = 65, rz = 55, h = 34 },
	{ id = "WestRockN", x = -1010, z = -420, rx = 60, rz = 50, h = 36 },
	-- outcrops north-west of the dried canyon
	{ id = "CanyonRockW", x = 140, z = 585, rx = 75, rz = 55, h = 40 },
	{ id = "CanyonRockN", x = 300, z = 410, rx = 60, rz = 45, h = 34 },
}
T.MASSIFS = MASSIFS
-- ---------- v5: THE DRIED WATERFALL CANYON (owner's brief, 2026-11-29), against the south-east corner ----------
-- Polar layout round C: tier 3 = the dry basin (r < rb, floor HB, a dish with its low point at `low`: the future pool);
-- tier 2 = a horseshoe terrace (rb..r2, H2), open towards the oasis; tier 1 = the upper shelf behind it in the corner
-- sector (r > r2, H1, inaccessible: sheer cliffs all round). `ravine`: a deep cut splitting tier 2 under the main spill
-- (the wooden bridge crosses it). `spills`: dry channels on tier 1 ending in notches on its rim (future waterfalls);
-- the side ones continue as grooves over tier 2 to notches on the basin rim. `ramp`: a ledge path up the inner cliff of
-- tier 2's west arm (bottom -> top angles). Angles in degrees, atan2(dz, dx): 0 = east, 90 = south.
local CANYON = {
	x = 740, z = 650, rb = 150, r2 = 262, hb = 9, h2 = 52, h1 = 104,
	open = math.deg(math.atan2(25 - 650, 20 - 740)), openHalf = 50, corner = { -28, 118 },
	ravine = 45, ramp = { 128, 80 }, low = { x = 712, z = 622 },
	spills = { { th = 45, main = true }, { th = -5 }, { th = 62, t1only = true } }, -- (62: tier-1 notch only, beside the wide ravine)
	-- v5.1 (owner): tier 1 reachable by old ruined stairs cut into its cliff, north-east of the ravine (bottom -> top angle)
	stairs = { 8, 28 },
	-- v5.2 (owner): ruined stairs straight up the basin's left and right slopes to tier 2, each under ruined arches
	cutStairs = { 142, -55 },
	ravineHalf = 34, -- (v5.1, owner: "make this gap wider for a more grand waterfall"; was 19)
}
T.CANYON = CANYON
local function angDiff(a, b)
	return (a - b + 180) % 360 - 180
end
T.angDiff = angDiff
local function segDist(px, pz, ax, az, bx, bz)
	local vx, vz = bx - ax, bz - az
	local t = math.clamp(((px - ax) * vx + (pz - az) * vz) / (vx * vx + vz * vz), 0, 1)
	return math.sqrt((px - ax - vx * t) ^ 2 + (pz - az - vz * t) ^ 2), t
end
function T.canyonRims(th, x, z)
	local C = CANYON
	return C.rb + 18 * math.noise(th / 20, 1.7, 301) + 5 * math.noise(x / 22, z / 22, 303),
		C.r2 + 20 * math.noise(th / 16, 4.1, 305) + 6 * math.noise(x / 26, z / 26, 307)
end
-- strata for the canyon's cliff faces: uneven bands of sandstone, deep red rock and pale (sunlit) sandstone
local STRATA = { "Sandstone", "Sandstone", "Rock", "Sandstone", "Limestone", "Limestone", "Sandstone", "Rock", "Rock", "Sandstone", "Sandstone", "Limestone" }
local function strataAt(y, x, z)
	local k = math.floor((y + 3 * math.noise(x / 70, z / 70, 95) + 1.5 * math.noise(x / 23, z / 23, 96)) / 3.2) % #STRATA + 1
	return Enum.Material[STRATA[k]]
end
-- the canyon's height at (x, z) given the desert's height h0 there; nil when out of its reach. Also its zone
-- ("basin", "t2", "t1", "ramp", "ravine", "desert") and whether the spot is pale mineral staining.
function T.canyon(x, z, h0)
	local C = CANYON
	local dx, dz = x - C.x, z - C.z
	local r = math.sqrt(dx * dx + dz * dz)
	if r > C.r2 + 230 then
		return nil
	end
	local th = math.deg(math.atan2(dz, dx))
	local rb, r2 = T.canyonRims(th, x, z)
	-- inside the corner sector by more than 8 studs (measured along the arc, so its ends are cliffs too)
	local inS = math.min(th - C.corner[1], C.corner[2] - th) * math.pi / 180 * math.max(r, 1)
	local corner = smooth(-2, 8, inS)
	local open = smooth(C.openHalf + 20, C.openHalf, math.abs(angDiff(th, C.open)) + 5 * math.noise(r / 40, 2.2, 309))
	local lowD = math.sqrt((x - C.low.x) ^ 2 + (z - C.low.z) ^ 2)
	-- (v5.2, owner: deeper, so it can become an oasis later) a broad pit about 15 studs deep round the low point
	local hb = C.hb + fbm(x, z, 55, 2, 311) - 15 * smooth(128, 18, lowD)
	local h2 = C.h2 + 2.5 * fbm(x, z, 70, 3, 313)
	local h1 = C.h1 + 4 * fbm(x, z, 90, 3, 315)
	local zone, salt = "basin", false
	local up2 = smooth(rb - 1, rb + 9, r)
	local h = hb + (h2 - hb) * up2
	if up2 > 0.5 then
		zone = "t2"
	end
	local up1 = smooth(r2 - 2, r2 + 9, r) * corner
	h += (h1 - h) * up1
	if up1 > 0.5 then
		zone = "t1"
	end
	local down = smooth(r2 + 2, r2 + 22, r) * (1 - corner)
	h += (h0 - h) * down
	if down > 0.5 then
		zone = "desert"
	end
	if open > 0 then
		local floor = hb + (h0 - hb) * smooth(rb * 0.7, C.r2 + 100, r)
		h += (floor - h) * open
		if open > 0.5 then
			zone = if r < C.r2 + 60 then "basin" else "desert"
		end
	end
	local far = smooth(C.r2 + 70, C.r2 + 220, r) * (1 - corner)
	h += (h0 - h) * far
	if far > 0.5 then
		zone = "desert"
	end
	-- the ravine through tier 2 under the main spill (the bridge crosses it)
	local rt = math.abs(angDiff(th, C.ravine)) * math.pi / 180 * r
	local rw = C.ravineHalf + 5 * math.noise(r / 30, 5.5, 317)
	if r > rb - 12 and r < r2 + 16 and rt < rw + 10 then
		local t = math.clamp((r - rb) / (r2 - rb), 0, 1)
		local floor = C.h2 - 26 - 7 * (1 - t) + 1.2 * math.noise(x / 18, z / 18, 319)
		local wall = smooth(rw + 10, rw, rt) * smooth(rb - 12, rb - 2, r) * smooth(r2 + 16, r2 + 5, r)
		if floor < h then
			h += (floor - h) * wall
			if wall > 0.6 then
				zone = "ravine"
				salt = rt < 6
			end
		end
	end
	-- dry channels: on tier 1 to its rim (all spills); the side spills carry on over tier 2 to the basin rim
	if r > rb - 8 and zone ~= "desert" then
		for _, s in C.spills do
			local thc = s.th + 4 * math.sin(r / 28 + s.th)
			local ct = math.abs(angDiff(th, thc)) * math.pi / 180 * r
			local onT1 = r > r2 - 10
			if onT1 or not (s.main or s.t1only) then
				local cw = if s.main then 32 elseif onT1 then 13 else 9
				if ct < cw + 6 then
					local depth = if s.main then 8 elseif onT1 then 5 else 3
					local g = depth * smooth(cw + 6, cw - 2, ct) * (if onT1 then smooth(r2 - 10, r2 - 2, r) else smooth(rb - 8, rb + 2, r))
					h -= g
					if ct < cw * 0.5 and g > 1.5 then
						salt = true
					end
				end
			end
		end
	end
	-- the basin: dried channels from each spill to the low point, and rings of mineral staining round it
	if zone == "basin" and open < 0.5 then
		local wx = x + 6 * math.noise(x / 40, z / 40, 321)
		for _, s in C.spills do
			local a = math.rad(s.th)
			local d = segDist(wx, z, C.x + math.cos(a) * (C.rb - 14), C.z + math.sin(a) * (C.rb - 14), C.low.x, C.low.z)
			if d < 9 then
				h -= 1.4 * smooth(9, 3, d)
				salt = salt or d < 4
			end
		end
		if lowD < 32 or (lowD < 75 and math.abs(math.noise(lowD / 9, 1.3, 323)) < 0.16) then
			salt = true
		end
	end
	-- (v5.1) the stair cut: a sloping shelf cut into tier 1's cliff, rising along the cliff from tier 2 to tier 1
	do
		local a0, a1 = C.stairs[1], C.stairs[2]
		local along = angDiff(th, a0) / angDiff(a1, a0) -- 0 at the bottom .. 1 at the top
		if along > -0.15 and along < 1.15 then
			local _, r2n = T.canyonRims(th, x, z)
			local inner, outer = r2n - 6, r2n + 14
			local sh = C.h2 + (C.h1 - C.h2) * math.clamp(along, 0, 1)
			local band = smooth(inner - 5, inner, r) * smooth(outer + 5, outer, r) * smooth(-0.15, 0, along) * smooth(1.15, 1, along)
			h += (sh - h) * band
			if band > 0.6 then
				zone = "stairs"
			end
		end
	end
	-- (v5.2) straight stair gullies cut into tier 2's inner cliff, rising from the basin floor to tier 2's top
	for _, sth in C.cutStairs do
		local sx, sz = C.x + math.cos(math.rad(sth)) * C.rb, C.z + math.sin(math.rad(sth)) * C.rb
		local rbs = T.canyonRims(sth, sx, sz)
		local r0, r1 = rbs - 4, rbs + 86
		local along = (r - r0) / (r1 - r0)
		local tt = math.abs(angDiff(th, sth)) * math.pi / 180 * r
		if along > -0.1 and along < 1.1 and tt < 14 then
			local sh = C.hb + (C.h2 - C.hb) * math.clamp(along, 0, 1)
			local band = smooth(14, 9, tt) * smooth(-0.1, 0, along) * smooth(1.1, 1, along)
			h += (sh - h) * band
			if band > 0.6 then
				zone = "stairs"
				salt = false
			end
		end
	end
	-- the ledge path up tier 2's west arm, cut into the inner cliff
	do
		local along = angDiff(th, C.ramp[2]) / angDiff(C.ramp[1], C.ramp[2]) -- 0 at the top .. 1 at the bottom
		if along > -0.2 and along < 1.2 then
			local inner, outer = rb - 6, rb + 20
			local rampH = C.h2 - (C.h2 - C.hb) * math.clamp(along, 0, 1) + 0.6 * math.noise(x / 14, z / 14, 325)
			local band = smooth(inner - 7, inner, r) * smooth(outer + 7, outer, r) * smooth(-0.2, 0, along) * smooth(1.2, 1, along)
			h += (rampH - h) * band
			if band > 0.6 then
				zone = "ramp"
			end
		end
	end
	return h, zone, salt
end

-- ---------- v5: tall sandstone ridges (cuestas) players can climb: a long gentle dip slope up to a crest, then a steep
-- stratified face. face = +1 puts the steep face on the axis' left (+v) side.
local RIDGES = {
	{ id = "RidgeSouth", x = -180, z = 625, len = 380, w = 190, h = 88, dir = 10, face = 1 },
	{ id = "RidgeNorth", x = -220, z = -585, len = 320, w = 170, h = 80, dir = -15, face = -1 },
	{ id = "RidgeWest", x = -640, z = 735, len = 300, w = 170, h = 76, dir = 55, face = 1 },
}
T.RIDGES = RIDGES
local function ridgeRise(rd, x, z)
	local a = math.rad(rd.dir)
	local dx, dz = x - rd.x, z - rd.z
	local u = dx * math.cos(a) + dz * math.sin(a)
	local v = (-dx * math.sin(a) + dz * math.cos(a)) * rd.face
	local L, W = rd.len / 2, rd.w / 2
	if math.abs(u) >= L or math.abs(v) >= W then
		return 0
	end
	local crest = W * 0.45 + 10 * math.noise(u / 80, rd.h, 401)
	local hh = rd.h * (0.85 + 0.15 * math.noise(u / 60, 3.3, 403)) * smooth(L, L - 90, math.abs(u))
	if v < crest then
		local s = math.clamp((v + W) / (crest + W), 0, 1)
		return hh * (0.35 * s * s * (3 - 2 * s) + 0.65 * s) + 1.5 * math.noise(x / 20, z / 20, 405) * s
	end
	-- the steep face, broken into a couple of ledges
	local f = smooth(W, crest + 4, v)
	local step = hh * 0.33
	local y = hh * f
	return (math.floor(y / step) + smooth(0.55, 1, (y / step) % 1)) * step
end

local function natural(x, z)
	local h = 9 + 9 * fbm(x, z, 420, 4, 1)
	-- dune crests bent by the wind, over most of the map
	local wx = x + 70 * math.noise(x / 320, z / 320, 5)
	local wz = z + 70 * math.noise(x / 320, z / 320, 9)
	local crest = math.max(1 - math.abs(math.noise(wx / 140, wz / 260, 3)) * 2.1, 0) ^ 2
	local duneMask = smooth(-0.45, 0.15, math.noise(x / 650, z / 650, 7))
	h += crest * 16 * duneMask
	-- rounder dunes in between
	h += 5 * math.max(fbm(x, z, 110, 2, 33), -0.2)
	-- fine ripples
	h += 1.6 * fbm(x, z, 40, 2, 21)
	return h
end
for _, f in FLATS do
	f.h = f.h or math.clamp(natural(f.x, f.z), 6, 30)
end

local function massifRise(m, x, z)
	local dx, dz = x - m.x, z - m.z
	local a = math.rad(m.rot or 0)
	local rx, rz = dx * math.cos(a) - dz * math.sin(a), dx * math.sin(a) + dz * math.cos(a)
	local d = math.sqrt((rx / m.rx) ^ 2 + (rz / m.rz) ^ 2) + 0.16 * math.noise(x / 55, z / 55, 31 + m.h) + 0.06 * math.noise(x / 14, z / 14, 7)
	if d >= 1 then
		return 0
	end
	-- steep sides, a broken stepped top
	local rise = m.h * smooth(1, 0.78, d)
	rise *= 0.86 + 0.14 * math.noise(x / 70, z / 70, 13 + m.h)
	local step = 7
	local s = rise / step
	return (math.floor(s) + smooth(0.7, 1, s % 1)) * step
end

-- the ground height at (x, z), and what it is made of
function T.height(x, z)
	local h = natural(x, z)
	for _, f in FLATS do
		local d = math.sqrt((x - f.x) ^ 2 + (z - f.z) ^ 2) + 10 * math.noise(x / 60, z / 60, 3)
		if d < f.r + f.blend then
			h += (f.h - h) * smooth(f.r + f.blend, f.r, d)
		end
	end
	-- the lake: shore, bed and the island
	local ld = T.lakeDist(x, z)
	if ld < 1.25 then
		local shore = WATER + 1.2
		if ld >= 1 then
			h += (math.min(h, shore + (ld - 1) * 30) - h) * smooth(1.25, 1, ld)
		else
			-- (v5.3) the bed: a pale shallow shelf along the shore, then a deep bowl with deeper pockets, so the clearer water
			-- reads as an oasis with real depth (the shoreline itself is unchanged)
			local shelf = smooth(1, 0.84, ld)
			local bowl = smooth(0.88, 0.3, ld)
			local pockets = math.max(0, math.noise(x / 70, z / 70, 63)) * 12 * smooth(0.82, 0.5, ld)
			h = WATER - 0.6 - 2.4 * shelf - 16 * bowl - pockets
		end
		for _, I in ISLANDS do
			local id = T.islandDist(x, z, I)
			if id < 1.3 then
				-- a flat top, a sand beach, then shallows
				local top = I.h + 0.5 * math.noise(x / 26, z / 26, 73)
				h = math.max(h, WATER - 4 + (top - WATER + 4) * smooth(1.3, 0.72, id))
			end
		end
	end
	-- red rock
	local layered, rock = false, 0
	for _, m in MASSIFS do
		local r = massifRise(m, x, z)
		if r > 1 then
			local base = math.max(h, WATER + 1)
			local hm = base + r
			if hm > h + 1 then
				h = hm
				layered = true
				rock = math.max(rock, r)
			end
		end
	end
	-- the tall climbable ridges
	for _, rd in RIDGES do
		local r = ridgeRise(rd, x, z)
		if r > 1 then
			local hm = math.max(h, WATER + 1) + r
			if hm > h + 1 then
				h = hm
				layered = true
				rock = math.max(rock, r)
			end
		end
	end
	-- the dried waterfall canyon
	local ch, canyon, salt = T.canyon(x, z, h)
	if ch then
		h = ch
		if canyon == "desert" then
			canyon = nil
		end
	end
	-- red cliffs round the edge (in the canyon only tier 1 meets them, and only right at the edge)
	local edge = math.min(x - X0, X1 - x, z - Z0, Z1 - z)
	local mountain = smooth(95, 12, edge + 18 * math.noise(x / 90, z / 90, 17))
	if canyon then
		mountain = if canyon == "t1" then smooth(45, 8, edge + 8 * math.noise(x / 60, z / 60, 19)) else 0
	end
	if mountain > 0 then
		h = math.max(h, h + mountain * (60 + 45 * fbm(x, z, 170, 3, 11)))
	end
	return h, layered, mountain, ld, rock, canyon, salt
end

function T.clear()
	workspace.Terrain:Clear()
end

function T.colours()
	local terrain = workspace.Terrain
	terrain:SetMaterialColor(Enum.Material.Sand, Color3.fromRGB(226, 168, 86)) -- v5: warmer orange-yellow
	terrain:SetMaterialColor(Enum.Material.Limestone, Color3.fromRGB(214, 154, 105)) -- sunlit sandstone bands (D69A69)
	terrain:SetMaterialColor(Enum.Material.Salt, Color3.fromRGB(216, 198, 165)) -- pale mineral staining (D8C6A5)
	terrain:SetMaterialColor(Enum.Material.Mud, Color3.fromRGB(18, 52, 60)) -- the deep lake bed (dark teal under the water)
	terrain:SetMaterialColor(Enum.Material.Sandstone, Color3.fromRGB(178, 96, 64))
	terrain:SetMaterialColor(Enum.Material.Rock, Color3.fromRGB(150, 70, 44)) -- rust, for the recessed hoodoo bands
	terrain:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(198, 160, 120)) -- dry sediment (C6A078)
	terrain:SetMaterialColor(Enum.Material.Slate, Color3.fromRGB(196, 168, 128)) -- stony ground under the ruins (not land)
	terrain.WaterColor = Color3.fromRGB(10, 104, 118)
	terrain.WaterTransparency = 0.88 -- clear: the bed's depth shows (pale shallows, dark deeps)
	terrain.WaterReflectance = 0.12
	terrain.WaterWaveSize = 0.12
	terrain.WaterWaveSpeed = 10
end

-- writes one row of chunks (row 0 .. ROWS-1)
-- one chunk; with `dirty`, only the columns it picks are rewritten and the rest is kept as it is
local function chunk(cx0, cz0, dirty)
	local terrain = workspace.Terrain
	local M = Enum.Material
	do
		local nx = math.min(CHUNK, math.floor((X1 - cx0) / V))
		local nz = math.min(CHUNK, math.floor((Z1 - cz0) / V))
		if nx > 0 and nz > 0 then
			local H, info = {}, {}
			local top = YMIN + 8
			for i = -1, nx do
				H[i] = {}
				for k = -1, nz do
					local x, z = cx0 + (i + 0.5) * V, cz0 + (k + 0.5) * V
					local h, layered, mountain, ld, rock, canyon, salt = T.height(x, z)
					H[i][k] = h
					if i >= 0 and k >= 0 and i < nx and k < nz then
						info[i * 1000 + k] = { layered, mountain, ld, x, z, rock, canyon or false, salt or false }
						top = math.max(top, h, WATER)
					end
				end
			end
			local ny = math.ceil((top - YMIN) / V) + 1
			local mats, occ
			if dirty then
				ny = math.ceil((PATCH_TOP - YMIN) / V)
				mats, occ = terrain:ReadVoxels(Region3.new(Vector3.new(cx0, YMIN, cz0), Vector3.new(cx0 + nx * V, YMIN + ny * V, cz0 + nz * V)), V)
			else
				mats, occ = {}, {}
				for i = 1, nx do
					mats[i], occ[i] = {}, {}
					for j = 1, ny do
						mats[i][j], occ[i][j] = table.create(nz, M.Air), table.create(nz, 0)
					end
				end
			end
			for i = 0, nx - 1 do
				for k = 0, nz - 1 do
					local h = H[i][k]
					local layered, mountain, ld, x, z, rock, canyon, salt = table.unpack(info[i * 1000 + k])
					if not dirty or dirty(x, z) then
					if dirty then
						for j = 1, ny do
							mats[i + 1][j][k + 1] = M.Air
							occ[i + 1][j][k + 1] = 0
						end
					end
					local slope = math.max(math.abs(H[i + 1][k] - H[i - 1][k]), math.abs(H[i][k + 1] - H[i][k - 1])) / (2 * V)
					local surface
					local banded, strata = false, false
					if canyon then
						-- the dried canyon: stratified cliffs, dry sediment and gravel in the basin, pale mineral staining in
						-- the old channels; tier 1 is bare rock (no sand: nobody can reach it to water it)
						banded, strata = true, true
						if slope > 0.5 then
							surface = strataAt(h, x, z)
						elseif salt then
							surface = M.Salt
						elseif canyon == "basin" or canyon == "ravine" then
							surface = if math.noise(x / 16, z / 16, 97) > 0.32 then M.Slate else M.Ground -- Slate: gravel patches
						elseif canyon == "t1" then
							surface = if math.noise(x / 20, z / 20, 99) > 0.1 then M.Limestone else M.Sandstone
						else
							surface = if math.noise(x / 18, z / 18, 98) > 0.18 then M.Sand else M.Sandstone
						end
					elseif layered or mountain > 0.4 then
						banded = true
						if slope > 0.55 then
							surface = M.Sandstone
						else
							surface = if math.noise(x / 22, z / 22, 91) > 0.05 then M.Sand else M.Sandstone
						end
					elseif slope > 1.0 then
						surface = M.Sandstone
					else
						surface = M.Sand
						-- green on the hub island's top, round the landing, and in patches along the lake shore
						local id = T.islandDist(x, z)
						local land = math.sqrt((x - 300) ^ 2 + (z - 222) ^ 2) + 10 * math.noise(x / 30, z / 30, 41)
						if id < 0.8 then
							surface = if id < 0.66 or math.noise(x / 14, z / 14, 43) > 0 then M.Grass else M.LeafyGrass
						elseif land < 60 and ld > 1.04 then
							surface = if land < 42 then M.Grass else M.LeafyGrass
						elseif T.islandDist(x, z, ISLANDS[2]) < 0.8 then
							surface = if math.noise(x / 12, z / 12, 45) > -0.2 then M.LeafyGrass else M.Grass
						elseif ld >= 0.99 and ld < 1.1 and h < WATER + 6 then
							-- (v5) a continuous lush band round the whole shore, as in the owner's oasis reference
							surface = if math.noise(x / 18, z / 18, 49) > -0.15 then M.LeafyGrass else M.Grass
						elseif ld >= 1.1 and ld < 1.18 and math.noise(x / 26, z / 26, 47) > 0.0 and h < WATER + 8 then
							surface = M.LeafyGrass
						elseif ld < 0.99 and h < WATER - 9 then
							surface = M.Mud -- the deep bed: reads as dark, deep turquoise
						elseif ld < 0.99 and h > WATER - 3.5 and math.noise(x / 15, z / 15, 51) > 0.15 then
							surface = M.Salt -- pale mineral (travertine) shallows, as in the owner's Havasu reference
						end
					end
					for j = 1, ny do
						local yc = YMIN + (j - 0.5) * V
						local fill = math.clamp((h - (yc - V / 2)) / V, 0, 1)
						if fill > 0 then
							local depth = h - yc
							local material = surface
							-- (v5.2) on gentle ground the bands stay under a full voxel of surface, so they don't draw contour rings
							if strata then
								if depth > 1.5 and (slope > 0.5 or depth > 4.5) then
									material = strataAt(yc, x, z)
								end
							elseif banded and depth > 1.5 then
								material = if math.floor((yc + 0.5 * math.noise(x / 80, z / 80, 5)) / 4) % 3 == 0 then M.Rock else M.Sandstone
							elseif depth > 10 then
								material = M.Sandstone
							elseif depth > 3 and surface ~= M.Rock then
								material = M.Sand
							end
							mats[i + 1][j][k + 1] = material
							occ[i + 1][j][k + 1] = fill
						elseif ld < 1 and yc - V / 2 < WATER then
							mats[i + 1][j][k + 1] = M.Water
							occ[i + 1][j][k + 1] = math.clamp((WATER - (yc - V / 2)) / V, 0, 1)
						end
					end
					end
				end
			end
			local region = Region3.new(Vector3.new(cx0, YMIN, cz0), Vector3.new(cx0 + nx * V, YMIN + ny * V, cz0 + nz * V))
			if dirty then
				-- writing Water into a cell that holds sand keeps the sand (shorelines), so first write the chunk with every
				-- water cell emptied, then the real thing
				local dry, dryOcc = {}, {}
				for i = 1, nx do
					dry[i], dryOcc[i] = {}, {}
					for j = 1, ny do
						local row, orow = table.clone(mats[i][j]), table.clone(occ[i][j])
						for k = 1, nz do
							if row[k] == M.Water then
								row[k], orow[k] = M.Air, 0
							end
						end
						dry[i][j], dryOcc[i][j] = row, orow
					end
				end
				terrain:WriteVoxels(region, V, dry, dryOcc)
			end
			terrain:WriteVoxels(region, V, mats, occ)
			task.wait()
		end
	end
end

-- writes one row of chunks (row 0 .. ROWS-1)
function T.row(row)
	for col = 0, T.COLS - 1 do
		chunk(X0 + col * CHUNK * V, Z0 + row * CHUNK * V)
	end
end

-- rewrites only the columns `dirty(x, z)` picks, inside the box; everything else (e.g. Slate under ruins) is kept
function T.patch(bx0, bz0, bx1, bz1, dirty)
	local S = CHUNK * V
	for row = math.max(0, math.floor((bz0 - Z0) / S)), math.min(T.ROWS - 1, math.floor((bz1 - Z0) / S)) do
		for col = math.max(0, math.floor((bx0 - X0) / S)), math.min(T.COLS - 1, math.floor((bx1 - X0) / S)) do
			chunk(X0 + col * S, Z0 + row * S, dirty)
		end
	end
end

return T
