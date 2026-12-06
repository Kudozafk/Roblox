local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Kits.Items.Config)
local Shared = require(script.Parent.Shared)
local Use = require(script.Parent.Use)

local BODY = { "WalkSpeed", "JumpPower", "JumpHeight", "MaxHealth" }
local SETTINGS = { slot = true, adds = true, defence = true }
local PREFIX = "Worn_"

local Wear = {}
local economyNames = {}

local function need(condition, message)
	if not condition then
		Shared.fail(message)
	end
end

function Wear.check(what, item)
	local wear = item.wear
	need(type(wear) == "table", `{what}.wear must be a table`)
	need(not item.tool, `{what}.wear and tool do not go together: a worn item is not held`)
	for name in wear do
		need(SETTINGS[name], `{what}.wear.{name} is not a setting of the kit (slot, adds, defence)`)
	end
	need(type(wear.slot) == "string" and string.match(wear.slot, "^%w+$"), `{what}.wear.slot must be a word: the place it is worn ("Body", "Head")`)
	local defence = wear.defence
	need(defence == nil or (type(defence) == "number" and defence >= 0 and defence <= 1), `{what}.wear.defence must be a number from 0 to 1: the share of each hit it takes away`)
	local _, economy = Shared.kit("Economy")
	for name, amount in wear.adds or {} do
		need(type(amount) == "number", `{what}.wear.adds.{name} must be a number`)
		if economy then
			need(table.find(BODY, name) or name == "Size" or economy.Stats[name], `{what}.wear.adds.{name} is neither in the Economy kit's Stats nor one of {table.concat(BODY, ", ")}, Size`)
		else
			need(table.find(BODY, name), `{what}.wear.adds.{name} needs the Economy kit: without it worn gear adds only to {table.concat(BODY, ", ")}`)
		end
	end
end

local function wornIn(player, slot)
	return player:GetAttribute(PREFIX .. slot)
end

local function sumOf(player, name)
	local total = 0
	for id, item in Config.Items do
		if item.wear and wornIn(player, item.wear.slot) == id then
			total += (item.wear.adds or {})[name] or 0
		end
	end
	return total
end

local function apply(player, id, on)
	local wear = Config.Items[id].wear
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local adds = {}
	for name, amount in wear.adds or {} do
		if not economyNames[name] then
			adds[name] = amount
		end
	end
	Use.hold(humanoid, adds, on)
	if wear.defence then
		humanoid:SetAttribute("DamageTaken_" .. id, if on then 1 - wear.defence else nil)
	end
end

local function refresh(player)
	local economy = Shared.kit("Economy")
	if economy and next(economyNames) and economy.saved(player) ~= nil then
		economy.refresh(player)
	end
end

function Wear.putOn(player, id)
	local slot = Config.Items[id].wear.slot
	local before = wornIn(player, slot)
	if before == id then
		return
	end
	if before then
		apply(player, before, false)
	end
	player:SetAttribute(PREFIX .. slot, id)
	apply(player, id, true)
	refresh(player)
end

function Wear.takeOff(player, id)
	local slot = Config.Items[id].wear.slot
	if wornIn(player, slot) ~= id then
		return
	end
	apply(player, id, false)
	player:SetAttribute(PREFIX .. slot, nil)
	refresh(player)
end

function Wear.request(player, id)
	local item = type(id) == "string" and Config.Items[id]
	local denied = Shared.Events.ItemsDenied
	if not item or not item.wear then
		denied:FireClient(player, id, if item then "unwearable" else "unknown", nil)
	elseif wornIn(player, item.wear.slot) == id then
		Wear.takeOff(player, id)
	elseif (player:GetAttribute("Item_" .. id) or 0) > 0 then
		Wear.putOn(player, id)
	else
		denied:FireClient(player, id, "none", nil)
	end
end

local function follow(player, id)
	local slot = Config.Items[id].wear.slot
	local last = 0
	local function changed()
		local count = player:GetAttribute("Item_" .. id) or 0
		if count == 0 then
			Wear.takeOff(player, id)
		elseif count > last and wornIn(player, slot) == nil then
			Wear.putOn(player, id)
		end
		last = count
	end
	player:GetAttributeChangedSignal("Item_" .. id):Connect(changed)
	changed()
end

local function dress(player, character)
	local humanoid = character:WaitForChild("Humanoid")
	for id, item in Config.Items do
		if item.wear and wornIn(player, item.wear.slot) == id then
			apply(player, id, true)
		end
	end
	humanoid.Health = humanoid.MaxHealth
end

local function addPlayer(player)
	for id, item in Config.Items do
		if item.wear then
			follow(player, id)
		end
	end
	player.CharacterAdded:Connect(function(character)
		dress(player, character)
	end)
end

function Wear.start()
	local economy = Shared.kit("Economy")
	local list = {}
	for _, item in Config.Items do
		for name in if economy and item.wear then item.wear.adds or {} else {} do
			if not economyNames[name] then
				economyNames[name] = true
				table.insert(list, name)
			end
		end
	end
	if #list > 0 then
		economy.addBonus(list, function(player, name)
			return if economyNames[name] then sumOf(player, name) else 0
		end)
	end
	Shared.Events.ItemsWear.OnServerEvent:Connect(Wear.request)
	Players.PlayerAdded:Connect(addPlayer)
	for _, player in Players:GetPlayers() do
		addPlayer(player)
	end
end

return Wear
