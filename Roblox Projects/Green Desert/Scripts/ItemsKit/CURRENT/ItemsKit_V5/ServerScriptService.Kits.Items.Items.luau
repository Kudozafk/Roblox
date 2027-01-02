local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Kits.Items.Config)
local Anchors = require(script.Parent.Anchors)
local Bag = require(script.Parent.Bag)
local Check = require(script.Parent.Check)
local Craft = require(script.Parent.Craft)
local Death = require(script.Parent.Death)
local Hands = require(script.Parent.Hands)
local Loot = require(script.Parent.Loot)
local Nodes = require(script.Parent.Nodes)
local Pickups = require(script.Parent.Pickups)
local Playtest = require(script.Parent.Playtest)
local Sell = require(script.Parent.Sell)
local Shared = require(script.Parent.Shared)
local Use = require(script.Parent.Use)
local Wear = require(script.Parent.Wear)

local EVENT_NAMES = {
	"ItemsUse", "ItemsDrop", "ItemsCraft", "ItemsSell", "ItemsWear", "ItemsHold", "ItemsShown",
	"ItemsGained", "ItemsFull", "ItemsDenied",
	"ItemsUsed", "ItemsSwung", "ItemsGathering", "ItemsNodeHit", "ItemsNodeEmptied", "ItemsOpened", "ItemsCraftStarted", "ItemsCrafted",
}

local Items = {}

Items.Events = Shared.Events
Items.Gained = Bag.Gained
Items.Used = Use.Used
Items.Crafted = Craft.Crafted
Items.Opened = Loot.Opened

local function checkId(section, id, caller)
	if not Config[section][id] then
		error(`{caller}: "{id}" is not in Config.{section}`, 3)
	end
end

function Items.give(player, id, amount, from)
	checkId("Items", id, "Items.give")
	return Bag.give(player, id, amount or 1, "give", from)
end

function Items.room(player, id, amount)
	checkId("Items", id, "Items.room")
	return Bag.fits(player, id, amount or 1)
end

function Items.take(player, id, amount)
	checkId("Items", id, "Items.take")
	return Bag.take(player, id, amount or 1)
end

function Items.has(player, id, amount)
	checkId("Items", id, "Items.has")
	return Bag.count(player, id) >= (amount or 1)
end

function Items.count(player, id)
	checkId("Items", id, "Items.count")
	return Bag.count(player, id)
end

function Items.roll(tableId)
	checkId("Loot", tableId, "Items.roll")
	return Loot.roll(tableId)
end

function Items.drop(id, amount, position)
	checkId("Items", id, "Items.drop")
	return Pickups.lay(id, amount or 1, position, nil, nil)
end

function Items.wear(player, id)
	checkId("Items", id, "Items.wear")
	assert(Config.Items[id].wear, `Items.wear: "{id}" has no wear setting`)
	if Bag.count(player, id) > 0 then
		Wear.putOn(player, id)
	end
end

function Items.takeOff(player, id)
	checkId("Items", id, "Items.takeOff")
	assert(Config.Items[id].wear, `Items.takeOff: "{id}" has no wear setting`)
	Wear.takeOff(player, id)
end

function Items.saved(player)
	local data = {}
	for id in Config.Items do
		local held = player:GetAttribute("Item_" .. id)
		if held == nil then
			return nil
		end
		data["Item_" .. id] = if held > 0 then held else nil
	end
	return data
end

function Items.restore(player, data)
	for id in Config.Items do
		local extra = Bag.count(player, id) - (data["Item_" .. id] or 0)
		if extra > 0 then
			Bag.take(player, id, extra)
		end
	end
	for id in Config.Items do
		local missing = (data["Item_" .. id] or 0) - Bag.count(player, id)
		if missing > 0 then
			Bag.give(player, id, missing, "restore", nil)
		end
	end
end

local function holdStats(stats)
	local function addPlayer(player)
		for stat in stats do
			if player:GetAttribute(stat) == nil then
				player:SetAttribute(stat, 0)
			end
		end
	end
	Players.PlayerAdded:Connect(addPlayer)
	for _, player in Players:GetPlayers() do
		addPlayer(player)
	end
end

local function claimKeys()
	local bound = {}
	if Config.DropKey then
		table.insert(bound, { key = Config.DropKey, setting = "DropKey" })
	end
	if Config.Hotbar and Config.Hotbar.bagKey then
		table.insert(bound, { key = Config.Hotbar.bagKey, setting = "Hotbar.bagKey" })
	end
	for id, item in Config.Items do
		if item.key then
			table.insert(bound, { key = item.key, setting = `Items.{id}.key` })
		end
	end
	table.sort(bound, function(a, b)
		return a.setting < b.setting
	end)
	for _, bind in bound do
		local attribute = "Key_" .. bind.key
		local held = ReplicatedStorage:GetAttribute(attribute)
		if held then
			Shared.fail(`{bind.setting} "{bind.key}" is the key of {held} too: give one of them another key`)
		end
		ReplicatedStorage:SetAttribute(attribute, "Items " .. bind.setting)
	end
end

local function makeEvents()
	local folder = ReplicatedStorage:FindFirstChild("GameEvents")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "GameEvents"
		folder.Parent = ReplicatedStorage
	end
	for _, name in EVENT_NAMES do
		local event = Instance.new("RemoteEvent")
		event.Name = name
		event.Parent = folder
		Shared.Events[name] = event
	end
	Shared.Events.ItemsUse.OnServerEvent:Connect(Use.use)
	Shared.Events.ItemsDrop.OnServerEvent:Connect(Use.drop)
	Shared.Events.ItemsCraft.OnServerEvent:Connect(Craft.request)
	Shared.Events.ItemsSell.OnServerEvent:Connect(Sell.request)
	Shared.Events.ItemsHold.OnServerEvent:Connect(Hands.hold)
	Shared.Events.ItemsShown.OnServerEvent:Connect(Playtest.shown)
end

local function giveBought(player, itemId)
	if Config.Items[itemId] then
		Pickups.giveOrLay(player, itemId, 1, "buy", nil, Shared.placeOf(player))
	end
end

function Items.start()
	local stats = Check.config()
	claimKeys()
	makeEvents()
	Shared.folder = Instance.new("Folder")
	Shared.folder.Name = "Items"
	Shared.folder.Parent = workspace
	Shared.showPlaceholders()
	local economy = Shared.kit("Economy")
	if economy then
		economy.Bought:Connect(giveBought)
	else
		holdStats(stats)
	end
	Wear.start()
	Bag.start()
	Hands.start()
	Pickups.start()
	Nodes.start()
	Loot.start()
	Craft.start()
	Sell.start()
	Death.start()
	Anchors.start()
	Playtest.start()
end

return Items
