-- Areas: the named areas' restoration goals and rewards, and each player's restoration statistics.
-- Restore feeds it each area's progress. When an area reaches its goal it is complete on the server (the Workspace
-- attribute AreaDone_<id> turns true) and every player there earns it: their StatAreas goes up and its reward waits
-- for them in the journal (player attribute AreaReward_<id> = "ready"). Claiming it there (remote WaterEvents.Claim,
-- ("area", id); the server checks the area is theirs and waiting, at most every CLAIM_COOLDOWN seconds) gives the
-- reward for good: AreaReward_<id> = "claimed" and their water tools hold more (the player attribute AreaBonus, read by
-- ToolStats). Both states are saved (PlayerData: areas = claimed, pending = waiting) and given back on joining.
-- The area's percent is the Workspace attribute Area_<id> (0 to 100).
-- (2026-12-05) Stages: after its first goal every area has more (Config.Areas.Stages, 50% and 100%), each its own
-- reward id (Config.Areas.stagesOf: "<areaId>_<n>"), done, earned, claimed and saved exactly like the first. A stage's
-- reward.coins are paid when it is claimed. Hidden springs found (StatSprings) also add to AreaBonus
-- (Config.Springs.Reward.capacity each, at most MaxBonus). A notice goes to everyone when the weather turns.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Water.Config)
local Analytics = require(script.Parent.Parent.Analytics)
local Boosts = require(script.Parent.Parent:WaitForChild("Boosts"))

local CLAIM_COOLDOWN = 0.5

local Areas = {}
local events
local done = {}
local earned = {} -- [player] = { [areaId] = "ready" | "claimed" }
local lastClaim = setmetatable({}, { __mode = "k" })

-- every stage of every area, by its reward id: { area, stage }
local stageById = {}
for _, area in Config.Areas.List do
	for _, stage in Config.Areas.stagesOf(area) do
		stageById[stage.id] = { area = area, stage = stage }
	end
end
local function areaById(id)
	local entry = stageById[id]
	return entry and entry.area
end

-- Adds to one of the player's statistics (Config.Stats): a player attribute, so the screen can read it.
function Areas.bump(player, stat, amount)
	if player and player.Parent and amount > 0 then
		player:SetAttribute(stat, (player:GetAttribute(stat) or 0) + amount)
		-- analytics: the first pour ever (a loaded save cannot reach 1 through here)
		if stat == "StatPours" and player:GetAttribute(stat) == 1 then
			Analytics.firstPour(player)
		end
	end
end

-- AreaBonus: the water capacity of every claimed stage's reward, and of the hidden springs found.
local function refreshBonus(player)
	local mine = earned[player] or {}
	local bonus = 0
	for id, entry in stageById do
		local reward = entry.stage.reward
		if mine[id] == "claimed" and reward and reward.capacity then
			bonus += reward.capacity
		end
	end
	local springReward = Config.Springs.Reward
	if springReward then
		local found = math.min(tonumber(player:GetAttribute("StatSprings")) or 0, springReward.MaxBonus or math.huge)
		bonus += math.max(found, 0) * (springReward.capacity or 0)
	end
	if player:GetAttribute("AreaBonus") ~= bonus then
		player:SetAttribute("AreaBonus", bonus)
	end
end

Areas.refreshBonus = refreshBonus -- (2027-01-01) PlayerData: the bonus must be in before the saved water is put back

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
		Analytics.areaEarned(player, id)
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
	local reward = stageById[id] and stageById[id].stage.reward
	if reward and reward.coins then
		local coins = Boosts.gold(player, reward.coins)
		Areas.bump(player, "Coins", coins)
		Analytics.earn(player, coins, "area_reward", id)
	end
	Analytics.areaClaimed(player, id)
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

