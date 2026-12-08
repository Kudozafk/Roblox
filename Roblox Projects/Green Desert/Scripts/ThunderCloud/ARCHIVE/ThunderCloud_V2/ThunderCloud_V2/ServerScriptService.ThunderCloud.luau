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
	-- (2026-12-06) it rains: RAIN.drops spots in the square under the owner are watered every RAIN.every seconds
	task.spawn(function()
		local ok, Restore = pcall(require, game:GetService("ServerScriptService").Water.Restore)
		local ok2, Growth = pcall(require, game:GetService("ServerScriptService").Water.Growth)
		if not ok or not ok2 then
			return
		end
		local rain = Config.RAIN
		local onTerrain = RaycastParams.new()
		onTerrain.FilterType = Enum.RaycastFilterType.Include
		onTerrain.FilterDescendantsInstances = { workspace.Terrain }
		local rng = Random.new()
		task.wait(Config.FADE_IN)
		local ends = os.clock() + Config.LENGTH
		while os.clock() < ends and player.Parent == Players do
			local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if r then
				for _ = 1, rain.drops do
					local x = r.Position.X + rng:NextNumber(-rain.size / 2, rain.size / 2)
					local z = r.Position.Z + rng:NextNumber(-rain.size / 2, rain.size / 2)
					local hit = workspace:Raycast(Vector3.new(x, r.Position.Y + 60, z), Vector3.new(0, -160, 0), onTerrain)
					if hit and hit.Material ~= Enum.Material.Water then
						pcall(Growth.waterArea, hit.Position, rain.radius * 2, rain.amount)
						pcall(Restore.water, hit.Position, rain.radius, player)
					end
				end
			end
			task.wait(rain.every)
		end
	end)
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

-- (2026-12-06) each owner on their own clock: the first storm BUFFER seconds after joining, then EVERY seconds after
-- the last one ended
local nextStorm = {}
Players.PlayerAdded:Connect(function(player)
	nextStorm[player] = os.clock() + Config.BUFFER
end)
for _, player in Players:GetPlayers() do
	nextStorm[player] = os.clock() + Config.BUFFER
end
Players.PlayerRemoving:Connect(function(player)
	nextStorm[player] = nil
end)
task.spawn(function()
	local rng = Random.new()
	while true do
		task.wait(2)
		local now = os.clock()
		for _, player in Players:GetPlayers() do
			if owns(player) and now >= (nextStorm[player] or math.huge) then
				nextStorm[player] = now + STORM_SECONDS + rng:NextNumber(Config.EVERY[1], Config.EVERY[2])
				storm(player)
			end
		end
	end
end)
