-- ScarabRider: steers the One of a Kind scarab this player rides (2026-12-28). The controls are the camel's: forward and back,
-- left and right turn, Shift (or the stick pushed all the way) runs, Jump gets off. The server builds the mount and hands it to
-- this screen (ServerScriptService.Scarabs.ScarabServer); this script only says how fast and which way.
-- (2027-01-01, owner: "add a hover mode not too far off the ground while also keeping its ground moving") Q (gamepad Y, or the
-- HOVER button on touch screens) lifts it off the ground: it floats over sand, steps and water at the same low height, and a
-- second press sets it down. Numbers: ScarabConfig.Hover. A sandstorm slows it either way (World.StormSlow).
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Scarabs"):WaitForChild("ScarabConfig"))
local Theme = require(ReplicatedStorage.Shared:WaitForChild("Kits"):WaitForChild("Items"):WaitForChild("HotbarTheme"))
local StormSlow = require(ReplicatedStorage.Shared:WaitForChild("World"):WaitForChild("StormSlow"))
local Look = require(ReplicatedStorage.Shared:WaitForChild("UILook"))
local mounts = workspace:WaitForChild("ScarabMounts")
local player = Players.LocalPlayer
local R, H = Config.Ride, Config.Hover
local S = Config.List.OneOfAKind.scale
local RISE = Config.Rise * S
local UP = Vector3.yAxis

local controls
task.spawn(function()
	local ok, module = pcall(function()
		return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls()
	end)
	if ok then
		controls = module
	end
end)

-- forward, right, running
local function moveInput()
	local mv = if controls then controls:GetMoveVector() else Vector3.zero
	if mv.Magnitude < 0.01 then
		local function key(k)
			return if UserInputService:IsKeyDown(k) and not UserInputService:GetFocusedTextBox() then 1 else 0
		end
		mv = Vector3.new(key(Enum.KeyCode.D) + key(Enum.KeyCode.Right) - key(Enum.KeyCode.A) - key(Enum.KeyCode.Left), 0,
			key(Enum.KeyCode.S) + key(Enum.KeyCode.Down) - key(Enum.KeyCode.W) - key(Enum.KeyCode.Up))
	end
	local kind = UserInputService:GetLastInputType()
	local stick = kind == Enum.UserInputType.Touch or kind.Name:find("Gamepad") ~= nil
	local run
	if stick then
		run = mv.Magnitude > 0.92
	else
		run = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
	end
	return math.clamp(-mv.Z, -1, 1), math.clamp(mv.X, -1, 1), run and -mv.Z > 0.3
end

local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Exclude
rays.RespectCanCollide = true
rays.IgnoreWater = false
local function refreshRays()
	local list = { mounts, workspace:FindFirstChild("Scarabs") }
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(list, other.Character)
		end
	end
	rays.FilterDescendantsInstances = list
end

local ride -- { root, move, turn, speed, yaw, steer, normal, fall }
local hint
local function tell()
	if hint then
		return
	end
	local keys = UserInputService.KeyboardEnabled and player:GetAttribute("ForceMobileHud") ~= true
	local gui = Theme.new("ScreenGui", { Name = "ScarabRideHint", ResetOnSpawn = false, DisplayOrder = 30 }, player:WaitForChild("PlayerGui"))
	hint = Theme.text(gui, { Text = if keys then "Q: hover     Shift: run     Space: get off" elseif UserInputService.GamepadEnabled and not UserInputService.TouchEnabled then "Y: hover     Push all the way: run     A: get off" else "HOVER: float     Push all the way: run     Jump: get off", TextSize = 26, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.16), Size = UDim2.fromOffset(640, 40) })
	task.delay(5, function()
		Theme.tween(hint, 0.6, { TextTransparency = 1 })
		task.wait(0.7)
		gui:Destroy()
	end)
end

-- ---------- hovering ----------
local function toggleHover()
	if ride then
		ride.hover = not ride.hover
	end
end
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and (input.KeyCode == Config.HoverKey or input.KeyCode == Config.HoverPad) then
		toggleHover()
	end
