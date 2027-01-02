-- DroneController: the one place a drone's state changes. The server decides everything (where it flies, what it spends,
-- what turns green); every screen draws the drone from Workspace.Drones (Features.DroneClient).
--
--   IDLE -> SEARCHING -> SELECT_NEXT_TARGET -> TRAVEL_TO_TARGET -> WATERING -> SEARCHING ...
--                          | not enough water for that patch and the way back
--                          v
--         RETURNING_TO_WATER -> POSITIONING_FOR_REFILL -> REFILLING -> RESUMING_MISSION -> TRAVEL_TO_TARGET
--                          | no usable source: NO_WATER_SOURCE (goes home, hovers, tries again later)
--   PAUSED while :setPaused(true).
--
-- What a drone shows to the screens (attributes of Workspace.Drones.Drone_<n>, whose only part is an invisible Root):
--   State, Water, MaxWater, Spraying, Refilling, RefillPoint (the water's surface), RefillsDone, OwnerId
--
--   DroneController.spawn({ owner = player?, home = Vector3? }) -> drone or nil (MaxDrones)
--   drone:setPaused(on), drone:destroy(), DroneController.all()
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Drone.DroneConfig)
local WaterConfig = require(ReplicatedStorage.Shared.Water.Config)
local Helpers = require(ReplicatedStorage.Shared:WaitForChild("Helpers"):WaitForChild("HelperConfig")) -- (2026-12-27) bought drones' upgrades
local Analytics = require(ServerScriptService.Analytics)
local Areas = require(ServerScriptService.Water.Areas)
local Growth = require(ServerScriptService.Water.Growth)
local Restore = require(ServerScriptService.Water.Restore)
local Party = require(ServerScriptService.Lobby.Party)
local ScarabData = require(ServerScriptService:WaitForChild("Scarabs"):WaitForChild("ScarabData")) -- (2026-12-28)
local Debug = require(script.Parent.DroneDebug)
local Nav = require(script.Parent.DroneNavigation)
local Selector = require(script.Parent.DroneTargetSelector)
local Water = require(script.Parent.DroneWaterManager)

local SEND = 1 / 20 -- seconds between two positions sent to the screens
local PULSES = { { 0.12, 0.5 }, { 0.38, 0.7 }, { 0.64, 0.86 }, { 0.9, 1 } } -- { share of the spray time, share of SprayRadius }
local TOOL_ID = "WateringDrone"

local Controller = {}
local Drone = {}
Drone.__index = Drone
local drones = {}
local folder

function Drone:setState(state)
	if self.state ~= state then
		self.state = state
		self.model:SetAttribute("State", state)
		Debug.log(self, state)
	end
end

-- (2026-12-27) A bought drone's numbers follow its owner's upgrades (Tank, Spray, Motor).
function Drone:upgraded(stat, usual)
	return if self.owner then Helpers.value(self.owner, "WateringDrone", stat) else usual
end

function Drone:tune()
	self.body.topSpeed = self:upgraded("Speed", Config.FlightSpeed)
	local max = self:upgraded("Capacity", Config.MaxWaterCapacity)
	if max ~= self.water.max then
		self.water.max = max
		self.model:SetAttribute("MaxWater", max)
	end
end

-- Whose world the drone works for: its owner, else the party's leader, else whoever has been here longest. Restored
-- ground is saved to that player's world, so the drone waits until their save has loaded.
function Drone:worksFor()
	if self.owner then
		return if self.owner.Parent and self.owner:GetAttribute("DataLoaded") == true then self.owner else nil
	end
	local party = Party.get()
	local leader = party and Players:GetPlayerByUserId(party.leader)
	if leader and leader:GetAttribute("DataLoaded") == true then
		return leader
	end
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("DataLoaded") == true then
			return player
		end
	end
	return nil
end

-- One frame passes: the caller moves the body, this shares it. Every wait in the drone's life goes through here.
function Drone:tick()
	local dt = math.min(RunService.Heartbeat:Wait(), 0.1)
	self.sent += dt
	if self.sent >= SEND then
		self.sent = 0
		self.root.CFrame = CFrame.new(self.body.position) * CFrame.Angles(0, self.body.yaw, 0)
		self.model:SetAttribute("Water", math.round(self.water.amount * 10) / 10)
	end
	return dt
end

-- Hovers where it is until `seconds` pass (or `done()` says so); also how it waits while paused.
function Drone:hover(seconds, done)
	local at = self.body.position
	local left = seconds
	while not self.gone and (left > 0 or self.paused) and not (done and done()) do
		local dt = self:tick()
		Nav.hold(self.body, at, dt)
		Nav.turn(self.body, self.body.yaw, dt)
		if not self.paused then
			left -= dt
		end
	end
end

function Drone:waitIfPaused()
	if self.paused and not self.gone then
		local before = self.state
		self:setState("PAUSED")
		self:hover(0, function()
			return not self.paused
		end)
		self:setState(before)
	end
end

