-- HudLayoutStore (2026-12-09): keeps a touch player's moved / resized HUD (see Features.HudLayout) between visits.
-- DataStore HudLayout_V1 keyed by UserId; the value is the JSON string the client sends, checked and rebuilt here.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- (2026-12-16) Studio fresh test run (TestMode): the layout lives in memory, so a test never touches the real save
local TestMode = require(script.Parent.TestMode)
local store = if TestMode.fresh() then TestMode.memoryStore() else DataStoreService:GetDataStore("HudLayout_V1")
local remote = ReplicatedStorage:FindFirstChild("HudLayoutSave") or Instance.new("RemoteEvent")
remote.Name = "HudLayoutSave"
remote.Parent = ReplicatedStorage

local GROUPS = { Top = true, Nav = true, Coins = true, Progress = true, Water = true, Hotbar = true }
local LIMIT = 1500
local MAX_LENGTH = 600

local pending = {} -- [player] = sanitized JSON ("" = cleared)
local lastSave = {}

-- Rebuild the layout from only the numbers we allow; anything else is dropped.
local function sanitize(raw)
	if type(raw) ~= "string" or #raw > MAX_LENGTH then
		return nil
	end
	local ok, data = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if not ok or type(data) ~= "table" then
		return nil
	end
	local clean = { sz = 1, o = {} }
	local sz = tonumber(data.sz)
	if sz and sz == sz then
		clean.sz = math.clamp(sz, 0.8, 1.25)
	end
	if type(data.o) == "table" then
		for key, v in data.o do
			if GROUPS[key] and type(v) == "table" then
				local x, y = tonumber(v[1]), tonumber(v[2])
				if x and y and x == x and y == y then
					clean.o[key] = { math.clamp(math.floor(x), -LIMIT, LIMIT), math.clamp(math.floor(y), -LIMIT, LIMIT) }
				end
			end
		end
	end
	if clean.sz == 1 and next(clean.o) == nil then
		return ""
	end
	return HttpService:JSONEncode(clean)
end

local function save(player)
	local value = pending[player]
	if value == nil then
		return
	end
	pending[player] = nil
	local ok, err = pcall(function()
		if value == "" then
			store:RemoveAsync(tostring(player.UserId))
		else
			store:SetAsync(tostring(player.UserId), value)
		end
	end)
	if not ok then
		warn("[HudLayoutStore] save failed for " .. player.Name .. ": " .. tostring(err))
	end
end

local function onJoin(player)
	local ok, value = pcall(function()
		return store:GetAsync(tostring(player.UserId))
	end)
	if ok and type(value) == "string" and player.Parent then
		local clean = sanitize(value)
		if clean and clean ~= "" then
			player:SetAttribute("HudLayout", clean)
		end
	elseif not ok then
		warn("[HudLayoutStore] load failed for " .. player.Name .. ": " .. tostring(value))
	end
end

remote.OnServerEvent:Connect(function(player, raw)
	local now = os.clock()
	if lastSave[player] and now - lastSave[player] < 3 then
		return
	end
	local clean = sanitize(raw)
	if clean == nil then
		return
	end
	lastSave[player] = now
	pending[player] = clean
	player:SetAttribute("HudLayout", if clean == "" then nil else clean)
	task.spawn(save, player)
end)

Players.PlayerAdded:Connect(onJoin)
for _, player in Players:GetPlayers() do
	task.spawn(onJoin, player)
end
Players.PlayerRemoving:Connect(function(player)
	save(player)
	lastSave[player] = nil
	pending[player] = nil
end)
game:BindToClose(function()
	for _, player in Players:GetPlayers() do
		save(player)
	end
end)