end)
-- touch screens: a round button like the jetpack's, where its DOWN button is (the two are never worn and ridden at once)
local button
local function touchButton()
	local wanted = ride ~= nil and ((UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) or player:GetAttribute("ForceMobileHud") == true)
	if not button then
		if not wanted then
			return
		end
		local gui = Theme.new("ScreenGui", { Name = "ScarabHover", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 4 }, player:WaitForChild("PlayerGui"))
		button = Theme.new("TextButton", { Name = "Hover", Text = "HOVER", FontFace = Look.font, TextSize = 18, TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -205, 1, -72), Size = UDim2.fromOffset(84, 84), BackgroundColor3 = Config.List.OneOfAKind.neon, BackgroundTransparency = 0.35 }, gui)
		Theme.new("UICorner", { CornerRadius = UDim.new(1, 0) }, button)
		Theme.new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, button)
		Theme.new("UIStroke", { Color = Look.stroke, Thickness = 1.6 }, button)
		button.Activated:Connect(toggleHover)
	end
	button.Visible = wanted
	if wanted then
		button.Text = if ride.hover then "LAND" else "HOVER"
		button.BackgroundTransparency = if ride.hover then 0.1 else 0.35
	end
end
RunService.Heartbeat:Connect(touchButton)

local function begin(seat)
	local root = seat.Parent and seat.Parent:FindFirstChild("Root")
	local move, turn = root and root:FindFirstChild("Move"), root and root:FindFirstChild("Turn")
	if not move or not turn then
		return
	end
	refreshRays()
	local look = turn.CFrame.LookVector -- the way the server set it down
	ride = { root = root, move = move, turn = turn, speed = 0, steer = 0, yaw = math.atan2(-look.X, -look.Z), normal = UP, fall = 0, hover = false, air = 0, tilt = 0, clock = 0, checked = 0, at = seat.Parent:GetAttribute("At"), began = os.clock() }
	tell()
	-- the view starts behind it, looking where it looks
	local camera = workspace.CurrentCamera
	local pitch = math.asin(math.clamp(camera.CFrame.LookVector.Y, -0.6, 0.3))
	camera.CFrame = CFrame.Angles(0, ride.yaw, 0) * CFrame.Angles(pitch, 0, 0) + camera.CFrame.Position
end

local function onCharacter(character)
	ride = nil
	local humanoid = character:WaitForChild("Humanoid", 20)
	if humanoid then
		humanoid.Seated:Connect(function(active, seat)
			if active and seat and seat.Name == "ScarabSeat" and seat.Parent and seat.Parent.Name == tostring(player.UserId) then
				begin(seat)
			else
				ride = nil
			end
		end)
	end
end
player.CharacterAdded:Connect(onCharacter)
if player.Character then
	task.spawn(onCharacter, player.Character)
end

