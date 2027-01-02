-- Boosts (2026-12-30, owner): the 15 minute boosts, 2x Gold, 2x Water and Luck (numbers in Shared.Monetization.Boosts).
--   Boosts.give(player, key)        adds its time (ThunderBottles.ProcessReceipt after a purchase; the DEV panel in tests)
--   Boosts.save / load              Water.PlayerData keeps the seconds that were left, so time never runs while away
-- What they do: gold in Boosts.gold and Scarabs.ScarabData.coins, water in Water.ToolStats.capacity, luck in
-- Artifacts.ArtifactServer. This only keeps the clock.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Monetization = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Monetization"))

local Boosts = {}

local function changed(player, key)
	if key == "DoubleWater" then -- the tanks grow or shrink (looked up here: Tools needs nothing from this module)
		local ok, Tools = pcall(require, ServerScriptService.Water.Tools)
		if ok then
			Tools.refreshCapacity(player)
		end
	end
end

function Boosts.give(player, key, seconds)
	local def = Monetization.Boosts[key]
	if not def or not player.Parent then
		return false
	end
	local left = Monetization.boostLeft(player, key)
	player:SetAttribute("Boost_" .. key, workspace:GetServerTimeNow() + left + (seconds or def.seconds))
	changed(player, key)
	return true
end

function Boosts.stop(player, key)
	if player:GetAttribute("Boost_" .. key) ~= nil then
		player:SetAttribute("Boost_" .. key, nil)
		changed(player, key)
	end
end

-- the boost a developer product gives, or nil
function Boosts.keyOf(productId)
	for key, def in Monetization.Boosts do
		if def.id ~= 0 and def.id == productId then
			return key
		end
	end
	return nil
end

-- gold paid outside the usual pours and sales (journal rewards, goals, springs): doubled while 2x Gold runs
function Boosts.gold(player, amount)
	return amount * Monetization.times(player, "DoubleGold") * require(ReplicatedStorage.Shared:WaitForChild("Milestones")).coins(player) -- (2027-01-01) and 2x rewards at 100%
end

function Boosts.save(player)
	local saved = {}
	for key in Monetization.Boosts do
		local left = Monetization.boostLeft(player, key)
		if left > 1 then
			saved[key] = math.floor(left)
		end
	end
	return saved
end
function Boosts.load(player, saved)
	for key in Monetization.Boosts do
		local left = type(saved) == "table" and tonumber(saved[key]) or 0
		if left > 0 then
			Boosts.give(player, key, math.min(left, 86400))
		end
	end
end

-- a boost that has run out: its attribute goes, the tanks shrink again, the player is told
-- (2027-01-01) the time stands still on the title screen and during a film, as it does for the milestone gifts (at most
-- REST seconds a visit, so nobody can park there for ever)
local REST = 900
local rested = setmetatable({}, { __mode = "k" })
local function resting(player)
	return (player:GetAttribute("Playing") ~= true or player:GetAttribute("InIntro") == true) and (rested[player] or 0) < REST
end
local started = false
function Boosts.start(tell)
	if started then
		return
	end
	started = true
	task.spawn(function()
		while true do
			local passed = task.wait(1)
			for _, player in Players:GetPlayers() do
				local rest = resting(player)
				if rest then
					rested[player] = (rested[player] or 0) + passed
				end
				for key, def in Monetization.Boosts do
					local ends = player:GetAttribute("Boost_" .. key)
					if rest then
						if type(ends) == "number" then
							player:SetAttribute("Boost_" .. key, ends + passed)
						end
					elseif player:GetAttribute("Boost_" .. key) ~= nil and Monetization.boostLeft(player, key) <= 0 then
						Boosts.stop(player, key)
						tell(player, key, `{def.name} has run out.`)
					end
				end
			end
		end
	end)
end

return Boosts
