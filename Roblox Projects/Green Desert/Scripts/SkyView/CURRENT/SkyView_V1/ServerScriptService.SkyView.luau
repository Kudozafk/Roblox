-- SkyView (server, 2026-12-31): while a player looks down from the sky, the whole desert is streamed to them (the game normally
-- sends only the ground within 512 studs). Nine replication focuses over the map, taken away Linger seconds after they come
-- down. Nothing else here: the view itself is the player's own screen (Features.SkyView).
--   remote ReplicatedStorage.SkyViewEvents.Look   screen -> server: true / false
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared:WaitForChild("SkyView"):WaitForChild("SkyConfig"))

local folder = Instance.new("Folder")
folder.Name = "SkyFocus"
local points = {}
for _, x in Config.Grid.x do
	for _, z in Config.Grid.z do
		local point = Instance.new("Part")
		point.Name = "Focus"
		point.Anchored, point.CanCollide, point.CanTouch, point.CanQuery = true, false, false, false
		point.Transparency, point.Size, point.Position = 1, Vector3.one, Vector3.new(x, Config.Grid.y, z)
		point.Parent = folder
		table.insert(points, point)
	end
end
folder.Parent = workspace

local looking = {} -- [player] = a number that changes with every request
local given = {} -- [player] = true while the whole map is streamed to them
local last = setmetatable({}, { __mode = "k" })

local function give(player, on)
	if (given[player] == true) == on then
		return
	end
	given[player] = if on then true else nil
	for _, point in points do
		if on then
			player:AddReplicationFocus(point)
		else
			player:RemoveReplicationFocus(point)
		end
	end
end

local events = Instance.new("Folder")
events.Name = "SkyViewEvents"
local remote = Instance.new("RemoteEvent")
remote.Name = "Look"
remote.Parent = events
events.Parent = ReplicatedStorage
remote.OnServerEvent:Connect(function(player, on)
	if type(on) ~= "boolean" or (on and os.clock() - (last[player] or -1) < 0.2) then
		return
	end
	last[player] = os.clock()
	local mine = (looking[player] or 0) + 1
	looking[player] = mine
	if on then
		give(player, true)
	else
		task.delay(Config.Linger, function()
			if looking[player] == mine and player.Parent then
				give(player, false)
			end
		end)
	end
end)
Players.PlayerRemoving:Connect(function(player)
	looking[player], given[player] = nil, nil
end)
