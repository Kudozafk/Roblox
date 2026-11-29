-- Spawns the rideable camel beside the market tent; the rider steers it with CamelInput.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local SPAWN = CFrame.new(292, 0, 247) * CFrame.Angles(0, math.rad(-125), 0) -- at the bridge's landing, looking back at the island (v4 map, 2026-11-29)
local SPEED = 24
local TURN = math.rad(90)

local events = ReplicatedStorage:FindFirstChild("GameEvents") or Instance.new("Folder")
events.Name = "GameEvents"
events.Parent = ReplicatedStorage
local input = events:FindFirstChild("CamelInput") or Instance.new("RemoteEvent")
input.Name = "CamelInput"
input.Parent = events

local gameplay = workspace:FindFirstChild("Gameplay") or Instance.new("Folder")
gameplay.Name = "Gameplay"
gameplay.Parent = workspace

local camel = ReplicatedStorage.Assets.Models.Camel:Clone()
camel.Name = "Camel"
for _, d in camel:GetDescendants() do
	if d:IsA("BasePart") then
		d.Anchored = true
	end
end
local SCALE = 1.33
local body = camel:FindFirstChild("Part1")
camel:ScaleTo(SCALE)
-- Put the pivot at the bottom centre of the camel's real bounds (its feet), keeping the template's facing.
-- The template's pivot sits at the middle of the bounding box, so using it as-is buried the camel in the ground.
local boxCF, boxSize = camel:GetBoundingBox()
local feet = boxCF * CFrame.new(0, -boxSize.Y / 2, 0)
body.PivotOffset = body.CFrame:ToObjectSpace(feet)
camel.PrimaryPart = body

local seat = Instance.new("Seat")
seat.Name = "RideSeat"
seat.Size = Vector3.new(1, 0.2, 1)
seat.Transparency = 1
seat.Anchored = true
seat.CanCollide = false
seat.CanTouch = false -- only the Ride prompt seats a player
seat.Parent = camel

local prompt = Instance.new("ProximityPrompt")
prompt.Name = "RidePrompt"
prompt.ActionText = "Ride"
prompt.ObjectText = "Camel"
prompt.HoldDuration = 0
prompt.MaxActivationDistance = 12
prompt.RequiresLineOfSight = false
prompt.Parent = body

camel:SetAttribute("Riding", false)
camel:SetAttribute("Speed", 0)
camel.Parent = gameplay

local base = SPAWN
camel:PivotTo(base)
local saddle = camel.Tack.SaddleSeat
local seatOffset = base:ToObjectSpace(saddle.CFrame) * CFrame.new(0, saddle.Size.Y / 2 + 0.1, 0)
seat.CFrame = base * seatOffset

local throttle, steer = 0, 0
local phase = 0

local function rider()
	local h = seat.Occupant
	return h and Players:GetPlayerFromCharacter(h.Parent)
end

prompt.Triggered:Connect(function(player)
	local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if h and not seat.Occupant and h.Health > 0 then
		seat:Sit(h)
	end
end)

seat:GetPropertyChangedSignal("Occupant"):Connect(function()
	local on = seat.Occupant ~= nil
	prompt.Enabled = not on
	camel:SetAttribute("Riding", on)
	if not on then
		throttle, steer = 0, 0
	end
end)

input.OnServerEvent:Connect(function(player, t, s)
	if rider() ~= player or typeof(t) ~= "number" or typeof(s) ~= "number" or t ~= t or s ~= s then
		return
	end
	throttle = math.clamp(t, -1, 1)
	steer = math.clamp(s, -1, 1)
end)

-- Collision (2026-11-29): the camel is anchored and moved by script, so it checks the world itself. It stands on
-- terrain and on any solid part (bridge, stairs, seats), climbs steps up to MAX_STEP, and is stopped (sliding along)
-- by walls, columns, ruins and deep water. Players and non-collidable decoration are ignored.
local MAX_STEP = 3
local BODY = Vector3.new(boxSize.X * 0.7, math.max(boxSize.Y - MAX_STEP - 1, 2), boxSize.Z * 0.85)
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true
rayParams.IgnoreWater = false
-- an invisible box the size of the body, for exact overlap tests when the camel turns
local probe = Instance.new("Part")
probe.Name = "CollisionProbe"
probe.Anchored = true
probe.CanCollide = false
probe.CanQuery = false
probe.CanTouch = false
probe.Transparency = 1
probe.Size = BODY * Vector3.new(0.75, 1, 0.75) -- a little inside the swept body, so it can turn while nosed up to a wall
probe.Parent = camel
local overlapParams = OverlapParams.new()
overlapParams.FilterType = Enum.RaycastFilterType.Exclude
overlapParams.RespectCanCollide = true
local function refreshFilter()
	local ignore = { camel }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	rayParams.FilterDescendantsInstances = ignore
	table.insert(ignore, workspace.Terrain)
	overlapParams.FilterDescendantsInstances = ignore
