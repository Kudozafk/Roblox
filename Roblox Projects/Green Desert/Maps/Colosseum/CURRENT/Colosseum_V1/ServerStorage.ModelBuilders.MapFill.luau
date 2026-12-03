-- MapFill (2026-11-30, owner: "fill in gaps at spawn/around map"): dresses the empty stretches of the v5 map.
-- The map is cut into 48-stud cells; a flat, dry, walkable cell with nothing standing in it is a gap. Gaps near
-- spawn are filled more often than far ones. By the water a gap gets palms and oasis bushes (palms are named Palm<n>,
-- so they are Waterable and green up when watered); in the dry desert it gets a terrain boulder cluster (no parts),
-- cacti, or a rock with barrel cacti. Kept clear: the spawn, tent and leaderboard, the stone bridge, the colosseum
-- and the dried canyon (dry on purpose). Same seed, same result.
-- Use: F = require(clone of this under ServerStorage.ModelBuilders); F.build() (removes Map.Fill and rebuilds it).
-- Marks are parts with the Template attribute (PlaceTemplates puts the models on them when the game runs).
local F = {}

local SEED = 20261130
local C = 48
local MAP = { minX = -1080, maxX = 1050, minZ = -1170, maxZ = 958 }
local CLEAR = {
	{ Vector2.new(18, 23), 40 }, -- spawn
	{ Vector2.new(2, 12), 30 }, -- tent
	{ Vector2.new(54, 88), 18 }, -- leaderboard
	{ Vector2.new(294, 217), 30 }, -- bridge landing / camel
	{ Vector2.new(-700, -790), 240 }, -- colosseum (2026-12-03: Blender colosseum, 390 x 324)
}
local BRIDGE = { Vector2.new(72, 62), Vector2.new(294, 217), 24 }
local CANYON = { Vector2.new(740, 650), 340 }
-- The hub island's open lawn round the spawn (set by hand; the spawn, the tent and the walk to the bridge stay clear).
local SPAWN = {
	{ "PalmTree", -36, -12, 1.05 }, { "PalmTree", 56, -14, 0.95 }, { "PalmTree", -40, 52, 1.1 }, { "PalmTree", 58, 62, 1 },
	{ "OasisBush", 52, 26, 1.2 }, { "OasisBush", 57, 33, 1 }, { "OasisBush", -30, 30, 1.3 }, { "OasisBush", -25, 37, 1 },
	{ "OasisBush", 32, -10, 1.1 }, { "OasisBush", -34, -4, 1 }, { "OasisBush", -6, 58, 1.2 },
	{ "Crate", 25, 3, 1 }, { "Crate", 28.5, 5, 0.85 },
	{ "BarrelCactus", 48, 40, 1.1 }, { "BarrelCactus", -36, 12, 1 }, { "BarrelCactus", 8, 62, 0.9 },
	{ "Rock", -38, 24, 0.55 },
}

local function segDist(p, a, b)
	local ab = b - a
	local t = math.clamp((p - a):Dot(ab) / ab:Dot(ab), 0, 1)
	return (p - (a + ab * t)).Magnitude
end

local function blocked(p)
	for _, c in CLEAR do
		if (p - c[1]).Magnitude < c[2] then
			return true
		end
	end
	if segDist(p, BRIDGE[1], BRIDGE[2]) < BRIDGE[3] then
		return true
	end
	if p.X > 478 and p.Y > 388 and (p - CANYON[1]).Magnitude < CANYON[2] then
		return true
	end
	return false
end

