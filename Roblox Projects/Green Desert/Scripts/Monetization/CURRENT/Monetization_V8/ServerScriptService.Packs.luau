-- Packs (2027-01-02, owner): the Starter Pack, the Water Refill and the two bundles (what is in them: Shared.Monetization.Packs).
--   Packs.refusal(player, key)   why this player should not buy it now (words for the screen), or nil. Asked before Roblox's prompt opens,
--                                so nobody pays for something they have or cannot use
--   Packs.give(player, key, bottle)   hands everything over after a purchase (ThunderBottles.ProcessReceipt, once per receipt);
--                                `bottle` gives one Thunder Cloud. Returns the words for the screen
--   Packs.save / load            Water.PlayerData keeps which ones are theirs. A pack with passes sets Pass_<key> at every join, so every
--                                script sees them like bought passes (Shared.Monetization.owns)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Monetization = require(Shared:WaitForChild("Monetization"))
local TutorialSteps = require(Shared:WaitForChild("TutorialConfig")).Steps
local Boosts = require(ServerScriptService:WaitForChild("Boosts"))

local Packs = {}

-- the pack a developer product is, or nil
function Packs.keyOf(productId)
	for key, pack in Monetization.Packs do
		if pack.id ~= 0 and pack.id == productId then
			return key
		end
	end
	return nil
end

local function tools() -- (looked up when needed: Tools needs nothing from this module)
	return require(ServerScriptService.Water.Tools)
end

local function setPasses(player, pack)
	for _, pass in pack.passes or {} do
		player:SetAttribute("Pass_" .. pass, true)
	end
end

function Packs.refusal(player, key)
	local pack = Monetization.Packs[key]
	if not pack or pack.id == 0 then
		return "That is not for sale right now."
	end
	if player:GetAttribute("DataLoaded") ~= true then
		return "Your save is still loading. Try again in a moment!"
	end
	if pack.once and player:GetAttribute("Pack_" .. key) == true then
		return `You already have the {pack.name}!`
	end
	if pack.passes then
		local missing = Monetization.packWorth(key, player)
		if missing == 0 then
			return `You already own everything in the {pack.name}!`
		elseif missing <= pack.price then
			return `You own most of this! Buying the rest on its own is cheaper: {missing} Robux.`
		end
	end
	if pack.refill then
		if Monetization.owns(player, "AutoRefill") then
			return "You have Infinite Water. Your tools are always full!"
		end
		local step = TutorialSteps[player:GetAttribute("TutStep") or 0]
		if step and step.id == "refill" then
			return "Try the free water first: walk up to the oasis!"
		end
		local empty = false
		for _, tool in tools().list(player) do
			empty = empty or (tool:GetAttribute("Water") or 0) < (tool:GetAttribute("Capacity") or 0)
		end
		if not empty then
			return "All your tools are full already!"
		end
	end
	return nil
end

function Packs.give(player, key, bottle)
	local pack = Monetization.Packs[key]
	if pack.once or pack.passes then
		player:SetAttribute("Pack_" .. key, true)
	end
	setPasses(player, pack)
	for boost, count in pack.boosts or {} do
		Boosts.give(player, boost, Monetization.Boosts[boost].seconds * count)
	end
	for _ = 1, pack.bottles or 0 do
		bottle(player)
	end
	if pack.refill then
		for _, tool in tools().list(player) do
			tool:SetAttribute("Water", tool:GetAttribute("Capacity"))
		end
		return "Every tool is full of water!"
	elseif pack.passes then
		return `The {pack.name} is yours forever. Have fun!`
	end
	return `The {pack.name} is yours. Your boosts are running!`
end

function Packs.save(player)
	local saved = {}
	for key in Monetization.Packs do
		if player:GetAttribute("Pack_" .. key) == true then
			saved[key] = true
		end
	end
	return saved
end

function Packs.load(player, saved)
	for key, pack in Monetization.Packs do
		if type(saved) == "table" and saved[key] == true then
			player:SetAttribute("Pack_" .. key, true)
			setPasses(player, pack)
		end
	end
end

return Packs
