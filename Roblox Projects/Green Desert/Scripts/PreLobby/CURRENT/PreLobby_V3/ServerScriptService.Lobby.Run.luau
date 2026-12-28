-- Lobby: decides the server's mode (GameMode) and starts its side of the pre-lobby.
--   Lobby servers: the oasis outpost (Workspace.Lobby) with the party springs (Parties) and the leaderboard wall (Boards);
--     the desert's spawn is switched off. The water system does not run here (Water.Run checks GameMode).
--   Desert servers: the outpost is removed; Party keeps track of the party and the way back to the lobby.
-- Remote ReplicatedStorage.LobbyEvents.Lobby carries both sides' messages.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameMode = require(ReplicatedStorage.Shared.GameMode)
local Party = require(script.Parent.Party)

local events = ReplicatedStorage:FindFirstChild("LobbyEvents") or Instance.new("Folder")
events.Name = "LobbyEvents"
events.Parent = ReplicatedStorage
local remote = events:FindFirstChild("Lobby") or Instance.new("RemoteEvent")
remote.Name = "Lobby"
remote.Parent = events

local lobby = workspace:FindFirstChild("Lobby")

if GameMode.get() == "Desert" then
	if lobby then
		-- (2026-12-27 owner) while the DevPanel is in the game the outpost is kept in ServerStorage (players never receive it)
		-- so its "Sky lobby" button can bring it back; with the DevPanel deleted it is destroyed as before.
		if game:GetService("ServerScriptService"):FindFirstChild("DevPanel") then
			for _, spawn in lobby:GetDescendants() do
				if spawn:IsA("SpawnLocation") then
					spawn.Enabled = false
				end
			end
			lobby.Parent = game:GetService("ServerStorage")
		else
			lobby:Destroy()
		end
	end
	Party.startDesert(remote)
	return
end

-- ----- lobby server -----
local Boards = require(script.Parent.Boards)
local Parties = require(script.Parent.Parties)
for _, spawn in workspace:GetDescendants() do
	if spawn:IsA("SpawnLocation") then
		spawn.Enabled = lobby ~= nil and spawn:IsDescendantOf(lobby)
	end
end
if not lobby then
	warn("[Lobby] Workspace.Lobby is missing: no springs to start from.")
	return
end
-- Real (terrain) water for the outpost's pool, poured only on lobby servers so desert servers never have it.
for _, marker in lobby:GetDescendants() do
	if marker:IsA("BasePart") and marker.Name == "TerrainWater" then
		workspace.Terrain:FillBlock(marker.CFrame, marker.Size, Enum.Material.Water)
	end
end
Parties.start(remote, lobby:WaitForChild("Springs"))
Boards.start(lobby:WaitForChild("Boards"))

-- Each player's coins, slots and board values for their screen.
local function welcome(player)
	local profile = Parties.profile(player, true)
	if player.Parent then
		remote:FireClient(player, "profile", { coins = profile.coins, stats = profile.stats, read = profile.read })
	end
end
Players.PlayerAdded:Connect(welcome)
for _, player in Players:GetPlayers() do
	task.spawn(welcome, player)
end
