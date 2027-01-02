-- StormSlow (2027-01-01, owner: "the sandstorm needs to affect everything even if you're riding something"): how fast a player
-- moves in the weather there is now, as a share of their normal speed. One rule for walking (World.Atmosphere), the camel
-- (CamelRide), the ridden scarab on the ground and hovering (Features.ScarabRider) and the jetpack (Features.JetpackFlight):
-- WorldConfig.Weather.Slow while a sandstorm blows, everywhere but the Ever Oasis; Desert Sand Boots take part of it away.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local AreaMap = require(Shared:WaitForChild("Water"):WaitForChild("AreaMap"))
local Gear = require(Shared:WaitForChild("Gear"):WaitForChild("GearConfig"))
local WorldConfig = require(Shared:WaitForChild("World"):WaitForChild("WorldConfig"))

local StormSlow = {}

function StormSlow.blows(position)
	return workspace:GetAttribute("Weather") == "Sandstorm" and not AreaMap.at(position.X, position.Z).alive
end

-- 1 in clear weather
function StormSlow.share(player, position)
	return if StormSlow.blows(position) then Gear.stormShare(player, WorldConfig.Weather.Slow or 0.65) else 1
end

return StormSlow
