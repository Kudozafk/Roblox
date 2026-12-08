local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Kits.Items.Config)
local Bag = require(script.Parent.Bag)
local Pickups = require(script.Parent.Pickups)
local Shared = require(script.Parent.Shared)
local Analytics = require(script.Parent.Parent.Parent.Analytics)

local Loot = {}
local opened = Instance.new("BindableEvent")
Loot.Opened = opened.Event

local random = Random.new()
local named = {}

local function amountOf(entry)
	local amount = entry.amount or 1
	return if type(amount) == "table" then random:NextInteger(amount[1], amount[2]) else amount
end

local function pick(list)
	local total = 0
	for _, entry in list do
		total += entry.weight or 1
	end
	local at = random:NextNumber(0, total)
	for _, entry in list do
		at -= entry.weight or 1
		if at <= 0 then
			return entry
		end
	end
	return list[#list]
end

function Loot.roll(tableId)
	local settings = Config.Loot[tableId]
	local got, lineOf = {}, {}
	for _ = 1, settings.rolls or 1 do
		local entry = pick(settings.list)
		if entry.item then
			local line = lineOf[entry.item]
			if not line then
				line = { item = entry.item, amount = 0, rarity = Config.Items[entry.item].rarity }
				lineOf[entry.item] = line
				table.insert(got, line)
			end
			line.amount += amountOf(entry)
		end
	end
	return got
end

local function refusalFor(player, container, settings)
	if not Shared.mayUse(player, container) then
		return "private"
	end
	if settings.once == "all" and container:GetAttribute("Opened") then
		return "opened"
	end
	if settings.once == "player" and player:GetAttribute("Opened_" .. container.Name) then
		return "opened"
	end
	if settings.key and Bag.count(player, settings.key) < 1 then
		return "key"
	end
	return nil
end

local function setOpened(player, container, settings, prompt, isOpened)
	if settings.once == "all" then
		container:SetAttribute("Opened", isOpened)
		prompt.Enabled = not isOpened
	elseif settings.once == "player" and player.Parent then
		player:SetAttribute("Opened_" .. container.Name, isOpened)
	end
	if isOpened and settings.once and settings.respawn then
		task.delay(settings.respawn, setOpened, player, container, settings, prompt, false)
	end
end

local function open(player, container, tableId, settings, prompt)
	local _, root = Shared.bodyOf(player)
	if not root then
		return
	end
	local reason = refusalFor(player, container, settings)
	if not reason and settings.price and not Shared.tryCharge(player, settings.price) then
		reason = "price"
	end
	if reason then
		Shared.Events.ItemsDenied:FireClient(player, tableId, reason, container)
		return
	end
	if settings.price and settings.price.stat == "Coins" then
		Analytics.spend(player, settings.price.amount, "loot_container", tableId)
	end
	if settings.key then
		Bag.take(player, settings.key, 1)
	end
	local got = Loot.roll(tableId)
	for _, line in got do
		Pickups.giveOrLay(player, line.item, line.amount, "loot", container, root.Position)
	end
	setOpened(player, container, settings, prompt, true)
	Shared.Events.ItemsOpened:FireAllClients(player, container, got)
	opened:Fire(player, tableId, container)
end

local function adopt(container)
	local tableId = Shared.attributeOf(container, "Loot", "Table", "string")
	local settings = Config.Loot[tableId]
	if not settings then
		error(`Items: {container:GetFullName()} has Table "{tableId}", which is not in Config.Loot`, 0)
	end
	if settings.once == "all" then
		container:SetAttribute("Opened", false)
	end
	if settings.once == "player" then
		local other = named[container.Name]
		if other and other ~= container and other:IsDescendantOf(workspace) then
			error(`Items: two containers that open once for each player are named "{container.Name}" ({container:GetFullName()}): give each its own Name, or set once = "all" in Loot.{tableId}`, 0)
		end
		named[container.Name] = container
	end
	local prompt
	prompt = Shared.addPrompt(container, "Open", tableId, function(player)
		open(player, container, tableId, settings, prompt)
	end)
end

function Loot.start()
	Shared.watch("Loot", adopt)
end

return Loot