end
refreshFilter()
-- the ground under (x, z) that the camel can reach from height `fromY` (nothing overhead counts); nil if none or water
local function groundY(x, z, fromY)
	local top = fromY + MAX_STEP + 0.5
	local hit = workspace:Raycast(Vector3.new(x, top, z), Vector3.new(0, -(top - fromY) - 60, 0), rayParams)
	if not hit or hit.Material == Enum.Material.Water then
		return nil
	end
	return hit.Position.Y
end
local function settle(cf)
	local p = cf.Position
	local y = groundY(p.X, p.Z, p.Y + 40 - MAX_STEP)
	return if y then cf + Vector3.new(0, y - p.Y, 0) else cf
end
-- sweep the body (above step height) along `step`; returns the part of the move that is free
local function sweep(cf, step)
	local castCF = cf * CFrame.new(0, MAX_STEP + 0.5 + BODY.Y / 2, 0)
	for _ = 1, 2 do
		if step.Magnitude < 1e-3 then
			return Vector3.zero
		end
		local hit = workspace:Blockcast(castCF, BODY, step, rayParams)
		if not hit then
			return step
		end
		-- slide along what it hit
		local n = Vector3.new(hit.Normal.X, 0, hit.Normal.Z)
		if n.Magnitude < 1e-3 then
			return Vector3.zero
		end
		n = n.Unit
		step -= n * step:Dot(n)
	end
	return Vector3.zero
end
base = settle(base)
Players.PlayerAdded:Connect(function(p)
	p.CharacterAdded:Connect(refreshFilter)
end)
for _, p in Players:GetPlayers() do
	p.CharacterAdded:Connect(refreshFilter)
end

RunService.Heartbeat:Connect(function(dt)
	if seat.Occupant then
		local turned = base * CFrame.Angles(0, -steer * TURN * dt, 0)
		-- turning on the spot must not swing the body into a wall
		if steer ~= 0 then
			probe.CFrame = turned * CFrame.new(0, MAX_STEP + 0.5 + BODY.Y / 2, 0)
			local after = #workspace:GetPartsInPart(probe, overlapParams)
			probe.CFrame = base * CFrame.new(0, MAX_STEP + 0.5 + BODY.Y / 2, 0)
			local now = if after > 0 then #workspace:GetPartsInPart(probe, overlapParams) else 0
			-- turn when it is clear, or when it is already touching something (so it can always steer away)
			if after == 0 or now >= after then
				base = turned
			end
		end
		local step = sweep(base, base.ZVector * throttle * SPEED * dt)
		if step.Magnitude > 0 then
			local to = base.Position + step
			local y = groundY(to.X, to.Z, base.Position.Y)
			if y and y - base.Position.Y <= MAX_STEP then
				-- going down: ease, so a drop off a ledge reads as a hop rather than a teleport
				local ny = if y < base.Position.Y then math.max(y, base.Position.Y - 60 * dt) else y
				base = base.Rotation + Vector3.new(to.X, ny, to.Z)
			end
		else
			local p = base.Position
			local y = groundY(p.X, p.Z, p.Y)
			if y and y < p.Y then
				base += Vector3.new(0, math.max(y - p.Y, -60 * dt), 0)
			end
		end
	end
	local moving = seat.Occupant ~= nil and throttle ~= 0
	camel:SetAttribute("Speed", moving and SPEED or 0)
	if moving then
		phase += dt * 9
	else
		phase *= 0.9
	end
	local bob = math.abs(math.sin(phase)) * 0.25
	local sway = math.sin(phase) * math.rad(3)
	local pitch = math.sin(phase * 2) * math.rad(2)
	local cf = base * CFrame.new(0, bob, 0) * CFrame.Angles(pitch, 0, sway)
	camel:PivotTo(cf)
	seat.CFrame = cf * seatOffset
end)
