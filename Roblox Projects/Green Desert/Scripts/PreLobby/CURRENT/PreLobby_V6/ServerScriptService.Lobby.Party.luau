-- Party: who a desert server was made for, and the trip back to the lobby (the desert side of the pre-lobby).
-- The lobby reserves a server and teleports a party there with TeleportData { leader, slot, size, members }. Here the
-- first arriving player's join data says the party (checked: it came from this place, the leader is a member, the slot
-- is 1 to 3). The world on this server is the leader's save slot (PlayerData). If the leader leaves, everyone else is
-- sent back to the lobby after LEADER_GONE seconds; anyone can go back with the Menu's Lobby button.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local GameMode = require(ReplicatedStorage.Shared.GameMode)

local SLOTS = 3
local MAX_SIZE = 4
local LEADER_LATE = 90 -- seconds a party waits for a leader who has not arrived
local LEADER_GONE = 10
local REQUEST_GAP = 1

local Party = {}
Party.SLOTS = SLOTS
Party.MAX_SIZE = MAX_SIZE
local info = nil
local remote = nil
local lastRequest = {}

local function valid(data)
	if type(data) ~= "table" or type(data.leader) ~= "number" or type(data.members) ~= "table" then
		return false
	end
	if type(data.slot) ~= "number" or data.slot % 1 ~= 0 or data.slot < 1 or data.slot > SLOTS then
		return false
	end
	if #data.members < 1 or #data.members > MAX_SIZE then
		return false
	end
	local hasLeader = false
	for _, id in data.members do
		if type(id) ~= "number" then
			return false
		end
		hasLeader = hasLeader or id == data.leader
	end
	return hasLeader
end

local function remember(data)
	local members = {}
	for _, id in data.members do
		members[id] = true
	end
	info = { leader = data.leader, slot = data.slot, size = #data.members, members = members }
	workspace:SetAttribute("PartyLeader", data.leader)
	workspace:SetAttribute("PartySlot", data.slot)
	workspace:SetAttribute("PartySize", info.size)
end

-- This server's party, learnt from the teleport that brought `player` (nil when there is none: Studio, or a lobby).
function Party.fromPlayer(player)
	if info or not GameMode.isPartyServer() then
		return info
	end
	local ok, join = pcall(player.GetJoinData, player)
	if ok and type(join) == "table" and join.SourcePlaceId == game.PlaceId and valid(join.TeleportData) then
		remember(join.TeleportData)
	end
	return info
end

function Party.get()
	return info
end

-- Studio tests only: pretend this server was made for a party (nil forgets it).
function Party.setForTest(data)
	if RunService:IsStudio() and (data == nil or valid(data)) then
		if data then
			remember(data)
		else
			info = nil
		end
	end
end

-- Sends players to a public server of this place (a lobby). Studio cannot teleport.
function Party.toLobby(list, why)
	if RunService:IsStudio() then
		for _, player in list do
			remote:FireClient(player, "notice", "Back to the lobby works in the published game (Studio cannot teleport).")
		end
		return false
	end
	for _, player in list do
		remote:FireClient(player, "leaving", why or "Back to the lobby...")
	end
	local ok, err = pcall(TeleportService.TeleportAsync, TeleportService, game.PlaceId, list)
	if not ok then
		warn("[Party] teleport to the lobby failed: " .. tostring(err))
		for _, player in list do
			remote:FireClient(player, "notice", "Could not reach the lobby. Try again from the Menu.")
		end
	end
	return ok
end

function Party.startDesert(lobbyRemote)
	remote = lobbyRemote
	remote.OnServerEvent:Connect(function(player, action)
		if action ~= "lobby" then
			return
		end
		local now = os.clock()
		if lastRequest[player] and now - lastRequest[player] < REQUEST_GAP then
			return
		end
		lastRequest[player] = now
		Party.toLobby({ player })
	end)
	local closing = false
	game:BindToClose(function()
		closing = true
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
		if closing or not info or player.UserId ~= info.leader then
			return
		end
		-- The leader holds the save: without them nothing here is kept, so the others go back to the lobby.
		remote:FireAllClients("leaderLeft", LEADER_GONE)
		task.delay(LEADER_GONE, function()
			local left = Players:GetPlayers()
			if #left > 0 and not Players:GetPlayerByUserId(info.leader) then -- (not when they are back already)
				Party.toLobby(left, "The leader left. Back to the lobby...")
			end
		end)
	end)
	-- (2027-01-01) and when the leader never arrives (their teleport failed): guests would play a world nobody saves
	task.spawn(function()
		while not info do
			task.wait(1)
		end
		task.wait(LEADER_LATE)
		if closing or Players:GetPlayerByUserId(info.leader) or #Players:GetPlayers() == 0 or RunService:IsStudio() then
			return
		end
		remote:FireAllClients("leaderLeft", LEADER_GONE)
		task.wait(LEADER_GONE)
		local left = Players:GetPlayers()
		if #left > 0 and not Players:GetPlayerByUserId(info.leader) then
			Party.toLobby(left, "The leader did not arrive. Back to the lobby...")
		end
	end)
	TeleportService.TeleportInitFailed:Connect(function(player, _result, message)
		if remote and player.Parent then
			remote:FireClient(player, "notice", "Teleport failed (" .. tostring(message) .. "). Try again from the Menu.")
		end
	end)
end

return Party
