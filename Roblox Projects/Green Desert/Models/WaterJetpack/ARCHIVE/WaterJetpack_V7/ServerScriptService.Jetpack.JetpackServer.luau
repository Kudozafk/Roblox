-- JetpackServer: the server's side of the Water Jetpack: who has one, whether a takeoff is allowed, the water it uses
-- (JetpackWaterManager), and the ground it waters. A screen only ever says "takeoff", "land" and "boost"; where the ground
-- turns green is worked out here from where the server sees the player, with the game's own restoration (Restore,
-- Growth), so coins, statistics, saving and grass are the same as for every other water tool.
-- Each worn jetpack's Tool carries what every screen shows: Flight ("OFF", "ON", "EMERGENCY"), Water, Capacity,
-- Refilling, RefillPoint, RefillsDone.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Jetpack.JetpackConfig)
local WaterFolder = ServerScriptService:WaitForChild("Water")
local Tools = require(WaterFolder.Tools)
local Restore = require(WaterFolder.Restore)
local Growth = require(WaterFolder.Growth)
local Sources = require(WaterFolder.Sources)
local Areas = require(WaterFolder.Areas)
local Analytics = require(ServerScriptService:WaitForChild("Analytics"))
local WaterConfig = require(ReplicatedStorage.Shared.Water.Config)
local Scarabs = require(ReplicatedStorage.Shared:WaitForChild("Scarabs"):WaitForChild("ScarabConfig")) -- (2026-12-28) scarab bonuses
local ScarabData = require(ServerScriptService:WaitForChild("Scarabs"):WaitForChild("ScarabData"))
local Milestones = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Milestones")) -- (2027-01-01)
local WaterManager = require(script.Parent.JetpackWaterManager)
local Monetization = require(ReplicatedStorage.Shared:WaitForChild("Monetization"))
local remote = ReplicatedStorage:WaitForChild("WaterJetpackRemotes"):WaitForChild("Flight")
local events = ReplicatedStorage:WaitForChild("WaterEvents")

local Jetpack = {}
local FLAT = Vector3.new(1, 0, 1)
local worn = {} -- [player] = the jetpack being worn
local lastAsk = setmetatable({}, { __mode = "k" })
local random = Random.new()
local impactId = 0

local function debugging()
	return Config.DebugMode or workspace:GetAttribute("JetpackDebug") == true
end

local function log(player, ...)
	if debugging() then
		print("[Jetpack server]", player.Name, ...)
	end
end

-- ---------- who gets one ----------
local function entitled(player)
	if player:GetAttribute("Owns_" .. Config.ToolId) == true or Config.GiveTo == "Everyone" or Monetization.owns(player, "Jetpack") then
		return true
	end
	return Config.GiveTo == "Studio" and (RunService:IsStudio() or (game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId))
end

function Jetpack.give(player)
	if entitled(player) and not Tools.find(player, Config.ToolId) then
		Tools.give(player, Config.ToolId)
	end
end

-- ---------- wearing it ----------
-- the straps are cut for a 2 x 1.6 x 1 torso: they are stretched to the wearer's
local CUT = Vector3.new(2, 1.6, 1)
local function fitStraps(pack, character)
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if not torso then
		return
	end
	local size = if torso.Name == "Torso" then Vector3.new(torso.Size.X, 1.6, torso.Size.Z) else torso.Size
	local ratio = size / CUT
	for _, name in { "ShoulderStrap_Left", "ShoulderStrap_Right", "WaistStrap" } do
		local strap = pack:FindFirstChild(name)
		local weld = strap and strap:FindFirstChild("Mount")
		if weld then
			local full, place = strap:GetAttribute("FullSize"), strap:GetAttribute("FullPlace")
			if not full then
				full, place = strap.Size, weld.C0
				strap:SetAttribute("FullSize", full)
				strap:SetAttribute("FullPlace", place)
			end
			strap.Size = full * ratio
			weld.C0 = CFrame.new(place.Position * ratio) * place.Rotation
		end
	end
end

local function setFlight(entry, flight)
	if entry.flight ~= flight then
		entry.flight = flight
		entry.tool:SetAttribute("Flight", flight)
		log(entry.player, flight, string.format("water %.1f", entry.water.amount))
	end
end

-- Pays and shows what the last moments of flight restored. The coins are exactly those of any water tool (CoinsPerCell,
-- doubled in a sandstorm); they are only added up first, so a flight does not send hundreds of tiny payments.
local function flushImpact(entry, last)
	if entry.cells > 0 then
		local earned = ScarabData.coins(entry.player, entry.cells * WaterConfig.Economy.CoinsPerCell * (WaterConfig.Economy.weather().coins or 1), true)
		Areas.bump(entry.player, "Coins", earned)
		entry.earned += earned
		impactId += 1
		-- one message for everything since the last: the growth sound, the coins that pop up
		events.Impact:FireAllClients(entry.spot, entry.cells, entry.player.UserId, Config.ToolId, impactId)
		entry.cells = 0
	end
	entry.told = os.clock()
	if entry.earned > 0 and (last or entry.told - entry.reported > Config.AnalyticsInterval) then
		Analytics.earn(entry.player, entry.earned, "restore")
		entry.earned, entry.reported = 0, entry.told
	end
