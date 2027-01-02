-- PlayerData: saving and loading each player's progress (roadmap Phase 8), and the all-time numbers.
-- Saved per player (DataStore "GreenDesertPlayers_v1", key "player_<UserId>"):
--   coins; owned tools (Owns_<id>), upgrade levels (Up_<id>_<stat>), each tool's water and the tool in hand;
--   statistics (Config.Stats); completed areas (areas: reward claimed, it keeps its AreaBonus; pending: reward
--   waiting in the journal); hidden springs found; codes
--   redeemed (Code_<CODE>, Codes); unopened Thunder Cloud bottles and their variants (thunderBottles, from the
--   attribute ThunderBottles, see ServerScriptService.ThunderBottles) and the bottle purchases already granted
--   (thunderReceipts, so a purchase is never granted twice); (2026-12-06) progress: achievements, worn title, daily
--   goals and milestones (ServerScriptService.Water.Progress owns the record; this file only stores it);
--   (2026-12-29) introSeen: the first-time story cutscene was watched to its end (ServerScriptService.Intro);
--   (2026-12-30) worlds[slot].outro: this world's ending was watched to its end (ServerScriptService.Outro);
--   up to 3 worlds (save slots, `worlds["1".."3"]`): every 4x4 cell restored in it (a bitset per zone, base64), its
--   hidden springs found, how green it is and when it was last played (schema 2; a schema 1 save's world is slot 1).
--   On a party server (made by the lobby, see ServerScriptService.Lobby.Party) the world is the party leader's chosen
--   slot: it is rebuilt from their save and every cell anyone in the party restores goes into it. Other members keep
--   their own coins, tools, statistics and rewards. On any other server (Studio) each player's slot 1 is restored, so
--   the world is everyone present combined, as before.
-- (2027-01-02, owner: "a new save slot is a fresh run ... the other slots keep their save") every slot is a game of its own:
--   worlds[slot].run holds the slot's progress (RUN_KEYS below, and `tut`, the tutorial step). A slot without one starts as a
--   brand-new player. Kept for the player in every slot: what was paid for (packs, boosts, Thunder Clouds, receipts) and
--   `totals` (the all-time boards). A guest in somebody else's world plays with their own last played slot (lastSlot).
--   The same fields at the top level are a copy of the slot played last. A save from before this (no `slotRuns`) gives that
--   progress to every slot it has, and is copied to "preslots_<UserId>" once.
-- All-time: the OrderedDataStores "GreenDesertRestorers_v1" (cells restored per player, for the leaderboard board and the
-- lobby), "GreenDesertAreas_v1" (areas restored) and "GreenDesertWater_v1" (water used), for the lobby's wall, and
-- the DataStore "GreenDesertGlobal_v1" key "cells" (every cell any player restored, ever; the Workspace attribute
-- GlobalRestored shows it, refreshed every minute).
-- Error handling: every call is retried with backoff and waits for request budget; a session lock in the save stops two
-- servers writing one player at once (a leaving server's last save releases it; a lock older than LOCK_STALE seconds
-- is taken over); saves every AUTOSAVE seconds, on leaving and at shutdown; data is versioned (schema). If a save cannot
-- be loaded the player plays on but nothing is written for them, so a good save is never overwritten, and they are
-- told; the load is tried again every RELOAD seconds, and what they earned meanwhile is kept on top. A player who
-- leaves while an autosave is running is saved again once it ends (the leaving save also releases the lock). If the
-- stores cannot be opened on a live server, opening is retried every RELOAD seconds. In Studio without API access the
-- saves live in memory for the session (a warning says so).
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Water.Config)
local Gear = require(ReplicatedStorage.Shared.Gear.GearConfig)
local Areas = require(script.Parent.Areas)
local Restore = require(script.Parent.Restore)
local Springs = require(script.Parent.Springs)
local Tools = require(script.Parent.Tools)
local Party = require(game:GetService("ServerScriptService").Lobby.Party)
local ThunderBottle = require(ReplicatedStorage.Shared.ThunderBottle)
local Progress = require(script.Parent.Progress)
local ArtifactData = require(game:GetService("ServerScriptService"):WaitForChild("Artifacts"):WaitForChild("ArtifactData")) -- (2026-12-28)
local Boosts = require(game:GetService("ServerScriptService"):WaitForChild("Boosts")) -- (2026-12-30)
local Packs = require(game:GetService("ServerScriptService"):WaitForChild("Packs")) -- (2027-01-02)
local ScarabData = require(game:GetService("ServerScriptService"):WaitForChild("Scarabs"):WaitForChild("ScarabData")) -- (2026-12-28)

local Milestones = require(game:GetService("ServerScriptService"):WaitForChild("Milestones")) -- (2027-01-01)
local Monetization = require(ReplicatedStorage.Shared:WaitForChild("Monetization"))
local MilestoneConfig = require(ReplicatedStorage.Shared:WaitForChild("Milestones"))

local PlayerData = {}

local SCHEMA = 2
local KEY_PREFIX = "player_"
local AUTOSAVE = 120
local LOCK_STALE = 600
local LOCK_WAIT = { tries = 6, seconds = 5 } -- waiting for another server's last save
local GLOBAL_REFRESH = 60
local RELOAD = 30 -- seconds between tries to open the stores or load a player whose save did not load
local LEAVE_WAIT = 30 -- longest a leaving save waits for an autosave still running
local CELL = 4

local events
local sessions = {} -- [player] = { loaded, owner, slot, worlds, cells = { [zoneIndex] = buffer }, springs, countedCells, saving }

