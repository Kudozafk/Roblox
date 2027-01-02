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
	AutoRefill = { id = 2137036339, price = 249, name = "Infinite Water", about = "Your water never runs out." },
	Jetpack = { id = 2137016337, price = 399, freeInStudio = true, name = "Water Jetpack", about = "Fly over the desert and water it from the air." },
	-- (2027-01-01, owner: "this is going to be a premium robux item") the Aqua Exo-Suit. The pass was made on 2027-01-01.
	ExoSuit = { id = 2136573305, price = 1299, freeInStudio = true, name = "Aqua Exo-Suit", about = "Become the ultimate water armor: fly forever, fire the Aqua Beam and drop water bombs." },
	-- (2026-12-09, owner: "make this for a robux item for the future") The Magic Water Staff (Config.Tools MagicWaterStaff).
	-- The pass was made on 2027-01-01 (on the Creator Hub the refill pass is called Infinite Water).
	MagicStaff = { id = 2136799005, price = 499, freeInStudio = true, name = "Magic Water Staff", about = "An ancient staff that awakens oases wherever its water lands." },
}

Monetization.SPRINT = 1.15 -- the Sprint Boost pass: walk speed times this (ServerScriptService.Scarabs.ScarabServer sets it)

-- Boosts: developer products, 15 minutes each. Buying one that is running adds 15 minutes. The time only runs while the
-- player is in the desert and is saved (ServerScriptService.Boosts). The player attribute Boost_<key> is when it ends
-- (server time), so every screen can count down. id 0 = the product is not created yet.
Monetization.Boosts = {
	DoubleGold = { id = 3756697101, price = 49, seconds = 900, times = 2, name = "2x Gold", about = "Everything you do earns twice the gold." },
	DoubleWater = { id = 3756697167, price = 29, seconds = 900, times = 2, name = "2x Water", about = "Every water tool holds twice as much water." },
	Luck = { id = 3756697180, price = 29, seconds = 900, times = 1.1, name = "Luck Boost", about = "10% better odds of rare artifacts when you dig." },
}
-- (2027-01-02, owner) `times` as much ground with every splash of this player's water (Monetization.widen)
Monetization.Boosts.Growth = { id = 3758641125, price = 35, seconds = 900, times = 2, name = "Restoration Boost", about = "Your water restores twice as much ground." }
Monetization.BoostOrder = { "DoubleGold", "DoubleWater", "Growth", "Luck" }

-- (2027-01-02, owner) Packs: one purchase, several things (developer products too; given by ServerScriptService.Packs).
-- boosts: how many 15 minute goes of each. bottles: Thunder Clouds. passes: kept for good in this game's own save, as a real game pass
-- cannot be given away. once: one per player. A bought `once` or `passes` pack is the player attribute Pack_<key> = true.
Monetization.Packs = {
	Starter = { id = 3758641030, price = 49, name = "Gardener's Starter Pack", once = true, boosts = { DoubleGold = 1, DoubleWater = 1 }, bottles = 1 },
	Refill = { id = 3758641097, price = 15, name = "Water Refill", refill = true },
	Explorer = { id = 3758641165, price = 149, name = "Explorer Bundle", boosts = { Growth = 2, DoubleWater = 2, DoubleGold = 2 } },
	Ultimate = { id = 3758641198, price = 999, name = "Ultimate Bundle", passes = { "MagicStaff", "Jetpack", "AutoRefill", "Camel" } },
}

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

-- The Restoration Boost: the radius that turns `times` as much ground green. Ground turns green in whole cells of 4 studs (a cell counts
-- when any of it is wet: 16 + 16r + pi r^2 square studs on average), so a small splash must grow more than the square root of two.
-- `more`: patches that overlap one another need extra: a tool's pattern (Water.ToolStats.patches), or a line of water drawn across the
-- sand (STRIP: that one has to become twice as wide). Used by Water.Restore.water, which all water goes through, and by the aim rings.
Monetization.STRIP = 2
function Monetization.widen(player, radius, more)
	local times = if player then Monetization.times(player, "Growth") else 1
	if times == 1 then
		return radius
	end
	local wet = (16 + 16 * radius + math.pi * radius * radius) * times * (more or 1)
	return (math.sqrt(256 - 4 * math.pi * (16 - wet)) - 16) / (2 * math.pi)
end

-- what the things in a pack cost one by one. With a `player`: only the passes that player does not have yet.
function Monetization.packWorth(key, player)
	local pack, sum = Monetization.Packs[key], 0
	for boost, count in pack.boosts or {} do
		sum += Monetization.Boosts[boost].price * count
	end
	for _, pass in pack.passes or {} do
		if not player or not Monetization.owns(player, pass) then
			sum += Monetization.Passes[pass].price
		end
	end
	return sum + (pack.bottles or 0) * require(script.Parent:WaitForChild("ThunderBottle")).Product.price
end

return Monetization
