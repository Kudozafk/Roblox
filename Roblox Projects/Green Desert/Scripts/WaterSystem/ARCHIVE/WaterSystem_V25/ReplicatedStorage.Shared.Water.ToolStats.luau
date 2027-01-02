-- ToolStats: a water tool's numbers for one player, after its upgrades and the area rewards. Used by the server (the
-- real values) and by the screen (the Shop and Upgrades panels and the client's spray timing), so both agree.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Water.Config)
local Scarabs = require(ReplicatedStorage.Shared:WaitForChild("Scarabs"):WaitForChild("ScarabConfig")) -- (2026-12-28) a scarab's bonus

local ToolStats = {}
local upgrades = Config.Upgrades

function ToolStats.level(player, id, stat)
	local level = player:GetAttribute(`Up_{id}_{stat}`)
	return if type(level) == "number" then math.clamp(level, 0, upgrades.MaxLevel) else 0
end

-- Water held: (base + the player's area rewards, AreaBonus) x (1 + Capacity per level), whole numbers; x2 while
-- the 2x Water boost runs (Shared.Monetization.Boosts, 2026-12-30; it was a pass before).
local Monetization = require(ReplicatedStorage.Shared.Monetization)
local Milestones = require(ReplicatedStorage.Shared:WaitForChild("Milestones")) -- (2027-01-01, owner) 2x speed and 3x power at 35% and 75%
function ToolStats.capacity(player, id)
	local def = Config.Tools[id]
	local bonus = player:GetAttribute("AreaBonus") or 0
	local pass = Monetization.times(player, "DoubleWater")
	local raw = math.floor((def.capacity + bonus) * (1 + upgrades.Stats.Capacity.per * ToolStats.level(player, id, "Capacity")) * pass * Scarabs.times(player, "Water") + 0.5)
	-- (2026-12-05) whole shots only: the last shot always empties the tool to 0
	return math.max(def.cost, math.floor(raw / def.cost) * def.cost)
end

-- How much wider the patches are: 1 + Power per level, and the scarab's share.
function ToolStats.power(player, id)
	return (1 + upgrades.Stats.Power.per * ToolStats.level(player, id, "Power")) * Scarabs.times(player, "Radius") * Milestones.radius(player)
end

-- Seconds between uses.
function ToolStats.cooldown(player, id)
	local def = Config.Tools[id]
	local share = math.max(upgrades.MinCooldown, 1 - upgrades.Stats.Speed.per * ToolStats.level(player, id, "Speed"))
	return def.cooldown * share * Milestones.pace(player)
end

-- Coins the next level of `stat` costs, or nil at the top level.
function ToolStats.upgradeCost(player, id, stat)
	local level = ToolStats.level(player, id, stat)
	-- Robux items (a `pass` tool) are never upgraded
	if level >= upgrades.MaxLevel or (Config.Tools[id].pass or Config.Tools[id].hidden) then
		return nil
	end
	local base = Config.Tools[id].price or upgrades.BasePrice
	return math.max(upgrades.MinCost, math.floor(base * (Config.Tools[id].upShare or upgrades.CostShare) * upgrades.CostGrowth ^ level + 0.5))
end

-- What a stat gives at `level` (for showing "now -> next"): Capacity in water, Power as the restore radius in studs,
-- Speed as seconds between uses.
function ToolStats.valueAt(player, id, stat, level)
	local def = Config.Tools[id]
	local per = upgrades.Stats[stat].per
	if stat == "Capacity" then
		local bonus = player:GetAttribute("AreaBonus") or 0
		local raw = math.floor((def.capacity + bonus) * (1 + per * level) + 0.5)
		return math.max(def.cost, math.floor(raw / def.cost) * def.cost)
	elseif stat == "Power" then
		return def.restore * (1 + per * level)
	end
	return def.cooldown * math.max(upgrades.MinCooldown, 1 - per * level)
end

-- Where a tool's water lands, flat: the aim point pulled in to at most def.range studs from `feet` (and at least 2),
-- straight ahead (`look`) at def.ahead when there is no aim. Returns the flat point, the direction and the distance.
-- The server waters there (after finding the ground); the client draws the aim ring there.
function ToolStats.clampAim(def, feet, aim, look)
	local offset = if aim then Vector3.new(aim.X - feet.X, 0, aim.Z - feet.Z) else Vector3.new(look.X, 0, look.Z) * (def.ahead or 4)
	local direction = if offset.Magnitude > 0.05 then offset.Unit else Vector3.new(look.X, 0, look.Z).Unit
	local distance = math.clamp(offset.Magnitude, 2, def.range or def.ahead or 6)
	return Vector3.new(feet.X, feet.Y, feet.Z) + direction * distance, direction, distance
end

-- (2026-11-30) The patches one use waters, flat (Y = feet.Y): { { pos = Vector3, r = restore radius }, ... }. The
-- server waters exactly these (Use) and the client draws exactly these as the aim footprint (WaterClient), so the
-- ring shows the ground that will turn green. Every layout is fixed (no random scatter), so both always agree.
-- `side` ("L" or "R", Dual Water Guns only): the one gun that fires; nil (the aim ring) gives both guns' patches.
local OVERLAP = { fan = 1.25, splash = 1.375, mist = 1.125, wide = 1.25 } -- (2027-01-02) `more` of Monetization.widen: with these the whole pattern gets twice the ground
function ToolStats.patches(def, power, feet, spot, direction, distance, side)
	local list = {}
	local r = def.restore * power
	local function add(p, radius)
		table.insert(list, { pos = Vector3.new(p.X, feet.Y, p.Z), r = radius, more = OVERLAP[def.mode] })
	end
	local across = Vector3.new(-direction.Z, 0, direction.X)
	local mode = def.mode
	if mode == "fan" and def.spacing then
		-- (2026-12-06) three circles side by side across the aim, `spacing` studs apart (centre to centre), so they
		-- never melt into one at short range
		for _, side in { -1, 0, 1 } do
			add(spot + across * side * def.spacing * power - direction * math.abs(side) * 0.6, r)
		end
	elseif mode == "fan" then
		for _, angle in { -def.spread, 0, def.spread } do
			add(feet + CFrame.Angles(0, math.rad(angle), 0):VectorToWorldSpace(direction) * distance, r)
		end
	elseif mode == "splash" then
		add(spot, r)
		for index = 1, def.satellites do
			local angle = index / def.satellites * math.pi * 2
			local out = direction * math.cos(angle) + across * math.sin(angle)
			add(spot + out * r, def.satelliteRestore * power)
		end
	elseif mode == "mist" then
		add(spot, r)
		for index = 1, def.extra do
			local side = if index % 2 == 1 then 1 else -1
			add(spot + across * side * def.jitter * 0.75 + direction * def.jitter * 0.3 * (index - 1), def.restore * 0.7 * power)
		end
	elseif mode == "wide" then
		local middle = (def.patches + 1) / 2
		for index = 1, def.patches do
			add(spot + across * (index - middle) * def.spacing * power, r)
		end
	elseif mode == "dual" then
		-- (2026-12-07) each gun's shot lands spread/2 degrees to its own side of the aim line, at the aimed distance
		local function shot(sign) -- -1 left gun, 1 right gun
			local turned = CFrame.Angles(0, math.rad(-sign * (def.spread or 0) / 2), 0):VectorToWorldSpace(direction)
			add(feet + turned * distance, r)
		end
		if side ~= "R" then
			shot(-1)
		end
		if side ~= "L" then
			shot(1)
		end
	elseif mode == "jet" then
		local length = math.max(distance, 4)
		for step = 4, length, def.step do
			add(feet + direction * step, r)
		end
		if #list == 0 then
			add(feet + direction * 4, r)
		end
	else -- drop, spray, blast
		add(spot, r)
	end
	return list
end

-- The 4x4 restoration cells a set of patches covers, with the same rule as Restore.water (a cell counts when any of it
-- lies within a patch's radius). Returns { Vector2 cell centre, ... } in zone 1.
ToolStats.CELL = 4
function ToolStats.cells(patches)
	local zone = Config.Restore.Zones[1]
	local CELL = ToolStats.CELL
	local seen, out = {}, {}
	for _, p in patches do
		local x, z, r = p.pos.X, p.pos.Z, p.r
		for column = math.floor((x - r - zone.min.X) / CELL), math.floor((x + r - zone.min.X) / CELL) do
			for row = math.floor((z - r - zone.min.Y) / CELL), math.floor((z + r - zone.min.Y) / CELL) do
				local key = column * 100000 + row
				if not seen[key] then
					local cx = zone.min.X + (column + 0.5) * CELL
					local cz = zone.min.Y + (row + 0.5) * CELL
					local dx = math.max(math.abs(cx - x) - CELL / 2, 0)
					local dz = math.max(math.abs(cz - z) - CELL / 2, 0)
					if dx * dx + dz * dz <= r * r then
						seen[key] = true
						table.insert(out, Vector2.new(cx, cz))
					end
				end
			end
		end
	end
	return out
end

-- The water tools in Shop order.
function ToolStats.ordered()
	local list = {}
	for id, def in Config.Tools do
		if not def.pass and not def.hidden then -- (2026-12-06) Robux items are not in the Shop; (2026-12-25) nor hidden ones
			table.insert(list, id)
		end
	end
	table.sort(list, function(a, b)
		return (Config.Tools[a].order or 99) < (Config.Tools[b].order or 99)
	end)
	return list
end

function ToolStats.owns(player, id)
	local def = Config.Tools[id]
	if def.pass then
		-- (2026-12-30) the jetpack (hidden) can also be a gift: Owns_WaterJetpack, which is saved
		return Monetization.owns(player, def.pass) or (def.hidden == true and player:GetAttribute("Owns_" .. id) == true)
	end
	return def.price == nil or player:GetAttribute("Owns_" .. id) == true
end

return ToolStats
