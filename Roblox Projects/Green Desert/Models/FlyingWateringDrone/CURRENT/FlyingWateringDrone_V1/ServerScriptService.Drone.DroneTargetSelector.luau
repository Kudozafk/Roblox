-- DroneTargetSelector: where to water next. Dry ground comes from the game's own restoration data (Water.Restore:
-- bareNear), so the drone and the players always agree on what is dry. The map is a fixed grid of patches; a search looks
-- at them nearest first, a few at a time, and stops at the first good one (never the whole map in one frame).
-- Never chosen: patches outside the boundary, ones another drone is on, ones watered a moment ago, the tutorial's starter
-- patch (a new player needs that sand), and spots with something overhead.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Drone.DroneConfig)
local Restore = require(ServerScriptService.Water.Restore)
local Nav = require(script.Parent.DroneNavigation)

local Selector = {}
local GRID = Config.SprayRadius * 1.3
local BATCH = 60 -- patches looked at per frame
local claimed = {} -- [patch key] = drone
local watered = {} -- [patch key] = time

local function keyOf(gx, gz)
	return gx * 10000 + gz
end

function Selector.ready()
	return (workspace:GetAttribute("LandCells") or 0) > 0
end

function Selector.bare(target)
	return Restore.bareNear(target.position.X, target.position.Z, Config.SprayRadius)
end

local function usable(x, z)
	local b = Config.PatrolBoundary
	if x < b.min.X or z < b.min.Y or x > b.max.X or z > b.max.Y then
		return nil
	end
	local centre, radius = Restore.starter()
	if centre and (Vector3.new(x, centre.Y, z) - centre).Magnitude < radius + Config.SprayRadius + 4 then
		return nil
	end
	-- open ground only: never over the market, a ruin or a roof (their middle, and most of the patch, must be bare terrain)
	local hit = Nav.surface(x, z)
	if not hit or hit.Instance ~= workspace.Terrain or hit.Material == Enum.Material.Water then
		return nil
	end
	local open = 0
	for k = 0, 7 do
		local a = k * math.pi / 4
		local around = Nav.surface(x + math.cos(a) * 9, z + math.sin(a) * 9)
		if around and around.Instance == workspace.Terrain then
			open += 1
		end
	end
	if open < 6 then
		return nil
	end
	-- the hover height clears whatever stands in the patch
	local hover = math.max(hit.Position.Y + Config.SprayHeight, Nav.tallest(x, z, 8) + Config.ObstacleClearance * 0.5 + 4)
	if hover > hit.Position.Y + Config.SprayHeight * 1.8 then
		return nil -- too much standing there to water it well
	end
	return hit.Position, hover
end

local function search(drone, near, radius, need)
	local cx, cz = math.round(near.X / GRID), math.round(near.Z / GRID)
	local reach = math.ceil(radius / GRID)
	local list = {}
	for gx = cx - reach, cx + reach do
		for gz = cz - reach, cz + reach do
			local dx, dz = gx * GRID - near.X, gz * GRID - near.Z
			local d = dx * dx + dz * dz
			if d <= radius * radius then
				table.insert(list, { gx, gz, d })
			end
		end
	end
	table.sort(list, function(a, b)
		return a[3] < b[3]
	end)
	local now = os.clock()
	for index, spot in list do
		if index % BATCH == 0 then
			task.wait()
		end
		local key = keyOf(spot[1], spot[2])
		local owner = claimed[key]
		if (not owner or owner == drone or owner.gone) and now - (watered[key] or -math.huge) > Config.RepeatCooldown then
			local x, z = spot[1] * GRID, spot[2] * GRID
			if Restore.bareNear(x, z, Config.SprayRadius) >= need then
				local ground, hover = usable(x, z)
				if ground then
					return { key = key, position = ground, hover = Vector3.new(x, hover, z) }
				end
			end
		end
	end
	return nil
end

-- The next dry patch for this drone, nearest to `near` first: good patches close by, then anywhere, then leftovers.
function Selector.next(drone, near)
	local b = Config.PatrolBoundary
	local whole = (b.max - b.min).Magnitude
	local target = search(drone, near, Config.TargetSearchRadius, Config.MinBareCells)
		or search(drone, near, whole, Config.MinBareCells)
		or search(drone, near, whole, Config.LeftoverCells)
	if target then
		Selector.claim(drone, target)
	end
	return target
end

function Selector.claim(drone, target)
	Selector.release(drone)
	claimed[target.key] = drone
end

function Selector.release(drone)
	for key, owner in claimed do
		if owner == drone then
			claimed[key] = nil
		end
	end
end

function Selector.done(target)
	watered[target.key] = os.clock()
end

-- Is a remembered target still worth going back to?
function Selector.valid(target)
	return Selector.bare(target) >= Config.LeftoverCells and os.clock() - (watered[target.key] or -math.huge) > Config.RepeatCooldown
end

return Selector
