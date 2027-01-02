-- SaveFormat (2027-01-02, taken out of PlayerData): what a player's save looks like, with nothing else needed. PlayerData (desert
-- servers) and Lobby.Store (lobby servers, deleting a save slot) both use it, so they can never disagree.
--   SaveFormat.fresh()                a brand-new save
--   SaveFormat.migrate(data)          an older save brought up to date (changes and returns `data`)
--   SaveFormat.deleteSlot(data, slot) takes a slot out (after migrate). Returns the slot's old content, or nil
--   SaveFormat.RUN_KEYS, .deepCopy
local SCHEMA = 2

local function fresh()
	return { schema = SCHEMA, coins = 0, owns = {}, upgrades = {}, water = {}, stats = {}, areas = {}, pending = {}, codes = {}, worlds = {}, thunderBottles = {}, thunderReceipts = {}, progress = {}, helpers = {}, artifacts = {}, scarabs = {}, boosts = {}, packs = {}, miles = {}, introSeen = false, stormNext = "Original", slotRuns = true, guestRuns = {} }
end

local RUN_KEYS = { "coins", "owns", "upgrades", "water", "equipped", "stats", "areas", "pending", "codes", "progress", "helpers", "artifacts", "scarabs", "miles", "introSeen" }

local function deepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, inner in value do
		copy[key] = deepCopy(inner)
	end
	return copy
end

-- Brings an older save up to the current schema. Schema 1 kept one world at the top level (cells, springs): it
-- becomes save slot 1.
local function migrate(data)
	data.schema = data.schema or 1
	local hadRuns = data.slotRuns == true -- its slots have their own progress already (then a missing slot is a deleted or unused one)
	if data.schema < 2 then
		data.worlds = type(data.worlds) == "table" and data.worlds or {}
		if data.worlds["1"] == nil and (type(data.cells) == "table" or type(data.springs) == "table") then
			data.worlds["1"] = { cells = data.cells or {}, springs = data.springs or {}, lastPlayed = data.savedAt }
		end
		data.cells, data.springs = nil, nil
		data.schema = 2
	end
	for key, value in fresh() do
		if data[key] == nil then
			data[key] = value
		end
	end
	-- Replaced tools: a save that owns the old tool owns the new one, with its upgrades and water.
	-- (2026-12-05, owner: "change the name ingame and in scripts to Terraformer") Sprinkler -> Terraformer.
	-- (2026-12-07, owner: "replace the high-pressure tool with these dual guns") WaterBlaster -> DualWaterGuns.
	for old, new in { Sprinkler = "Terraformer", WaterBlaster = "DualWaterGuns" } do
		if data.owns[old] then
			data.owns[new], data.owns[old] = true, nil
		end
		for _, stat in { "Capacity", "Power", "Speed" } do
			local level = data.upgrades[old .. "_" .. stat]
			if level ~= nil then
				data.upgrades[new .. "_" .. stat] = math.max(level, data.upgrades[new .. "_" .. stat] or 0)
				data.upgrades[old .. "_" .. stat] = nil
			end
		end
		if data.water[old] ~= nil then
			data.water[new], data.water[old] = data.water[old], nil
		end
		if data.equipped == old then
			data.equipped = new
		end
	end
	-- (2027-01-02) a slot saved before slots had their own progress: it keeps the progress the player had
	if hadRuns then
		return data
	end
	if next(data.worlds) == nil and data.savedAt then -- only ever a guest so far
		data.worlds["1"] = { cells = {}, springs = {}, lastPlayed = data.savedAt }
	end
	for _, world in data.worlds do
		if type(world) == "table" and type(world.run) ~= "table" then
			world.run = { old = true }
			for _, key in RUN_KEYS do
				world.run[key] = deepCopy(data[key])
			end
		end
	end
	return data
end

-- Takes one save slot out. What was paid for and the all-time totals stay. The top level is a copy of the slot played last, so when
-- that one goes, the slot played most recently before it takes its place (or a blank game when none is left).
local function deleteSlot(data, slot)
	local key = tostring(slot)
	local old = data.worlds[key]
	if type(old) ~= "table" then
		return nil
	end
	data.worlds[key] = nil
	if type(data.totals) ~= "table" then -- an older save: keep its numbers for the boards
		local stats, areas = if type(data.stats) == "table" then data.stats else {}, 0
		for _, list in { data.areas, data.pending } do
			for _ in list do
				areas += 1
			end
		end
		data.totals = { cells = tonumber(stats.StatCells) or 0, water = tonumber(stats.StatWater) or 0, areas = areas }
	end
	local best, latest = nil, -1
	for other, world in data.worlds do
		if type(world) == "table" and (tonumber(world.lastPlayed) or 0) > latest then
			best, latest = other, tonumber(world.lastPlayed) or 0
		end
	end
	if best == nil or data.lastSlot == nil or tostring(data.lastSlot) == key then
		local run = if best then data.worlds[best].run else nil
		local blank = fresh()
		for _, name in RUN_KEYS do
			local value = if type(run) == "table" then deepCopy(run[name]) else nil
			data[name] = if value ~= nil then value else blank[name]
		end
		data.lastSlot = tonumber(best)
	end
	return old
end

return { SCHEMA = SCHEMA, RUN_KEYS = RUN_KEYS, fresh = fresh, deepCopy = deepCopy, migrate = migrate, deleteSlot = deleteSlot }
