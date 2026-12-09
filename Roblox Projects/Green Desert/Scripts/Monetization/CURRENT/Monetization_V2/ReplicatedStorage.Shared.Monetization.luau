-- Monetization (2026-11-30): the game passes. The server (ServerScriptService.Monetization) checks who owns each pass
-- and sets the player attribute Pass_<key> = true, which every script reads (Monetization.owns). A pass whose id is 0
-- is not created yet: its feature is free for everyone if freeUntilCreated is set, otherwise locked for everyone.
local Monetization = {}

Monetization.Passes = {
	Camel = { id = 0, price = 149, name = "Camel Rider", about = "Ride the desert camel anywhere on the map.", freeUntilCreated = true },
	DoubleWater = { id = 0, price = 199, name = "2x Water Capacity", about = "Every water tool holds twice as much water." },
	ThunderCloud = { id = 0, price = 99, name = "Thunder Cloud", about = "A thunderstorm with lightning follows you around." },
	-- (2026-12-09, owner: "make this for a robux item for the future") The Magic Water Staff (Config.Tools MagicWaterStaff).
	-- Not created yet (id 0) and not free, so nobody has it until the pass is made on the Creator Hub and its id set here;
	-- it is not in the Shop's pass list yet either (GameUI). Price TBD.
	MagicStaff = { id = 0, price = 499, name = "Magic Water Staff", about = "An ancient staff that awakens oases wherever its water lands." },
}

function Monetization.owns(player, key)
	local pass = Monetization.Passes[key]
	if not pass then
		return false
	end
	if pass.id == 0 then
		return pass.freeUntilCreated == true -- not created yet: the camel stays free, the others stay locked
	end
	return player:GetAttribute("Pass_" .. key) == true
end

return Monetization
