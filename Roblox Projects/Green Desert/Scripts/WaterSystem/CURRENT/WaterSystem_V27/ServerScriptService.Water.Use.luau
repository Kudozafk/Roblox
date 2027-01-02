-- Use: one press of a water tool. The server decides everything: it checks the tool, the water and the cooldown,
-- spends the water, and waters in the tool's pattern (Config.Tools mode): drop, spray, fan, splash, mist, wide, jet or
-- blast, at the aimed spot, pulled in to the tool's range (ToolStats.clampAim). The client only says where it is
-- aiming. Upgrades (ToolStats) widen the patches and shorten the cooldown. Effects carry the waterer's UserId and the
-- tool's id (for its sound and look). Each use moves the tool in the hand (Config anim: tilt, kick or plant).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Water.Config)
local ToolStats = require(ReplicatedStorage.Shared.Water.ToolStats)
local Areas = require(script.Parent.Areas)
local Progress = require(script.Parent.Progress)
local Growth = require(script.Parent.Growth)
local Restore = require(script.Parent.Restore)
local ToolModels = require(script.Parent.ToolModels)
local Bridge = require(script.Parent.WaterGrowthBridge)
local Emitter = require(ReplicatedStorage.WaterVFX.Modules.WaterEmitterConfig)
local CamelReserve = require(script.Parent.Parent:WaitForChild("Camel"):WaitForChild("CamelReserve"))

local Use = {}
local events
local lastUse = setmetatable({}, { __mode = "k" })
local rockTold = setmetatable({}, { __mode = "k" }) -- [player] = when they were last told that rock grows nothing
local streamHelpings = setmetatable({}, { __mode = "k" }) -- [player] = helpings of a held stream so far

local function isPoint(value)
	return typeof(value) == "Vector3" and value.X == value.X and value.Y == value.Y and value.Z == value.Z and value.Magnitude < 1e5
end

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { workspace.Terrain }

-- The ground under a flat point (or the point itself over nothing).
local function onGround(point)
	local hit = workspace:Raycast(Vector3.new(point.X, point.Y + 40, point.Z), Vector3.new(0, -120, 0), groundParams)
	return if hit then hit.Position else point
end

local function flat(vector)
	local level = Vector3.new(vector.X, 0, vector.Z)
	return if level.Magnitude > 0.01 then level.Unit else Vector3.new(0, 0, -1)
end

function Use.init(waterEvents)
	events = waterEvents
end

-- (2026-12-06, owner brief "Universal Water VFX & SFX System") One use = one or more impacts. Each impact: every
-- screen gets Effect now (origin, landing spot, mode, radius, restore radius, 0, UserId, tool id, flight seconds,
-- impact id) and flies the water for that long; the ground turns green only when the flight time is up
-- (WaterGrowthBridge, once), and then every screen gets Impact (spot, cells turned green, UserId, tool id, impact id).
-- `windup` (2026-12-26, camel rework): seconds the camel gathers the water in its mouth before it leaves; part of flight
local function impact(player, origin, mode, def, power, id, targets, list, main, reach, side, windup)
	local flight = Emitter.flightTime(id, (main - origin).Magnitude) + (windup or 0)
	local impactId
	impactId = Bridge.schedule(player, flight, function()
		local cells = 0
		for index, p in list do
			Growth.waterArea(targets[index], def.radius * power, def.amount)
			cells += Restore.water(targets[index], p.r, player, nil, p.more)
		end
		events.Impact:FireAllClients(main, cells, player.UserId, id, impactId)
	end)
	if impactId then
		-- `side` ("L"/"R") is the Dual Water Guns gun that fired (nil for every other tool)
		events.Effect:FireAllClients(origin, main, mode, def.radius * power, reach * power, 0, player.UserId, id, flight, impactId, side, windup)
	end
end

