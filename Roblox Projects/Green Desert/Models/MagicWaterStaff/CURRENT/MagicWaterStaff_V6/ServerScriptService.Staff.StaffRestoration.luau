-- StaffRestoration: what an orb of the Verdant Oasis Seal does to the desert where it lands. The green spreads outward in
-- StaffConfig.Spell.waveSteps steps; each step goes through Restore, the game's one way of turning ground green, so it is
-- saved, counted, paid and permanent like any other water. Bushes and trees in the patch are watered once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local StaffConfig = require(ReplicatedStorage.Shared.Staff.StaffConfig)
local Growth = require(ServerScriptService.Water.Growth)
local Restore = require(ServerScriptService.Water.Restore)
local S = StaffConfig.Spell

local StaffRestoration = {}

-- done(cells) runs once, after the last step
function StaffRestoration.bloom(player, position, radius, amount, done)
	Growth.waterArea(position, radius, amount)
	local cells = 0
	local steps = math.max(S.waveSteps, 1)
	for step = 1, steps do
		if step > 1 then
			task.wait(S.waveSeconds / steps)
		end
		if not player.Parent then
			return
		end
		cells += Restore.water(position, radius * math.sqrt(step / steps), player)
	end
	done(cells)
end

return StaffRestoration
