local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Kits.Items.Config)
local Bag = require(script.Parent.Bag)
local Pickups = require(script.Parent.Pickups)
local Shared = require(script.Parent.Shared)

local STATION_REACH = 14
local PROGRESS_STEP = 0.1

local Craft = {}
local crafted = Instance.new("BindableEvent")
Craft.Crafted = crafted.Event

local stations = {}

local function deny(player, recipeId, reason, station)
	Shared.Events.ItemsDenied:FireClient(player, recipeId, reason, station)
end

local function lacksInputs(player, recipe)
	for id, amount in recipe.inputs do
		if Bag.count(player, id) < amount then
			return true
		end
	end
	return false
end

local function takeInputs(player, recipe)
	for id, amount in recipe.inputs do
		Bag.take(player, id, amount)
	end
end

local function giveResult(player, recipe, station)
	Pickups.giveOrLay(player, recipe.gives, recipe.amount or 1, "craft", station, Shared.placeOf(player))
end

local function done(player, recipeId, station)
	Shared.Events.ItemsCrafted:FireAllClients(player, recipeId, station)
	crafted:Fire(player, recipeId)
end

local function makeAnywhere(player, recipeId, recipe)
	if player:GetAttribute("Crafting") then
		deny(player, recipeId, "busy", nil)
		return
	end
	if lacksInputs(player, recipe) then
		deny(player, recipeId, "missing", nil)
		return
	end
	takeInputs(player, recipe)
	local seconds = recipe.time or 0
	if seconds == 0 then
		giveResult(player, recipe, nil)
		done(player, recipeId, nil)
		return
	end
	player:SetAttribute("Crafting", recipeId)
	Shared.Events.ItemsCraftStarted:FireAllClients(player, recipeId, seconds, nil)
	task.delay(seconds, function()
		if not player.Parent then
			return
		end
		player:SetAttribute("Crafting", nil)
		giveResult(player, recipe, nil)
		done(player, recipeId, nil)
	end)
end

local function setIdle(record)
	local station = record.station
	station:SetAttribute("Busy", false)
	station:SetAttribute("Ready", false)
	station:SetAttribute("Progress", 0)
	station:SetAttribute("Recipe", nil)
	station:SetAttribute("Maker", nil)
	record.prompt.ActionText = "Make"
end

local function work(player, record, recipeId, seconds)
	local station = record.station
	local started = os.clock()
	while os.clock() - started < seconds do
		station:SetAttribute("Progress", (os.clock() - started) / seconds)
		task.wait(PROGRESS_STEP)
	end
	station:SetAttribute("Progress", 1)
	station:SetAttribute("Busy", false)
	station:SetAttribute("Ready", true)
	record.prompt.ActionText = "Take"
	record.prompt.Enabled = true
	done(player, recipeId, station)
end

local function makeAt(player, record, recipeId)
	local station = record.station
	local recipe = Config.Recipes[recipeId]
	if station:GetAttribute("Busy") or station:GetAttribute("Ready") then
		deny(player, recipeId, "busy", station)
		return
	end
	if lacksInputs(player, recipe) then
		deny(player, recipeId, "missing", station)
		return
	end
	takeInputs(player, recipe)
	local seconds = recipe.time or 0
	if seconds == 0 then
		giveResult(player, recipe, station)
		done(player, recipeId, station)
		return
	end
	station:SetAttribute("Busy", true)
	station:SetAttribute("Recipe", recipeId)
	station:SetAttribute("Maker", player.Name)
	record.prompt.Enabled = false
	Shared.Events.ItemsCraftStarted:FireAllClients(player, recipeId, seconds, station)
	task.spawn(work, player, record, recipeId, seconds)
end

local function onPrompt(player, record)
	local station = record.station
	if not Shared.bodyOf(player) then
		return
	end
	if station:GetAttribute("Ready") then
		local recipe = Config.Recipes[station:GetAttribute("Recipe")]
		setIdle(record)
		giveResult(player, recipe, station)
		return
	end
	for _, recipeId in record.makes do
		if not lacksInputs(player, Config.Recipes[recipeId]) then
			makeAt(player, record, recipeId)
			return
		end
	end
	deny(player, record.makes[1], "missing", station)
end

local function isNear(player, station)
	local _, root = Shared.bodyOf(player)
	return root ~= nil and (root.Position - station:GetPivot().Position).Magnitude <= STATION_REACH
end

function Craft.request(player, recipeId, station)
	local recipe = type(recipeId) == "string" and Config.Recipes[recipeId]
	if not recipe then
		deny(player, recipeId, "unknown", nil)
		return
	end
	if not Shared.bodyOf(player) then
		return
	end
	if station == nil then
		if recipe.station then
			deny(player, recipeId, "station", nil)
			return
		end
		makeAnywhere(player, recipeId, recipe)
		return
	end
	local record = typeof(station) == "Instance" and stations[station]
	if not record or not table.find(record.makes, recipeId) or not isNear(player, station) then
		deny(player, recipeId, "station", nil)
		return
	end
	makeAt(player, record, recipeId)
end

local function adopt(station)
	local makes = {}
	for recipeId in string.gmatch(Shared.attributeOf(station, "Station", "Makes", "string"), "[^,%s]+") do
		if not Config.Recipes[recipeId] then
			error(`Items: {station:GetFullName()} makes "{recipeId}", which is not in Config.Recipes`, 0)
		end
		table.insert(makes, recipeId)
	end
	if #makes == 0 then
		error(`Items: {station:GetFullName()} has an empty attribute "Makes": name a recipe of Config.Recipes`, 0)
	end
	local record = { station = station, makes = makes, prompt = nil }
	local object = if #makes == 1 then Config.Recipes[makes[1]].gives else station.Name
	record.prompt = Shared.addPrompt(station, "Make", object, function(player)
		onPrompt(player, record)
	end)
	stations[station] = record
	setIdle(record)
end

function Craft.start()
	Shared.watch("Station", adopt)
end

return Craft
