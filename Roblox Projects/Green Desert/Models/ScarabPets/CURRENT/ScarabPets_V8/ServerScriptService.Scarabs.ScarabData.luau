-- ScarabData: what the save keeps about a player's scarabs, and the coin bonus in whole coins (2026-12-28).
-- Water.PlayerData calls save and load; Restore, the jetpack, the drones and the Treasure Tent call coins.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared:WaitForChild("Scarabs"):WaitForChild("ScarabConfig"))
local Monetization = require(ReplicatedStorage.Shared:WaitForChild("Monetization"))
local Milestones = require(ReplicatedStorage.Shared:WaitForChild("Milestones"))
local Data = {}
local crumbs = setmetatable({}, { __mode = "k" }) -- [player] = the part of a coin the bonus left over

function Data.save(player)
	local saved = { open = {}, out = player:GetAttribute("Scarab") }
	for _, id in Config.Order do
		if player:GetAttribute("ScarabOpen_" .. id) == true then
			saved.open[id] = true
		end
	end
	saved.rest = player:GetAttribute("ScarabRest") == true or nil -- sent away by the player: it stays away after rejoining
	return saved
end

-- (before the tools' water is put back, so the bigger tanks are there for it)
function Data.load(player, saved)
	saved = if type(saved) == "table" then saved else {}
	local open = if type(saved.open) == "table" then saved.open else {}
	for _, id in Config.Order do
		if open[id] == true then
			player:SetAttribute("ScarabOpen_" .. id, true)
		end
	end
	player:SetAttribute("ScarabRest", if saved.rest == true then true else nil)
	if type(saved.out) == "string" and Config.List[saved.out] and open[saved.out] == true then
		player:SetAttribute("Scarab", saved.out)
	end
end

function Data.wipe(player) -- Studio's "rejoin" test
	player:SetAttribute("Scarab", nil)
	player:SetAttribute("ScarabRest", nil)
	for _, id in Config.Order do
		player:SetAttribute("ScarabOpen_" .. id, nil)
		player:SetAttribute("ScarabFound_" .. id, nil)
	end
end

-- `ground` (2027-01-01): coins for restored ground, doubled for a while at 50% of the desert; everything is at 100% (Shared.Milestones).
-- The coins after the scarab's bonus and 2x Gold (2026-12-30). The bonus is paid in whole coins; what is left over waits for the next time.
function Data.coins(player, amount, ground)
	local times = Config.times(player, "Coins") * Monetization.times(player, "DoubleGold") * Milestones.coins(player, ground)
	if times == 1 or amount <= 0 then
		return amount
	end
	local extra = amount * (times - 1) + (crumbs[player] or 0)
	local whole = math.floor(extra + 1e-6)
	crumbs[player] = extra - whole
	return amount + whole
end

return Data
