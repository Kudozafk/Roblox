-- NoGrowMap builder (2026-12-29, owner's marked map: "whatever is highlighted in PINK should be changed to not grow
-- grass, it's more rocks, mountains, and the colosseum"). Reads the map as it stands in Studio and works out which 4x4
-- cells are rock, colosseum or east ruins, then writes them into ServerScriptService.Water.NoGrowMap, which Restore
-- reads when a server starts. Run it again (Edit mode, command bar) after moving mountains, rocks or ruins:
--     require(game.ServerStorage.ModelBuilders.NoGrowMap:Clone())()
-- Layers: 1 Rocks (the border mountains, the mesas, every rock and boulder), 2 Colosseum (with its arena), 3 EastRuins
-- (the stone and paving of Map.Landmarks.EastCity). The canyon (orange on the owner's map), the west ruins (grey) and all
-- sand are left alone, and so are the secret springs (a bare ring of ground would give them away).
local CELL, X0, Z0, N = 4, -1080, -1172, 533 -- Config.Restore.Zones[1]
local CANYON = { { 748, 900 }, { 747, 830 }, { 790, 770 }, { 860, 742 }, { 945, 742 }, { 1000, 770 }, { 1024, 822 }, { 1042, 860 }, { 1046, 970 }, { 1010, 1020 }, { 960, 1046 }, { 846, 1046 }, { 785, 992 }, { 745, 962 } } -- half cells from the zone's corner
local CANYON_TOP = 65 -- ground higher than this behind the canyon is the border mountain
local BIG = 60 -- a rock of at least this many cells is a mountain: its sand pockets (POCKET cells at most) are rock too
local POCKET, CRUMB = 150, 20

return function()
	local M = workspace.Map
	local L = M.Landmarks
	local E = game:GetService("EncodingService")
	local function rays(list)
		local p = RaycastParams.new()
		p.FilterType = Enum.RaycastFilterType.Include
		p.FilterDescendantsInstances = list
		p.IgnoreWater = false
		return p
	end
	local onGround, onTop = rays({ workspace.Terrain }), rays({ M, workspace.Terrain })
	local m = Enum.Material
	local ROCK = { [m.Sandstone] = true, [m.Rock] = true, [m.Basalt] = true }
	local WALL = { [m.Salt] = true, [m.Limestone] = true } -- rock too in the corner behind the canyon (elsewhere it is the lake's pale shore)
	local NEVER = { [m.Water] = true, [m.Grass] = true, [m.LeafyGrass] = true, [m.Rock] = true, [m.Basalt] = true }
	local CLIFF = { [m.Sandstone] = true, [m.Ground] = true, [m.Salt] = true, [m.Limestone] = true, [m.Mud] = true }

	-- a grid is a flat table of booleans, index row * N + column + 1
	local function grid() return table.create(N * N, false) end
	local function at(g, c, r) return c >= 0 and r >= 0 and c < N and r < N and g[r * N + c + 1] end
	local function disk(radius)
		local list = {}
		for x = -radius, radius do for y = -radius, radius do if x * x + y * y <= radius * radius + 0.5 then table.insert(list, { x, y }) end end end
		return list
	end
	local clamp = math.clamp
	-- grows (want = true) or shrinks (want = false) a shape by a disk; past the map's edge the edge itself goes on
	local function spread(g, radius, want)
		local out, d = grid(), disk(radius)
		for r = 0, N - 1 do
			for c = 0, N - 1 do
				local v = not want
				for _, o in d do
					if g[clamp(r + o[2], 0, N - 1) * N + clamp(c + o[1], 0, N - 1) + 1] == want then v = want break end
				end
				out[r * N + c + 1] = v
			end
			if r % 40 == 39 then task.wait() end
		end
		return out
	end
	local function close(g, radius) return spread(spread(g, radius, true), radius, false) end
	local FOUR, EIGHT = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }, { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }
	local function pieces(g, around)
		local seen, list = grid(), {}
		for i = 1, N * N do
			if g[i] and not seen[i] then
				seen[i] = true
				local piece, head = { i }, 1
				while head <= #piece do
					local k = piece[head] - 1
					head += 1
					local c, r = k % N, k // N
					for _, o in around do
						local x, y = c + o[1], r + o[2]
						if at(g, x, y) and not seen[y * N + x + 1] then
							seen[y * N + x + 1] = true
							table.insert(piece, y * N + x + 1)
						end
					end
				end
				table.insert(list, piece)
			end
		end
		task.wait()
		return list
	end
	local function edge(piece)
		for _, i in piece do
			local c, r = (i - 1) % N, (i - 1) // N
			if c == 0 or r == 0 or c == N - 1 or r == N - 1 then return true end
		end
		return false
	end
	local function inCanyon(c, r)
		local x, y, inside = c * 2 + 1, r * 2 + 1, false
		for i, a in CANYON do
			local b = CANYON[i % #CANYON + 1]
			if (a[2] > y) ~= (b[2] > y) and x < (b[1] - a[1]) * (y - a[2]) / (b[2] - a[2]) + a[1] then inside = not inside end
		end
		return inside
	end

	-- 1. read the ground, and what stands on it
	local canyon, rock, land, steepSand, form, arena, east, slate = grid(), grid(), grid(), grid(), grid(), grid(), grid(), grid()
	local eastLow, eastHigh = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, d in L.EastCity:GetDescendants() do if d:IsA("BasePart") then eastLow = eastLow:Min(d.Position) eastHigh = eastHigh:Max(d.Position) end end
	for r = 0, N - 1 do
		for c = 0, N - 1 do
			local i, x, z = r * N + c + 1, X0 + (c + 0.5) * CELL, Z0 + (r + 0.5) * CELL
			local hit = workspace:Raycast(Vector3.new(x, 300, z), Vector3.new(0, -400, 0), onGround)
			if hit then
				local k, flat = hit.Material, hit.Normal.Y >= 0.6
				canyon[i] = inCanyon(c, r) and hit.Position.Y < CANYON_TOP
				rock[i] = not canyon[i] and (ROCK[k] or (WALL[k] and x > 600 and z > 500)) == true
				land[i] = not NEVER[k] and not (CLIFF[k] and not flat)
				steepSand[i] = k == m.Sand and not flat and not canyon[i]
				slate[i] = k == m.Slate and x > eastLow.X - 30 and x < eastHigh.X + 30 and z > eastLow.Z - 30 and z < eastHigh.Z + 30
			end
			local top = workspace:Raycast(Vector3.new(x, 250, z), Vector3.new(0, -400, 0), onTop)
			local thing = top and top.Instance
			if thing and thing ~= workspace.Terrain then
				form[i] = thing:IsDescendantOf(M.Formations)
				arena[i] = thing:IsDescendantOf(L.Colosseum)
				east[i] = thing:IsDescendantOf(L.EastCity)
			end
		end
		if r % 6 == 5 then task.wait() end
	end

	-- 2. mountains: every big rock, closed up, with the sand pockets on top; small rocks as they are
	local big, small = grid(), grid()
	for _, piece in pieces(rock, EIGHT) do
		local into = if #piece >= BIG then big else small
		for _, i in piece do into[i] = true end
	end
	big = close(big, 2)
	local open = grid()
	for i = 1, N * N do
		big[i] = big[i] and not canyon[i]
		open[i] = not big[i] and not canyon[i]
	end
	for _, piece in pieces(open, FOUR) do
		if #piece <= POCKET then for _, i in piece do big[i] = true end end
	end
	local flank = spread(big, 3, true)
	form = close(form, 1)
	local layer = table.create(N * N, 0)
	for i = 1, N * N do
		if not canyon[i] and (big[i] or small[i] or form[i] or (steepSand[i] and flank[i])) then layer[i] = 1 end
	end
	for _, b in M.Oasis:GetDescendants() do -- the loose boulders
		if b:IsA("BasePart") and b.Parent.Name:find("^DesertRock") then
			local reach = math.max((b.Size.X + b.Size.Z) / 4, 2.9)
			for c = math.floor((b.Position.X - reach - X0) / CELL), math.floor((b.Position.X + reach - X0) / CELL) do
				for r = math.floor((b.Position.Z - reach - Z0) / CELL), math.floor((b.Position.Z + reach - Z0) / CELL) do
					local dx, dz = X0 + (c + 0.5) * CELL - b.Position.X, Z0 + (r + 0.5) * CELL - b.Position.Z
					if dx * dx + dz * dz <= reach * reach and at(land, c, r) ~= nil and not at(canyon, c, r) then layer[r * N + c + 1] = 1 end
				end
			end
		end
	end

	-- 3. the colosseum: its walls and everything inside them (loose rubble outside keeps its sand)
	arena = spread(spread(arena, 3, false), 3, true)
	local walls
	for _, piece in pieces(arena, FOUR) do if not walls or #piece > #walls then walls = piece end end
	arena = grid()
	for _, i in walls do arena[i] = true end
	arena = spread(arena, 1, true)
	local outside = grid()
	for i = 1, N * N do outside[i] = not arena[i] end
	for _, piece in pieces(outside, FOUR) do if not edge(piece) then for _, i in piece do arena[i] = true end end end
	for i = 1, N * N do
		if layer[i] == 0 then layer[i] = if arena[i] then 2 elseif east[i] or slate[i] then 3 else 0 end
	end

	-- 4. crumbs of sand walled in by all that (nobody could reach them): rock too
	local left = grid()
	for i = 1, N * N do left[i] = land[i] and layer[i] == 0 end
	for _, piece in pieces(left, FOUR) do
		if #piece <= CRUMB then
			local touches, inside = false, false
			for _, i in piece do
				local c, r = (i - 1) % N, (i - 1) // N
				inside = inside or canyon[i]
				for _, o in FOUR do
					local x, y = c + o[1], r + o[2]
					touches = touches or (x >= 0 and y >= 0 and x < N and y < N and layer[y * N + x + 1] > 0)
				end
			end
			if touches and not inside then for _, i in piece do layer[i] = 1 end end
		end
	end

	-- 5. pack it
	local raw, count, before, after = buffer.create(N * N), { 0, 0, 0 }, 0, 0
	for i = 1, N * N do
		buffer.writeu8(raw, i - 1, layer[i])
		if land[i] then
			before += 1
			if layer[i] > 0 then count[layer[i]] += 1 else after += 1 end
		end
	end
	local packed = buffer.tostring(E:Base64Encode(E:CompressBuffer(raw, Enum.CompressionAlgorithm.Zstd, 19)))
	local module = game.ServerScriptService.Water:FindFirstChild("NoGrowMap") or Instance.new("ModuleScript")
	module.Name = "NoGrowMap"
	module.Source = `-- NoGrowMap (written by ServerStorage.ModelBuilders.NoGrowMap, do not edit by hand): the 4x4 cells where nothing grows.\
-- One byte per cell, row by row (Z), then column (X), from the zone's min corner: 0 = grows, 1 = Rocks, 2 = Colosseum,\
-- 3 = EastRuins. Which layers are used: Config.Restore.NoGrowLayers.\
return \{\
	zone = "GreenDesert3", cols = {N}, rows = {N},\
	layers = \{ "Rocks", "Colosseum", "EastRuins" },\
	data = "{packed}",\
}\
`
	module.Parent = game.ServerScriptService.Water
	return `land {before} -> {after} (rocks {count[1]}, colosseum {count[2]}, east ruins {count[3]}); {#packed} characters`
end
