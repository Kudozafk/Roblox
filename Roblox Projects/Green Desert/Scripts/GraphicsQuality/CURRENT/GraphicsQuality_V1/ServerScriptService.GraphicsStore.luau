-- GraphicsStore (2027-01-01): keeps a player's graphics choice between visits. DataStore Graphics_V1 by UserId; the value is one of
-- GraphicsConfig.Choices. The player attribute Graphics holds it; a screen sends a change with the remote GraphicsSave.
-- Apart from the game's own save on purpose: a setting can never get in the way of progress.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Graphics"):WaitForChild("GraphicsConfig"))
local TestMode = require(script.Parent.TestMode)

local remote = ReplicatedStorage:FindFirstChild("GraphicsSave") or Instance.new("RemoteEvent")
remote.Name = "GraphicsSave"
remote.Parent = ReplicatedStorage

local store
pcall(function()
	store = if TestMode.fresh() then TestMode.memoryStore() else DataStoreService:GetDataStore("Graphics_V1")
end)
local saved = {} -- [player] = what the store holds
local wanted = {} -- [player] = what it should hold
local SETTLE = 8 -- seconds: trying the presets one after another is one save

local function save(player)
	local value = wanted[player]
	if not store or value == nil or value == saved[player] then
		return
	end
	local ok, err = pcall(store.SetAsync, store, tostring(player.UserId), value)
	if ok then
		saved[player] = value
	else
		warn(`[GraphicsStore] save failed for {player.Name}: {err}`)
	end
end

local function join(player)
	local ok, value = pcall(function()
		return store and store:GetAsync(tostring(player.UserId))
	end)
	if not player.Parent then
		return
	end
	if ok and table.find(Config.Choices, value) then
		saved[player] = value
		if wanted[player] == nil then -- (unless they chose while it loaded)
			player:SetAttribute("Graphics", value)
		end
	elseif not ok then
		warn(`[GraphicsStore] load failed for {player.Name}: {value}`)
	end
end

remote.OnServerEvent:Connect(function(player, choice)
	if not table.find(Config.Choices, choice) or wanted[player] == choice then
		return
	end
	wanted[player] = choice
	player:SetAttribute("Graphics", choice)
	task.delay(SETTLE, function()
		if player.Parent and wanted[player] == choice then
			save(player)
		end
	end)
end)
Players.PlayerAdded:Connect(join)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end
Players.PlayerRemoving:Connect(function(player)
	save(player)
	saved[player], wanted[player] = nil, nil
end)
game:BindToClose(function()
	for _, player in Players:GetPlayers() do
		save(player)
	end
end)
