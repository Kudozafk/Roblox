local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Kits.Items.Config)
local Bag = require(script.Parent.Bag)
local Shared = require(script.Parent.Shared)

local Sell = {}
local sellable = {}

function Sell.sell(player, id, amount, from)
	local total = 0
	for _, each in if id then { id } else sellable do
		local value = Config.Items[each].sell
		local count = math.min(amount or math.huge, Bag.count(player, each))
		if value and count > 0 and Bag.take(player, each, count) then
			total += count * value
		end
	end
	if total == 0 then
		Shared.Events.ItemsDenied:FireClient(player, id, "nothing", from)
		return
	end
	Shared.pay(player, Config.SellStat, total, from)
end

function Sell.request(player, id, amount)
	local knownItem = id == nil or (type(id) == "string" and Config.Items[id] ~= nil)
	local wholeAmount = amount == nil or (type(amount) == "number" and amount >= 1 and amount % 1 == 0)
	if not knownItem or not wholeAmount then
		Shared.Events.ItemsDenied:FireClient(player, id, if knownItem then "amount" else "unknown", nil)
		return
	end
	Sell.sell(player, id, amount, nil)
end

local function adopt(spot)
	local id = spot:GetAttribute("Item")
	if id ~= nil and not (Config.Items[id] and Config.Items[id].sell) then
		error(`Items: {spot:GetFullName()} buys Item "{id}", which is not an item in Config.Items with a sell value: take the Item attribute off (the spot then buys every item with a sell value), or name an item that has one`, 0)
	end
	if not Config.SellStat then
		error(`Items: {spot:GetFullName()} has the tag ItemSell, but Config.SellStat names no stat to pay in: set SellStat to the stat a sale pays ("Coins")`, 0)
	end
	Shared.addPrompt(spot, "Sell", id or "Items", function(player)
		Sell.sell(player, id, nil, spot)
	end)
end

function Sell.start()
	for id, item in Config.Items do
		if item.sell then
			table.insert(sellable, id)
		end
	end
	table.sort(sellable)
	Shared.watch("ItemSell", adopt)
end

return Sell