-- The tool moves in the hand for a moment: tilts forward to pour, kicks back when it sprays, dips to set down.
local baseGrip = setmetatable({}, { __mode = "k" })
-- (Grip places the hand on the tool, so the tool moves the opposite way: +X angle tips its front down.)
local POSES = {
	tilt = { CFrame.Angles(math.rad(40), 0, 0), 0.3 },
	kick = { CFrame.new(0, 0, -0.35) * CFrame.Angles(math.rad(-8), 0, 0), 0.09 },
	plant = { CFrame.new(0, 0.6, 0), 0.25 },
}
local function animate(tool, style)
	local pose = POSES[style]
	if not pose then
		return
	end
	local base = baseGrip[tool] or tool.Grip
	baseGrip[tool] = base
	tool.Grip = base * pose[1]
	task.delay(pose[2], function()
		if tool.Parent then
			tool.Grip = base
		end
	end)
end

-- (2026-12-07, owner brief "Dual Water Guns") Two guns firing in turn. The server alone decides which gun fires: the
-- tool attribute DualNext ("L" or "R", written only here and by Tools). A firing session starts on the LEFT gun: when
-- the screen says this is the first shot of a hold (`fresh`), after an equip (Tools), or after a pause longer than
-- DUAL_GAP cooldowns. Only an accepted shot (water spent, effect sent) passes the turn to the other gun, so a shot
-- refused for cooldown, no water or a bad tool never skips a gun, and one shot request can only ever fire one gun.
local DUAL_GAP = 2.5
local dualLast = setmetatable({}, { __mode = "k" })

