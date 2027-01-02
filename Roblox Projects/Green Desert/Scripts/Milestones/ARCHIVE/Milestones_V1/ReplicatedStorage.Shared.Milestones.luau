-- Milestones (2027-01-01, owner): what everyone gets when the desert reaches 15, 25, 35, 50, 75 and 100%. Every number and word is
-- here. Who gets it and when: ServerScriptService.Milestones (once per world). The banner, burst, aura and fireworks:
-- StarterPlayerScripts.Features.MilestoneShow. The clocks beside the coins: Features.BoostHud.
-- A timed effect is the player attribute Mile_<key>: when it ends, in server time.
local Milestones = {}

Milestones.Effects = {
	Endless = {}, -- every water tool stays full (Water.Tools, like the Auto Refill pass)
	Fast = { pace = 0.5, flying = math.sqrt(2) }, -- half the wait between two shots; the jetpack pours without a pause, so it gets twice the ground
	Harvest = { times = 2 }, -- coins for restored ground
	Power = { radius = math.sqrt(3) }, -- three times the ground with every shot: the circles are 1.73 times as wide
	Bounty = { times = 2 }, -- every coin earned: ground, goals, springs, artifacts
}
-- the order of the clocks, each with its picture (HudIcons) and its word
Milestones.Order = { "Endless", "Fast", "Power", "Harvest", "Bounty" }
Milestones.Looks = { Endless = { "Splash", "Full" }, Fast = { "Lighting", "2x" }, Power = { "Leaf", "3x" }, Harvest = { "Coin", "2x" }, Bounty = { "Crown", "2x" } }

local rgb = Color3.fromRGB
-- give: the timed effects in seconds. refill: all water at once. fireworks: seconds of them. rewards: what the banner shows
-- (picture, name, and for how long; "Cloak" is the cloak's own picture, for those who get it).
Milestones.List = {
	{ at = 15, title = "15% Restored!", line = "The first green is spreading.", color = rgb(132, 236, 92), refill = true,
		rewards = { { "Drop", "Full Water Refill", "right now" } } },
	{ at = 25, title = "25% Restored!", line = "A quarter of the desert is alive again.", color = rgb(84, 214, 255), give = { Endless = 60 },
		rewards = { { "Splash", "Infinite Water", "60 seconds" } } },
	{ at = 35, title = "35% Restored!", line = "The sand is losing ground.", color = rgb(255, 226, 92), give = { Fast = 180 },
		rewards = { { "Lighting", "2x Watering Speed", "3 minutes" } } },
	{ at = 50, title = "50% Restored!", line = "Half the desert is green!", color = rgb(255, 196, 64), give = { Harvest = 300 }, fireworks = 22,
		rewards = { { "Coin", "2x Restoration Rewards", "5 minutes" } } },
	{ at = 75, title = "75% Restored!", line = "The green runs through you now.", color = rgb(104, 255, 120), give = { Power = 300 },
		rewards = { { "Upgrade", "3x Watering Power", "5 minutes" }, { "Leaf", "Green Aura", "5 minutes" } } },
	{ at = 100, title = "The Desert Is Green!", line = "You did it. Every last grain of sand is gone.", color = rgb(255, 214, 92), give = { Bounty = 600 }, fireworks = 60, cloak = true,
		rewards = { { "Crown", "2x Rewards", "10 minutes" }, { "Cloak", "Legendary Water Cloak", "yours forever" } } },
}
Milestones.Share = 0.05 -- someone else's world: the cloak is for those who restored at least this share of its land themselves

function Milestones.at(percent)
	for _, entry in Milestones.List do
		if entry.at == percent then
			return entry
		end
	end
	return nil
end

-- the last one a world this green (0 to 100) has passed, 0: none
function Milestones.passed(percent)
	local last = 0
	for _, entry in Milestones.List do
		if percent >= entry.at then
			last = entry.at
		end
	end
	return last
end

-- seconds left of a timed effect (0 when it is not running)
function Milestones.left(player, key)
	local ends = player:GetAttribute("Mile_" .. key)
	return if type(ends) == "number" then math.max(0, ends - workspace:GetServerTimeNow()) else 0
end
function Milestones.on(player, key)
	return Milestones.left(player, key) > 0
end

-- what the running effects make of a tool's wait, its circles, and the coins
function Milestones.pace(player)
	return if Milestones.on(player, "Fast") then Milestones.Effects.Fast.pace else 1
end
function Milestones.radius(player, flying)
	return (if Milestones.on(player, "Power") then Milestones.Effects.Power.radius else 1) * (if flying and Milestones.on(player, "Fast") then Milestones.Effects.Fast.flying else 1)
end
-- `ground`: coins for restored ground
function Milestones.coins(player, ground)
	if Milestones.on(player, "Bounty") then
		return Milestones.Effects.Bounty.times
	end
	return if ground and Milestones.on(player, "Harvest") then Milestones.Effects.Harvest.times else 1
end

return Milestones
