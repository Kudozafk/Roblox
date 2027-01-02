-- Store: what the lobby reads from the saves (it never writes them; desert servers do, see PlayerData).
--   Store.profile(userId) -> { coins, slots = { [1..3] = { exists, green (0-1 or nil), lastPlayed (os.time or nil) } },
--                               stats = { cells, areas, water } }
--   Store.top(board, count) -> { { userId, value } } for board "cells", "areas" or "water".
-- In Studio without API access nothing can be read: every slot is a new desert and the boards are empty.
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local SLOTS = 3
local BOARDS = { cells = "GreenDesertRestorers_v1", areas = "GreenDesertAreas_v1", water = "GreenDesertWater_v1" }

local Store = {}
local players, boards = nil, {}
local offline = false

local function open()
	if players or offline then
		return players ~= nil
	end
	-- (2026-12-16) Studio fresh test run (ServerScriptService.TestMode): read nothing, every slot is a new desert
	if require(game:GetService("ServerScriptService").TestMode).fresh() then
		offline = true
		return false
	end
	local ok, err = pcall(function()
		players = DataStoreService:GetDataStore("GreenDesertPlayers_v1")
		for key, name in BOARDS do
			boards[key] = DataStoreService:GetOrderedDataStore(name)
		end
		players:GetAsync("probe")
	end)
	if not ok then
		players = nil
		if RunService:IsStudio() then
			offline = true
			warn("[Lobby] DataStores are not reachable in Studio (" .. tostring(err) .. "): slots show as new deserts and the boards stay empty.")
		else
			warn("[Lobby] DataStores could not be opened: " .. tostring(err))
		end
	end
	return players ~= nil
end

local function try(fn)
	for attempt = 1, 3 do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		if attempt < 3 then
			task.wait(attempt)
		end
	end
	return false, nil
end

local function blankProfile()
	local slots = {}
	for slot = 1, SLOTS do
		slots[slot] = { exists = false }
	end
	return { coins = 0, slots = slots, stats = { cells = 0, areas = 0, water = 0 }, read = false }
end

local function hasCells(cells)
	if type(cells) ~= "table" then
		return false
	end
	for _, text in cells do
		if type(text) == "string" and #text > 0 then
			return true
		end
	end
	return false
end

function Store.profile(userId)
	local profile = blankProfile()
	if not open() then
		return profile
	end
	local ok, data = try(function()
		return players:GetAsync("player_" .. userId)
	end)
	if not ok then
		return profile
	end
	profile.read = true
	if type(data) ~= "table" then
		return profile
	end
	profile.coins = tonumber(data.coins) or 0
	local stats = type(data.stats) == "table" and data.stats or {}
	profile.stats.cells = tonumber(stats.StatCells) or 0
	profile.stats.water = tonumber(stats.StatWater) or 0
	local areas = 0
	for _, list in { data.areas, data.pending } do
		if type(list) == "table" then
			for _ in list do
				areas += 1
			end
		end
	end
	profile.stats.areas = areas
	if type(data.totals) == "table" then -- (2027-01-02) all slots together
		for key in profile.stats do
			profile.stats[key] = tonumber(data.totals[key]) or profile.stats[key]
		end
	end
	local worlds = type(data.worlds) == "table" and data.worlds or {}
	-- a save from before slots keeps its world at the top level: that is slot 1
	if not worlds["1"] and hasCells(data.cells) then
		worlds["1"] = { cells = data.cells, lastPlayed = data.savedAt }
	end
	for slot = 1, SLOTS do
		local world = worlds[tostring(slot)]
		if type(world) == "table" and (hasCells(world.cells) or type(world.run) == "table") then -- (run: progress made in a friend's world)
			profile.slots[slot] = { exists = true, green = tonumber(world.green), lastPlayed = tonumber(world.lastPlayed) }
		end
	end
	return profile
end

function Store.top(board, count)
	if not open() or not boards[board] then
		return {}
	end
	local ok, pages = try(function()
		return boards[board]:GetSortedAsync(false, count)
	end)
	local rows = {}
	if ok and pages then
		for _, entry in pages:GetCurrentPage() do
			local id = tonumber(entry.key)
			if id then
				table.insert(rows, { userId = id, value = entry.value })
			end
		end
	end
	return rows
end

Store.BOARDS = BOARDS
return Store
