-- AbilityServer (2027-01-01): the Terraformer's Hydro Beam and the Dual Water Guns' Water Dash, on the server. A screen only says
-- "charge", "release" (with where it aims), "cancel" and "dash" (with which way); here it is checked that the tool is in hand,
-- that there is water and that the ability has rested, the water is spent, and it is worked out where the water lands and when.
-- The ground turns green through Water.Restore like for every other water, so coins, statistics, saving and grass are the same.
-- Remotes in ReplicatedStorage.WaterEvents:
--   Ability    screen -> server: (action, tool, point or direction, feet)
--   AbilityFx  server -> every screen: ("charge" | "cancel" | "beam" | "dash", UserId, data)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared:WaitForChild("ToolAbility"):WaitForChild("AbilityConfig"))
local WaterConfig = require(ReplicatedStorage.Shared.Water.Config)
local ToolStats = require(ReplicatedStorage.Shared.Water.ToolStats)
local StormSlow = require(ReplicatedStorage.Shared:WaitForChild("World"):WaitForChild("StormSlow"))
local Water = ServerScriptService:WaitForChild("Water")
local Restore = require(Water:WaitForChild("Restore"))
local Growth = require(Water:WaitForChild("Growth"))
local Areas = require(Water:WaitForChild("Areas"))
local Progress = require(Water:WaitForChild("Progress"))
local B, D = Config.Beam, Config.Dash
local FLAT = Vector3.new(1, 0, 1)

local AbilityServer = {}
local events, fx
local charging = setmetatable({}, { __mode = "k" }) -- [player] = { tool, at }
local ready = setmetatable({}, { __mode = "k" }) -- [player] = { [tool id] = when it can be used again }
local asked = setmetatable({}, { __mode = "k" })
local random = Random.new()

