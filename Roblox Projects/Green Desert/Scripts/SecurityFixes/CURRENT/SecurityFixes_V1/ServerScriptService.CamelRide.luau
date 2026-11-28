-- Spawns the rideable camel beside the market tent; the rider steers it with CamelInput.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local SPAWN = CFrame.new(-28, 0, -20) * CFrame.Angles(0, math.rad(60), 0)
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

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.FilterDescendantsInstances = { workspace.Terrain }
-- keeps the camel's feet on the ground as it climbs and descends the dunes
local function groundAt(cf)
	local p = cf.Position
	local hit = workspace:Raycast(Vector3.new(p.X, p.Y + 40, p.Z), Vector3.new(0, -120, 0), rayParams)
	if not hit then
		return cf
	end
	return cf + Vector3.new(0, hit.Position.Y - p.Y, 0)
end
base = groundAt(base)

RunService.Heartbeat:Connect(function(dt)
	if seat.Occupant then
		base = base * CFrame.Angles(0, -steer * TURN * dt, 0)
		base = base + base.ZVector * throttle * SPEED * dt
		base = groundAt(base)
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
