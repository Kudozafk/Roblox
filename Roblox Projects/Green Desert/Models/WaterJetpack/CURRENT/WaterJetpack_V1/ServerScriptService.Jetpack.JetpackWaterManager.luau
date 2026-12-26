-- JetpackWaterManager: the water in one worn jetpack. The server alone changes it. The tool's Water attribute (whole
-- numbers, what the game's water card and the save read) follows the exact amount kept here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Jetpack.JetpackConfig)
local WaterConfig = require(ReplicatedStorage.Shared.Water.Config)
local Refill = require(ReplicatedStorage.Shared.Water.Refill)

local Water = {}
Water.__index = Water

function Water.new(tool)
	local self = setmetatable({ tool = tool, amount = tool:GetAttribute("Water") or 0, filling = false, checked = 0 }, Water)
	self.shown = self.amount
	return self
end

function Water:capacity()
	return self.tool:GetAttribute("Capacity") or Config.MaxWaterCapacity
end

-- the amount now; a change made elsewhere (a loaded save, a refill bought or given) is taken over
function Water:now()
	local held = self.tool:GetAttribute("Water") or 0
	if held ~= self.shown then
		self.amount, self.shown = held, held
	end
	return self.amount
end

function Water:set(amount)
	self.amount = math.clamp(amount, 0, self:capacity())
	local whole = math.max(math.ceil(self.amount - 1e-6), 0)
	if whole ~= self.shown then
		self.shown = whole
		self.tool:SetAttribute("Water", whole)
	end
end

-- Water used in `dt` seconds of flight (more when boosting, and in a heatwave like every tool). Returns what was used.
function Water:spend(dt, boosting)
	local rate = Config.WaterConsumptionPerSecond * (if boosting then Config.BoostWaterMultiplier else 1) * (WaterConfig.Economy.weather().water or 1)
	local before = self:now()
	self:set(before - rate * dt)
	return before - self.amount
end

-- The water's surface nearest to `feet` (for the refill stream), or nil.
local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Include
rays.FilterDescendantsInstances = { workspace.Terrain }
rays.IgnoreWater = false
local function surfaceNear(feet)
	for _, reach in { 0, 3, 6, 9, 12 } do
		for step = 0, if reach == 0 then 0 else 11 do
			local a = step / 12 * math.pi * 2
			local hit = workspace:Raycast(feet + Vector3.new(math.cos(a) * reach, 8, math.sin(a) * reach), Vector3.new(0, -30, 0), rays)
			if hit and hit.Material == Enum.Material.Water then
				return hit.Position
			end
		end
	end
	return nil
end

local function atWater(character, feet)
	return (Refill.near(feet, Config.RefillInteractionDistance, { character }))
end

-- Starts filling at a water source. Returns whether it did.
function Water:startFill(character, feet)
	if self.filling or self:now() >= self:capacity() or not atWater(character, feet) then
		return false
	end
	self.filling, self.checked = true, os.clock()
	self.tool:SetAttribute("RefillPoint", surfaceNear(feet) or feet)
	self.tool:SetAttribute("Refilling", true)
	return true
end

function Water:stopFill()
	if self.filling then
		self.filling = false
		self.tool:SetAttribute("Refilling", false)
	end
end

-- One step of filling. Returns true at the moment the tank is full.
function Water:fill(dt, character, feet)
	if not self.filling then
		return false
	end
	if os.clock() - self.checked > 0.4 then
		self.checked = os.clock()
		if not atWater(character, feet) then
			self:stopFill() -- walked or flew away from the water
			return false
		end
		self.tool:SetAttribute("RefillPoint", surfaceNear(feet) or feet)
	end
	self:set(self:now() + Config.RefillRate * dt)
	if self.amount >= self:capacity() then
		self:stopFill()
		self.tool:SetAttribute("RefillsDone", (self.tool:GetAttribute("RefillsDone") or 0) + 1)
		return true
	end
	return false
end

return Water