-- (2026-11-30, owner: no grass blades through the shopkeeper's carpet) Terrain Grass grows decorative blades that poke
-- through the rug, so the cells under the rug (from the running game: centre (-1.65, 17.56), 22 x 20, turned 55
-- degrees) are earth (Ground) instead; the rug covers them. Restore never regrows them: the tent is a no-grow spot.
-- (A first try changed the whole tent footprint plus a margin; that showed as a tan band round the tent, so
-- F.tentFloor first puts Grass back over that wider area.)
function F.tentFloor()
	local terrain = workspace.Terrain
	local function cellsIn(cf, hx, hz, step, fn)
		local done = {}
		for lx = -hx, hx, step do
			for lz = -hz, hz, step do
				local p = cf:PointToWorldSpace(Vector3.new(lx, 0, lz))
				local cx, cz = math.floor(p.X / 4) * 4, math.floor(p.Z / 4) * 4
				local key = cx .. "," .. cz
				if not done[key] then
					done[key] = true
					fn(cx, cz)
				end
			end
		end
	end
	-- undo the first try
	cellsIn(CFrame.new(1.98, 0, 12.38) * CFrame.Angles(0, math.rad(55), 0), 21, 13, 1, function(cx, cz)
		local region = Region3.new(Vector3.new(cx, -8, cz), Vector3.new(cx + 4, 24, cz + 4))
		terrain:ReplaceMaterial(region, 4, Enum.Material.LeafyGrass, Enum.Material.Grass)
		terrain:ReplaceMaterial(region, 4, Enum.Material.Ground, Enum.Material.Grass)
	end)
	-- earth under the rug: cells whose centre lies within the rug
	local rug = CFrame.new(-1.65, 0, 17.56) * CFrame.Angles(0, math.rad(55), 0)
	local changed = 0
	cellsIn(rug, 11, 10, 1, function(cx, cz)
		local p = rug:PointToObjectSpace(Vector3.new(cx + 2, 0, cz + 2))
		if math.abs(p.X) <= 11 and math.abs(p.Z) <= 10 then
			terrain:ReplaceMaterial(Region3.new(Vector3.new(cx, -8, cz), Vector3.new(cx + 4, 24, cz + 4)), 4, Enum.Material.Grass, Enum.Material.Ground)
			changed += 1
		end
	end)
	return changed
end

function F.build()
	local terrain = workspace.Terrain
	local map = workspace.Map
	local old = map:FindFirstChild("Fill")
	if old then
		old:Destroy()
	end
	local rng = Random.new(SEED)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { terrain }
	params.IgnoreWater = false
	local function ground(x, z)
		return workspace:Raycast(Vector3.new(x, 400, z), Vector3.new(0, -700, 0), params)
	end
	-- what already stands: every small part under Map
	local taken = {}
	for _, d in map:GetDescendants() do
		if d:IsA("BasePart") and d.Size.Magnitude < 80 then
			taken[math.floor(d.Position.X / C) .. "," .. math.floor(d.Position.Z / C)] = true
		end
	end
	-- the next free PalmN number (Tagging makes Palm<n> Waterable)
	local palmN = 0
	for _, d in map:GetDescendants() do
		local n = tonumber(d.Name:match("^Palm(%d+)$"))
		if n and n > palmN then
			palmN = n
		end
	end
	local fill = Instance.new("Folder")
	fill.Name = "Fill"
	local marks = Instance.new("Folder")
	marks.Name = "Marks"
	marks.Parent = fill
	local counts = { PalmTree = 0, OasisBush = 0, Cactus = 0, BarrelCactus = 0, Rock = 0, Boulders = 0 }
	local function mark(template, x, z, scale, name)
		local hit = ground(x, z)
		if not hit or hit.Material == Enum.Material.Water or hit.Normal.Y < 0.75 then
			return false
		end
		local p = Instance.new("Part")
		p.Name = name or (template .. "Fill" .. (counts[template] + 1))
		p.Size = Vector3.new(2, 1, 2)
		p.Transparency = 1
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CFrame = CFrame.new(hit.Position + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
		p:SetAttribute("Template", template)
		p:SetAttribute("Scale", scale)
		p.Parent = marks
		counts[template] += 1
		return true
	end
	local function boulders(x, z)
		local n = rng:NextInteger(2, 4)
		for _ = 1, n do
			local bx, bz = x + rng:NextNumber(-8, 8), z + rng:NextNumber(-8, 8)
			local hit = ground(bx, bz)
			if hit and hit.Material ~= Enum.Material.Water then
				local r = rng:NextNumber(2, 5.5)
				terrain:FillBall(hit.Position + Vector3.new(0, r * 0.25, 0), r, if rng:NextNumber() < 0.6 then Enum.Material.Sandstone else Enum.Material.Rock)
			end
		end
		counts.Boulders += 1
	end
	local function nearWater(x, z)
		for k = 0, 7 do
			local a = k / 8 * math.pi * 2
			local hit = ground(x + math.cos(a) * 34, z + math.sin(a) * 34)
			if hit and hit.Material == Enum.Material.Water then
				return true
			end
		end
		return false
	end
	for _, s in SPAWN do
		if s[1] == "PalmTree" then
			palmN += 1
			mark("PalmTree", s[2], s[3], s[4], "Palm" .. palmN)
		else
			counts[s[1]] = counts[s[1]] or 0
			mark(s[1], s[2], s[3], s[4])
		end
	end
	for gx = MAP.minX, MAP.maxX - C, C do
		for gz = MAP.minZ, MAP.maxZ - C, C do
			local cx, cz = gx + C / 2, gz + C / 2
			local key = math.floor(cx / C) .. "," .. math.floor(cz / C)
			local centre = Vector2.new(cx, cz)
			local hit = ground(cx, cz)
			if not taken[key] and hit and hit.Material ~= Enum.Material.Water and hit.Normal.Y > 0.8 and hit.Position.Y < 70 and not blocked(centre) then
				local d = (centre - Vector2.new(20, 25)).Magnitude
				local chance = if d < 450 then 0.75 elseif d < 850 then 0.45 else 0.25
				if rng:NextNumber() < chance then
					local x, z = cx + rng:NextNumber(-14, 14), cz + rng:NextNumber(-14, 14)
					if blocked(Vector2.new(x, z)) then
						continue
					end
					if nearWater(cx, cz) then
						if rng:NextNumber() < 0.55 then
							palmN += 1
							mark("PalmTree", x, z, rng:NextNumber(0.85, 1.15), "Palm" .. palmN)
						end
						for _ = 1, rng:NextInteger(1, 2) do
							mark("OasisBush", x + rng:NextNumber(-9, 9), z + rng:NextNumber(-9, 9), rng:NextNumber(0.9, 1.4))
						end
					else
						local roll = rng:NextNumber()
						if roll < 0.45 then
							boulders(x, z)
							if rng:NextNumber() < 0.4 then
								mark("BarrelCactus", x + rng:NextNumber(-7, 7), z + rng:NextNumber(-7, 7), rng:NextNumber(0.8, 1.2))
							end
						elseif roll < 0.75 then
							mark("Cactus", x, z, rng:NextNumber(0.8, 1.25))
							for _ = 1, rng:NextInteger(0, 2) do
								mark("BarrelCactus", x + rng:NextNumber(-8, 8), z + rng:NextNumber(-8, 8), rng:NextNumber(0.8, 1.2))
							end
						else
							mark("Rock", x, z, rng:NextNumber(0.7, 1.3))
							for _ = 1, rng:NextInteger(1, 3) do
								mark("BarrelCactus", x + rng:NextNumber(-8, 8), z + rng:NextNumber(-8, 8), rng:NextNumber(0.8, 1.2))
							end
						end
					end
				end
			end
		end
		task.wait()
	end
	fill.Parent = map
	return counts
end

return F
