-- Restore: the whole map is one restoration zone (Config.Restore.Zones). Water that lands on bare ground turns it
-- green at once: the terrain becomes grass, and full-grown grass, flowers and small plants appear (no growth stages).
-- Bushes and trees sprout as saplings and grow in stages as they are watered (Growth).
-- The server counts the restored ground: Workspace attributes DesertGreen (0 to 1, the top bar), RestorationPercent
-- (0 to 100), RestoredCells, LandCells, and Zone_<id> (0 to 100) per zone. Each restored cell also belongs to a named area
-- (Config.Areas): the area's style decides what grows there, and Areas gets each area's progress. The main pond, the
-- springs' basins and the market tent (Config.Restore.NoGrow) are not land: nothing grows there and they do not count.
-- (2026-12-29, owner's marked map) Nor are the mountains, the rocks, the colosseum and the east ruins (NoGrowMap): water
-- leaves them as they are, they pay nothing and the restoration percentage does not wait for them.
-- The server paints the terrain and plants the bushes and trees; the grass, flowers, ferns, lavender and sunflowers are
-- built by each screen near its camera (GroundDecor, from Decor), so no cell's look is ever lost and the server holds
-- no decoration parts. Remote WaterEvents.Cells, server to screens: ("add", packed cells) as cells are restored;
-- screen to server: ("sync") once, answered with every restored cell in batches.
local CollectionService = game:GetService("CollectionService")
local EncodingService = game:GetService("EncodingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Water.Config)
local Monetization = require(ReplicatedStorage.Shared:WaitForChild("Monetization"))
local AreaMap = require(ReplicatedStorage.Shared.Water.AreaMap)
local Decor = require(ReplicatedStorage.Shared.Water.Decor)
local Areas = require(script.Parent.Areas)
local NoGrowMap = require(script.Parent.NoGrowMap)
local Progress = require(script.Parent.Progress)
local Analytics = require(script.Parent.Parent.Analytics)
local ScarabData = require(script.Parent.Parent:WaitForChild("Scarabs"):WaitForChild("ScarabData")) -- (2026-12-28) the golden scarab's coins

local settings = Config.Restore
local terrain = workspace.Terrain
local CELL = Decor.CELL -- the terrain's voxel size; zone bounds are multiples of it
local KEY = Decor.KEY -- a cell's key is column * KEY + row
local SYNC_BATCH = 3000 -- cells per sync message (18 KB)
local SYNC_COOLDOWN = 10
local REBUILD_BUDGET = 0.004 -- seconds of each frame a saved world may spend rebuilding
local SINK = 0.35 -- studs a tree's or bush's base goes into the ground
-- (2026-12-16) the tutorial's starter patch (Config.Restore.Starter): land for watering only (see scan and dryStarter)
local STARTER = settings.Starter

local Restore = {}
local events
local zones = {}
local folders = {}
local made = { Bush = 0, Tree = 0 }
local lastMilestone = 0
local rebuilding = 0 -- (2026-12-29) saved worlds coming back right now (Workspace attribute WorldRebuilding)
local paying = 0 -- the cells of the pour being worked out that pay (Restore.water)
local starterPaid = setmetatable({}, { __mode = "k" }) -- [player] = the starter patch's cells that have paid them
local cellHooks = {} -- function(player, zoneIndex, column, row), for every cell a player restores
local outgoing = {} -- cells restored this frame, sent to every screen at the end of it (they pop up)
local outgoingQuiet = {} -- cells of saved worlds rebuilt this frame (they just appear)
local syncedAt = setmetatable({}, { __mode = "k" })

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.FilterDescendantsInstances = { terrain }
rayParams.IgnoreWater = false

local function ground(x, z)
	return workspace:Raycast(Vector3.new(x, settings.TopY, z), Vector3.new(0, -(settings.TopY + 100), 0), rayParams)
end

-- ---------- bushes and trees: built full-grown, then Growth starts them as dry saplings ----------

-- (2026-12-30, owner: "remodel the trees to fit the game's design") The trees and bushes are Blender models of the desert's own
-- kinds (ReplicatedStorage.Assets.Models.DesertTrees.Kit_<name>, each standing on its own zero): Olive, Acacia, Cypress,
-- PaloVerde, Bush and BerryBush. Every plant is turned and sized a little differently and its leaves vary in shade.
local KIT = ReplicatedStorage.Assets.Models:WaitForChild("DesertTrees")
local function buildPlant(name, model, base, rng)
	local shade = 0.9 + rng:NextNumber() * 0.2
	for _, piece in KIT["Kit_" .. name]:GetChildren() do
		local p = piece:Clone()
		p.CFrame = base * p.CFrame
		if p.Name == "Leaves" then
			local h, s, v = p.Color:ToHSV()
			p.Color = Color3.fromHSV(math.clamp(h + (shade - 1) * 0.12, 0, 1), s, math.clamp(v * shade, 0, 1))
		end
		p.Parent = model
	end
	model.WorldPivot = base
	model:ScaleTo(0.82 + rng:NextNumber() * 0.4)
end

local function sprout(group, name, position, rng)
	if made[group] >= (if group == "Tree" then settings.MaxTrees else settings.MaxBushes) then
		return false
	end
	made[group] += 1
	local model = Instance.new("Model")
	model.Name = name
	buildPlant(name, model, CFrame.new(position - Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, rng:NextNumber() * math.pi * 2, 0), rng)
	-- Attributes before the tag: Growth reads them the moment the tag is added.
	model:SetAttribute("GrowthKind", if group == "Tree" then "Tree" else "Plant")
	-- (2026-12-06, streaming) arrives on a screen whole; PlantedAt lets screens pop only fresh plants, not ones
	-- streaming in as a player walks up
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("PlantedAt", workspace:GetServerTimeNow())
	model.Parent = folders.Plants
	CollectionService:AddTag(model, Config.Tags.Waterable)
	return true
end

-- ---------- counting ----------

-- `quiet` (a saved world being rebuilt on joining): milestones and area goals it passes are marked reached with no
-- notices, so a returning player does not get every old accomplishment again.
local function publish(quiet)
	quiet = quiet or rebuilding > 0 -- (2026-12-29) old goals passed while a saved world comes back are never news
	local total, done = 0, 0
	local areaLand, areaDone = {}, {}
	for _, zone in zones do
		total += zone.landCount
		done += zone.restoredCount
		workspace:SetAttribute("Zone_" .. zone.def.id, if zone.landCount > 0 then zone.restoredCount / zone.landCount * 100 else 0)
		for id, count in zone.areaLand do
			areaLand[id] = (areaLand[id] or 0) + count
		end
		for id, count in zone.areaRestored do
			areaDone[id] = (areaDone[id] or 0) + count
		end
	end
	local fraction = if total > 0 then done / total else 0
	workspace:SetAttribute("DesertGreen", fraction)
	workspace:SetAttribute("RestorationPercent", fraction * 100)
	workspace:SetAttribute("RestoredCells", done)
	workspace:SetAttribute("LandCells", total)
	for _, milestone in settings.Milestones do
		if fraction * 100 >= milestone and milestone > lastMilestone then
			lastMilestone = milestone
			if not quiet then
				events.Feedback:FireAllClients("milestone", milestone)
			end
		end
	end
	for _, area in AreaMap.all() do
		Areas.progress(area, areaDone[area.id] or 0, areaLand[area.id] or 0, quiet)
	end
end

-- ---------- restoring one cell ----------

-- Cells under the areas' landmarks, cairns and springs (Workspace.Map.Areas) still turn green and count, but grow
-- nothing, so no grass or sapling grows through a rock or out of a spring's water. Parts held high above the ground
-- (an arch's lintel) leave the ground under them alone.
-- (2026-12-06, owner: "let us grow grass in and around the ruins, closer to it") the ruins' stone ground (Slate) is
-- land now, so grass grows right up to their walls; the cells under the ruins' own walls and floors (Map.Landmarks:
-- EastCity, WestCity, Colosseum) turn green and count but grow no grass, so nothing sticks up through the stone.
local BARE_HOLDERS = { "Areas", "Landmarks.EastCity", "Landmarks.WestCity", "Landmarks.Colosseum" }
local function bareCells(zone)
	local bare = {}
	local map = workspace:FindFirstChild("Map")
	local pieces = {}
	for _, path in BARE_HOLDERS do
		local holder = map
		for name in string.gmatch(path, "[^%.]+") do
			holder = holder and holder:FindFirstChild(name)
		end
		if holder then
			for _, d in holder:GetDescendants() do
				table.insert(pieces, d)
			end
		end
	end
	for index, piece in pieces do
		if index % 2000 == 0 then
			task.wait()
		end
		if piece:IsA("BasePart") then
			local cf, half = piece.CFrame, piece.Size / 2
			local right, up, look = cf.RightVector, cf.UpVector, cf.LookVector
			local ex = math.abs(right.X) * half.X + math.abs(up.X) * half.Y + math.abs(look.X) * half.Z
			local ey = math.abs(right.Y) * half.X + math.abs(up.Y) * half.Y + math.abs(look.Y) * half.Z
			local ez = math.abs(right.Z) * half.X + math.abs(up.Z) * half.Y + math.abs(look.Z) * half.Z
			local below = ground(cf.X, cf.Z)
			if not below or cf.Y - ey <= below.Position.Y + 3 then
				local firstX = math.max(math.floor((cf.X - ex - 0.5 - zone.minX) / CELL), 0)
				local lastX = math.min(math.floor((cf.X + ex + 0.5 - zone.minX) / CELL), zone.cols - 1)
				local firstZ = math.max(math.floor((cf.Z - ez - 0.5 - zone.minZ) / CELL), 0)
				local lastZ = math.min(math.floor((cf.Z + ez + 0.5 - zone.minZ) / CELL), zone.rows - 1)
				for column = firstX, lastX do
					for row = firstZ, lastZ do
						bare[column * KEY + row] = true
					end
				end
			end
		end
	end
	return bare
end

-- True when terrain water lies within ShoreReach studs of (x, z) (a cell on a shore: green, but no grass parts).
local function nearWater(x, z)
	local reach = settings.ShoreReach or 0
	if reach <= 0 then
		return false
	end
	for _, offset in { Vector3.new(reach, 0, 0), Vector3.new(-reach, 0, 0), Vector3.new(0, 0, reach), Vector3.new(0, 0, -reach) } do
		local hit = ground(x + offset.X, z + offset.Z)
		if hit and hit.Material == Enum.Material.Water then
			return true
		end
	end
	return false
end

local PAINTED = {
	Enum.Material.Sand, Enum.Material.Sandstone, Enum.Material.Slate, Enum.Material.Ground, Enum.Material.Salt,
	Enum.Material.Limestone, Enum.Material.Mud,
}

-- Restores one cell in `area`'s style: paints the ground, plants a sapling or bush if the cell has one, and sends the
-- cell to every screen (which grows its grass and flowers; `quiet`: without popping it up). Returns how many bushes or
-- trees it started (0 or 1).
local function restoreCell(zone, key, cx, cz, area, quiet)
	local style = area.style
	local hit = ground(cx, cz)
	if not hit or hit.Material == Enum.Material.Water then
		return 0
	end
	local position = hit.Position
	local groundMaterial = Enum.Material[style.ground or "Grass"]
	-- (2026-12-06) every desert material in the cell's top voxels is painted, not only the one the ray hit: the ray's
	-- material is blended from neighbouring voxels, so a cell could read "Sand" while its own voxels were sandstone, and
	-- stayed sandy though it counted as restored. Two voxels below the hit, too: where the top voxel is thin, the ground
	-- you see is the voxel under it.
	local bottom = math.floor(position.Y / 4) * 4 - 8
	local column = Region3.new(Vector3.new(cx - 2, bottom, cz - 2), Vector3.new(cx + 2, bottom + 16, cz + 2))
	for _, material in PAINTED do
		if material ~= groundMaterial then
			terrain:ReplaceMaterial(column, 4, material, groundMaterial)
		end
	end
	if hit.Material ~= groundMaterial and not table.find(PAINTED, hit.Material) then
		terrain:ReplaceMaterial(column, 4, hit.Material, groundMaterial)
	end
	if zone.bare[key] or hit.Normal.Y < settings.MinFlat or nearWater(cx, cz) then
		return 0
	end
	zone.decorY[key] = position.Y
	table.insert(if quiet then outgoingQuiet else outgoing, { zone.index, key, position.Y })
	if zone.starter[key] then
		return 0 -- the starter patch grows grass only: it dries back to sand, and bushes or trees would stay behind
	end
	local kind, name, ox, oz = Decor.plan(zone.index, key, style)
	if kind == "Tree" or kind == "Bush" then
		local rng = Random.new(key + zone.index * 1000003 + 11)
		-- planted on the ground right under its own spot (not the cell's centre, which on a slope can be higher), and sunk
		-- a little so no gap shows under the trunk on uneven ground
		local spot = ground(cx + ox, cz + oz)
		local y = (if spot and spot.Material ~= Enum.Material.Water then spot.Position.Y else position.Y) - SINK
		sprout(kind, name, Vector3.new(cx + ox, y, cz + oz), rng)
		-- (2026-12-29) it counts as grown also when the world already holds MaxBushes / MaxTrees and no more are placed: the
		-- "grow plants" and "grow trees" goals stopped moving there
		return 1, kind == "Tree" -- (2026-12-06) the second value: it was a tree (Progress counts trees apart from bushes)
	end
	return 0
end

-- Turns the bare ground within `radius` studs of `position` green. Returns how many 4x4 cells were restored.
-- The cells count (and pay) at once; their look appears in a ripple, RIPPLE seconds per stud from the centre.
-- `player` (optional) is credited in the statistics and earns coins (Config.Economy).
-- Gaps fill in: a bare strip left between green ground (green within FILL_REACH cells on both sides of it, along a row,
-- a column or a diagonal) turns green with the water that closes it in, and counts and pays like the rest, so
-- restoring never leaves stripes of desert between pours. Green is restored ground or grass the map started with.
-- Pockets fill in too: a bare patch of at most POCKET_MAX cells that is walled in all round (by green ground, water,
-- rock or a no-grow spot) turns green when water lands next to it, so no island of desert is ever left inside grass.
-- (2026-12-06, owner, after a playtest: "fix it that when we water these patches are left behind") strips of sand up to
-- FILL_REACH cells wide between green fill in, and so does any walled-in sand pocket of up to POCKET_MAX cells, so no
-- stripes or islands of desert are left inside watered ground. The ripple is a little slower and longer, so the green
-- spreads out from the water instead of appearing at once.
-- (2026-12-06, owner, second playtest) diagonal fingers of sand were still left between watered patches: the reach is
-- 4 cells, and a bare cell with at least CROWD_MIN of its 8 neighbours green fills in too (corners and fingers close).
local RIPPLE, RIPPLE_MAX = 0.05, 0.9
-- (2026-12-06, owner, third playtest: "why is it connecting grass growth from so far, it kinda defeats the purpose")
-- the sand strips were really unpainted cells (fixed in restoreCell), so the fill is small again: it only closes
-- thin gaps (FILL_REACH) and small holes (POCKET_MAX) right at the edge of the water (FILL_EDGE cells), never far off.
local FILL_REACH = 2
local FILL_EDGE = 1
local CROWD_MIN = 6
local AROUND = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }
local POCKET_MAX = 20
local NEIGHBOURS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
local FILL_PASSES = 2
local FILL_DIRECTIONS = { { 1, 0 }, { 0, 1 }, { 1, 1 }, { 1, -1 } }

local function green(zone, column, row)
	if column < 0 or row < 0 or column >= zone.cols or row >= zone.rows then
		return false
	end
	local key = column * KEY + row
	return zone.restored[key] == true or zone.grassy[key] == true or zone.saved[key] == true
end

-- Ground that can still be restored: land, not green, and not green in a saved world that is still coming back
-- (2026-12-29: such ground paid a second time when it was watered first).
local function isBare(zone, key)
	return zone.land[key] == true and not zone.restored[key] and not zone.saved[key]
end

local function closedIn(zone, column, row)
	local crowd = 0
	for _, d in AROUND do
		if green(zone, column + d[1], row + d[2]) then
			crowd += 1
		end
	end
	if crowd >= CROWD_MIN then
		return true
	end
	for _, d in FILL_DIRECTIONS do
		local before, after = false, false
		for step = 1, FILL_REACH do
			before = before or green(zone, column - d[1] * step, row - d[2] * step)
			after = after or green(zone, column + d[1] * step, row + d[2] * step)
		end
		if before and after then
			return true
		end
	end
	return false
end

-- Restores one bare cell: counts it, credits the player, and shows it a moment later (the ripple).
local function restoreOne(zone, column, row, position, player)
	local key = column * KEY + row
	zone.restored[key] = true
	-- (2026-12-29) the starter patch dries and is watered again and again: each of its cells pays a player once a visit
	if player and zone.starter[key] then
		local paid = starterPaid[player]
		if not paid then
			paid = {}
			starterPaid[player] = paid
		end
		if not paid[key] then
			paid[key] = true
			paying += 1
		end
	else
		paying += 1
	end
	local cx = zone.minX + (column + 0.5) * CELL
	local cz = zone.minZ + (row + 0.5) * CELL
	local area = AreaMap.at(cx, cz)
	zone.restoredCount += 1
	zone.areaRestored[area.id] = (zone.areaRestored[area.id] or 0) + 1
	if player then
		for _, hook in cellHooks do
			hook(player, zone.index, column, row, area.id, cx, cz) -- (2026-12-15) cx, cz: the cell's centre (Tutorial)
		end
	end
	-- The look of the cell (green ground, grass, plants) follows a moment later, nearer cells first, so the green
	-- ripples outward from where the water landed.
	local wait = math.min(math.sqrt((cx - position.X) ^ 2 + (cz - position.Z) ^ 2) * RIPPLE, RIPPLE_MAX)
	task.delay(wait, function()
		local started, tree = restoreCell(zone, key, cx, cz, area)
		if started > 0 then
			Areas.bump(player, "StatPlants", started)
			if tree then
				Progress.add(player, "trees", 1)
			end
		end
	end)
end

-- Restores every walled-in bare patch touching the box (x0..x1, z0..z1) of cells. Returns how many cells.
local function fillPockets(zone, x0, x1, z0, z1, position, player)
	local seen, filled = {}, 0
	for column = math.max(x0, 0), math.min(x1, zone.cols - 1) do
		for row = math.max(z0, 0), math.min(z1, zone.rows - 1) do
			local start = column * KEY + row
			if isBare(zone, start) and not seen[start] then
				-- the bare patch this cell belongs to; not a pocket once it grows past POCKET_MAX or reaches the edge
				local patch, queue, head, open = {}, { start }, 1, false
				seen[start] = true
				while head <= #queue and not open do
					local key = queue[head]
					head += 1
					table.insert(patch, key)
					if #patch > POCKET_MAX then
						open = true
						break
					end
					local c, r = key // KEY, key % KEY
					for _, d in NEIGHBOURS do
						local nc, nr = c + d[1], r + d[2]
						if nc < 0 or nr < 0 or nc >= zone.cols or nr >= zone.rows then
							open = true
							break
						end
						local nk = nc * KEY + nr
						if not seen[nk] and isBare(zone, nk) then
							seen[nk] = true
							table.insert(queue, nk)
						end
					end
				end
				if not open then
					for _, key in patch do
						restoreOne(zone, key // KEY, key % KEY, position, player)
						filled += 1
					end
				end
			end
		end
	end
	return filled
end

-- `noCoins` (2026-12-25, the watering drone): the ground counts and is saved for `player`, but pays no coins.
-- `more` (2027-01-02): see Monetization.widen, the Restoration Boost of the Robux shop
function Restore.water(position, radius, player, noCoins, more)
	radius = Monetization.widen(player, radius, more)
	local added = 0
	paying = 0
	local radiusSquared = radius * radius
	for _, zone in zones do
		if zone.ready then
			local firstX = math.max(math.floor((position.X - radius - zone.minX) / CELL), 0)
			local lastX = math.min(math.floor((position.X + radius - zone.minX) / CELL), zone.cols - 1)
			local firstZ = math.max(math.floor((position.Z - radius - zone.minZ) / CELL), 0)
			local lastZ = math.min(math.floor((position.Z + radius - zone.minZ) / CELL), zone.rows - 1)
			local here = 0
			for column = firstX, lastX do
				for row = firstZ, lastZ do
					local key = column * KEY + row
					if isBare(zone, key) then
						local cx = zone.minX + (column + 0.5) * CELL
						local cz = zone.minZ + (row + 0.5) * CELL
						local dx = math.max(math.abs(cx - position.X) - CELL / 2, 0)
						local dz = math.max(math.abs(cz - position.Z) - CELL / 2, 0)
						if dx * dx + dz * dz <= radiusSquared then
							restoreOne(zone, column, row, position, player)
							here += 1
						end
					end
				end
			end
			-- the strips this water closed in (a fill can close in the next one, so a few passes)
			if here > 0 then
				local reach = FILL_EDGE
				for _ = 1, FILL_PASSES do
					local filled = 0
					for column = math.max(firstX - reach, 0), math.min(lastX + reach, zone.cols - 1) do
						for row = math.max(firstZ - reach, 0), math.min(lastZ + reach, zone.rows - 1) do
							local key = column * KEY + row
							if isBare(zone, key) and closedIn(zone, column, row) then
								restoreOne(zone, column, row, position, player)
								filled += 1
							end
						end
					end
					here += filled
					if filled == 0 then
						break
					end
				end
				here += fillPockets(zone, firstX - reach, lastX + reach, firstZ - reach, lastZ + reach, position, player)
			end
			added += here
		end
	end
	if added > 0 then
		Areas.bump(player, "StatCells", paying)
		if not noCoins and paying > 0 then
			-- (2026-12-05) a sandstorm pays more (Config.Economy.Weather)
			local earned = ScarabData.coins(player, paying * Config.Economy.CoinsPerCell * (Config.Economy.weather().coins or 1), true)
			Areas.bump(player, "Coins", earned)
			Analytics.earn(player, earned, "restore")
		end
		publish()
	end
	return added, paying -- (paying: without the starter patch's cells that were paid before)
end

-- Called with (player, zoneIndex, column, row, areaId, x, z) for every cell a player restores (PlayerData keeps their
-- world; the Tutorial counts cells inside its beginner patch).
function Restore.onRestored(hook)
	table.insert(cellHooks, hook)
end

-- (2026-12-15, tutorial) How many bare land cells (not restored yet) have their centre within radius of (x, z).
function Restore.bareNear(x, z, radius)
	local count = 0
	for _, zone in zones do
		if zone.ready then
			local c0 = math.max(0, math.floor((x - radius - zone.minX) / CELL))
			local c1 = math.min(zone.cols - 1, math.floor((x + radius - zone.minX) / CELL))
			local r0 = math.max(0, math.floor((z - radius - zone.minZ) / CELL))
			local r1 = math.min(zone.rows - 1, math.floor((z + radius - zone.minZ) / CELL))
			for column = c0, c1 do
				for row = r0, r1 do
					local key = column * KEY + row
					if isBare(zone, key) then
						local cx = zone.minX + (column + 0.5) * CELL
						local cz = zone.minZ + (row + 0.5) * CELL
						if (cx - x) ^ 2 + (cz - z) ^ 2 <= radius * radius then
							count += 1
						end
					end
				end
			end
		end
	end
	return count
end

-- (2026-12-27, Scout Goggle Wrap) Calls visit(x, z) with the centre of every bare land cell within radius of (x, z).
function Restore.eachBare(x, z, radius, visit)
	for _, zone in zones do
		if zone.ready then
			for column = math.max(0, math.floor((x - radius - zone.minX) / CELL)), math.min(zone.cols - 1, math.floor((x + radius - zone.minX) / CELL)) do
				local cx = zone.minX + (column + 0.5) * CELL
				for row = math.max(0, math.floor((z - radius - zone.minZ) / CELL)), math.min(zone.rows - 1, math.floor((z + radius - zone.minZ) / CELL)) do
					local key = column * KEY + row
					if isBare(zone, key) then
						local cz = zone.minZ + (row + 0.5) * CELL
						if (cx - x) ^ 2 + (cz - z) ^ 2 <= radius * radius then
							visit(cx, cz)
						end
					end
				end
			end
		end
	end
end

-- (2026-12-27, bought wells) The cells within radius of (x, z) still turn green and count, but grow no grass or flowers
-- (they would stand in the well's water).
function Restore.keepBare(x, z, radius)
	for _, zone in zones do
		for column = math.max(0, math.floor((x - radius - zone.minX) / CELL)), math.min(zone.cols - 1, math.floor((x + radius - zone.minX) / CELL)) do
			for row = math.max(0, math.floor((z - radius - zone.minZ) / CELL)), math.min(zone.rows - 1, math.floor((z + radius - zone.minZ) / CELL)) do
				local cx, cz = zone.minX + (column + 0.5) * CELL, zone.minZ + (row + 0.5) * CELL
				if (cx - x) ^ 2 + (cz - z) ^ 2 <= radius * radius then
					zone.bare[column * KEY + row] = true
				end
			end
		end
	end
end

-- (2026-12-15, tutorial) The centre of the nearest patch to `near` with at least `need` bare land cells within
-- `radius`, searched up to `search` studs away on a `radius`-sized grid; nil when there is none (or not scanned yet).
function Restore.findBare(near, radius, need, search)
	local best, bestDist = nil, math.huge
	local step = math.max(radius, CELL)
	for dx = -search, search, step do
		for dz = -search, search, step do
			local dist = dx * dx + dz * dz
			if dist <= search * search and dist < bestDist then
				local x, z = near.X + dx, near.Z + dz
				if Restore.bareNear(x, z, radius) >= need then
					best, bestDist = Vector3.new(x, near.Y, z), dist
				end
			end
		end
	end
	return best
end

-- ---------- the tutorial's starter patch (2026-12-16) ----------

local function starterKeyAt(zone, column, row)
	return zone.starter[column * KEY + row] == true
end

-- True when the cell belongs to the starter patch (grass only; it can dry back to sand).
function Restore.isStarter(zoneIndex, column, row)
	local zone = zones[zoneIndex]
	return zone ~= nil and starterKeyAt(zone, column, row)
end

-- The starter patch's centre on the ground and its radius; nil when there is none (or the map is not scanned yet).
function Restore.starter()
	if not STARTER then
		return nil
	end
	for _, zone in zones do
		if zone.ready and next(zone.starter) then
			local hit = ground(STARTER.centre.X, STARTER.centre.Y)
			local y = if hit then hit.Position.Y else 8
			return Vector3.new(STARTER.centre.X, y, STARTER.centre.Y), STARTER.radius
		end
	end
	return nil
end

-- Turns the starter patch back to sand: its cells are bare again (and pay again), the ground is repainted and every
-- screen takes their grass down (WaterEvents.Cells "remove"). Returns how many cells dried.
function Restore.dryStarter()
	local dried = {}
	for _, zone in zones do
		if zone.ready then
			for key in zone.starter do
				if zone.restored[key] then
					zone.restored[key] = nil
					zone.decorY[key] = nil
					local cx = zone.minX + (key // KEY + 0.5) * CELL
					local cz = zone.minZ + (key % KEY + 0.5) * CELL
					-- (2026-12-22) its cells counted while green: take them off the totals again
					zone.restoredCount = math.max(zone.restoredCount - 1, 0)
					local dryArea = AreaMap.at(cx, cz).id
					zone.areaRestored[dryArea] = math.max((zone.areaRestored[dryArea] or 0) - 1, 0)
					local hit = ground(cx, cz)
					local bottom = math.floor((if hit then hit.Position.Y else 8) / 4) * 4 - 8
					local column = Region3.new(Vector3.new(cx - 2, bottom, cz - 2), Vector3.new(cx + 2, bottom + 16, cz + 2))
					terrain:ReplaceMaterial(column, 4, Enum.Material.Grass, Enum.Material.Sand)
					terrain:ReplaceMaterial(column, 4, Enum.Material.LeafyGrass, Enum.Material.Sand)
					table.insert(dried, { zone.index, key, 0 })
				end
			end
		end
	end
	if #dried > 0 then
		if events then
			events.Cells:FireAllClients("remove", Decor.pack(dried))
		end
		publish(true)
	end
	return #dried
end

-- Restores the cells of a saved world on this server: every bare cell for which has(zoneIndex, column, row) is true.
-- No coins and no statistics (they were earned when the cells were first restored). Waits for the zones to be scanned,
-- starts with the cells nearest centre() (the joining player), and spends at most REBUILD_BUDGET of each frame.
function Restore.restoreSaved(has, centre)
	rebuilding += 1
	workspace:SetAttribute("WorldRebuilding", true)
	for _, zone in zones do
		while not zone.ready do
			task.wait(0.5)
		end
		local list, checked = {}, 0
		for column = 0, zone.cols - 1 do
			for row = 0, zone.rows - 1 do
				local key = column * KEY + row
				if zone.land[key] and not zone.restored[key] and has(zone.index, column, row) then
					zone.saved[key] = true
					table.insert(list, key)
				end
			end
			checked += zone.rows
			if checked >= 20000 then
				checked = 0
				task.wait()
			end
		end
		if #list > 0 then
			local here = centre and centre()
			if here then
				local hx, hz = (here.X - zone.minX) / CELL, (here.Z - zone.minZ) / CELL
				local far = {}
				for _, key in list do
					local dx, dz = key // KEY - hx, key % KEY - hz
					far[key] = dx * dx + dz * dz
				end
				table.sort(list, function(a, b)
					return far[a] < far[b]
				end)
			end
			local started, built = os.clock(), 0
			for _, key in list do
				zone.saved[key] = nil
				if not zone.restored[key] then
					zone.restored[key] = true
					zone.restoredCount += 1
					local cx = zone.minX + (key // KEY + 0.5) * CELL
					local cz = zone.minZ + (key % KEY + 0.5) * CELL
					local area = AreaMap.at(cx, cz)
					zone.areaRestored[area.id] = (zone.areaRestored[area.id] or 0) + 1
					restoreCell(zone, key, cx, cz, area, true)
					built += 1
					if built % 500 == 0 then
						publish(true)
					end
				end
				if os.clock() - started > REBUILD_BUDGET then
					task.wait()
					started = os.clock()
				end
			end
			publish(true)
		end
	end
	rebuilding -= 1
	if rebuilding == 0 then
		workspace:SetAttribute("WorldRebuilding", false)
	end
end

-- (2026-12-30) The land inside a rectangle that is still bare, packed as Decor.pack does: cells that grow grass, and steep ones
-- that are only painted. For the outro's DEV replay in an unfinished world (Outro.OutroServer); empty in a finished one.
function Restore.bareLand(x0, x1, z0, z1)
	local grow, paint = {}, {}
	for index, zone in zones do
		local rays = 0
		for column = math.max(0, (x0 - zone.minX) // CELL), math.min(zone.cols - 1, (x1 - zone.minX) // CELL) do
			for row = math.max(0, (z0 - zone.minZ) // CELL), math.min(zone.rows - 1, (z1 - zone.minZ) // CELL) do
				local key = column * KEY + row
				if zone.land[key] and not zone.restored[key] then
					local hit = ground(zone.minX + (column + 0.5) * CELL, zone.minZ + (row + 0.5) * CELL)
					rays += 1
					if hit and hit.Material ~= Enum.Material.Water then
						table.insert(if zone.bare[key] or hit.Normal.Y < settings.MinFlat then paint else grow, { index, key, hit.Position.Y })
					end
				end
			end
			if rays > 4000 then
				rays = 0
				task.wait()
			end
		end
	end
	return Decor.pack(grow), Decor.pack(paint)
end

-- True while a saved world is still coming back.
function Restore.isRebuilding()
	return rebuilding > 0
end

-- (2026-12-29) How many cells within `radius` of (x, z) are rock that never grows (NoGrowMap), and how many there are.
function Restore.rockShare(x, z, radius)
	local rock, all = 0, 0
	for _, zone in zones do
		for column = math.max(math.floor((x - radius - zone.minX) / CELL), 0), math.min(math.floor((x + radius - zone.minX) / CELL), zone.cols - 1) do
			for row = math.max(math.floor((z - radius - zone.minZ) / CELL), 0), math.min(math.floor((z + radius - zone.minZ) / CELL), zone.rows - 1) do
				local dx = math.max(math.abs(zone.minX + (column + 0.5) * CELL - x) - CELL / 2, 0)
				local dz = math.max(math.abs(zone.minZ + (row + 0.5) * CELL - z) - CELL / 2, 0)
				if dx * dx + dz * dz <= radius * radius then
					all += 1
					if zone.rock[column * KEY + row] then
						rock += 1
					end
				end
			end
		end
	end
	return rock, all
end

-- True when a pour ({ { pos, r }, ... }) lands on nothing but rock.
function Restore.allRock(patches)
	for _, p in patches do
		local rock, all = Restore.rockShare(p.pos.X, p.pos.Z, p.r)
		if rock < all or all == 0 then
			return false
		end
	end
	return #patches > 0
end

-- Waits until every zone's land has been counted (SecretGround changes the ground of the hidden springs only after it).
function Restore.awaitLand()
	while #zones == 0 do
		task.wait()
	end
	for _, zone in zones do
		while not zone.ready do
			task.wait()
		end
	end
end

-- Paints the restored cells round (x, z) green again, after their ground was replaced (SecretGround). Nothing is counted.
function Restore.repaint(x, z, radius)
	for _, zone in zones do
		for column = math.floor((x - radius - zone.minX) / CELL), math.floor((x + radius - zone.minX) / CELL) do
			for row = math.floor((z - radius - zone.minZ) / CELL), math.floor((z + radius - zone.minZ) / CELL) do
				if zone.restored[column * KEY + row] then
					local cx, cz = zone.minX + (column + 0.5) * CELL, zone.minZ + (row + 0.5) * CELL
					local hit = ground(cx, cz)
					if hit and hit.Material ~= Enum.Material.Water then
						local green = Enum.Material[AreaMap.at(cx, cz).style.ground or "Grass"]
						local bottom = math.floor(hit.Position.Y / 4) * 4 - 8
						local box = Region3.new(Vector3.new(cx - 2, bottom, cz - 2), Vector3.new(cx + 2, bottom + 16, cz + 2))
						for _, material in PAINTED do
							if material ~= green then
								terrain:ReplaceMaterial(box, 4, material, green)
							end
						end
					end
				end
			end
		end
	end
end

-- Sends a screen every restored cell (it asks once, when it starts).
local function sync(player)
	local now = os.clock()
	if now - (syncedAt[player] or -math.huge) < SYNC_COOLDOWN then
		return
	end
	syncedAt[player] = now
	local batch = {}
	for _, zone in zones do
		for key, y in table.clone(zone.decorY) do -- (a copy: others water on during the waits below)
			table.insert(batch, { zone.index, key, y })
			if #batch >= SYNC_BATCH then
				if not player.Parent then
					return
				end
				events.Cells:FireClient(player, "sync", Decor.pack(batch))
				batch = {}
				task.wait()
			end
		end
	end
	if #batch > 0 and player.Parent then
		events.Cells:FireClient(player, "sync", Decor.pack(batch))
	end
end

-- The footprints of the no-grow spots (Config.Restore.NoGrow), flat on the map: { centre, hx, hz, reach, ellipse }.
-- Waits up to 15 s for each spot (the market tent is placed when the server starts).
local function noGrowShapes()
	local shapes = {}
	local function add(object, rule)
		local cf, size
		if object:IsA("Model") then
			cf, size = object:GetBoundingBox()
		elseif object:IsA("BasePart") then
			cf, size = object.CFrame, object.Size
		else
			return
		end
		local pad = rule.pad or 0
		local yaw, hx, hz = 0, 0, 0
		if math.abs(cf.UpVector.Y) > 0.9 then
			-- upright: its own footprint, turned with it
			local _, turned = cf:ToOrientation()
			yaw = turned
			hx, hz = size.X / 2 + pad, size.Z / 2 + pad
		else
			-- built lying down (a spring's basin): its reach along the world's X and Z
			local half = size / 2
			local right, up, look = cf.RightVector, cf.UpVector, cf.LookVector
			hx = math.abs(right.X) * half.X + math.abs(up.X) * half.Y + math.abs(look.X) * half.Z + pad
			hz = math.abs(right.Z) * half.X + math.abs(up.Z) * half.Y + math.abs(look.Z) * half.Z + pad
		end
		table.insert(shapes, { centre = CFrame.new(cf.X, 0, cf.Z) * CFrame.Angles(0, yaw, 0), hx = hx, hz = hz, reach = math.max(hx, hz), ellipse = rule.shape == "ellipse" })
	end
	for _, rule in settings.NoGrow or {} do
		local object = workspace
		for name in string.gmatch(rule.path, "[^%.]+") do
			object = object and object:WaitForChild(name, 15)
		end
		if not object then
			warn(`Restore: the no-grow spot {rule.path} was not found, so grass can grow there`)
		elseif rule.from then -- (2027-01-01) a strip from one point to another (the lake's bridge)
			local a, b = Vector3.new(rule.from.X, 0, rule.from.Y), Vector3.new(rule.to.X, 0, rule.to.Y)
			local half = (b - a).Magnitude / 2
			table.insert(shapes, { centre = CFrame.lookAt((a + b) / 2, b), hx = rule.wide, hz = half, reach = math.sqrt(rule.wide ^ 2 + half ^ 2), ellipse = false })
		elseif rule.named then
			for _, d in object:GetDescendants() do
				if d.Name == rule.named then
					add(d, rule)
				end
			end
		elseif object:IsA("Folder") then
			for _, child in object:GetChildren() do
				add(child, rule)
			end
		else
			add(object, rule)
		end
	end
	return shapes
end

local function noGrow(shapes, x, z)
	for _, s in shapes do
		local dx, dz = x - s.centre.X, z - s.centre.Z
		if dx * dx + dz * dz <= s.reach * s.reach then
			local p = s.centre:PointToObjectSpace(Vector3.new(x, 0, z))
			local u, v = p.X / s.hx, p.Z / s.hz
			local inside = if s.ellipse then u * u + v * v <= 1 else math.abs(u) <= 1 and math.abs(v) <= 1
			if inside then
				return true
			end
		end
	end
	return false
end

-- The cells of the owner's no-grow map (NoGrowMap: rock, colosseum, east ruins), as [column * KEY + row] = true, for the
-- layers switched on in Config.Restore.NoGrowLayers. A map made for another zone or size is not used (with a warning).
local function mappedRock(zone)
	local rock = {}
	if NoGrowMap.zone ~= zone.def.id then
		return rock
	end
	local ok, cells = pcall(function()
		return EncodingService:DecompressBuffer(EncodingService:Base64Decode(buffer.fromstring(NoGrowMap.data)), Enum.CompressionAlgorithm.Zstd)
	end)
	if not ok or NoGrowMap.cols ~= zone.cols or NoGrowMap.rows ~= zone.rows or buffer.len(cells) ~= zone.cols * zone.rows then
		warn("Restore: NoGrowMap does not fit the map (run ServerStorage.ModelBuilders.NoGrowMap again), so grass can grow on the rocks")
		return rock
	end
	local layers = settings.NoGrowLayers or {}
	for row = 0, zone.rows - 1 do
		for column = 0, zone.cols - 1 do
			local layer = NoGrowMap.layers[buffer.readu8(cells, row * zone.cols + column)]
			if layer and layers[layer] then
				rock[column * KEY + row] = true
			end
		end
	end
	return rock
end

-- Finds the bare ground of a zone: every cell whose ground is not water, not already grass, not bare rock (the
-- mountains round the map and the ridges), not a no-grow spot and not on the no-grow map.
local NOT_LAND = {
	[Enum.Material.Water] = true, [Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true,
	[Enum.Material.Rock] = true, [Enum.Material.Basalt] = true, -- Slate (the ruins' ground) is land since 2026-12-06
}
-- (2026-12-06, owner: "only the sand by the spawn can't change but everything else should") the orange sandstone, the
-- dried canyon (Ground, Salt, Limestone) and the mud are land too, where they are flat enough to stand on; their cliffs
-- (steeper than MinFlat) stay bare rock face. The spawn's oasis (EverOasis, noRestore) never changes.
local CLIFF_ONLY = {
	[Enum.Material.Sandstone] = true, [Enum.Material.Ground] = true, [Enum.Material.Salt] = true,
	[Enum.Material.Limestone] = true, [Enum.Material.Mud] = true,
}
local function scan(zone)
	zone.bare = bareCells(zone)
	local shapes = noGrowShapes()
	local rock = mappedRock(zone)
	zone.rock = rock
	local land, count, areaLand, grassy, starter = {}, 0, {}, {}, {}
	for row = 0, zone.rows - 1 do
		local z = zone.minZ + (row + 0.5) * CELL
		for column = 0, zone.cols - 1 do
			local x = zone.minX + (column + 0.5) * CELL
			local hit = ground(x, z)
			if hit and hit.Material == Enum.Material.Grass then
				grassy[column * KEY + row] = true
			end
			-- (2026-12-16) the starter patch's sand is flagged (grass only, dries back to sand); since 2026-12-22 it counts
			-- like all other land, and so does the rest of the Ever Oasis (no area is exempt any more)
			local inStarter = STARTER ~= nil and (x - STARTER.centre.X) ^ 2 + (z - STARTER.centre.Y) ^ 2 <= STARTER.radius ^ 2
			local isStarter = inStarter and hit ~= nil and hit.Material == Enum.Material.Sand
			if rock[column * KEY + row] then
				continue -- (2026-12-29) the no-grow map: never land
			end
			if isStarter or (hit and not NOT_LAND[hit.Material] and not (CLIFF_ONLY[hit.Material] and hit.Normal.Y < settings.MinFlat) and not noGrow(shapes, x, z) and not AreaMap.at(x, z).noRestore) then
				land[column * KEY + row] = true
				if isStarter then
					starter[column * KEY + row] = true
				end
				count += 1
				local id = AreaMap.at(x, z).id
				areaLand[id] = (areaLand[id] or 0) + 1
			end
		end
		if row % 6 == 5 then
			task.wait()
		end
	end
	zone.land, zone.landCount, zone.areaLand, zone.grassy, zone.starter = land, count, areaLand, grassy, starter
	zone.ready = true
	publish()
end

function Restore.start(waterEvents)
	events = waterEvents
	local root = workspace:FindFirstChild("Restored")
	if root then
		root:Destroy()
	end
	root = Instance.new("Folder")
	root.Name = "Restored"
	root.Parent = workspace
	folders.Plants = Instance.new("Folder")
	folders.Plants.Name = "Plants"
	folders.Plants.Parent = root
	workspace:SetAttribute("DesertGreen", 0)
	for index, def in settings.Zones do
		local zone = {
			def = def,
			index = index,
			minX = def.min.X,
			minZ = def.min.Y,
			cols = math.floor((def.max.X - def.min.X) / CELL),
			rows = math.floor((def.max.Y - def.min.Y) / CELL),
			land = {},
			restored = {},
			decorY = {}, -- [key] = ground height, for every restored cell that grows grass
			areaLand = {},
			areaRestored = {},
			bare = {},
			rock = {}, -- [key] = true where nothing ever grows (NoGrowMap)
			saved = {}, -- [key] = true for the green of a saved world that is not back yet
			grassy = {}, -- [key] = true where the map started as grass (green for the gap fill)
			starter = {}, -- [key] = true for the cells of the tutorial's starter patch (Config.Restore.Starter)
			landCount = 0,
			restoredCount = 0,
			ready = false,
		}
		table.insert(zones, zone)
		task.spawn(scan, zone)
	end
	events.Cells.OnServerEvent:Connect(function(player, action)
		if action == "sync" then
			sync(player)
		end
	end)
	-- The cells restored this frame go to every screen together.
	local function send(action, batch)
		for first = 1, #batch, SYNC_BATCH do
			events.Cells:FireAllClients(action, Decor.pack(table.move(batch, first, math.min(first + SYNC_BATCH - 1, #batch), 1, {})))
		end
	end
	RunService.Heartbeat:Connect(function()
		if #outgoing > 0 then
			local batch = outgoing
			outgoing = {}
			send("add", batch)
		end
		if #outgoingQuiet > 0 then
			local batch = outgoingQuiet
			outgoingQuiet = {}
			send("sync", batch)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		syncedAt[player] = nil
	end)
end

return Restore
