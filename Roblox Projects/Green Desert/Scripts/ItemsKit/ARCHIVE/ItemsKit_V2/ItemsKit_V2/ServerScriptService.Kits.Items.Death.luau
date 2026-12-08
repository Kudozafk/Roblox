local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Kits.Items.Config)
local Bag = require(script.Parent.Bag)
local Pickups = require(script.Parent.Pickups)
local Tools = require(script.Parent.Tools)

local SPREAD = 2.5

local Death = {}
local ids = {}

local function amountOf(how, id, free)
	if how == "all" then
		return free
	elseif type(how) == "number" then
		return math.floor(free * how + 1e-6)
	end
	return if table.find(how, id) then free else 0
end

local function replaced(player, id)
	for other, item in Config.Items do
		local list = if type(item.replaces) == "table" then item.replaces else { item.replaces }
		if table.find(list, id) and Bag.count(player, other) > 0 then
			return true
		end
	end
	return false
end

local function giveStart(player)
	for id, amount in Config.Start do
		local missing = amount - Bag.count(player, id)
		if missing > 0 and not replaced(player, id) then
			Bag.give(player, id, missing, "start", nil)
		end
	end
end

local function onDied(player, root)
	local death = Config.Death
	local how = if death.drop ~= nil then death.drop else death.lose
	local where = root.Position
	local laid = 0
	for _, id in ids do
		local free = Bag.count(player, id) - (Config.Start[id] or 0)
		local amount = if free > 0 then amountOf(how, id, free) else 0
		if amount > 0 and Bag.take(player, id, amount) and death.drop ~= nil then
			laid += 1
			local angle = laid * 2.4
			Pickups.lay(id, amount, where + Vector3.new(math.cos(angle), 0, math.sin(angle)) * SPREAD, nil, nil)
		end
	end
	giveStart(player)
end

local function onCharacter(player, character)
	local humanoid = character:WaitForChild("Humanoid")
	local root = character:WaitForChild("HumanoidRootPart")
	humanoid.Died:Connect(function()
		onDied(player, root)
	end)
end

local function addPlayer(player)
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end
end

function Death.start()
	if not Config.Death then
		return
	end
	for id, item in Config.Items do
		if not Tools.isTicket(item) then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	Players.PlayerAdded:Connect(addPlayer)
	for _, player in Players:GetPlayers() do
		addPlayer(player)
	end
end

return Death