-- ---------- the stores (or an in-memory stand-in in Studio without API access) ----------
local playerStore, boardStore, globalStore, areasStore, waterStore
local inMemory = false

local MemoryStore = {}
MemoryStore.__index = MemoryStore
local function memoryStore(ordered)
	return setmetatable({ data = {}, ordered = ordered }, MemoryStore)
end
function MemoryStore:GetAsync(key)
	return self.data[key]
end
function MemoryStore:SetAsync(key, value)
	self.data[key] = value
end
function MemoryStore:UpdateAsync(key, transform)
	local result = transform(self.data[key])
	if result ~= nil then
		self.data[key] = result
	end
	return result
end
function MemoryStore:GetSortedAsync(ascending, size)
	local rows = {}
	for key, value in self.data do
		table.insert(rows, { key = key, value = value })
	end
	table.sort(rows, function(a, b)
		return if ascending then a.value < b.value else a.value > b.value
	end)
	local page = {}
	for index = 1, math.min(size, #rows) do
		page[index] = rows[index]
	end
	return { GetCurrentPage = function()
		return page
	end }
end

local function openStores()
	-- (2026-12-16) Studio fresh test run (ServerScriptService.TestMode): a brand-new player, nothing read or saved
	if require(game:GetService("ServerScriptService").TestMode).fresh() then
		warn("[PlayerData] FreshTestRun is on: you start as a brand-new player and nothing is saved this session. Untick Workspace > FreshTestRun to use your real save.")
		inMemory = true
		playerStore, boardStore, globalStore = memoryStore(false), memoryStore(true), memoryStore(false)
		areasStore, waterStore = memoryStore(true), memoryStore(true)
		return true
	end
	local ok, err = pcall(function()
		local players = DataStoreService:GetDataStore("GreenDesertPlayers_v1")
		local board = DataStoreService:GetOrderedDataStore("GreenDesertRestorers_v1")
		local global = DataStoreService:GetDataStore("GreenDesertGlobal_v1")
		-- In Studio a refused read means no API access (use the stand-in); on a live server a failed read is only
		-- a hiccup that each call's retries cover.
		local probed, probeError = pcall(global.GetAsync, global, "cells")
		if not probed and RunService:IsStudio() then
			error(probeError)
		end
		playerStore, boardStore, globalStore = players, board, global
		areasStore = DataStoreService:GetOrderedDataStore("GreenDesertAreas_v1")
		waterStore = DataStoreService:GetOrderedDataStore("GreenDesertWater_v1")
	end)
	if ok then
		return true
	end
	if RunService:IsStudio() then
		warn("[PlayerData] DataStores are not reachable in Studio (" .. tostring(err) .. "). Saves are kept in memory for this session only. Turn on Game Settings > Security > Enable Studio Access to API Services to test real saving.")
		inMemory = true
		playerStore, boardStore, globalStore = memoryStore(false), memoryStore(true), memoryStore(false)
		areasStore, waterStore = memoryStore(true), memoryStore(true)
		return true
	end
	warn(`[PlayerData] DataStores could not be opened: {err}. Trying again in {RELOAD} s.`)
	return false
end

local function storesOpen()
	return playerStore ~= nil and boardStore ~= nil and globalStore ~= nil and areasStore ~= nil and waterStore ~= nil
end

local BUDGET = {
	get = Enum.DataStoreRequestType.GetAsync,
	set = Enum.DataStoreRequestType.SetIncrementAsync,
	update = Enum.DataStoreRequestType.UpdateAsync,
	sorted = Enum.DataStoreRequestType.GetSortedAsync,
	sortedSet = Enum.DataStoreRequestType.SetIncrementSortedAsync,
}
-- Runs fn with retries and backoff (1, 2, 4, 8 s), waiting for request budget first. Returns ok, results.
local function try(label, kind, fn)
	for attempt = 1, 5 do
		if not inMemory then
			local waited = 0
			while DataStoreService:GetRequestBudgetForRequestType(BUDGET[kind]) < 1 and waited < 10 do
				task.wait(0.5)
				waited += 0.5
			end
		end
		local ok, a, b = pcall(fn)
		if ok then
			return true, a, b
		end
		warn(`[PlayerData] {label} failed (attempt {attempt} of 5): {a}`)
		if attempt < 5 then
			task.wait(2 ^ (attempt - 1))
		end
	end
	return false
end

-- ---------- the player's world: a bitset of restored cells per zone ----------
local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local ENC, DEC = {}, {}
for index = 1, 64 do
	ENC[index - 1] = ALPHABET:sub(index, index)
	DEC[ALPHABET:byte(index)] = index - 1
end

local function encode(buf)
	local n = buffer.len(buf)
	local out = table.create(math.ceil(n / 3))
	for i = 0, n - 1, 3 do
		local a = buffer.readu8(buf, i)
		local b = if i + 1 < n then buffer.readu8(buf, i + 1) else 0
		local c = if i + 2 < n then buffer.readu8(buf, i + 2) else 0
		local v = a * 65536 + b * 256 + c
		out[#out + 1] = ENC[v // 262144 % 64] .. ENC[v // 4096 % 64] .. (if i + 1 < n then ENC[v // 64 % 64] else "=") .. (if i + 2 < n then ENC[v % 64] else "=")
	end
	return table.concat(out)
end

local function decodeInto(text, buf)
	local n = buffer.len(buf)
	local at = 0
	for i = 1, #text - 3, 4 do
		local c1, c2, c3, c4 = text:byte(i, i + 3)
		local v = (DEC[c1] or 0) * 262144 + (DEC[c2] or 0) * 4096 + (DEC[c3] or 0) * 64 + (DEC[c4] or 0)
		for shift, byte in { v // 65536 % 256, v // 256 % 256, v % 256 } do
			if at < n and not (shift == 2 and c3 == 61) and not (shift == 3 and c4 == 61) then
				buffer.writeu8(buf, at, byte)
			end
			at += 1
		end
	end
end

local zoneSize = {}
for index, def in Config.Restore.Zones do
	local cols = math.floor((def.max.X - def.min.X) / CELL)
	local rows = math.floor((def.max.Y - def.min.Y) / CELL)
	zoneSize[index] = { cols = cols, rows = rows, id = def.id }
end

local function emptyCells()
	local cells = {}
	for index, size in zoneSize do
		cells[index] = buffer.create(math.ceil(size.cols * size.rows / 8))
	end
	return cells
end

local function bitAt(index, column, row)
	local size = zoneSize[index]
	local bit = column * size.rows + row
	return bit // 8, bit % 8
end

local function hasCell(cells, index, column, row)
	local buf = cells[index]
	if not buf then
		return false
	end
	local byte, bit = bitAt(index, column, row)
	return byte < buffer.len(buf) and bit32.btest(buffer.readu8(buf, byte), bit32.lshift(1, bit))
end

local function setCell(cells, index, column, row)
	local buf = cells[index]
	if not buf then
		return
	end
	local byte, bit = bitAt(index, column, row)
	if byte < buffer.len(buf) then
		buffer.writeu8(buf, byte, bit32.bor(buffer.readu8(buf, byte), bit32.lshift(1, bit)))
	end
end

-- ---------- reading and writing a player ----------
local function fresh()
	return { schema = SCHEMA, coins = 0, owns = {}, upgrades = {}, water = {}, stats = {}, areas = {}, pending = {}, codes = {}, worlds = {}, thunderBottles = {}, thunderReceipts = {}, progress = {}, helpers = {}, artifacts = {}, scarabs = {}, boosts = {}, packs = {}, miles = {}, introSeen = false, stormNext = "Original", slotRuns = true }
end

-- ---------- one game per save slot (2027-01-02) ----------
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

local function countOf(...)
	local total = 0
	for _, list in { ... } do
		if type(list) == "table" then
			for _ in list do
				total += 1
			end
		end
	end
	return total
end

-- the numbers the all-time boards add up, in one game's progress
local function boardNumbers(run)
	local stats = if type(run.stats) == "table" then run.stats else {}
	return { cells = tonumber(stats.StatCells) or 0, water = tonumber(stats.StatWater) or 0, areas = countOf(run.areas, run.pending) }
end

-- the slot a guest plays with in somebody else's world: the one they played last
local function guestSlot(data)
	local last = tonumber(data.lastSlot)
	if last and last % 1 == 0 and last >= 1 and last <= Party.SLOTS then
		return last
	end
	local best, latest = 1, -1
	for slot = 1, Party.SLOTS do
		local world = data.worlds[tostring(slot)]
		if type(world) == "table" and (tonumber(world.lastPlayed) or 0) > latest then
			best, latest = slot, tonumber(world.lastPlayed) or 0
		end
	end
	return best
end

-- Puts the progress of the slot being played at the top level of a loaded save, where `apply` reads it.
local function openRun(player, session, data)
	local totals = if type(data.totals) == "table" then data.totals else boardNumbers(data)
	session.totals = { cells = tonumber(totals.cells) or 0, water = tonumber(totals.water) or 0, areas = tonumber(totals.areas) or 0 }
	session.runSlot = if session.owner then session.slot else guestSlot(data)
	local world = data.worlds[tostring(session.runSlot)]
	local run = if type(world) == "table" and type(world.run) == "table" then world.run else nil
	local blank = fresh()
	for _, key in RUN_KEYS do
		local value = if run then deepCopy(run[key]) else nil
		data[key] = if value ~= nil then value else blank[key]
	end
	session.runBase = boardNumbers(data)
	session.oldRun = run ~= nil and run.old == true or nil -- its tutorial step is still in the old store (Tutorial)
	session.tut = if run then tonumber(run.tut) else nil
	player:SetAttribute("RunOld", session.oldRun)
	player:SetAttribute("RunTut", session.tut)
end

-- Brings an older save up to the current schema. Schema 1 kept one world at the top level (cells, springs): it
-- becomes save slot 1.
local function migrate(data)
	data.schema = data.schema or 1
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

-- What is saved now, from the player's attributes and the session.
local function snapshot(player, session)
	local data = fresh()
	data.coins = player:GetAttribute("Coins") or 0
	for name, value in player:GetAttributes() do
		if name:sub(1, 5) == "Owns_" and value == true then
			data.owns[name:sub(6)] = true
		elseif name:sub(1, 3) == "Up_" and type(value) == "number" and value > 0 then
			data.upgrades[name:sub(4)] = value
		elseif name:sub(1, 5) == "Code_" and value == true then
			data.codes[name:sub(6)] = true
		end
	end
	for _, stat in Config.Stats do
		data.stats[stat.key] = player:GetAttribute(stat.key) or 0
	end
	-- (2026-12-06) Thunder Cloud bottles: each one's variant, in order, and the purchases already granted
	data.thunderBottles = ThunderBottle.decode(player:GetAttribute("ThunderBottles"))
	for receipt in string.gmatch(player:GetAttribute("ThunderReceipts") or "", "[^,]+") do
		table.insert(data.thunderReceipts, receipt)
	end
	-- (2026-12-06) Progress's record; if it is not in play yet, the saved one is kept as it was loaded
	data.progress = Progress.snapshot(player) or session.progress or {}
	-- (2026-12-27) bought wells and drones, and where the wells stand (Shared.Helpers.HelperConfig); their upgrades are in `upgrades`
	data.helpers = { wells = player:GetAttribute("Count_DesertWell") or 0, drones = player:GetAttribute("Count_WateringDrone") or 0, spots = player:GetAttribute("WellSpots") or "" }
	data.artifacts = ArtifactData.save(player) -- (2026-12-28) artifacts carried, and those on the player's shelf
	data.scarabs = ScarabData.save(player) -- (2026-12-28) scarabs opened, and the one that is out
	data.stormNext = ThunderBottle.nextColour(player) -- (2027-01-02) the colour of their next Thunder Cloud
	data.stormReadyAt = player:GetAttribute("StormReadyAt") or 0 -- (2026-12-30) when the next Thunder Cloud can be opened
	data.boosts = Boosts.save(player) -- (2026-12-30) seconds left of 2x Gold, 2x Water and Luck
	data.packs = Packs.save(player) -- (2027-01-02) the Starter Pack and the Ultimate Bundle, once bought
	data.miles = Milestones.save(player) -- (2027-01-01) seconds left of the milestones' rewards
	data.introSeen = player:GetAttribute("IntroSeen") == true -- (2026-12-29) the story cutscene (Intro.IntroServer)
	data.water = Tools.waterOf(player)
	data.equipped = Tools.heldId(player)
	for id in Areas.areasOf(player) do
		data.areas[id] = true
	end
	for id in Areas.pendingOf(player) do
		data.pending[id] = true
	end
	-- every slot is kept as loaded; the world played here is written into its slot by its owner only
	for key, world in session.worlds or {} do
		data.worlds[key] = world
	end
	-- (2027-01-02) the progress goes into the slot being played; the other slots stay as they were loaded
	local run = { old = session.oldRun, tut = player:GetAttribute("TutStep") or session.tut }
	for _, key in RUN_KEYS do
		run[key] = data[key]
	end
	data.lastSlot = session.runSlot or session.slot
	local now, totals, base = boardNumbers(data), session.totals or {}, session.runBase or {}
	data.totals = {}
	for key, value in now do
		data.totals[key] = (totals[key] or 0) + math.max(0, value - (base[key] or 0))
	end
	if not session.owner then
		local mine = table.clone(data.worlds[tostring(data.lastSlot)] or { cells = {}, springs = {}, lastPlayed = os.time() })
		mine.run = run
		data.worlds[tostring(data.lastSlot)] = mine
	end
	if session.owner then
		local world = { run = run, cells = {}, springs = {}, lastPlayed = os.time(), green = workspace:GetAttribute("DesertGreen") or 0, outro = player:GetAttribute("OutroSeen") == true or nil,
			mile = player:GetAttribute("WorldMile") or 0, by = session.by } -- (2027-01-01) the last milestone it had, and how much each guest restored in it
		for id in session.springs do
			world.springs[id] = true
		end
		for index, buf in session.cells do
			world.cells[zoneSize[index].id] = encode(buf)
		end
		data.worlds[tostring(session.slot)] = world
	end
	data.savedAt = os.time()
	return data
end

-- Puts a loaded save into play. Anything earned while it loaded is kept (added on top).
local function apply(player, session, data)
	openRun(player, session, data) -- (2027-01-02) this slot's own progress
	player:SetAttribute("Coins", (player:GetAttribute("Coins") or 0) + (tonumber(data.coins) or 0))
	for _, stat in Config.Stats do
		player:SetAttribute(stat.key, (player:GetAttribute(stat.key) or 0) + (tonumber(data.stats[stat.key]) or 0))
	end
	for name, level in data.upgrades do
		if type(level) == "number" then
			-- (2027-01-01) worn gear has its own number of tiers (GearConfig.Upgrades: the goggles' ability has four)
			local gearId, path = name:match("^(%a+)_(%a+)$")
			local tiers = gearId and Gear.Upgrades[gearId] and Gear.Upgrades[gearId][path]
			player:SetAttribute("Up_" .. name, math.clamp(math.floor(level), 0, if tiers then #tiers.costs else Config.Upgrades.MaxLevel))
		end
	end
	Milestones.load(player, data.miles) -- (2027-01-01)
	Packs.load(player, data.packs) -- (2027-01-02) a bundle's passes, before the tools
	Boosts.load(player, data.boosts) -- (2026-12-30) like the scarab below: 2x Water makes the tanks bigger
	ScarabData.load(player, data.scarabs) -- (2026-12-28) before the tools and their water: one of them makes the tanks bigger
	for id in data.owns do
		if Config.Tools[id] and Config.Tools[id].rideOnly then
			continue -- (2026-12-27) the camel's water is not an item: an old save that holds it loses it here
		elseif Config.Tools[id] then
			player:SetAttribute("Owns_" .. id, true)
			Tools.give(player, id)
		elseif Gear.Items[id] then -- (2026-12-27) boots and goggles: GearServer puts them on
			player:SetAttribute("Owns_" .. id, true)
		end
	end
	-- (2026-12-27) wells and drones: Helpers.HelperServer builds and launches them when these are set
	local helpers = if type(data.helpers) == "table" then data.helpers else {}
	player:SetAttribute("Count_DesertWell", math.clamp(math.floor(tonumber(helpers.wells) or 0), 0, 3))
	player:SetAttribute("WellSpots", if type(helpers.spots) == "string" then helpers.spots else "")
	player:SetAttribute("Count_WateringDrone", math.clamp(math.floor(tonumber(helpers.drones) or 0), 0, 3))
	ArtifactData.load(player, data.artifacts) -- (2026-12-28)
	player:SetAttribute("IntroSeen", data.introSeen == true) -- (2026-12-29)
	-- areas saved before rewards were claimed in the journal are in `areas`: their reward was already given
	for id in data.areas do
		Areas.giveArea(player, id, false, "claimed")
	end
	for id in data.pending do
		Areas.giveArea(player, id, false, "ready")
	end
	-- (2027-01-01) the water goes back after the areas and springs: before them the tanks were still small and cut it off
	Areas.refreshBonus(player)
	for id, amount in data.water do
		if Config.Tools[id] and type(amount) == "number" then
			Tools.setWater(player, id, amount)
		end
	end
	for code in data.codes do
		if type(code) == "string" then
			player:SetAttribute("Code_" .. code, true)
		end
	end
	-- (2026-12-06) saved Thunder Cloud bottles first, then any bought while the save loaded; receipts merged likewise
	local bottles = ThunderBottle.decode(if type(data.thunderBottles) == "table" then table.concat(data.thunderBottles, ",") else "")
	for _, variant in ThunderBottle.decode(player:GetAttribute("ThunderBottles")) do
		table.insert(bottles, variant)
	end
	-- (2026-12-30) the wait for the next one goes on while the player is away; never longer than one whole wait
	local now = workspace:GetServerTimeNow()
	local ready = math.max(tonumber(data.stormReadyAt) or 0, player:GetAttribute("StormReadyAt") or 0)
	player:SetAttribute("StormReadyAt", if ready > now then math.min(ready, now + ThunderBottle.COOLDOWN) else nil)
	player:SetAttribute("ThunderBottles", ThunderBottle.encode(bottles))
	player:SetAttribute("StormNext", if data.stormNext == "Grey" then "Grey" else "Original") -- (2027-01-02)
	local receipts = {}
	for _, receipt in if type(data.thunderReceipts) == "table" then data.thunderReceipts else {} do
		if type(receipt) == "string" then
			table.insert(receipts, receipt)
		end
	end
	for receipt in string.gmatch(player:GetAttribute("ThunderReceipts") or "", "[^,]+") do
		if not table.find(receipts, receipt) then
			table.insert(receipts, receipt)
		end
	end
	while #receipts > 30 do
		table.remove(receipts, 1)
	end
	player:SetAttribute("ThunderReceipts", table.concat(receipts, ","))
	Tools.refreshCapacity(player)
	session.worlds = data.worlds
	-- (2026-12-06) achievements, titles, daily goals: the hidden springs found in this slot's world count
	session.progress = data.progress
	local found = {}
	local played = data.worlds[tostring(session.runSlot)]
	for _, world in { played } do
		if type(world) == "table" and type(world.springs) == "table" then
			for id, value in world.springs do
				found[id] = value
			end
		end
	end
	if session.owner then -- (2026-12-29) a nearly finished world gets no "grow" goals for the day (Progress)
		local mine = type(data.worlds) == "table" and data.worlds[tostring(session.slot)]
		workspace:SetAttribute("SavedGreen", type(mine) == "table" and tonumber(mine.green) or 0)
	end
	Progress.load(player, data.progress, found)
	if type(data.equipped) == "string" and Config.Tools[data.equipped] then
		task.spawn(function()
			for _ = 1, 20 do
				if Tools.equip(player, data.equipped) then
					break
				end
				task.wait(0.5)
			end
		end)
	end
	session.countedCells = player:GetAttribute("StatCells") or 0
	-- (2027-01-01) a world of theirs that was finished before the cloak existed: it is waiting for them
	for _, old in { played } do
		if type(old) == "table" and (old.outro == true or (tonumber(old.green) or 0) >= 0.99999) and player:GetAttribute("Owns_WaterCloak") ~= true then
			player:SetAttribute("CloakDue", true)
		end
	end
	if not session.owner then
		return -- a party member: the world here is the leader's
	end
	local world = data.worlds[tostring(session.slot)]
	world = if type(world) == "table" then world else {}
	-- (2027-01-01) worlds from before the milestones' rewards: what they have passed is behind them
	player:SetAttribute("WorldMile", tonumber(world.mile) or MilestoneConfig.passed((tonumber(world.green) or 0) * 100))
	for id, cells in if type(world.by) == "table" then world.by else {} do
		session.by[id] = (session.by[id] or 0) + (tonumber(cells) or 0)
	end
	player:SetAttribute("OutroSeen", world.outro == true) -- (2026-12-30) this world's ending (Outro.OutroServer)
	local springs = type(world.springs) == "table" and world.springs or {}
	local cells = type(world.cells) == "table" and world.cells or {}
	for id in springs do
		session.springs[id] = true
	end
	Springs.revealSaved(springs)
	for index, size in zoneSize do
		local text = cells[size.id]
		if type(text) == "string" and #text > 0 then
			local saved = buffer.create(buffer.len(session.cells[index]))
			decodeInto(text, saved)
			for at = 0, buffer.len(saved) - 1 do
				buffer.writeu8(session.cells[index], at, bit32.bor(buffer.readu8(session.cells[index], at), buffer.readu8(saved, at)))
			end
		end
	end
	-- The world comes back on this server, nearest to them first (yields while it rebuilds).
	task.spawn(function(has, centre)
		Restore.restoreSaved(has, centre)
		-- (2026-12-29) a stage this world has passed without its reward ever being given (there is less land since the rocks
		-- stopped growing grass, so old worlds jumped past 50% or 100%): it waits in the journal now
		if player.Parent and sessions[player] == session then
			Areas.giveDone(player)
		end
	end, function(index, column, row)
		return hasCell(session.cells, index, column, row)
	end, function()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			return root.Position
		end
		local spawn = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
		return spawn and spawn.Position
	end)
end

local function load(player, session)
	if not storesOpen() then
		return nil
	end
	local key = KEY_PREFIX .. player.UserId
	for attempt = 1, LOCK_WAIT.tries + 1 do
		local data, locked, before
		local ok = try("load " .. key, "update", function()
			playerStore:UpdateAsync(key, function(old)
				before = if old and not old.slotRuns and old.savedAt then deepCopy(old) else nil -- (2027-01-02)
				old = migrate(deepCopy(old) or fresh())
				local lock = old.lock
				locked = lock ~= nil and lock.job ~= game.JobId and os.time() - (lock.time or 0) < LOCK_STALE and attempt <= LOCK_WAIT.tries
				if locked then
					return nil -- leave it: another server is still saving this player
				end
				old.lock = { job = game.JobId, time = os.time() }
				data = old
				return old
			end)
		end)
		if not ok then
			return nil
		end
		if not locked then
			if before then -- (2027-01-02) the save as it was before slots had their own progress, kept once
				before.lock = nil
				task.spawn(try, "slot backup " .. key, "update", function()
					playerStore:UpdateAsync("preslots_" .. player.UserId, function(there)
						return if there == nil then before else nil
					end)
				end)
			end
			return data
		end
		task.wait(LOCK_WAIT.seconds)
		if not player.Parent then
			return nil
		end
	end
	return nil
end

local function save(player, leaving)
	local session = sessions[player]
	if not session or not session.loaded or session.left then
		return false
	end
	-- (2026-12-29, full game test) A leaving save is written down at once: while it waited for an autosave, Areas and Tools
	-- forgot the player, and their area rewards and tool water were saved empty.
	local last = if leaving then snapshot(player, session) else nil
	if session.saving then
		-- An autosave is still running. A leaving save waits for it, then saves again (with what came since) and
		-- releases the lock; another autosave just skips.
		if not leaving then
			return false
		end
		local started = os.clock()
		while session.saving and os.clock() - started < LEAVE_WAIT do
			task.wait(0.2)
		end
		if session.saving or session.left then
			return false -- (session.left: another leaving save has finished meanwhile; it had everything)
		end
	end
	session.saving = true
	local key = KEY_PREFIX .. player.UserId
	local data = last or snapshot(player, session)
	data.lock = if leaving then nil else { job = game.JobId, time = os.time() }
	local wrote = false
	local ok = try("save " .. key, "update", function()
		playerStore:UpdateAsync(key, function(old)
			if old and old.lock and old.lock.job ~= game.JobId then
				return nil -- another server has taken this player over; do not write over it
			end
			wrote = true
			return data
		end)
	end)
	session.saving = false
	if not ok or not wrote then
		return false
	end
	if leaving then
		session.left = true -- the lock is released; nothing more is written from this server
	end
	-- The all-time numbers: this player's total, and what was added to everyone's.
	local cells = player:GetAttribute("StatCells") or 0
	try("leaderboard " .. key, "sortedSet", function() -- (2027-01-02) all slots together
		boardStore:SetAsync(tostring(player.UserId), math.floor(data.totals.cells))
	end)
	try("areas board " .. key, "sortedSet", function()
		areasStore:SetAsync(tostring(player.UserId), data.totals.areas)
	end)
	try("water board " .. key, "sortedSet", function()
		waterStore:SetAsync(tostring(player.UserId), math.floor(data.totals.water))
	end)
	local added = cells - (session.countedCells or cells)
	if added > 0 then
		session.countedCells = cells -- at once: two saves at the same time counted the same ground twice
		local counted = try("global cells", "update", function()
			globalStore:UpdateAsync("cells", function(total)
				return (tonumber(total) or 0) + added
			end)
		end)
		if not counted then
			session.countedCells = (session.countedCells or cells) - added
		end
	end
	return true
end

-- ---------- the session ----------
-- Loads the player's save into the session. Returns whether it loaded.
local function tryLoad(player, session)
	if session.loaded or session.loading then
		return session.loaded
	end
	session.loading = true
	local data = load(player, session)
	session.loading = false
	if not player.Parent or sessions[player] ~= session then
		return false
	end
	if data then
		apply(player, session, data)
		session.loaded = true
		player:SetAttribute("DataLoaded", true)
		return true
	end
	return false
end

local function onPlayer(player)
	local party = Party.fromPlayer(player)
	local session = {
		loaded = false, loading = false, cells = emptyCells(), springs = {}, countedCells = 0, by = {},
		owner = party == nil or party.leader == player.UserId,
		slot = if party then party.slot else 1,
	}
	sessions[player] = session
	player:SetAttribute("DataLoaded", false)
	if not tryLoad(player, session) and player.Parent and sessions[player] == session then
		events.Feedback:FireClient(player, "nosave")
	end
end

-- Counts the cells in a player's world (for checks).
local function countCells(cells)
	local total = 0
	for _, buf in cells do
		for at = 0, buffer.len(buf) - 1 do
			local byte = buffer.readu8(buf, at)
			while byte > 0 do
				total += byte % 2
				byte //= 2
			end
		end
	end
	return total
end

-- Studio-only test hook (ServerStorage.PlayerDataDebug, a BindableFunction; clients cannot reach it; not made on live servers):
--   ("status", player) -> a summary; ("save", player) -> saved?; ("rejoin", player) saves the player as if they left,
--   wipes their progress from the server, and loads it back as if they joined again; returns before and after;
--   ("party", player, data) pretends this server was made for a party (save slots); ("water", player, position,
--   radius) restores ground there as the player.
local function summary(player)
	local session = sessions[player]
	local owns, ups = 0, 0
	for name, value in player:GetAttributes() do
		if name:sub(1, 5) == "Owns_" and value == true then
			owns += 1
		elseif name:sub(1, 3) == "Up_" then
			ups += value
		end
	end
	local springs = 0
	for _ in (session and session.springs or {}) do
		springs += 1
	end
	local areas = 0
	for _ in Areas.areasOf(player) do
		areas += 1
	end
	return string.format("owner=%s slot=%s ", tostring(session and session.owner), tostring(session and session.slot)) .. string.format("loaded=%s memory=%s coins=%d tools=%d upgradeLevels=%d cells=%d statCells=%d pours=%d springs=%d areas=%d areaBonus=%d held=%s",
		tostring(session and session.loaded), tostring(inMemory), player:GetAttribute("Coins") or 0, owns, ups,
		session and countCells(session.cells) or -1, player:GetAttribute("StatCells") or 0, player:GetAttribute("StatPours") or 0,
		springs, areas, player:GetAttribute("AreaBonus") or 0, tostring(Tools.heldId(player)))
end

local function debugHook()
	local hook = Instance.new("BindableFunction")
	hook.Name = "PlayerDataDebug"
	hook.OnInvoke = function(command, player, extra, radius)
		if typeof(player) ~= "Instance" or not player:IsA("Player") then
			return "no player"
		end
		if command == "party" then
			-- ("party", player, { leader, slot, members } or nil): pretend this server was made for that party
			Party.setForTest(extra)
			return "party " .. (if Party.get() then `leader {Party.get().leader} slot {Party.get().slot}` else "none")
		elseif command == "water" then
			-- ("water", player, position, radius): water lands there as if poured by the player
			return Restore.water(extra, radius or 3, player)
		elseif command == "stored" then -- ("stored", player, key): what is in the store now (a FreshTestRun's memory only)
			return if inMemory then deepCopy(playerStore:GetAsync(extra or KEY_PREFIX .. player.UserId)) else "real store"
		elseif command == "put" then -- ("put", player, data): an older save to load with "load" (memory only)
			if inMemory then
				playerStore:SetAsync(KEY_PREFIX .. player.UserId, extra)
			end
			return inMemory
		elseif command == "status" then
			return summary(player)
		elseif command == "save" then
			return save(player, false)
		elseif command == "rejoin" then
			local before = summary(player)
			if extra == "nosave" and inMemory then -- load what "put" stored
				sessions[player].left = true
			elseif not save(player, true) then
				return "save failed: " .. before
			end
			sessions[player] = nil
			for name in player:GetAttributes() do
				if name == "Coins" or name:sub(1, 5) == "Owns_" or name:sub(1, 3) == "Up_" or name:sub(1, 5) == "Code_" or name:sub(1, 4) == "Stat" then
					player:SetAttribute(name, if name:sub(1, 5) == "Owns_" or name:sub(1, 3) == "Up_" or name:sub(1, 5) == "Code_" then nil else 0)
				end
			end
			for _, name in { "Count_DesertWell", "Count_WateringDrone", "WellSpots" } do
				player:SetAttribute(name, nil)
			end
			for id in ArtifactData.byId do
				player:SetAttribute("Art_" .. id, nil)
				player:SetAttribute("Shelf_" .. id, nil)
			end
			ScarabData.wipe(player)
			for key in Monetization.Boosts do
				player:SetAttribute("Boost_" .. key, nil)
			end
			for key, pack in Monetization.Packs do
				player:SetAttribute("Pack_" .. key, nil)
				for _, pass in pack.passes or {} do
					player:SetAttribute("Pass_" .. pass, nil)
				end
			end
			player:SetAttribute("IntroSeen", nil)
			player:SetAttribute("OutroSeen", nil)
			for _, name in { "ThunderBottles", "ThunderReceipts", "StormReadyAt", "StormNext", "WorldMile", "CloakDue", "RunOld", "RunTut", "TutStep" } do
				player:SetAttribute(name, nil)
			end
			Milestones.stop(player)
			Areas.forget(player)
			local wiped = summary(player)
			onPlayer(player)
			return "BEFORE " .. before .. "\nWIPED  " .. wiped .. "\nAFTER  " .. summary(player)
		end
		return "unknown command"
	end
	hook.Parent = game:GetService("ServerStorage")
end

function PlayerData.start(waterEvents)
	events = waterEvents
	local opened = openStores()
	if RunService:IsStudio() then
		debugHook() -- test commands exist in Studio only
	end
	-- Stores that could not be opened, and players whose save did not load, are tried again every RELOAD seconds.
	task.spawn(function()
		while true do
			task.wait(RELOAD)
			if not opened then
				opened = openStores()
			end
			if opened then
				for player, session in sessions do
					if not session.loaded and not session.loading and player.Parent then
						task.spawn(function()
							if tryLoad(player, session) then
								events.Feedback:FireClient(player, "loaded")
							end
						end)
					end
				end
			end
		end
	end)
	-- Every cell a player restores goes into their own world; every spring they find is remembered.
	-- Every cell restored goes into the world being played: on a party server the leader's slot, otherwise the
	-- restorer's own slot 1. Springs found likewise.
	local function worldOf(player)
		local party = Party.get()
		if party then
			local leader = Players:GetPlayerByUserId(party.leader)
			return leader and sessions[leader]
		end
		return sessions[player]
	end
	Restore.onRestored(function(player, index, column, row, areaId)
		-- (2026-12-22) the starter patch counts like any other ground now: saved and counted for area progress
		local session = worldOf(player)
		if session then
			setCell(session.cells, index, column, row)
			if session ~= sessions[player] then -- (2027-01-01) a guest's share of this world
				local id = tostring(player.UserId)
				session.by[id] = (session.by[id] or 0) + 1
			end
		end
		Progress.cell(player, areaId) -- (2026-12-06) "restore grass in 3 different areas"
	end)
	Springs.onFound(function(player, id)
		local session = worldOf(player)
		if session then
			session.springs[id] = true
		end
		Progress.springFound(player, id)
	end)
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayer, player)
	end
	-- (2026-12-29) every leaving save is counted, so a closing server waits for all of them: also for the last player's,
	-- who is no longer in the player list when the server closes
	local pending = 0
	local function leavingSave(player)
		pending += 1
		local ok, err = pcall(save, player, true)
		pending -= 1
		if not ok then
			warn(`[PlayerData] leaving save of {player.Name}: {err}`)
		end
	end
	Players.PlayerRemoving:Connect(function(player)
		leavingSave(player)
		sessions[player] = nil
	end)
	game:BindToClose(function()
		for _, player in Players:GetPlayers() do
			task.spawn(leavingSave, player)
		end
		local started = os.clock()
		while pending > 0 and os.clock() - started < 27 do
			task.wait(0.2)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE)
			for _, player in Players:GetPlayers() do
				task.spawn(save, player, false)
				task.wait(1)
			end
		end
	end)
	task.spawn(function()
		while true do
			local ok, total = false, nil
			if storesOpen() then
				ok, total = try("global read", "get", function()
					return globalStore:GetAsync("cells")
				end)
			end
			if ok then
				workspace:SetAttribute("GlobalRestored", tonumber(total) or 0)
			end
			task.wait(GLOBAL_REFRESH)
		end
	end)
end

-- For the leaderboard board: the top `count` restorers of all time, { { userId, cells } }.
function PlayerData.top(count)
	if not storesOpen() then
		return {}
	end
	local ok, pages = try("leaderboard read", "sorted", function()
		return boardStore:GetSortedAsync(false, count)
	end)
	local rows = {}
	if ok and pages then
		for _, entry in pages:GetCurrentPage() do
			table.insert(rows, { userId = tonumber(entry.key), cells = entry.value })
		end
	end
	return rows
end

-- DevPanel FreshStartRun (2027-01-01): replaces this player's save with a brand-new one. The old save is copied to
-- "freshstartbackup_<UserId>" first (only the latest is kept). Nothing more is written for them on this server,
-- so the caller must kick them; they are new when they rejoin.
function PlayerData.freshStart(player)
	local session = sessions[player]
	if not session or not session.loaded or session.left then
		return false, "Save is not loaded on this server"
	end
	if not save(player, false) then
		return false, "Could not save first, try again in a few seconds"
	end
	if session.saving or session.left then
		return false, "A save is running, try again"
	end
	session.left = true -- from here no autosave or leaving save can write the old progress back
	local key = KEY_PREFIX .. player.UserId
	local old
	local ok = try("fresh start read " .. key, "get", function()
		old = playerStore:GetAsync(key)
	end)
	if ok and old then
		old.lock = nil
		ok = try("fresh start backup " .. key, "set", function()
			playerStore:SetAsync("freshstartbackup_" .. player.UserId, old)
		end)
	end
	local wrote = false
	if ok then
		ok = try("fresh start " .. key, "update", function()
			playerStore:UpdateAsync(key, function(current)
				if current and current.lock and current.lock.job ~= game.JobId then
					return nil
				end
				local data = fresh()
				-- purchases already granted stay listed, so none is granted twice; what was paid for stays theirs (2027-01-02)
				data.packs = current and current.packs or {}
				data.thunderReceipts = current and current.thunderReceipts or {}
				wrote = true
				return data
			end)
		end)
	end
	if not ok or not wrote then
		session.left = false
		return false, "Reset failed, your save was not changed"
	end
	for label, board in { restorers = boardStore, areas = areasStore, water = waterStore } do
		try("fresh start board " .. label, "sortedSet", function()
			board:SetAsync(tostring(player.UserId), 0)
		end)
	end
	return true
end

-- For testing and the admin panel: save one player now.
PlayerData.save = save
-- (2026-12-06) true once this player's save has loaded (purchases wait for it, so nothing is granted onto a save
-- that is not in play yet)
-- (2026-12-30) is the world on this server this player's own (written into their save)? A party member's is the leader's.
function PlayerData.ownsWorld(player)
	local session = sessions[player]
	return session ~= nil and session.owner == true
end

-- (2027-01-01) how much of the world on this server a guest restored, in cells (Milestones: who gets the cloak)
function PlayerData.cellsHere(player)
	for _, session in sessions do
		if session.owner and session.by[tostring(player.UserId)] then
			return session.by[tostring(player.UserId)]
		end
	end
	return 0
end

function PlayerData.isLoaded(player)
	local session = sessions[player]
	return session ~= nil and session.loaded == true and not session.left
end
PlayerData.inMemory = function()
	return inMemory
end

return PlayerData