RunService.PreSimulation:Connect(function(dt)
	if not ride then
		return
	end
	local root = ride.root
	if not root.Parent then
		ride = nil
		return
	end
	dt = math.min(dt, 0.1)
	if ride.at and os.clock() - ride.began < 0.35 then -- held in place until the rider sits, or the two pull at each other
		root.CFrame = ride.at
		root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
		return
	end
	ride.checked += dt
	if ride.checked > 1 then
		ride.checked = 0
		refreshRays()
	end
	local forward, right, run = moveInput()
	ride.clock += dt
	ride.air = math.clamp(ride.air + (if ride.hover then dt else -dt) / H.Lift, 0, 1) -- 0 on its feet, 1 floating
	local air = ride.air * ride.air * (3 - 2 * ride.air)
	local pace = if ride.hover then H else R
	local want = if forward > 0 then forward * (if run then pace.Run else pace.Walk) else forward * pace.Back
	local position = root.Position
	want *= StormSlow.share(player, position)
	local from = position.Y + R.Step + 1
	local turned = CFrame.Angles(0, ride.yaw, 0)
	local function under(x, z)
		local p = position + turned:VectorToWorldSpace(Vector3.new(x, 0, z) * S)
		return workspace:Raycast(Vector3.new(p.X, from, p.Z), Vector3.new(0, -60, 0), rays), p
	end
	local middle = under(0, 0)
	local floor = if middle then middle.Position.Y else nil
	local wet = middle ~= nil and middle.Material == Enum.Material.Water
	local surface = Config.water(position.X, from, position.Z)
	if surface then -- it went under: up to the surface
		floor, wet = surface, true
	end
	if wet and not ride.hover then
		want *= 0.6
	end
	-- a wall, or ground too steep, just ahead (the sides are the hull's own collisions)
	local side = if want < 0 then 1 else -1
	local ahead = turned:VectorToWorldSpace(Vector3.new(0, 0, side))
	local nose = workspace:Raycast(position + UP * (R.Step - RISE + 0.6), ahead * (0.92 * S), rays)
	if nose and nose.Normal.Y < 0.6 and want ~= 0 then
		want *= math.clamp(1 + ahead:Dot(nose.Normal) * 1.3, 0, 1)
	end
	local rate = if math.abs(want) > math.abs(ride.speed) and want * ride.speed >= 0 then pace.Accel else pace.Brake
	ride.speed += math.clamp(want - ride.speed, -rate * dt, rate * dt)
	-- pushed against something: it does not keep building up speed
	local real = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
	if math.abs(ride.speed) > 6 and real < math.abs(ride.speed) * 0.35 then
		ride.speed *= math.max(0, 1 - dt * 6)
	end
	ride.steer += (right - ride.steer) * math.min(1, dt * 9)
	ride.yaw -= ride.steer * math.rad(pace.Turn) * (1 - 0.3 * math.clamp(math.abs(ride.speed) / pace.Run, 0, 1)) * dt
	turned = CFrame.Angles(0, ride.yaw, 0)

	-- the ground under its whole body carries and tilts it
	local lift, normal = nil, UP
	if floor then
		local function at(x, z)
			local hit, p = under(x, z)
			return Vector3.new(p.X, if hit and math.abs(hit.Position.Y - floor) < R.Step + 0.5 then hit.Position.Y else floor, p.Z)
		end
		local f, b, l, r = at(0, -0.55), at(0, 0.55), at(-0.5, 0), at(0.5, 0)
		if surface then
			f, b = Vector3.new(0, surface, 0), Vector3.new(0, surface, 0)
		end
		if not wet then
			normal = (r - l):Cross(f - b).Unit
		end
		lift = math.max(floor, (f.Y + b.Y) / 2) + RISE - (if wet then R.Sink else 0)
	end
	if air > 0 then -- floating it does not lie along the ground: it noses down with speed and leans into its turns
		local push = math.clamp(ride.speed / H.Run, -0.4, 1)
		ride.tilt += (push - ride.tilt) * math.min(1, dt * 4)
		local float = (turned * CFrame.Angles(-math.rad(6 * ride.tilt) + math.sin(ride.clock * 1.3) * 0.012, 0, -math.rad(11) * ride.steer * math.clamp(math.abs(ride.speed) / H.Walk, 0.25, 1))).UpVector
		normal = normal:Lerp(float, air).Unit
	end
	ride.normal = (ride.normal + (normal - ride.normal) * math.min(1, dt * 9)).Unit
	local up
	if air > 0 then
		-- the same height over whatever is below and just ahead: sand, steps, rocks, water
		if floor then
			local top = math.max(floor, lift - RISE)
			for _, reach in { 0.6, 0.9 + math.abs(ride.speed) * 0.35 / S } do
				local hit = under(0, if ride.speed < 0 then reach else -reach)
				if hit and hit.Position.Y < position.Y + 1.5 then
					top = math.max(top, hit.Position.Y)
				end
			end
			local goal = top + RISE + (H.Height + math.sin(ride.clock * 2.3) * H.Bob) * air - (if wet then R.Sink * (1 - air) else 0)
			-- off a ledge it floats down, faster the higher it is: it never stays far off the ground
			up = math.clamp((goal - position.Y) * 7, -(H.Fall + math.max(0, position.Y - goal - 4) * 3), 22)
		else
			up = -H.Fall
		end
		ride.fall = math.min(0, up)
	elseif lift and position.Y - lift < 1.5 then
		up = math.clamp((lift - position.Y) * 13, -45, 32)
		ride.fall = math.min(0, up)
	else -- off an edge
		ride.fall = math.max(ride.fall - 110 * dt, -80)
		up = ride.fall
	end
	local look = turned.LookVector
	ride.move.VectorVelocity = look * ride.speed + UP * up
	local across = look:Cross(ride.normal).Unit
	ride.turn.CFrame = CFrame.fromMatrix(Vector3.zero, across, ride.normal, -(ride.normal:Cross(across)))
end)

-- the view turns with the scarab, so forward stays forward; the mouse still looks about freely
local seen
RunService:BindToRenderStep("ScarabCamera", Enum.RenderPriority.Camera.Value - 1, function()
	local root = ride and ride.root
	if not root or not root.Parent then
		seen = nil
		return
	end
	local look = root.CFrame.LookVector
	local yaw = math.atan2(-look.X, -look.Z)
	if seen then
		local turned = (yaw - seen + math.pi) % (2 * math.pi) - math.pi
		local camera = workspace.CurrentCamera
		if math.abs(turned) > 1e-5 and camera.CameraType == Enum.CameraType.Custom then
			camera.CFrame = CFrame.Angles(0, turned, 0) * camera.CFrame.Rotation + camera.CFrame.Position
		end
	end
	seen = yaw
end)
