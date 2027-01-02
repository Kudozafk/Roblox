-- Party: who a desert server was made for, and the trip back to the lobby (the desert side of the pre-lobby).
-- The lobby reserves a server and teleports a party there with TeleportData { leader, slot, size, members }. Here the
-- first arriving player's join data says the party (checked: it came from this place, the leader is a member, the slot
-- is 1 to 3). The world on this server is the leader's save slot (PlayerData). If the leader leaves, everyone else is
-- sent back to the lobby after LEADER_GONE seconds; anyone can go back with the Menu's Lobby button.
-- (2027-01-02, owner: "fix the back to lobby button", "always load into the lobby")
--   The way back: Roblox sends a teleport to one's own place back into the SAME server unless told otherwise, so the button ended in the
--   desert again. Now every player goes alone with TeleportOptions.ForcePublicServer (or to the private server they came from),
--   then, if that fails, to a reserved server that is a lobby (GameMode.lobbyId). Each way is tried until one works (WAYS).
--   Who may be here: only somebody the lobby has just sent (Party.judge). Anybody else (reconnected, rejoined, followed a friend)
--   is sent to the lobby and their save is not loaded here (Party.refused, asked by PlayerData).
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
local TRIP_FRESH = 240 -- seconds a trip from the lobby may take; older join data is a reconnect
local WAYS = { "public", "public", "reserved", "reserved" }
local WAY_WAIT = 25 -- seconds without an answer before the next way is tried
local TRY_AGAIN = 10 -- seconds until somebody who may not stay is tried again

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
	info = { leader = data.leader, slot = data.slot, size = #data.members, members = members, vip = if type(data.vip) == "string" then data.vip else nil,
		world = if type(data.world) == "string" and #data.world > 0 and #data.world <= 60 then data.world else nil } -- (2027-01-02) the world's id (PlayerData)
	workspace:SetAttribute("PartyLeader", data.leader)
	workspace:SetAttribute("PartySlot", data.slot)
	workspace:SetAttribute("PartySize", info.size)
end

-- Was this player just sent here by the lobby? `join`: their join data. been: they were here before. Returns true or false.
function Party.judge(userId, join, been, current, now)
	if been or type(join) ~= "table" or join.SourcePlaceId ~= game.PlaceId then
		return false
	end
	local data = join.TeleportData
	if not valid(data) or not table.find(data.members, userId) then
		return false
	end
	if type(data.at) == "number" and now - data.at > TRIP_FRESH then
		return false
	end
	return current == nil or (current.leader == data.leader and current.slot == data.slot)
end

local verdicts = setmetatable({}, { __mode = "k" }) -- [player] = may be here
local been = {} -- [UserId] = true once they have come in
local function admit(player)
	if verdicts[player] == nil then
		local ok = true
		if GameMode.isPartyServer() and not RunService:IsStudio() then
			local got, join = pcall(player.GetJoinData, player)
			ok = got and Party.judge(player.UserId, join, been[player.UserId], info, os.time())
			if ok then
				been[player.UserId] = true
				if not info then
					remember(join.TeleportData)
				end
			end
		end
		verdicts[player] = ok
	end
	return verdicts[player]
end

function Party.refused(player)
	return not admit(player)
end

-- This server's party, learnt from the teleport that brought `player` (nil when there is none: Studio, or a lobby).
function Party.fromPlayer(player)
	admit(player)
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

-- The leader is here and plays (not somebody who came back and is on the way to the lobby).
local function leaderHere()
	local leader = info and Players:GetPlayerByUserId(info.leader)
	return leader ~= nil and not Party.refused(leader)
end

-- ---------- the way back to a lobby ----------
local trips = {} -- [player] = { ways, n }

-- The options for one way ("vip", "public" or "reserved"). tries: how many ways were used up, read if they end up here again.
function Party.wayOptions(way, tries, vip)
	local options = Instance.new("TeleportOptions")
	if way == "vip" then
		options.VipServerId = vip
	elseif way == "public" then
		options.ForcePublicServer = true
	else
		options.ReservedServerId = GameMode.lobbyId()
	end
	options:SetTeleportData({ lobby = true, tries = tries })
	return options
end

local function nextWay(player, trip)
	if trips[player] ~= trip then
		return
	end
	trip.n += 1
	local n, way = trip.n, trip.ways[trip.n]
	if not player.Parent then
		trips[player] = nil
		return
	end
	if not way then
		trips[player] = nil
		if Party.refused(player) then
			task.delay(TRY_AGAIN, function()
				if player.Parent then
					Party.toLobby({ player })
				end
			end)
		else
			remote:FireClient(player, "stayed", "Could not reach the lobby. Try again from the Menu.")
		end
		return
	end
	local ok, err = pcall(function()
		TeleportService:TeleportAsync(game.PlaceId, { player }, Party.wayOptions(way, n, info and info.vip))
	end)
	if not ok then
		warn(`[Party] to the lobby ({way}) failed for {player.Name}: {err}`)
	end
	task.delay(if ok then WAY_WAIT else 2, function()
		if trips[player] == trip and trip.n == n then -- still here, and no TeleportInitFailed has moved on
			nextWay(player, trip)
		end
	end)
end

-- Sends players to a lobby. Studio cannot teleport. skip: ways not to try again.
function Party.toLobby(list, why, skip)
	if RunService:IsStudio() then
		for _, player in list do
			remote:FireClient(player, "notice", "Back to the lobby works in the published game (Studio cannot teleport).")
		end
		return
	end
	for _, player in list do
		if player.Parent and not trips[player] then
			local ways = table.clone(WAYS)
			if info and info.vip then
				table.insert(ways, 1, "vip")
			end
			local trip = { ways = ways, n = math.clamp(skip or 0, 0, #ways - 1) }
			trips[player] = trip
			remote:FireClient(player, "leaving", why or "Back to the lobby...")
			task.spawn(nextWay, player, trip)
		end
	end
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
	-- somebody the lobby did not send: back to the lobby. Ending up here again uses the next way.
	local function guard(player)
		if not Party.refused(player) then
			return
		end
		local got, join = pcall(player.GetJoinData, player)
		local data = got and type(join) == "table" and join.TeleportData
		local tries = if type(data) == "table" and data.lobby == true then tonumber(data.tries) or 0 else 0
		Party.toLobby({ player }, nil, tries)
	end
	Players.PlayerAdded:Connect(guard)
	for _, player in Players:GetPlayers() do
		task.spawn(guard, player)
	end
	local closing = false
	game:BindToClose(function()
		closing = true
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
		trips[player] = nil
		if closing or not info or player.UserId ~= info.leader or Party.refused(player) then
			return
		end
		-- The leader holds the save: without them nothing here is kept, so the others go back to the lobby.
		remote:FireAllClients("leaderLeft", LEADER_GONE)
		task.delay(LEADER_GONE, function()
			local left = Players:GetPlayers()
			if #left > 0 and not leaderHere() then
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
		if closing or leaderHere() or #Players:GetPlayers() == 0 or RunService:IsStudio() then
			return
		end
		remote:FireAllClients("leaderLeft", LEADER_GONE)
		task.wait(LEADER_GONE)
		local left = Players:GetPlayers()
		if #left > 0 and not leaderHere() then
			Party.toLobby(left, "The leader did not arrive. Back to the lobby...")
		end
	end)
	TeleportService.TeleportInitFailed:Connect(function(player, result, message)
		local trip = trips[player]
		if not trip or result == Enum.TeleportResult.IsTeleporting then
			return
		end
		warn(`[Party] trip to the lobby failed for {player.Name}: {result.Name} {message}`)
		local n = trip.n
		task.wait(2)
		if trips[player] == trip and trip.n == n then
			nextWay(player, trip)
		end
	end)
end

return Party
