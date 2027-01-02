-- Monetization (2026-11-30): the game passes. The server (ServerScriptService.Monetization) checks who owns each pass
-- and sets the player attribute Pass_<key> = true, which every script reads (Monetization.owns). A pass whose id is 0
-- is not created yet: its feature is free for everyone if freeUntilCreated is set, otherwise locked for everyone.
-- (2026-12-30, owner) Camel, Teleport and Sprint are real passes now, all locked until bought. The Thunder Cloud is no pass: it is
-- bought one storm at a time (Shared.ThunderBottle; its old pass 2107276017 is not used any more). 2x Gold,
-- 2x Water and Luck last 15 minutes and can be bought again, so they are developer products: Monetization.Boosts.
local Monetization = {}

Monetization.Passes = {
	Camel = { id = 2108535393, price = 149, name = "Camel Rider", about = "Ride the desert camel anywhere on the map." },
	Teleport = { id = 2135278056, price = 149, name = "Teleport Pass", about = "The Scarab Teleporter: five places, one swing away." },
	Sprint = { id = 2135898265, price = 99, name = "Sprint Boost", about = "Walk and run 15% faster, forever." },
	-- (2026-12-30, owner: "make it be like infinite water") every water tool, the camel and the jetpack stay full (Water.Tools)
	AutoRefill = { id = 0, price = 249, name = "Auto Refill", about = "Your water never runs out." },
	Jetpack = { id = 0, price = 399, freeInStudio = true, name = "Water Jetpack", about = "Fly over the desert and water it from the air." },
	-- (2027-01-01, owner: "this is going to be a premium robux item") the Aqua Exo-Suit. Not created yet (id 0): only in Studio play tests. price: TBD
	ExoSuit = { id = 0, price = 1299, freeInStudio = true, name = "Aqua Exo-Suit", about = "Become the ultimate water armor: fly forever, fire the Aqua Beam and drop water bombs." },
	-- (2026-12-09, owner: "make this for a robux item for the future") The Magic Water Staff (Config.Tools MagicWaterStaff).
	-- Not created yet (id 0) and not free, so nobody has it until the pass is made on the Creator Hub and its id set here.
	-- freeInStudio (2026-12-26): while the pass does not exist, the staff can be tried in Studio play tests only.
	MagicStaff = { id = 0, price = 499, freeInStudio = true, name = "Magic Water Staff", about = "An ancient staff that awakens oases wherever its water lands." },
}

Monetization.SPRINT = 1.15 -- the Sprint Boost pass: walk speed times this (ServerScriptService.Scarabs.ScarabServer sets it)

-- Boosts: developer products, 15 minutes each. Buying one that is running adds 15 minutes. The time only runs while the
-- player is in the desert and is saved (ServerScriptService.Boosts). The player attribute Boost_<key> is when it ends
-- (server time), so every screen can count down. id 0 = the product is not created yet.
Monetization.Boosts = {
	DoubleGold = { id = 3756697101, price = 129, seconds = 900, times = 2, name = "2x Gold", about = "Everything you do earns twice the gold." },
	DoubleWater = { id = 3756697167, price = 99, seconds = 900, times = 2, name = "2x Water", about = "Every water tool holds twice as much water." },
	Luck = { id = 3756697180, price = 99, seconds = 900, times = 1.1, name = "Luck Boost", about = "10% better odds of rare artifacts when you dig." },
}
Monetization.BoostOrder = { "DoubleGold", "DoubleWater", "Luck" }

function Monetization.owns(player, key)
	local pass = Monetization.Passes[key]
	if not pass then
		return false
	end
	if player:GetAttribute("Pass_" .. key) == true then -- (only the server sets it)
		return true
	end
	if pass.id == 0 and player:GetAttribute("Pass_" .. key) == nil then -- (false: the DEV panel took it away)
		return pass.freeUntilCreated == true or (pass.freeInStudio == true and game:GetService("RunService"):IsStudio())
	end
	return false
end

-- seconds left of a boost (0 when it is not running)
function Monetization.boostLeft(player, key)
	local ends = player:GetAttribute("Boost_" .. key)
	return if type(ends) == "number" then math.max(0, ends - workspace:GetServerTimeNow()) else 0
end
-- what a boost multiplies by now: its `times` while it runs, else 1
function Monetization.times(player, key)
	return if Monetization.boostLeft(player, key) > 0 then Monetization.Boosts[key].times else 1
end

return Monetization
