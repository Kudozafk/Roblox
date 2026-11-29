-- Areas: the named areas' restoration goals and rewards, and each player's restoration statistics.
-- Restore feeds it each area's progress. When an area reaches its goal it is complete on the server (the Workspace
-- attribute AreaDone_<id> turns true) and every player there earns it: their StatAreas goes up and its reward waits
-- for them in the journal (player attribute AreaReward_<id> = "ready"). Claiming it there (remote WaterEvents.Claim,
-- ("area", id); the server checks the area is theirs and waiting, at most every CLAIM_COOLDOWN seconds) gives the
-- reward for good: AreaReward_<id> = "claimed" and their water tools hold more (the player attribute AreaBonus, read by
-- ToolStats). Both states are saved (PlayerData: areas = claimed, pending = waiting) and given back on joining.
-- The area's percent is the Workspace attribute Area_<id> (0 to 100).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Water.Config)

local CLAIM_COOLDOWN = 0.5

local Areas = {}
local events
local done = {}
local earned = {} -- [player] = { [areaId] = "ready" | "claimed" }
local lastClaim = setmetatable({}, { __mode = "k" })

local function areaById(id)
	for _, area in Config.Areas.List do
		if area.id == id then
			return area
		end
	end
	return nil
end

-- Adds to one of the player's statistics (Config.Stats): a player attribute, so the screen can read it.
function Areas.bump(player, stat, amount)
	if player and player.Parent and amount > 0 then
		player:SetAttribute(stat, (player:GetAttribute(stat) or 0) + amount)
	end
end

-- AreaBonus: the water capacity of every claimed area's reward.
local function refreshBonus(player)
	local mine = earned[player] or {}
	local bonus = 0
	for _, each in Config.Areas.List do
		if mine[each.id] == "claimed" and each.reward and each.reward.capacity then
			bonus += each.reward.capacity
		end
	end
	player:SetAttribute("AreaBonus", bonus)
end

-- Gives a player an area. state: "ready" (earned, the reward waits in the journal; the default) or "claimed" (the
-- reward is theirs). `fresh`: just completed (counts in StatAreas), not loaded from a save. Never goes back from
-- claimed to ready.
function Areas.giveArea(player, id, fresh, state)
	local mine = earned[player]
	state = state or "ready"
	if not mine or not areaById(id) or mine[id] == "claimed" or mine[id] == state then
		return
	end
	mine[id] = state
	player:SetAttribute("AreaReward_" .. id, state)
	refreshBonus(player)
	if fresh then
		Areas.bump(player, "StatAreas", 1)
	end
end

-- Claims a waiting reward. Returns true if it was claimed.
function Areas.claim(player, id)
	local mine = earned[player]
	if type(id) ~= "string" or not mine or mine[id] ~= "ready" then
		return false
	end
	mine[id] = "claimed"
	player:SetAttribute("AreaReward_" .. id, "claimed")
	refreshBonus(player)
	return true
end

-- The areas whose reward a player has claimed, and those waiting (for their save).
function Areas.areasOf(player)
	local list = {}
	for id, state in earned[player] or {} do
		if state == "claimed" then
			list[id] = true
		end
	end
	return list
end

function Areas.pendingOf(player)
	local list = {}
	for id, state in earned[player] or {} do
		if state == "ready" then
			list[id] = true
		end
	end
	return list
end

-- Forgets every area of a player (the Studio rejoin test).
function Areas.forget(player)
	for id in earned[player] or {} do
		player:SetAttribute("AreaReward_" .. id, nil)
	end
	earned[player] = {}
	player:SetAttribute("AreaBonus", 0)
end

local function complete(area, percent)
	done[area.id] = true
	workspace:SetAttribute("AreaDone_" .. area.id, true)
	for _, player in Players:GetPlayers() do
		Areas.giveArea(player, area.id, true)
	end
	events.Feedback:FireAllClients("area", area.name, if area.reward then area.reward.text else nil)
end

-- Called by Restore after every change with how much of the area's bare ground is restored.
function Areas.progress(area, restored, land)
	local percent = if land > 0 then restored / land * 100 else 0
	workspace:SetAttribute("Area_" .. area.id, percent)
	if area.goal and not done[area.id] and land > 0 and percent >= area.goal then
		complete(area, percent)
	end
end

function Areas.start(waterEvents, claimRemote)
	events = waterEvents
	for _, area in Config.Areas.List do
		workspace:SetAttribute("AreaDone_" .. area.id, false)
	end
	local function addPlayer(player)
		earned[player] = earned[player] or {}
		if player:GetAttribute("AreaBonus") == nil then
			player:SetAttribute("AreaBonus", 0)
		end
		for _, stat in Config.Stats do
			if player:GetAttribute(stat.key) == nil then
				player:SetAttribute(stat.key, 0)
			end
		end
	end
	Players.PlayerAdded:Connect(addPlayer)
	Players.PlayerRemoving:Connect(function(player)
		earned[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		addPlayer(player)
	end
	if claimRemote then
		claimRemote.OnServerEvent:Connect(function(player, kind, id)
			if kind ~= "area" or type(id) ~= "string" or #id > 40 then
				return
			end
			local now = os.clock()
			if now - (lastClaim[player] or -math.huge) < CLAIM_COOLDOWN then
				return
			end
			lastClaim[player] = now
			local area = areaById(id)
			if area and Areas.claim(player, id) then
				events.Feedback:FireClient(player, "claimed", if area.reward then area.reward.text else area.name)
			end
		end)
	end
end

return Areas