-- (2026-12-06, owner: "every time I join I get all my accomplishments again, I don't want that") `quiet`: the stage was
-- reached by rebuilding a saved world on joining, not by new watering: it is marked done with no notice and no new
-- StatAreas (the save already has what the player earned).
local fullHooks = {}
local allWas = false
-- (2026-12-30) is every land of the map 100% green (the outro: ServerScriptService.Outro.OutroServer)
function Areas.allFull()
	local lands = { Config.Areas.Oasis }
	table.move(Config.Areas.List, 1, #Config.Areas.List, 2, lands)
	for _, area in lands do
		local full = false
		for _, stage in Config.Areas.stagesOf(area) do
			full = full or (stage.goal >= 100 and done[stage.id] == true)
		end
		if not full then
			return false
		end
	end
	return true
end
function Areas.onAllFull(hook) -- hook(quiet), once, when the last land is done
	table.insert(fullHooks, hook)
end

local function complete(area, stage, quiet)
	done[stage.id] = true
	workspace:SetAttribute("AreaDone_" .. stage.id, true)
	if not allWas and Areas.allFull() then
		allWas = true
		for _, hook in fullHooks do
			task.spawn(hook, quiet)
		end
	end
	if quiet then
		return
	end
	for _, player in Players:GetPlayers() do
		Areas.giveArea(player, stage.id, true)
	end
	if stage.goal >= 100 then -- (2026-12-30) fully green: fireworks over it and Soalar's banner (Features.AreaCelebration)
		events.Feedback:FireAllClients("areaFull", area.id)
		return
	end
	local name = if stage.index > 1 then `{area.name} ({stage.goal}%)` else area.name
	events.Feedback:FireAllClients("area", name, if stage.reward then stage.reward.text else nil)
end

-- (2026-12-29) Gives a world's owner every stage their world has completed and they do not have yet (no notice: the
-- journal's badge shows it). PlayerData calls it when their saved world is back.
function Areas.giveDone(player)
	for id in done do
		Areas.giveArea(player, id, true)
	end
end

-- Called by Restore after every change with how much of the area's bare ground is restored.
function Areas.progress(area, restored, land, quiet)
	local percent = if land > 0 then restored / land * 100 else 0
	workspace:SetAttribute("Area_" .. area.id, percent)
	if not area.goal or land <= 0 then
		return
	end
	for _, stage in Config.Areas.stagesOf(area) do
		if not done[stage.id] and percent >= stage.goal then
			complete(area, stage, quiet)
		end
	end
end

function Areas.start(waterEvents, claimRemote)
	events = waterEvents
	for id in stageById do
		workspace:SetAttribute("AreaDone_" .. id, false)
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
		-- springs found (now or loaded from the save) hold more water
		player:GetAttributeChangedSignal("StatSprings"):Connect(function()
			refreshBonus(player)
		end)
		refreshBonus(player)
	end
	-- everyone hears when the weather turns (it changes what water costs and coins pay: Config.Economy.Weather)
	workspace:GetAttributeChangedSignal("Weather"):Connect(function()
		local kind = Config.Economy.Weather[workspace:GetAttribute("Weather")]
		if kind and kind.text then
			events.Feedback:FireAllClients("weather", kind.text)
		end
	end)
	Players.PlayerAdded:Connect(addPlayer)
	Players.PlayerRemoving:Connect(function(player)
		task.delay(40, function() -- (2026-12-29) not before their last save is written
			earned[player] = nil
		end)
	end)
	for _, player in Players:GetPlayers() do
		addPlayer(player)
	end
	if claimRemote then
		claimRemote.OnServerEvent:Connect(function(player, kind, id)
			if kind ~= "area" or type(id) ~= "string" or #id > 40 or player:GetAttribute("DataLoaded") ~= true then
				return
			end
			local now = os.clock()
			if now - (lastClaim[player] or -math.huge) < CLAIM_COOLDOWN then
				return
			end
			lastClaim[player] = now
			local entry = stageById[id]
			if entry and Areas.claim(player, id) then
				local reward = entry.stage.reward
				events.Feedback:FireClient(player, "claimed", if reward then reward.text else entry.area.name)
			end
		end)
	end
end

return Areas
