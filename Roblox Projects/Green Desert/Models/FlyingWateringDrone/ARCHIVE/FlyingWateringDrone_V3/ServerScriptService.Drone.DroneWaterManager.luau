-- DroneWaterManager: the drone's tank, and where it can refill.
-- A refill source is a part tagged DroneWaterSource (Workspace.Gameplay.DroneWaterSources) placed over open water. Only
-- tagged parts count, never "anything blue". Attributes on the part:
--   Enabled      false turns the source off
--   NeedsSpring  an area id: usable only once a player has found that hidden spring, so the drone never gives it away
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Drone.DroneConfig)
local WaterConfig = require(ReplicatedStorage.Shared.Water.Config)
local Nav = require(script.Parent.DroneNavigation)

local Water = {}
Water.__index = Water

function Water.new(max)
	max = max or Config.MaxWaterCapacity -- (2026-12-27) a bought drone's tank grows with its Tank upgrade
	return setmetatable({ max = max, amount = math.min(Config.CurrentWater, max) }, Water)
end

-- Water per second while spraying (every nozzle; more in a heatwave, like the player's tools).
function Water.rate()
	return Config.WaterConsumptionPerSecond * Config.NozzleCount * (WaterConfig.Economy.weather().water or 1)
end

function Water:spend(amount)
	self.amount = math.max(self.amount - amount, 0)
end

function Water:fill(amount)
	self.amount = math.min(self.amount + amount, self.max)
	return self.amount >= self.max
end

local function springFound(areaId)
	for _, spring in CollectionService:GetTagged(WaterConfig.Tags.Source) do
		if spring:GetAttribute("AreaId") == areaId and spring:GetAttribute("Hidden") == true then
			return spring:GetAttribute("Discovered") == true
		end
	end
	return false
end

-- The nearest usable source: { part, surface }, or nil. Usable: enabled, found if it is a hidden spring, and its water is
-- open to the sky (so the drone can come straight down to it).
function Water.nearestSource(position)
	local list = {}
	for _, part in CollectionService:GetTagged(Config.SourceTag) do
		local spring = part:GetAttribute("NeedsSpring")
		if part:IsA("BasePart") and part:IsDescendantOf(workspace) and part:GetAttribute("Enabled") ~= false and (not spring or springFound(spring)) then
			table.insert(list, { part = part, distance = ((part.Position - position) * Vector3.new(1, 0, 1)).Magnitude })
		end
	end
	table.sort(list, function(a, b)
		return a.distance < b.distance
	end)
	for _, source in list do
		if source.part:GetAttribute("Well") then -- (2026-12-27) a bought well: its water is under a roof
			source.surface = source.part.Position
			return source
		end
		local hit = Nav.surface(source.part.Position.X, source.part.Position.Z)
		if hit and hit.Material == Enum.Material.Water then
			source.surface = hit.Position
			return source
		end
	end
	return nil
end

-- Can it water one more patch? (2027-01-01) Its last patch takes whatever is left, so the tank runs dry: blue, yellow, red.
function Water:enoughFor()
	return self.amount >= Water.rate() * Config.SprayDuration * Config.LastPatchShare
end
-- the water the next patch takes: the usual amount, or all of it when what stays behind would not do for another one
function Water:patch()
	local cost = Water.rate() * Config.SprayDuration
	return if self.amount - cost < cost * Config.LastPatchShare then self.amount else cost
end

return Water