end

local function takeOffBody(player)
	local entry = worn[player]
	if not entry then
		return
	end
	worn[player] = nil
	entry.water:stopFill()
	flushImpact(entry, true)
	if entry.used >= 1 then
		Areas.bump(player, "StatWater", math.floor(entry.used))
	end
	setFlight(entry, "OFF")
end

local function wear(player, character, tool)
	takeOffBody(player)
	local pack = tool:FindFirstChild("Backpack")
	if pack then
		fitStraps(pack, character)
	end
	worn[player] = { player = player, character = character, tool = tool, water = WaterManager.new(tool), flight = "", boost = false, since = 0, still = 0, cells = 0, earned = 0, reported = os.clock(), told = 0, grown = 0, used = 0, spot = Vector3.zero }
	setFlight(worn[player], "OFF")
end

-- ---------- the ground under the jets ----------
local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Include
rays.FilterDescendantsInstances = { workspace.Terrain }
rays.IgnoreWater = false

local function show(position, radius)
	local disc = Instance.new("Part")
	disc.Shape = Enum.PartType.Cylinder
	disc.Size = Vector3.new(0.2, radius * 2, radius * 2)
	disc.CFrame = CFrame.new(position + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90))
	disc.Color = Color3.fromRGB(60, 170, 255)
	disc.Material = Enum.Material.ForceField
	disc.Anchored, disc.CanCollide, disc.CanQuery, disc.CanTouch = true, false, false, false
	disc.Parent = workspace
	task.delay(0.6, disc.Destroy, disc)
end

-- Two overlapping patches, one under each jet: wider and further apart the higher the player is, trailing back a little
-- at speed, each nudged by chance so the green trail has a natural edge. Ground that is already green is left alone.
local function waterBelow(entry, root, velocity, height)
	local player, power = entry.player, height / Config.MaxFlightHeight
	local radius = (Config.WateringRadius + Config.WateringSpread * math.clamp(power, 0, 1)) * Scarabs.times(player, "Radius") * Milestones.radius(player, true)
	local right = root.CFrame.RightVector * FLAT
	right = if right.Magnitude > 0.05 then right.Unit else Vector3.xAxis
	local apart = 1.6 + math.min(height * math.tan(math.rad(Config.ConeAngle)), radius * 0.8)
	-- the first water of a flight has to fall; from then on it is always landing
	local fall = math.clamp(height / 45, 0.1, 0.8)
	if os.clock() - entry.since < Config.ActivateTime + fall then
		return
	end
	for side = -1, 1, 2 do
		local nudge = Vector3.new(random:NextNumber(-0.7, 0.7), 0, random:NextNumber(-0.7, 0.7))
		local at = root.Position + right * side * apart + velocity * Config.WateringLead + nudge
		local hit = workspace:Raycast(Vector3.new(at.X, root.Position.Y + 4, at.Z), Vector3.new(0, -(Config.MaxFlightHeight + 40), 0), rays)
		if hit and hit.Material ~= Enum.Material.Water then
			local spot, wide = hit.Position, radius * random:NextNumber(0.88, 1.08)
			if Restore.bareNear(spot.X, spot.Z, Monetization.widen(player, wide, Monetization.STRIP) + 1) > 0 then
				local _, cells = Restore.water(spot, wide, player, true, Monetization.STRIP) -- (true: the coins are paid in flushImpact; only ground that was never paid before)
				if cells and cells > 0 then
					entry.cells += cells
					entry.spot = spot
				end
			end
			if debugging() then
				show(spot, wide)
			end
			entry.under = spot
		end
	end
	-- bushes and saplings under the jets drink too, a few times a second
	local now = os.clock()
	if now - entry.grown > Config.GrowthInterval and entry.under then
		entry.grown = now
		local middle = entry.under
		Growth.waterArea(middle, radius + 2, Config.GrowthAmount)
	end
end