-- Flies to a hover point. Returns true on arrival, false if it took far too long (then another target is chosen).
function Drone:fly(to)
	local route = Nav.plan(self.body.position, to)
	local time = 0
	while not self.gone do
		if self.paused then
			self:waitIfPaused()
			route = Nav.plan(self.body.position, to)
		end
		local dt = self:tick()
		time += dt
		if Nav.step(self.body, route, dt) then
			return true
		end
		if time > route.limit then
			Debug.log(self, "gave up on a route")
			return false
		end
	end
	return false
end

local function impactEvent()
	local events = ReplicatedStorage:FindFirstChild("WaterEvents")
	return events and events:FindFirstChild("Impact")
end

-- Sprays the patch below. The green spreads outward in four steps once the water has had time to fall; the game's own
-- Restore and Growth do the changing, and the usual Impact message plays the growth ring and sound on every screen.
function Drone:spray(target, player)
	local cost = self.water:patch() -- (2027-01-01) the last patch empties the tank
	local rate, rest = cost / Config.SprayDuration, self.water.amount - cost
	local at = self.body.position
	local turn = math.rad(Config.WateringTurnDegrees) / Config.SprayDuration * (if self.index % 2 == 0 then -1 else 1)
	local time, pulse = 0, 1
	self.model:SetAttribute("Spraying", true)
	while not self.gone and time < Config.SprayDuration + Config.SprayFallTime do
		local dt = self:tick()
		time += dt
		Nav.hold(self.body, at, dt)
		local spraying = time < Config.SprayDuration and not self.paused
		if spraying then
			self.water:spend(rate * dt)
		elseif self.model:GetAttribute("Spraying") then
			self.model:SetAttribute("Spraying", false)
			if not self.paused then
				self.water.amount = rest
			end
		end
		local wantTurn = if spraying then turn else 0
		self.body.yawSpeed += math.clamp(wantTurn - self.body.yawSpeed, -0.6 * dt, 0.6 * dt)
		self.body.yaw += self.body.yawSpeed * dt
		local step = PULSES[pulse]
		if step and time >= step[1] * Config.SprayDuration + Config.SprayFallTime then
			pulse += 1
			if player.Parent then
				local radius = self:upgraded("Power", Config.SprayRadius) * step[2]
				if not PULSES[pulse] then
					Growth.waterArea(target.position, radius, Config.GrowthAmount)
				end
				local cells = Restore.water(target.position, radius, player, not Config.PaysCoins)
				if cells > 0 and self.owner and not Config.PaysCoins then -- (2026-12-27) a bought drone pays its owner a share
					self.owed = (self.owed or 0) + cells * WaterConfig.Economy.CoinsPerCell * (WaterConfig.Economy.weather().coins or 1) * Helpers.DroneCoinShare
				end
				-- in one sum when the patch is done, not a pop of coins for every ring
				if self.owner and self.owed and self.owed >= 1 and not PULSES[pulse] then
					local earned = ScarabData.coins(self.owner, math.floor(self.owed), true)
					self.owed = nil
					Areas.bump(self.owner, "Coins", earned)
					Analytics.earn(self.owner, earned, "restore")
				end
				local impact = impactEvent()
				if cells > 0 and impact then
					impact:FireAllClients(target.position, cells, player.UserId, TOOL_ID)
				end
			end
		end
		if self.paused then
			break
		end
	end
	self.model:SetAttribute("Spraying", false)
	Selector.done(target)
end