function Use.handle(player, tool, aim, clientFeet, fresh)
	if typeof(tool) ~= "Instance" or not tool:IsA("Tool") then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or tool.Parent ~= character then
		return
	end
	local id = tool:GetAttribute("WaterTool")
	local def = id and Config.Tools[id]
	if not def then
		return
	end
	if def.wearable then
		return -- (2026-12-25) the Water Jetpack waters by flying (ServerScriptService.Jetpack), never by clicking
	end
	-- (2026-12-06) a Robux item only for its pass owners; the camel's water skin only while riding the camel
	if def.pass and not ToolStats.owns(player, id) then
		return
	end
	if def.rideOnly then
		local seat = humanoid.SeatPart
		if not seat or seat.Name ~= "RideSeat" then
			return
		end
	end
	-- (2026-11-30 review) one water tool in hand at a time: an exploiter parenting several into the character could
	-- otherwise use each on its own cooldown
	local held = 0
	for _, child in character:GetChildren() do
		if child:IsA("Tool") and child:GetAttribute("WaterTool") then
			held += 1
		end
	end
	if held > 1 then
		return
	end
	local now = os.clock()
	if now - (lastUse[tool] or 0) < ToolStats.cooldown(player, id) * 0.9 then
		return
	end
	lastUse[tool] = now
	local water = tool:GetAttribute("Water") or 0
	-- (2026-12-05) a heatwave makes each use spend more (Config.Economy.Weather, rounded up)
	-- (never more than the tool can hold, so a heatwave never locks a tool out)
	local cost = math.max(def.cost, math.min(math.ceil(def.cost * (Config.Economy.weather().water or 1)), ToolStats.capacity(player, id)))
	if water <= 0 then
		events.Feedback:FireClient(player, "empty", id)
		return
	end
	-- (2026-12-05) a shot never costs more than is left, so the last shot empties the tool
	cost = math.min(cost, water)
	-- (2026-12-25) the water always ends at exactly 0: a shot that would leave less than one normal shot takes it all
	-- (a heatwave's dearer shots used to strand 1 water, which the screen then refused to fire)
	if water - cost < def.cost then
		cost = water
	end
	local mode = def.mode
	if not isPoint(aim) then
		aim = nil
	end

	local power = ToolStats.power(player, id)
	local feet = root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
	-- (2026-11-30) the screen's own feet, when close to the server's: the footprint the player saw is computed from them
	if isPoint(clientFeet) and (clientFeet - feet).Magnitude <= 4 then
		feet = clientFeet
	end
	local look = flat(root.CFrame.LookVector)
	local handle = tool:FindFirstChild("Handle")
	local origin = if handle then handle.Position else root.Position
	local spot, direction, distance = ToolStats.clampAim(def, feet, aim, look)
	-- (2026-11-30) the patches come from ToolStats.patches, the same list the aim footprint draws, so what turns green
	-- is exactly what the ring showed (the old splash and mist scattered at random)
	local side = nil
	if mode == "dual" then
		local last = dualLast[tool]
		if fresh == true or not last or now - last > ToolStats.cooldown(player, id) * DUAL_GAP then
			tool:SetAttribute("DualNext", "L")
		end
		side = if tool:GetAttribute("DualNext") == "R" then "R" else "L"
		local muzzle = tool:FindFirstChild(if side == "L" then "LeftMuzzle" else "RightMuzzle", true)
		if muzzle and muzzle:IsA("BasePart") and (muzzle.Position - root.Position).Magnitude < 12 then
			origin = muzzle.Position
		end
	end
	-- (2026-12-09) the Magic Water Staff casts from its orb (its part Muzzle), not from the hand
	if mode == "oasis" then
		local orb = tool:FindFirstChild("Muzzle")
		if orb and orb:IsA("BasePart") and (orb.Position - root.Position).Magnitude < 12 then
			origin = orb.Position
		end
	end
	-- (2026-12-26, camel rework) the camel sprays from its own mouth after a short build-up
	local windup = nil
	if def.rideOnly then
		local mouth
		windup, mouth = CamelReserve.spray(player)
		origin = mouth or origin
	end
	local patches = ToolStats.patches(def, power, feet, spot, direction, distance, side)
	-- (2026-12-29) nothing grows on rock: no water is spent there, and the player is told why
	if Restore.allRock(patches) then
		if now - (rockTold[player] or -math.huge) > 3 then
			rockTold[player] = now
			events.Feedback:FireClient(player, "rock")
		end
		return
	end
	-- the water is spent once the pour is worked out (review: not before, so an error never eats water)
	tool:SetAttribute("Water", water - cost)
	if mode == "fan" or mode == "wide" then
		-- one stream and one impact per patch
		for _, p in patches do
			local target = onGround(p.pos)
			impact(player, origin, mode, def, power, id, { target }, { p }, target, p.r / power)
		end
	elseif #patches > 0 then
		-- one stream; all its patches land together
		local targets = {}
		for index, p in patches do
			targets[index] = onGround(p.pos)
		end
		local reach = def.restore
		if mode == "splash" then
			reach = def.restore + def.satelliteRestore
		elseif mode == "mist" then
			reach = def.restore + def.jitter * 0.75
		end
		local main = if mode == "jet" then targets[#targets] else targets[1]
		impact(player, origin, mode, def, power, id, targets, patches, main, reach, side, windup)
	end
	if side then
		-- the shot is accepted: the other gun fires next
		dualLast[tool] = now
		tool:SetAttribute("DualNext", if side == "L" then "R" else "L")
		tool:SetAttribute("DualShots", (tool:GetAttribute("DualShots") or 0) + 1)
	end
	-- (2026-12-06) the hand animation is now smooth and per tool on every screen (ToolEffects HAND); the old snap of
	-- the Grip here would fight it
	local _ = animate
	-- (2026-12-28) a held stream (Config `stream`) is many small helpings: every second one counts as a pour, so the
	-- achievements move as fast as they did when the camel sprayed twice a second
	local helping = 0
	if def.stream then
		helping = (streamHelpings[player] or 0) + 1
		streamHelpings[player] = helping
	end
	if helping % 2 == 0 then
		Areas.bump(player, "StatPours", 1)
	end
	Areas.bump(player, "StatWater", cost)
	Progress.toolUsed(player, id) -- (2026-12-06) "use every water tool"
end

-- (2026-12-26, owner brief "Verdant Oasis Seal") The Magic Water Staff's charged spell: ServerScriptService.Staff.StaffServer
-- checks and casts it. After a cast the quick cast waits its own cooldown too.
local StaffServer = require(script.Parent.Parent:WaitForChild("Staff"):WaitForChild("StaffServer"))
function Use.charge(player, phase, tool, aim, clientFeet)
	if StaffServer.handle(events, player, phase, tool, aim, clientFeet) then
		lastUse[tool] = os.clock()
	end
end

return Use
