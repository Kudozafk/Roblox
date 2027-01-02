-- StaffServer: the Verdant Oasis Seal on the server. Water.Use passes it every StaffCharge message; it alone decides:
--   start    the staff is in hand, the pass is owned, there is water and the spell is not cooling down
--   release  how long the charge really lasted (its own clock), how many orbs that gives, what it costs, where they may
--            land (the aim pulled in to the staff's range) and, by casting a ray down from the sky, where each one
--            meets the ground
--   impact   each orb lands when StaffPath says it does, once (WaterGrowthBridge), and turns its patch green
--            (StaffRestoration)
-- Every screen gets WaterEvents.Seal ("start" | "cancel" | "cast") and draws it. Screens never say what was hit.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local StaffConfig = require(ReplicatedStorage.Shared.Staff.StaffConfig)
local StaffPath = require(ReplicatedStorage.Shared.Staff.StaffPath)
local WaterConfig = require(ReplicatedStorage.Shared.Water.Config)
local ToolStats = require(ReplicatedStorage.Shared.Water.ToolStats)
local Restore = require(game:GetService("ServerScriptService"):WaitForChild("Water"):WaitForChild("Restore"))
local Areas = require(ServerScriptService.Water.Areas)
local Bridge = require(ServerScriptService.Water.WaterGrowthBridge)
local Progress = require(ServerScriptService.Water.Progress)
local StaffRestoration = require(script.Parent.StaffRestoration)
local S = StaffConfig.Spell

local StaffServer = {}
local chargeStart = setmetatable({}, { __mode = "k" }) -- [tool] = when its charge began
local ready = setmetatable({}, { __mode = "k" }) -- [player] = when the spell can be cast again

local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Include
ground.FilterDescendantsInstances = { workspace.Terrain }

local function isPoint(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and v.Magnitude < 1e5
end
local function level(v)
	local flat = Vector3.new(v.X, 0, v.Z)
	return if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
end
local function drop(tool, player, events)
	if chargeStart[tool] then
		chargeStart[tool] = nil
		events.Seal:FireAllClients("cancel", player.UserId)
	end
end

-- Returns true when a spell was cast (Water.Use then rests the quick cast too).
function StaffServer.handle(events, player, phase, tool, aim, clientFeet)
	if typeof(tool) ~= "Instance" or not tool:IsA("Tool") or type(phase) ~= "string" then
		return false
	end
	if phase == "cancel" then
		drop(tool, player, events) -- accepted wherever the tool is: it is sent as the staff is put away
		return false
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local id = tool:GetAttribute("WaterTool")
	local def = WaterConfig.Tools[id or ""]
	if id ~= StaffConfig.ToolId or not humanoid or humanoid.Health <= 0 or not root or tool.Parent ~= character then
		drop(tool, player, events)
		return false
	end
	if def.pass and not ToolStats.owns(player, id) then
		return false
	end
	local now = os.clock()
	local water = tool:GetAttribute("Water") or 0
	if phase == "start" then
		if water < def.cost or now < (ready[player] or 0) then
			if water < def.cost then
				events.Feedback:FireClient(player, "empty", id)
			end
			events.Seal:FireClient(player, "cancel", player.UserId)
			return false
		end
		chargeStart[tool] = now
		events.Seal:FireAllClients("start", player.UserId)
		return false
	elseif phase ~= "release" then
		return false
	end

	local started = chargeStart[tool]
	chargeStart[tool] = nil
	if not started or water < def.cost or now - started > S.maxHold + 3 then
		events.Seal:FireAllClients("cancel", player.UserId)
		return false
	end
	-- the screen says "start" once the button has been down for minimumChargeTime, so that much is already done; a full
	-- charge on the player's screen counts as full here even if the messages bunched up a little on the way
	local charge = math.clamp((now - started + S.minimumChargeTime + 0.08) / S.chargeTime, 0, 1)
	local function costAt(k)
		return math.ceil(def.cost * (1 + (S.fullChargeWaterCost - 1) * k))
	end
	if costAt(charge) > water then
		charge = math.clamp((water / def.cost - 1) / (S.fullChargeWaterCost - 1), 0, charge)
	end
	local cost = math.min(costAt(charge), water)
	if water - cost < def.cost then
		cost = water -- never strand less than one cast's water
	end

	local feet = root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
	if isPoint(clientFeet) and (clientFeet - feet).Magnitude <= 4 then
		feet = clientFeet
	end
	local facing = level(root.CFrame.LookVector)
	local spot = ToolStats.clampAim(def, feet, if isPoint(aim) then aim else nil, facing)
	local look = if ((spot - feet) * Vector3.new(1, 0, 1)).Magnitude > 1 then level(spot - feet) else facing
	local function land(point)
		local hit = workspace:Raycast(Vector3.new(point.X, math.max(point.Y, feet.Y) + 60, point.Z), Vector3.new(0, -160, 0), ground)
		return if hit then hit.Position else Vector3.new(point.X, feet.Y, point.Z)
	end
	local targets = {}
	for i, p in StaffPath.spots(spot, look, StaffPath.count(charge)) do
		targets[i] = land(p)
	end
	local orb = tool:FindFirstChild("Muzzle")
	local cast = {
		origin = if orb and orb:IsA("BasePart") and (orb.Position - root.Position).Magnitude < 14 then orb.Position else root.Position + Vector3.new(0, 4, 0),
		center = land(spot), look = look, targets = targets,
		radius = StaffPath.radius(charge) * ToolStats.power(player, id), sentAt = workspace:GetServerTimeNow(),
	}
	-- (2026-12-29) nothing grows on rock: the seal is not cast there and the water stays
	local rings = {}
	for i, target in targets do
		rings[i] = { pos = target, r = cast.radius }
	end
	if Restore.allRock(rings) then
		events.Feedback:FireClient(player, "rock")
		events.Seal:FireAllClients("cancel", player.UserId)
		return false
	end
	local plan = StaffPath.plan(cast)

	tool:SetAttribute("Water", water - cost)
	ready[player] = now + math.max(def.cooldown, S.cooldown * charge) * require(game:GetService("ReplicatedStorage").Shared.Milestones).pace(player) -- (2027-01-01) half the wait at 35%
	tool:SetAttribute("ReadyFor", ready[player] - now) -- (2026-12-26) the hotbar counts it down
	tool:SetAttribute("ReadyAt", workspace:GetServerTimeNow() + ready[player] - now)
	local amount = def.amount * (1 + (S.powerMultiplier - 1) * charge)
	for _, flight in plan.orbs do
		-- the bridge keeps its promise of "once, and only while the player is here"; it waits two seconds at most, so the
		-- first part of the flight is waited here
		local early = math.max(flight.impact - 0.5, 0)
		task.delay(early, function()
			local impactId
			impactId = Bridge.schedule(player, flight.impact - early, function()
				-- the ground may have changed while the orb flew: look again where it really comes down
				local position = land(flight.target)
				StaffRestoration.bloom(player, position, cast.radius, amount, function(cells)
					events.Impact:FireAllClients(position, cells, player.UserId, "VerdantSeal", impactId)
				end)
			end)
		end)
	end
	events.Seal:FireAllClients("cast", player.UserId, cast)
	Areas.bump(player, "StatPours", 1)
	Areas.bump(player, "StatWater", cost)
	Progress.toolUsed(player, id)
	return true
end

return StaffServer
