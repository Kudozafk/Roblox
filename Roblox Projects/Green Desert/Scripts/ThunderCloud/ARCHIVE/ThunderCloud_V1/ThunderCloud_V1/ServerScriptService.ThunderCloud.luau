-- ThunderCloud (2026-12-05): the Thunder Cloud game pass. Every Config.INTERVAL seconds each owner gets a storm over
-- their head that every nearby player sees, and one plays right after they buy it. Only the server decides who owns
-- it (Monetization.owns reads the Pass_ThunderCloud attribute that ServerScriptService.Monetization sets), and the
-- remote only goes server -> clients, so nobody can ask for a storm they didn't buy.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Monetization = require(ReplicatedStorage.Shared.Monetization)
local Config = require(ReplicatedStorage.Shared.ThunderCloud)

local events = ReplicatedStorage:WaitForChild("GameEvents", 10)
if not events then
	events = Instance.new("Folder")
	events.Name = "GameEvents"
	events.Parent = ReplicatedStorage
end
local remote = events:FindFirstChild("ThunderCloud") or Instance.new("RemoteEvent")
remote.Name = "ThunderCloud"
remote.Parent = events

local preview = Config.PREVIEW_IN_STUDIO and RunService:IsStudio()
local STORM_SECONDS = Config.FADE_IN + Config.LENGTH + Config.FADE_OUT
local lastStorm = {}

local function owns(player)
	return preview or Monetization.owns(player, "ThunderCloud")
end

local function storm(player)
	if player.Parent ~= Players or not owns(player) then
		return
	end
	local now = os.clock()
	if now - (lastStorm[player] or -math.huge) < STORM_SECONDS + 1 then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	lastStorm[player] = now
	remote:FireAllClients(player)
end

local function watch(player)
	-- right after a purchase, a storm so they see what they bought
	player:GetAttributeChangedSignal("Pass_ThunderCloud"):Connect(function()
		if player:GetAttribute("Pass_ThunderCloud") == true then
			task.delay(1, storm, player)
		end
	end)
end
Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do
	watch(player)
end
Players.PlayerRemoving:Connect(function(player)
	lastStorm[player] = nil
end)

task.spawn(function()
	while true do
		task.wait(Config.INTERVAL)
		for _, player in Players:GetPlayers() do
			if owns(player) then
				-- spread owners out so storms don't all start on the same frame
				task.delay(math.random() * 4, storm, player)
			end
		end
	end
end)