local function isVector(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and v.Magnitude < 1e5
end
local function mix(pair, k)
	return pair[1] + (pair[2] - pair[1]) * k
end

local terrain = RaycastParams.new()
terrain.FilterType = Enum.RaycastFilterType.Include
terrain.FilterDescendantsInstances = { workspace.Terrain }
local function ground(point, above)
	local hit = workspace:Raycast(Vector3.new(point.X, point.Y + (above or 40), point.Z), Vector3.new(0, -140, 0), terrain)
	return hit
end

local function stand(player, tool, ability)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if typeof(tool) ~= "Instance" or not tool:IsA("Tool") or not humanoid or humanoid.Health <= 0 or not root or root.Anchored then
		return nil
	end
	if tool.Parent ~= character or tool:GetAttribute("WaterTool") ~= ability.ToolId or humanoid.SeatPart or humanoid.PlatformStand then
		return nil
	end
	return root, root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
end
local function rested(player, ability)
	return os.clock() >= ((ready[player] or {})[ability.ToolId] or 0)
end
-- the Speed upgrade shortens it just as it shortens the tool's own pause; the hotbar counts it down (ReadyFor, ReadyAt)
local function rest(player, tool, ability, share)
	local quick = ToolStats.cooldown(player, ability.ToolId) / WaterConfig.Tools[ability.ToolId].cooldown
	local seconds = ability.Cooldown * quick * (share or 1)
	ready[player] = ready[player] or {}
	ready[player][ability.ToolId] = os.clock() + seconds
	tool:SetAttribute("ReadyFor", seconds)
	tool:SetAttribute("ReadyAt", workspace:GetServerTimeNow() + seconds)
end
-- a heatwave makes it dearer, like every pour (Water.Use)
local function price(amount)
	return math.ceil(amount * (WaterConfig.Economy.weather().water or 1))
end
local function spend(player, tool, amount)
	tool:SetAttribute("Water", math.max((tool:GetAttribute("Water") or 0) - amount, 0))
	Areas.bump(player, "StatPours", 1)
	Areas.bump(player, "StatWater", amount)
	Progress.toolUsed(player, tool:GetAttribute("WaterTool"))
end

local function cancel(player)
	if charging[player] then
		charging[player] = nil
		fx:FireAllClients("cancel", player.UserId)
	end
end

-- ---------- the Hydro Beam ----------
local function charge(player, tool)
	if charging[player] then
		return
	end
	local root = stand(player, tool, B)
	if not root or not rested(player, B) then
		fx:FireClient(player, "cancel", player.UserId)
		return
	end
	if (tool:GetAttribute("Water") or 0) < price(mix(B.Water, 0)) then
		events.Feedback:FireClient(player, "empty", B.ToolId)
		fx:FireClient(player, "cancel", player.UserId)
		return
	end
	charging[player] = { tool = tool, at = os.clock() }
	fx:FireAllClients("charge", player.UserId)
end

local function release(player, tool, aim, clientFeet)
	local began = charging[player]
	charging[player] = nil
	local root, feet = stand(player, tool, B)
	if not began or began.tool ~= tool or not root then
		fx:FireAllClients("cancel", player.UserId)
		return
	end
	local held = os.clock() - began.at
	local k = math.clamp((held + 0.1) / B.ChargeTime, 0, 1)
	if k < B.MinCharge or held > B.MaxHold + 2 then
		fx:FireAllClients("cancel", player.UserId)
		return
	end
	k = (k - B.MinCharge) / (1 - B.MinCharge)
	-- no more charge than the tank can pay for; what is left over after a beam never falls short of one blast
	local water = tool:GetAttribute("Water") or 0
	while k > 0 and price(mix(B.Water, k)) > water do
		k = math.max(k - 0.05, 0)
	end
	local cost = math.min(price(mix(B.Water, k)), water)
	if water - cost < WaterConfig.Tools[B.ToolId].cost then
		cost = water
	end
	if isVector(clientFeet) and (clientFeet - feet).Magnitude <= 4 then
		feet = clientFeet
	end
	local look = root.CFrame.LookVector * FLAT
	if isVector(aim) and ((aim - feet) * FLAT).Magnitude > 1.5 then
		look = (aim - feet) * FLAT
	end
	look = if look.Magnitude > 0.01 then look.Unit else Vector3.new(0, 0, -1)
	-- along the ground until its reach ends, or a cliff stops it
	local range, radius = mix(B.Range, k), mix(B.Radius, k) * ToolStats.power(player, B.ToolId)
	local points, last = {}, feet
	local s = 5
	while s < range do
		local hit = ground(Vector3.new(feet.X, last.Y, feet.Z) + look * s, 22)
		if not hit or hit.Position.Y - last.Y > B.Spacing * 1.5 then
			break
		end
		last = hit.Position
		table.insert(points, last)
		s += B.Spacing
	end
	if #points == 0 then
		points[1] = feet + look * 4
	end
	local rings = {}
	for i, p in points do
		rings[i] = { pos = p, r = radius }
	end
	if Restore.allRock(rings) then -- nothing grows on rock: no water is spent there
		events.Feedback:FireClient(player, "rock")
		fx:FireAllClients("cancel", player.UserId)
		return
	end
	spend(player, tool, cost)
	rest(player, tool, B, 0.6 + 0.4 * k)
	fx:FireAllClients("beam", player.UserId, { look = look, points = points, radius = radius, k = k })
	-- the green follows the water: patch after patch as the beam runs over them
	task.spawn(function()
		task.wait(B.FireDelay + 0.08)
		local cells, started = 0, os.clock()
		for i, p in points do
			local due = B.Travel * (i - 1) / math.max(#points - 1, 1)
			while os.clock() - started < due do
				task.wait()
			end
			if not player.Parent then
				return
			end
			local wide = if i == #points then radius * B.EndRadius else radius
			Growth.waterArea(p, wide, B.Growth)
			cells += Restore.water(p, wide, player, nil, 2) -- (2: a line of water, Monetization.STRIP)
		end
		events.Impact:FireAllClients(points[#points], cells, player.UserId, "HydroBeam")
	end)
end

-- ---------- the Water Dash ----------
local function dash(player, tool, way)
	local root, feet = stand(player, tool, D)
	if not root or not rested(player, D) then
		return
	end
	local water = tool:GetAttribute("Water") or 0
	if water < D.MinWater then
		events.Feedback:FireClient(player, "empty", D.ToolId)
		return
	end
	local look = if isVector(way) then way * FLAT else Vector3.zero
	look = if look.Magnitude > 0.05 then look.Unit else (root.CFrame.LookVector * FLAT).Unit
	local cost = math.min(price(D.Water), water)
	spend(player, tool, cost)
	rest(player, tool, D)
	local power = ToolStats.power(player, D.ToolId)
	local distance = D.Distance * StormSlow.share(player, root.Position) -- a sandstorm slows everything
	-- the bullets: spread evenly all round, each a little off, more of them the more water there was
	local bullets = {}
	local count = math.max(math.floor(D.Bullets * math.clamp(cost / price(D.Water), 0.4, 1) + 0.5), 4)
	local turn = random:NextNumber(0, math.pi * 2)
	for i = 1, count do
		local part = (i - 1) / count -- how far along the dash it leaves; the guns swing round, so they spiral outward
		local angle = turn + (i - 1) * 2.39996 + random:NextNumber(-0.15, 0.15)
		local far = D.Near + (D.Far - D.Near) * math.sqrt((i - 0.5) / count)
		local at = feet + look * distance * part + Vector3.new(math.cos(angle), 0, math.sin(angle)) * far
		local hit = ground(at, 14)
		if hit and hit.Material ~= Enum.Material.Water then
			table.insert(bullets, { leave = D.Time * part, fly = 0.22 + far * 0.016, at = hit.Position, side = if i % 2 == 0 then "L" else "R" })
		end
	end
	fx:FireAllClients("dash", player.UserId, { look = look, distance = distance, from = feet, bullets = bullets, radius = D.BulletRadius * power })
	task.spawn(function()
		local started = os.clock()
		local list = {} -- { when, where, how wide }
		for _, b in bullets do
			table.insert(list, { b.leave + b.fly, b.at, D.BulletRadius * power })
		end
		for i = 0, 3 do
			local hit = ground(feet + look * distance * i / 3, 14)
			if hit and hit.Material ~= Enum.Material.Water then
				table.insert(list, { D.Time * i / 3 + 0.05, hit.Position, D.TrailRadius * power })
			end
		end
		table.sort(list, function(a, b)
			return a[1] < b[1]
		end)
		local cells = 0
		for _, one in list do
			while os.clock() - started < one[1] do
				task.wait()
			end
			if not player.Parent then
				return
			end
			Growth.waterArea(one[2], one[3], D.Growth)
			cells += Restore.water(one[2], one[3], player)
		end
		events.Impact:FireAllClients(feet + look * distance, cells, player.UserId, "WaterDash")
	end)
end

function AbilityServer.start()
	events = ReplicatedStorage:WaitForChild("WaterEvents")
	events:WaitForChild("Feedback")
	events:WaitForChild("Impact")
	local function remote(name)
		local r = events:FindFirstChild(name) or Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = events
		return r
	end
	fx = remote("AbilityFx")
	remote("Ability").OnServerEvent:Connect(function(player, action, tool, point, feet)
		local now = os.clock()
		local r = asked[player]
		if not r or now - r.t > 1 then
			r = { t = now, n = 0 }
			asked[player] = r
		end
		r.n += 1
		if r.n > 12 then -- far more than a player can press
			return
		end
		if action == "charge" then
			charge(player, tool)
		elseif action == "release" then
			release(player, tool, point, feet)
		elseif action == "cancel" then
			cancel(player)
		elseif action == "dash" then
			dash(player, tool, point)
		end
	end)
	-- a charge ends with the tool put away, a death or the player leaving
	local function watch(player)
		player.CharacterRemoving:Connect(function()
			cancel(player)
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	task.spawn(function()
		while true do
			task.wait(0.5)
			for player, began in charging do
				if not stand(player, began.tool, B) or os.clock() - began.at > B.MaxHold + 2 then
					cancel(player)
				end
			end
		end
	end)
end

return AbilityServer
