-- CamelReserve (server): the water the camel carries (2026-12-26, camel rework).
-- The rider's CamelWater tool holds the amount (attribute Water), so Water.Use still does every check: riding, water,
-- cooldown, range and radius. This module fills it when the camel drinks and tells every screen how full the canister is
-- and when it drinks, through attributes on the camel:
--   Water, Capacity          stored water                  Drinking   the head is down at water
--   DrinkAt                  server time it began          DrinkYaw, DrinkDrop   where the water is (degrees, metres)
-- and times the spray's build-up (CamelReserve.spray, called by Water.Use).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Camel.CamelConfig)
local ToolStats = require(ReplicatedStorage.Shared.Water.ToolStats)
local WaterConfig = require(ReplicatedStorage.Shared.Water.Config)
local WaterTools = require(ServerScriptService:WaitForChild("Water"):WaitForChild("Tools"))
local D, S = Config.Drink, Config.Spit

local CamelReserve = {}
local kept = {} -- [player] = water left, kept for their next ride this session
local ridden = {} -- [camel] = { player, tool, camel, last spray, drinking } (2026-12-29: more than one camel)
Players.PlayerRemoving:Connect(function(player)
	kept[player] = nil
end)

local function show(c)
	if c and ridden[c.camel] == c then
		c.camel:SetAttribute("Capacity", c.tool:GetAttribute("Capacity"))
		c.camel:SetAttribute("Water", c.tool:GetAttribute("Water"))
	end
end

local function stopDrinking(c)
	if c then
		c.still = 0
		if c.drinking then
			c.drinking = nil
			c.camel:SetAttribute("Drinking", false)
		end
	end
end

function CamelReserve.clear(camel)
	local c = ridden[camel] 
	if not c then
		return
	end
	stopDrinking(c)
	if c.tool.Parent then
		kept[c.player] = c.tool:GetAttribute("Water")
	end
	ridden[camel] = nil
	c.tool:Destroy()
end

function CamelReserve.setRider(camel, player)
	CamelReserve.clear(camel)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid or not ToolStats.owns(player, Config.ToolId) then
		return
	end
	local capacity = ToolStats.capacity(player, Config.ToolId)
	local tool = WaterTools.build(Config.ToolId, math.min(kept[player] or capacity, capacity), player)
	if not tool then
		return
	end
	humanoid:UnequipTools()
	tool.Parent = player.Character
	local c = { player = player, tool = tool, camel = camel, still = 0, last = 0, lastAt = 0 }
	ridden[camel] = c
	show(c)
	tool:GetAttributeChangedSignal("Water"):Connect(function()
		kept[player] = tool:GetAttribute("Water")
		show(c)
	end)
	tool:GetAttributeChangedSignal("Capacity"):Connect(function()
		show(c)
	end)
end

-- the water's surface the muzzle can reach: yaw (degrees), drop (metres below the feet), or nil
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude
ray.IgnoreWater = false
local function findWater(c)
	local base, k = c.camel:GetPivot(), Config.SCALE
	ray.FilterDescendantsInstances = { c.camel, c.player.Character }
	local chest = Vector3.new(0, 0, -0.50)
	for _, yaw in D.yaw do
		local dir = CFrame.Angles(0, math.rad(yaw), 0) * Vector3.new(0, 0, -1)
		for _, r in D.reach do
			local top = base * ((chest + dir * r + Vector3.new(0, D.above, 0)) * k)
			local hit = workspace:Raycast(top, Vector3.new(0, -(D.above + D.below) * k, 0), ray)
			if hit and hit.Material == Enum.Material.Water then
				return yaw, (base.Position.Y - hit.Position.Y) / k
			end
		end
	end
	-- a found hidden spring refills anyone beside it, even where its basin holds no terrain water (the same rule as Refill)
	for _, source in CollectionService:GetTagged(WaterConfig.Tags.Source) do
		if source:GetAttribute("Hidden") == true and source:GetAttribute("Discovered") == true then
			local at = base:PointToObjectSpace(source:GetPivot().Position)
			if Vector3.new(at.X, 0, at.Z).Magnitude <= (tonumber(source:GetAttribute("RefillDistance")) or 14) + 6 and math.abs(at.Y) <= 18 then
				return math.clamp(math.deg(math.atan2(-at.X, -at.Z)), -70, 70), 0
			end
		end
	end
	return nil
end

-- every heartbeat from CamelRide: `busy` while it moves or kneels
function CamelReserve.step(camel, dt, busy)
	local c = ridden[camel] 
	if not c then
		return
	end
	if not c.tool.Parent then
		stopDrinking(c)
		return
	end
	-- (2026-12-27) the camel's water has no slot in the hotbar: whenever the rider's hands are empty, it is in use again
	local character = c.player.Character
	if character and c.tool.Parent ~= character and not character:FindFirstChildOfClass("Tool") then
		c.idle = (c.idle or 0) + dt
		if c.idle > 0.25 then
			c.idle = 0
			c.tool.Parent = character
		end
	else
		c.idle = 0
	end
	local water, capacity = c.tool:GetAttribute("Water") or 0, c.tool:GetAttribute("Capacity") or 1
	if busy then
		stopDrinking(c)
		return
	end
	if c.drinking then
		c.drinking += dt
		if c.drinking >= c.nextTick then
			c.nextTick += D.tickSeconds
			water = math.min(capacity, water + math.ceil(capacity * D.refillPerTick))
			c.tool:SetAttribute("Water", water)
			if water >= capacity then
				stopDrinking(c)
			end
		end
		return
	end
	if water >= capacity or os.clock() - c.last < D.afterSpit then
		c.still = 0
		return
	end
	c.still += dt
	if c.still >= D.settle then
		c.still = 0
		local yaw, drop = findWater(c)
		if yaw then
			c.drinking, c.nextTick = 0, D.firstTick
			c.camel:SetAttribute("DrinkYaw", yaw)
			c.camel:SetAttribute("DrinkDrop", drop)
			c.camel:SetAttribute("DrinkAt", workspace:GetServerTimeNow())
			c.camel:SetAttribute("Drinking", true)
		end
	end
end

-- Water.Use accepted a spray: returns the seconds of build-up before the water leaves, and where the mouth is.
function CamelReserve.spray(player)
	local c = nil
	for _, one in ridden do
		if one.player == player then
			c = one
		end
	end
	if not c then
		return S.charge, nil
	end
	stopDrinking(c)
	local now = os.clock()
	local windup = if now - c.last < S.chain then S.repeatCharge else S.charge
	c.last = now
	return windup, c.camel:GetPivot() * (Vector3.new(0, 1.95, -1.55) * Config.SCALE)
end

return CamelReserve
