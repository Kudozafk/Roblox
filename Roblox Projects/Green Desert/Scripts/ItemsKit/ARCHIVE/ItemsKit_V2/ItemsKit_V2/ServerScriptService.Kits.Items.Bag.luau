local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Kits.Items.Config)
local Shared = require(script.Parent.Shared)
local Tools = require(script.Parent.Tools)

local PREFIX = "Item_"
local FULL_GAP = 1

local Bag = {}
local gained = Instance.new("BindableEvent")
Bag.Gained = gained.Event

local known = {}
local lastFull = {}

local function weightOf(item)
	return item.weight or 1
end

local function maxOf(player)
	local limit = Config.Limit
	return (limit.slots or limit.weight) + (if limit.plus then player:GetAttribute(limit.plus) or 0 else 0)
end

local function publishMax(player)
	player:SetAttribute("InventoryMax", Config.Limit and maxOf(player))
end

local function publishUsed(player)
	local byWeight = Config.Limit and Config.Limit.weight
	local used = 0
	for id, item in Config.Items do
		local held = player:GetAttribute(PREFIX .. id)
		if held > 0 then
			used += if byWeight then held * weightOf(item) else 1
		end
	end
	player:SetAttribute("InventoryUsed", used)
end

local function set(player, id, count)
	player:SetAttribute(PREFIX .. id, count)
	publishUsed(player)
	Tools.sync(player, id, count)
end

local function onCharacter(player, character)
	character:WaitForChild("Humanoid")
	player:WaitForChild("Backpack")
	for id in Config.Items do
		Tools.sync(player, id, player:GetAttribute(PREFIX .. id))
	end
end

local function addPlayer(player)
	if known[player] then
		return
	end
	known[player] = true
	for id in Config.Items do
		player:SetAttribute(PREFIX .. id, 0)
	end
	player:SetAttribute("InventoryUsed", 0)
	publishMax(player)
	if Config.Limit and Config.Limit.plus then
		player:GetAttributeChangedSignal(Config.Limit.plus):Connect(function()
			publishMax(player)
		end)
	end
	for id, amount in Config.Start do
		Bag.give(player, id, amount, "start", nil)
	end
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end
end

local function tellFull(player, id, from)
	local now = os.clock()
	if now - (lastFull[player] or 0) < FULL_GAP then
		return
	end
	lastFull[player] = now
	Shared.Events.ItemsFull:FireClient(player, id, from)
end

function Bag.count(player, id)
	return player:GetAttribute(PREFIX .. id) or 0
end

local function replacedBy(item)
	return if type(item.replaces) == "table" then item.replaces else { item.replaces }
end

local function freedBy(player, item)
	local slots, weight = 0, 0
	for _, other in replacedBy(item) do
		local held = Bag.count(player, other)
		if held > 0 then
			slots += 1
			weight += held * weightOf(Config.Items[other])
		end
	end
	return slots, weight
end

function Bag.room(player, id)
	local item = Config.Items[id]
	local held = Bag.count(player, id)
	local free = (item.stack or math.huge) - held
	local limit = Config.Limit
	local used = player:GetAttribute("InventoryUsed") or 0
	local freedSlots, freedWeight = freedBy(player, item)
	if limit and limit.slots and held == 0 and used - freedSlots >= maxOf(player) then
		free = 0
	elseif limit and limit.weight then
		free = math.min(free, math.floor((maxOf(player) - used + freedWeight) / weightOf(item)))
	end
	return math.max(free, 0)
end

function Bag.fits(player, id, amount)
	return Tools.isTicket(Config.Items[id]) or Bag.room(player, id) >= amount
end

function Bag.give(player, id, amount, source, from)
	addPlayer(player)
	local item = Config.Items[id]
	local fit = amount
	for _, other in replacedBy(item) do
		if Bag.count(player, other) > 0 then
			set(player, other, 0)
		end
	end
	if Tools.isTicket(item) then
		Tools.giveTicket(player, item)
	else
		fit = math.min(amount, Bag.room(player, id))
		if fit < amount then
			tellFull(player, id, from)
		end
		if fit == 0 then
			return 0
		end
		set(player, id, Bag.count(player, id) + fit)
	end
	Shared.Events.ItemsGained:FireClient(player, id, fit, source, from, item.rarity)
	gained:Fire(player, id, fit, source)
	return fit
end

function Bag.take(player, id, amount)
	addPlayer(player)
	local held = Bag.count(player, id)
	if held < amount then
		return false
	end
	set(player, id, held - amount)
	return true
end

function Bag.start()
	Players.PlayerAdded:Connect(addPlayer)
	Players.PlayerRemoving:Connect(function(player)
		known[player] = nil
		lastFull[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		addPlayer(player)
	end
end

return Bag