local function step(entry, dt)
	local player, character = entry.player, entry.character
	local root, humanoid = character:FindFirstChild("HumanoidRootPart"), character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 or entry.tool.Parent ~= character then
		takeOffBody(player)
		return
	end
	if humanoid.SeatPart then -- (2027-01-01) not in a saddle: it would keep the rider from jumping off
		humanoid:UnequipTools()
		return
	end
	local feet = root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
	local velocity = if entry.at then (root.Position - entry.at) / dt else Vector3.zero
	entry.at = root.Position
	if entry.water:fill(dt, character, feet) then
		Sources.refill(player, "refilled") -- the game's own notice, achievements and tutorial
	end
	if entry.flight == "OFF" or entry.flight == "" then
		return
	end

	local ground = velocity * FLAT
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -160, 0), rays)
	local height = if hit then feet.Y - hit.Position.Y else 160
	if entry.flight == "EMERGENCY" then
		if entry.water:now() >= Config.MinimumWaterToTakeoff then
			setFlight(entry, "ON") -- sank to a pool and is filling: the jets come back
		elseif os.clock() - entry.since > 25 then
			humanoid:UnequipTools() -- still up there long after running dry: take it off
		end
		return
	end

	-- the water: a boost is what the screen says or what the speed shows, whichever costs more
	local boosting = entry.boost or ground.Magnitude > Config.FlightSpeed * 1.2
	entry.used += entry.water:spend(dt, boosting)
	if entry.used >= 5 then
		Areas.bump(player, "StatWater", math.floor(entry.used))
		entry.used %= 1
	end
	if entry.water.amount <= 0 then
		entry.since = os.clock()
		setFlight(entry, "EMERGENCY")
		events.Feedback:FireClient(player, "empty", Config.ToolId)
		return
	end
	-- too fast or too high to be this jetpack: nothing is watered
	if ground.Magnitude > Config.BoostSpeed * 1.6 or height > Config.MaxFlightHeight + 20 then
		return
	end
	if os.clock() - entry.since > Config.ActivateTime then
		waterBelow(entry, root, ground, math.max(height, 0))
	end
	if os.clock() - entry.told > Config.FeedbackInterval then
		flushImpact(entry)
	end
end

-- ---------- what a screen may ask ----------
local function onAsk(player, action, value)
	local entry = worn[player]
	if type(action) ~= "string" or not entry then
		if action == "takeoff" then
			remote:FireClient(player, "stop")
		end
		return
	end
	if action == "boost" then
		entry.boost = value == true
		return
	end
	if action == "land" then
		entry.boost = false
		flushImpact(entry, true)
		setFlight(entry, "OFF")
		return
	end
	local now = os.clock()
	if now - (lastAsk[player] or 0) < 0.3 then
		if action == "takeoff" then
			remote:FireClient(player, "stop")
		end
		return
	end
	lastAsk[player] = now
	local humanoid = entry.character:FindFirstChildOfClass("Humanoid")
	local ready = humanoid and humanoid.Health > 0 and not humanoid.SeatPart and entry.tool.Parent == entry.character
	if action == "dry" or (action == "takeoff" and entry.water:now() < Config.MinimumWaterToTakeoff) then
		if entry.water:now() < Config.MinimumWaterToTakeoff then
			events.Feedback:FireClient(player, "empty", Config.ToolId)
		end
		if action == "takeoff" then
			remote:FireClient(player, "stop")
		end
	elseif action == "takeoff" then
		if not ready then
			remote:FireClient(player, "stop")
			return
		end
		entry.since, entry.at = now, nil
		setFlight(entry, "ON")
		Areas.bump(player, "StatPours", 1)
	end
end

-- ---------- start ----------
local function onPlayer(player)
	local function onCharacter(character)
		character.ChildAdded:Connect(function(child)
			if child:IsA("Tool") and child:GetAttribute("WaterTool") == Config.ToolId then
				wear(player, character, child)
			end
		end)
		character.ChildRemoved:Connect(function(child)
			if worn[player] and worn[player].tool == child then
				takeOffBody(player)
			end
		end)
		task.delay(1, function()
			if player.Character == character then
				Jetpack.give(player)
			end
		end)
	end
	player.CharacterAdded:Connect(onCharacter)
	player:GetAttributeChangedSignal("Owns_" .. Config.ToolId):Connect(function()
		Jetpack.give(player)
	end)
	if player.Character then
		onCharacter(player.Character)
	end
end

function Jetpack.start()
	-- the Refill prompt with a jetpack on: it fills over a few seconds
	Tools.fillWorn = function(player, tool)
		local entry = worn[player]
		if not entry or entry.tool ~= tool then
			return "none"
		end
		if entry.water:now() >= entry.water:capacity() then
			return "full"
		end
		local root, humanoid = entry.character:FindFirstChild("HumanoidRootPart"), entry.character:FindFirstChildOfClass("Humanoid")
		if root and humanoid then
			entry.water:startFill(entry.character, root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0))
		end
		return "filling"
	end
	remote.OnServerEvent:Connect(onAsk)
	Players.PlayerAdded:Connect(onPlayer)
	Players.PlayerRemoving:Connect(function(player)
		takeOffBody(player)
		worn[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	task.spawn(function()
		while true do
			local dt = task.wait(Config.GroundCheckInterval)
			for _, entry in table.clone(worn) do
				local ok, problem = pcall(step, entry, dt)
				if not ok then
					warn("Jetpack: " .. tostring(problem))
				end
			end
		end
	end)
end

return Jetpack
