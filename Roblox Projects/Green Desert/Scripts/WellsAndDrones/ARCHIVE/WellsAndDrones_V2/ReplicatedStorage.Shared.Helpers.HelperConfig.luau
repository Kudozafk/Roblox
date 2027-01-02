-- HelperConfig: the wells and drones a player buys from the Desert Villager (2026-12-27, owner: "add the well and the drone
-- into the shop now with upgrades"). Every number of them is here; all are TBD: tune here.
--   Up to `max` of each, every one dearer than the last. Bought ones are kept for good and saved (Water.PlayerData).
--   A well is built once, where its owner chooses, and can never be moved. A drone flies and waters by itself.
--   Upgrades are shared: one purchase improves every well (or every drone) the player owns.
-- Player attributes: Count_<id> (how many are bought), WellSpots ("x,z,yaw;x,z,yaw": where the wells stand),
-- Up_<id>_<stat> (upgrade levels, like the tools'). The stats keep the tools' keys (Capacity, Power, Speed) so the
-- merchant's book shows them in the same three rows; `lines` gives each its own name and values, level 0 to 3.
local Helpers = {}

Helpers.MaxLevel = 3
Helpers.CostGrowth = 1.6 -- the same climb as the tools' upgrades (Water.Config.Upgrades)

Helpers.Items = {
	DesertWell = {
		display = "Desert Well", prices = { 4000, 12000, 30000 }, upgradeBase = 1800,
		blurb = "Your own water, where you work.", use = "Can't be moved",
		many = "For every well you own", model = "DesertWell",
		lines = {
			Capacity = { label = "Reach", values = { 14, 18, 22, 28 }, show = "refill from %d studs" },
			Power = { label = "Soak", values = { 10, 16, 22, 30 }, show = "greens %d studs round it" },
			Speed = { label = "Flow", values = { 1, 0.75, 0.5, 0.2 }, show = "%d%% refill time", percent = true },
		},
	},
	WateringDrone = {
		display = "Watering Drone", prices = { 8000, 16000, 32000 }, upgradeBase = 3000,
		blurb = "Flies and waters dry sand for you.", use = "Pays half coins",
		many = "For every drone you own",
		lines = {
			Capacity = { label = "Tank", values = { 100, 130, 160, 200 }, show = "holds %d water" },
			Power = { label = "Spray", values = { 15, 17, 19, 22 }, show = "%d stud patch" },
			Speed = { label = "Motor", values = { 42, 50, 58, 68 }, show = "flies %d studs/s" },
		},
	},
}

Helpers.DroneCoinShare = 0.5 -- ground a drone restores pays its owner this share of the usual coins

Helpers.Well = {
	Key = Enum.KeyCode.V, -- starts building a bought well
	Reach = 26, -- studs from the builder to the spot, at most
	Apart = 45, -- studs between two wells
	Room = 7.5, -- studs round the middle that must be free
	MinFlat = 0.93, -- the ground's up normal at least this
	Rise = 1.6, -- studs the ground may rise or fall under it
	SoakStep = 2, SoakSeconds = 2.5, SoakStart = 4, -- the green creeps out this many studs every so many seconds
}

function Helpers.count(player, id)
	local n = player:GetAttribute("Count_" .. id)
	return if type(n) == "number" then math.clamp(math.floor(n), 0, #Helpers.Items[id].prices) else 0
end

-- Coins the next one costs, or nil when all are bought.
function Helpers.price(player, id)
	return Helpers.Items[id].prices[Helpers.count(player, id) + 1]
end

function Helpers.level(player, id, stat)
	local level = player:GetAttribute(`Up_{id}_{stat}`)
	return if type(level) == "number" then math.clamp(math.floor(level), 0, Helpers.MaxLevel) else 0
end

function Helpers.valueAt(id, stat, level)
	return Helpers.Items[id].lines[stat].values[level + 1]
end

function Helpers.value(player, id, stat)
	return Helpers.valueAt(id, stat, Helpers.level(player, id, stat))
end

function Helpers.shown(id, stat, level)
	local line = Helpers.Items[id].lines[stat]
	local value = line.values[level + 1]
	return string.format(line.show, if line.percent then math.floor(value * 100 + 0.5) else value)
end

-- Coins the next level costs, or nil at the top level (or with none bought yet).
function Helpers.upgradeCost(player, id, stat)
	local level = Helpers.level(player, id, stat)
	if level >= Helpers.MaxLevel or Helpers.count(player, id) == 0 then
		return nil
	end
	return math.floor(Helpers.Items[id].upgradeBase * Helpers.CostGrowth ^ level + 0.5)
end

-- ---------- where the wells stand ----------
function Helpers.spots(player)
	local list = {}
	for x, z, yaw in string.gmatch(player:GetAttribute("WellSpots") or "", "(%-?[%d%.]+),(%-?[%d%.]+),(%-?[%d%.]+)") do
		if #list < #Helpers.Items.DesertWell.prices then
			table.insert(list, { x = tonumber(x), z = tonumber(z), yaw = tonumber(yaw) })
		end
	end
	return list
end

function Helpers.pack(list)
	local out = {}
	for _, s in list do
		table.insert(out, string.format("%.1f,%.1f,%.2f", s.x, s.z, s.yaw))
	end
	return table.concat(out, ";")
end

-- bought wells that still wait to be built
function Helpers.waiting(player)
	return math.max(Helpers.count(player, "DesertWell") - #Helpers.spots(player), 0)
end

local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Include
ground.IgnoreWater = false
function Helpers.ground(x, z, fromY)
	ground.FilterDescendantsInstances = { workspace.Terrain }
	return workspace:Raycast(Vector3.new(x, (fromY or 260) + 40, z), Vector3.new(0, -500, 0), ground)
end

-- May a well stand at (x, z)? Used by the ghost on the builder's screen and by the server, which decides.
-- Returns the ground point, or nil and the reason. `ignore`: characters and the ghost itself.
function Helpers.canBuild(x, z, fromY, ignore)
	local W = Helpers.Well
	local hit = Helpers.ground(x, z, fromY)
	if not hit then
		return nil, "No ground here"
	end
	if hit.Material == Enum.Material.Water then
		return nil, "Not in water"
	end
	local low, high = hit.Position.Y, hit.Position.Y
	for k = 0, 5 do
		local a = k * math.pi / 3
		local side = Helpers.ground(x + math.cos(a) * 4.5, z + math.sin(a) * 4.5, fromY)
		if not side or side.Material == Enum.Material.Water then
			return nil, "Too close to water"
		end
		low, high = math.min(low, side.Position.Y), math.max(high, side.Position.Y)
	end
	if hit.Normal.Y < W.MinFlat or high - low > W.Rise * 2 then
		return nil, "Too steep here"
	end
	local wells = workspace:FindFirstChild("Wells")
	for _, well in if wells then wells:GetChildren() else {} do
		local at = well:GetPivot().Position
		if (Vector3.new(at.X, 0, at.Z) - Vector3.new(x, 0, z)).Magnitude < W.Apart then
			return nil, "Too close to another well"
		end
	end
	local starter = require(script.Parent.Parent.Water.Config).Restore.Starter
	if starter and (Vector2.new(x, z) - starter.centre).Magnitude < starter.radius + 10 then
		return nil, "Keep this patch free"
	end
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = ignore or {}
	overlap.RespectCanCollide = true
	for _, part in workspace:GetPartBoundsInBox(CFrame.new(x, high + 6, z), Vector3.new(W.Room * 2, 11, W.Room * 2), overlap) do
		if part ~= workspace.Terrain then
			return nil, "Something is in the way"
		end
	end
	return Vector3.new(x, low - 0.35, z)
end

return Helpers
