-- Milestones (2027-01-01, owner): gives the rewards of Shared.Milestones when the desert reaches 15, 25, 35, 50, 75 and 100%.
--   Once per world  the last milestone a world has had is saved with it (PlayerData, worlds[slot].mile; the owner's attribute
--                   WorldMile). Worlds saved before this had their milestones already: nothing is given for those.
--   For whom        everyone here. They are quiet while a saved world comes back; several at once come one after another.
--   The clocks      Mile_<key> on the player. They stand still on the title screen and during a film, and are saved (seconds left),
--                   so the 10 minutes of 100% are still there after the ending and in the next world.
--   The cloak       Owns_WaterCloak: for the world's owner at 100%, and for guests who really helped (Milestones.Share). Nobody can buy
--                   it. Owners of a world finished before this get it when they come in.
-- Screens hear it on WaterEvents.Feedback: "mile", percent, and whether this player has just got the cloak ("cloak": only that).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Mile = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Milestones"))

local Server = {}
local GAP = 9 -- seconds between two milestones reached at once
local CLOAK = "Owns_WaterCloak"

-- ---------- the clocks ----------
function Server.give(player, key, seconds)
	if Mile.Effects[key] and player.Parent then
		player:SetAttribute("Mile_" .. key, workspace:GetServerTimeNow() + Mile.left(player, key) + seconds)
	end
end
function Server.stop(player)
	for key in Mile.Effects do
		player:SetAttribute("Mile_" .. key, nil)
	end
end
function Server.save(player)
	local saved = {}
	for key in Mile.Effects do
		local left = Mile.left(player, key)
		if left > 1 then
			saved[key] = math.floor(left)
		end
	end
	return saved
end
function Server.load(player, saved)
	for key in Mile.Effects do
		local left = if type(saved) == "table" then tonumber(saved[key]) or 0 else 0
		if left > 0 then
			Server.give(player, key, math.min(left, 3600))
		end
	end
end

local REST = 900 -- seconds a visit the clocks may stand still: nobody can park on the title screen to keep an effect for ever
local rested = setmetatable({}, { __mode = "k" })
local function resting(player)
	return (player:GetAttribute("Playing") ~= true or player:GetAttribute("InIntro") == true) and (rested[player] or 0) < REST
end
local function tick(passed)
	local now = workspace:GetServerTimeNow()
	for _, player in Players:GetPlayers() do
		local rest = resting(player)
		if rest then
			rested[player] = (rested[player] or 0) + passed
		end
		for key in Mile.Effects do
			local ends = player:GetAttribute("Mile_" .. key)
			if ends then
				if rest then
					player:SetAttribute("Mile_" .. key, ends + passed)
				elseif ends <= now then
					player:SetAttribute("Mile_" .. key, nil)
				end
			end
		end
	end
end

-- clear skies for the fireworks and the film: what blows now ends, nothing new starts (World.Atmosphere reads CalmUntil)
local function clearSky(entry)
	if entry.fireworks then
		workspace:SetAttribute("CalmUntil", workspace:GetServerTimeNow() + entry.fireworks + (if entry.at == 100 then 150 else 5))
		workspace:SetAttribute("WeatherSoon", nil)
		if workspace:GetAttribute("Weather") ~= "Clear" then
			workspace:SetAttribute("Weather", "Clear")
		end
	end
end

-- ---------- one milestone for one player ----------
local function reward(player, entry, cloak)
	local Tools = require(ServerScriptService.Water.Tools)
	if entry.refill then
		for _, tool in Tools.list(player) do
			tool:SetAttribute("Water", tool:GetAttribute("Capacity"))
		end
	end
	for key, seconds in entry.give or {} do
		Server.give(player, key, seconds)
	end
	ReplicatedStorage.WaterEvents.Feedback:FireClient(player, "mile", entry.at, cloak)
end

-- The DEV panel: one player sees and gets everything of a milestone. Nothing is marked or saved as reached, and the cloak is a
-- loan (attribute Test_WaterCloak) that ends with the visit.
function Server.try(player, percent)
	local entry = Mile.at(percent)
	if not entry then
		return false
	end
	if entry.cloak then
		player:SetAttribute("Test_WaterCloak", true)
	end
	clearSky(entry)
	reward(player, entry, entry.cloak)
	return true
end

-- ---------- when ----------
function Server.start(PlayerData, Restore)
	local done -- the last milestone this world has had; nil until its owner's save is in
	local nextAt = 0

	local function owners()
		local list = {}
		for _, player in Players:GetPlayers() do
			if PlayerData.isLoaded(player) and PlayerData.ownsWorld(player) then
				table.insert(list, player)
			end
		end
		return list
	end
	local function earned(player)
		return PlayerData.ownsWorld(player) or PlayerData.cellsHere(player) >= (workspace:GetAttribute("LandCells") or math.huge) * Mile.Share
	end

	local function look()
		if Restore.isRebuilding() then
			return
		end
		local mine = owners()
		for _, player in mine do
			done = math.max(done or 0, player:GetAttribute("WorldMile") or 0)
		end
		if not done or os.clock() < nextAt then
			return
		end
		local percent = workspace:GetAttribute("RestorationPercent") or 0
		for _, entry in Mile.List do
			if entry.at > done and percent >= entry.at then
				done, nextAt = entry.at, os.clock() + GAP
				clearSky(entry)
				for _, player in Players:GetPlayers() do
					local cloak = entry.cloak and PlayerData.isLoaded(player) and player:GetAttribute(CLOAK) ~= true and earned(player)
					if cloak then
						player:SetAttribute(CLOAK, true)
					end
					reward(player, entry, cloak == true)
				end
				for _, player in mine do
					player:SetAttribute("WorldMile", entry.at)
					task.spawn(PlayerData.save, player, false)
				end
				return
			end
		end
	end

	-- a world of theirs was finished before the cloak existed
	local function overdue()
		for _, player in Players:GetPlayers() do
			if player:GetAttribute("CloakDue") == true and PlayerData.isLoaded(player) and not resting(player) then
				player:SetAttribute("CloakDue", nil)
				if player:GetAttribute(CLOAK) ~= true then
					player:SetAttribute(CLOAK, true)
					ReplicatedStorage.WaterEvents.Feedback:FireClient(player, "cloak")
					task.spawn(PlayerData.save, player, false)
				end
			end
		end
	end

	task.spawn(function()
		while true do
			tick(task.wait(0.5))
			look()
			overdue()
		end
	end)
end

return Server