-- Goes to the nearest usable water and fills up. The mission target stays in self.mission. Returns false if there is none.
function Drone:refill()
	local source = Water.nearestSource(self.body.position)
	if not source then
		return false
	end
	self:setState("RETURNING_TO_WATER")
	Debug.log(self, "to " .. source.part.Name)
	-- a well has a roof, and drones that share a shore keep a little apart
	local apart = if source.part:GetAttribute("Well") then Vector3.new(0, 7, 0) else Vector3.new(((self.index - 1) % 3) * 7, 0, ((self.index - 1) // 3) * 7)
	local hover = source.surface + Vector3.new(0, Config.RefillHoverHeight, 0) + apart
	if not self:fly(hover) then
		return false
	end
	self:setState("POSITIONING_FOR_REFILL")
	self:hover(0.7)
	self.model:SetAttribute("RefillPoint", source.surface)
	self:setState("REFILLING")
	self.model:SetAttribute("Refilling", true)
	local full = self.water.amount >= self.water.max
	while not self.gone and not full do
		local dt = self:tick()
		Nav.hold(self.body, hover, dt)
		Nav.turn(self.body, self.body.yaw, dt)
		if self.paused or source.part:GetAttribute("Enabled") == false then
			break
		end
		full = self.water:fill(Config.RefillRate * dt * self.water.max / Config.MaxWaterCapacity) -- a bigger tank fills as fast
	end
	self.model:SetAttribute("Refilling", false)
	if full then
		self.model:SetAttribute("Water", self.water.amount)
		self.model:SetAttribute("RefillsDone", (self.model:GetAttribute("RefillsDone") or 0) + 1)
	end
	self:hover(0.9)
	return full
end

function Drone:goHome()
	if self.home and (self.body.position - self.home).Magnitude > 4 then
		self:fly(self.home)
	end
end

function Drone:run()
	while not self.gone do
		self:waitIfPaused()
		self:tune()
		local player = self:worksFor()
		if not player or not Selector.ready() then
			self:setState("IDLE")
			self:hover(1)
			continue
		end

		-- what to water next: the remembered target if it is still dry, else the nearest dry patch
		local target = self.mission
		self.mission = nil
		if target and Selector.valid(target) then
			Selector.claim(self, target)
		else
			self:setState("SEARCHING")
			local near = if target then target.position else self.body.position
			target = nil
			local finished = false
			task.spawn(function()
				local ok, found = pcall(Selector.next, self, near)
				if ok then
					target = found
				else
					warn("[Drone] search: " .. tostring(found))
				end
				finished = true
			end)
			self:hover(Config.TargetScanInterval)
			self:hover(20, function()
				return finished
			end)
		end
		if not target then
			-- nothing dry left: wait at home, look again later
			self:setState("IDLE")
			self:goHome()
			self:hover(Config.IdleRetryDelay)
			continue
		end

		self:setState("SELECT_NEXT_TARGET")
		if not self.water:enoughFor() then
			self.mission = target
			if self:refill() then
				self:setState("RESUMING_MISSION")
				self:hover(0.4)
			elseif not self.gone and not self.paused then
				self:setState("NO_WATER_SOURCE")
				self:goHome()
				self:hover(Config.NoWaterRetryDelay)
			end
			continue
		end

		self:setState("TRAVEL_TO_TARGET")
		if not self:fly(target.hover) then
			Selector.done(target) -- could not get there: leave it for a while
			continue
		end
		if Selector.bare(target) < Config.LeftoverCells then
			continue -- somebody else watered it on the way
		end
		self:setState("WATERING")
		self:hover(0.35)
		self:spray(target, player)
	end
end

function Drone:setPaused(on)
	self.paused = on == true
end

function Drone:destroy()
	self.gone = true
	Selector.release(self)
	self.model:Destroy()
	local at = table.find(drones, self)
	if at then
		table.remove(drones, at)
	end
end

local function homePoint(index)
	local markers = CollectionService:GetTagged(Config.HomeTag)
	table.sort(markers, function(a, b)
		return a.Name < b.Name
	end)
	local marker = markers[(index - 1) % math.max(#markers, 1) + 1]
	if not marker then
		return nil
	end
	local hit = Nav.surface(marker.Position.X, marker.Position.Z)
	-- drones that share a marker wait side by side, not inside each other
	local place = (index - 1) // math.max(#markers, 1)
	return (if hit then hit.Position else marker.Position) + Vector3.new((place % 4) * 17, Config.HomeHeight + (place // 4) * 9, 0)
end

function Controller.spawn(options)
	options = options or {}
	if #drones >= Config.MaxDrones then
		return nil
	end
	local index = 1
	while folder:FindFirstChild("Drone_" .. index) do
		index += 1
	end
	local home = options.home or homePoint(index) or Vector3.new(0, 60, 0)
	local model = Instance.new("Model")
	model.Name = "Drone_" .. index
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- known to every screen wherever it flies
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(2, 2, 2)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.CanQuery = false
	root.CastShadow = false
	root.CFrame = CFrame.new(home)
	root.Parent = model
	model.PrimaryPart = root
	local drone = setmetatable({
		index = index, model = model, root = root, home = home, owner = options.owner, water = Water.new(if options.owner then Helpers.value(options.owner, "WateringDrone", "Capacity") else nil), sent = 0,
		body = { position = home, velocity = Vector3.zero, yaw = 0, yawSpeed = 0 },
	}, Drone)
	model:SetAttribute("MaxWater", drone.water.max)
	model:SetAttribute("Water", drone.water.amount)
	model:SetAttribute("Spraying", false)
	model:SetAttribute("Refilling", false)
	model:SetAttribute("RefillsDone", 0)
	if options.owner then
		model:SetAttribute("OwnerId", options.owner.UserId)
	end
	drone:setState("IDLE")
	model.Parent = folder
	table.insert(drones, drone)
	task.spawn(function()
		while not drone.gone do
			local ok, err = pcall(drone.run, drone)
			if not ok and not drone.gone then
				warn("[Drone] " .. tostring(err))
				model:SetAttribute("Spraying", false)
				model:SetAttribute("Refilling", false)
				task.wait(3)
			end
		end
	end)
	return drone
end

function Controller.all()
	return drones
end

function Controller.start()
	folder = workspace:FindFirstChild("Drones")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Drones"
		folder.Parent = workspace
	end
	Players.PlayerRemoving:Connect(function(player)
		for _, drone in table.clone(drones) do
			if drone.owner == player then
				drone:destroy()
			end
		end
	end)
	for _ = 1, Config.WorldDrones do
		Controller.spawn()
	end
end

return Controller
