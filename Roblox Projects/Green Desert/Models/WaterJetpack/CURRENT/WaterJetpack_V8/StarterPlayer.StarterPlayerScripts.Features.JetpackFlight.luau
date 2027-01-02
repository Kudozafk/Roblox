-- JetpackFlight: the one controller that flies the player's own water jetpack: keys, takeoff, hover, steering, banking
-- turns, height limits, landing and the flight camera. While it flies, one LinearVelocity and one AlignOrientation on the
-- HumanoidRootPart move the body and the Humanoid stands by (PlatformStand), so nothing else drives the character.
-- The server is told only takeoff, land and boost; it owns the water and decides what is watered
-- (ServerScriptService.Jetpack). What this screen shows is read from Shared.Jetpack.JetpackState.
--   Keys: Space take off / up, Left Ctrl down (to the ground: land), WASD, Shift boost.
--   Gamepad: A up, B down, left stick, L2 boost.  Touch: the jump button up, DOWN and BOOST buttons (JetpackHud).
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local shared = ReplicatedStorage.Shared:WaitForChild("Jetpack")
local Config = require(shared:WaitForChild("JetpackConfig"))
local Own = require(shared:WaitForChild("JetpackState"))
local StormSlow = require(ReplicatedStorage.Shared:WaitForChild("World"):WaitForChild("StormSlow"))
local remote = ReplicatedStorage:WaitForChild("WaterJetpackRemotes"):WaitForChild("Flight")

local player = Players.LocalPlayer
local FLAT = Vector3.new(1, 0, 1)
local controls
task.spawn(function()
	local ok, module = pcall(function()
		return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 30))
	end)
	controls = if ok and module then module:GetControls() else nil
end)

-- ---------- input ----------
local function down(key)
	return UserInputService:IsKeyDown(key)
end
local function pad(key)
	return UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, key)
end

local function upHeld()
	if UserInputService:GetFocusedTextBox() then
		return false
	end
	-- (2027-01-02) touch.up: worn, jumping is off and Roblox hides its jump button, so JetpackHud has its own
	if Own.touch.up or down(Enum.KeyCode.Space) or pad(Enum.KeyCode.ButtonA) then
		return true
	end
	local touch = controls and controls.touchJumpController
	return touch ~= nil and touch:GetIsJumping() == true
end

local function downHeld()
	return Own.touch.down or (not UserInputService:GetFocusedTextBox() and (down(Enum.KeyCode.LeftControl) or pad(Enum.KeyCode.ButtonB)))
end

local function boostHeld()
	return Own.touch.boost or (not UserInputService:GetFocusedTextBox() and (down(Enum.KeyCode.LeftShift) or down(Enum.KeyCode.RightShift) or pad(Enum.KeyCode.ButtonL2)))
end

-- right (X) and forward (Y), each -1 to 1
local function steer()
	local move = if controls then controls:GetMoveVector() else Vector3.zero
	return Vector2.new(math.clamp(move.X, -1, 1), math.clamp(-move.Z, -1, 1))
end

-- ---------- the world around ----------
local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Exclude
rays.IgnoreWater = false
rays.RespectCanCollide = true
local function floorAt(position)
	local hit = workspace:Raycast(position + Vector3.new(0, 2, 0), Vector3.new(0, -220, 0), rays)
	return if hit then hit.Position.Y else nil
end

local function toward(from, to, most)
	local gap = to - from
	return if gap.Magnitude <= most then to else from + gap.Unit * most
end

-- ---------- the jetpack in use ----------
local tool, character, humanoid, root
local drive, turner, anchor -- LinearVelocity, AlignOrientation, Attachment
local velocity, holdY, yaw = Vector3.zero, 0, 0
local climbing, upWas = false, false
local fieldWas
local field = 0
local jumpOff = false

-- (2026-12-27, owner: "lock the jetpack to 3rd person only") While the jetpack is worn the view is third person and stays so
-- (FirstPerson refuses to switch back); the player's own view returns when it comes off.
local viewBefore = nil -- nil: not locked
local function lockView()
	if not Config.ThirdPersonOnly or viewBefore ~= nil then
		return
	end
	viewBefore = player:GetAttribute("ThirdPerson") == true
	player:SetAttribute("ThirdPersonOnly", true)
	if viewBefore then
		return
	end
	player:SetAttribute("ThirdPerson", true)
	-- start from behind and above, looking down at the ground being watered
	local nearest, farthest = player.CameraMinZoomDistance, player.CameraMaxZoomDistance
	local zoom = math.clamp(Config.FlightCamera.zoom, nearest, farthest)
	player.CameraMinZoomDistance, player.CameraMaxZoomDistance = zoom, zoom
	local _, facing = root.CFrame:ToOrientation()
	workspace.CurrentCamera.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, facing, 0) * CFrame.Angles(math.rad(-Config.FlightCamera.pitch), 0, 0) * CFrame.new(0, 0, zoom)
	task.delay(0.15, function()
		if viewBefore == nil then
			return -- taken off again meanwhile: FirstPerson has set its own distances
		end
		player.CameraMinZoomDistance, player.CameraMaxZoomDistance = nearest, farthest
	end)
end
local function unlockView()
	if viewBefore == nil then
		return
	end
	local before = viewBefore
	viewBefore = nil
	player:SetAttribute("ThirdPersonOnly", nil)
	if not before then
		player:SetAttribute("ThirdPerson", false)
	end
end

local function setState(state)
	if Own.state ~= state then
		Own.state = state
		if Config.DebugMode or workspace:GetAttribute("JetpackDebug") == true then
			print(string.format("[Jetpack] %s (height %.1f, speed %.1f)", state, Own.height, (velocity * FLAT).Magnitude))
		end
	end
end

local function jumping(allowed)
	if humanoid and jumpOff == allowed then
		jumpOff = not allowed
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, allowed)
	end
end

local function feetOffset()
	return humanoid.HipHeight + root.Size.Y / 2
end

local function stopDriving()
	for _, inst in { drive, turner, anchor } do
		inst:Destroy()
	end
	drive, turner, anchor = nil, nil, nil
	if humanoid and humanoid.Parent then
		humanoid.PlatformStand = false
	end
	ContextActionService:UnbindAction("JetpackBoost")
end

-- Ends the flight. `grounded`: feet at the ground (a landing); otherwise the body just falls as it normally would.
local function finish(grounded, silent)
	if not Own.flying then
		return
	end
	Own.flying, Own.boost, Own.landed = false, false, os.clock()
	local alive = humanoid and humanoid.Parent and humanoid.Health > 0
	stopDriving()
	if alive then
		root.AssemblyLinearVelocity = velocity * FLAT * (if grounded then 0.35 else 0.8) + Vector3.new(0, math.min(velocity.Y, 0), 0)
		root.AssemblyAngularVelocity = Vector3.zero
		humanoid:ChangeState(if grounded then Enum.HumanoidStateType.Landed else Enum.HumanoidStateType.Freefall)
	end
	velocity = Vector3.zero
	Own.velocity = velocity
	if not silent then
		remote:FireServer("land")
	end
	setState(if tool then "LANDING" else "UNEQUIPPED")
end

local function takeOff()
	if Own.flying or not tool or not root or humanoid.Health <= 0 or humanoid.Sit or humanoid.SeatPart then
		return
	end
	if (tool:GetAttribute("Water") or 0) < Config.MinimumWaterToTakeoff then
		remote:FireServer("dry") -- the server answers with the game's own "Out of water" notice
		return
	end
	Own.flying, Own.since, climbing = true, os.clock(), true
	velocity = root.AssemblyLinearVelocity * FLAT * 0.4
	local _, facing = root.CFrame:ToOrientation()
	yaw = facing
	anchor = Instance.new("Attachment")
	anchor.Name = "JetpackDrive"
	anchor.Parent = root
	local mass = root.AssemblyMass
	drive = Instance.new("LinearVelocity")
	drive.Name = "JetpackVelocity"
	drive.Attachment0 = anchor
	drive.RelativeTo = Enum.ActuatorRelativeTo.World
	drive.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	drive.ForceLimitsEnabled = true
	drive.MaxForce = mass * 520 -- strong enough to fly crisply, weak enough that walls simply stop it
	drive.VectorVelocity = velocity
	drive.Parent = root
	turner = Instance.new("AlignOrientation")
	turner.Name = "JetpackTurn"
	turner.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turner.Attachment0 = anchor
	turner.MaxTorque = mass * 12000
	turner.Responsiveness = 70
	turner.CFrame = CFrame.Angles(0, yaw, 0)
	turner.Parent = root
	humanoid.PlatformStand = true
	-- while flying, Shift is the boost: taking it here first keeps Roblox's shift lock from switching too
	ContextActionService:BindActionAtPriority("JetpackBoost", function()
		return Enum.ContextActionResult.Sink
	end, false, 5000, Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift)
	remote:FireServer("takeoff")
	setState("ACTIVATING")
end

local function fly(dt)
	local now = os.clock()
	local here = root.Position
	local offset = feetOffset()
	rays.FilterDescendantsInstances = { character }
	local floor = floorAt(here) or (here.Y - 60)
	local height = here.Y - offset - floor
	Own.height = height
	local emergency = tool:GetAttribute("Flight") == "EMERGENCY"
	local move, up, sink = steer(), upHeld(), downHeld()
	local boost = boostHeld() and move.Y > 0.1 and not emergency
	if boost ~= Own.boost then
		Own.boost = boost
		remote:FireServer("boost", boost)
	end

	-- braced on the ground for a moment before the burst
	if now - Own.since < Config.ActivateTime then
		drive.VectorVelocity = Vector3.zero
		holdY = floor + offset + Config.HoverHeight
		return
	end

	-- where the player wants to go, seen from the camera
	local camera = workspace.CurrentCamera
	local look = camera.CFrame.LookVector * FLAT
	look = if look.Magnitude > 0.05 then look.Unit else (camera.CFrame.UpVector * FLAT).Unit
	local right = Vector3.new(-look.Z, 0, look.X)
	local top = if boost then Config.BoostSpeed else Config.FlightSpeed
	local wish = look * (if move.Y < 0 then move.Y * 0.65 else move.Y) + right * move.X * 0.85
	if wish.Magnitude > 1 then
		wish = wish.Unit
	end
	wish *= top
	if emergency then
		wish *= 0.35
	end
	wish *= StormSlow.share(player, here) -- (2027-01-01) a sandstorm slows flying like walking
	-- the edge of the map: the part of the speed that leads out fades away over the last 30 studs
	local low, high = Config.MapBounds.min, Config.MapBounds.max
	local function edge(speed, at, least, most)
		if speed > 0 then
			return if at > most then -8 else speed * math.clamp((most - at) / 30, 0, 1)
		elseif speed < 0 then
			return if at < least then 8 else speed * math.clamp((at - least) / 30, 0, 1)
		end
		return 0
	end
	wish = Vector3.new(edge(wish.X, here.X, low.X, high.X), 0, edge(wish.Z, here.Z, low.Y, high.Y))

	-- a wall stops the body: let the speed follow, so it never strains against it or shoots off when it clears
	local actual = root.AssemblyLinearVelocity
	if ((velocity - actual) * FLAT).Magnitude > 14 then
		velocity = velocity:Lerp(actual * FLAT + Vector3.new(0, velocity.Y, 0), 0.35)
	end
	local ground = velocity * FLAT
	local rate = if wish.Magnitude > ground.Magnitude - 0.5 then Config.Acceleration else Config.Deceleration
	ground = toward(ground, wish, rate * dt)

	-- up and down
	local climb
	local roof = floor + offset + Config.MaxFlightHeight
	if emergency then
		climbing = false
		climb = -Config.EmergencySpeed
	elseif climbing and not sink then
		-- the takeoff: a strong push that eases into the hover height
		local left = floor + offset + Config.HoverHeight - here.Y
		climb = math.clamp(left * 3.2, 3, Config.VerticalSpeed * 1.35)
		if left < 0.6 or now - Own.since > 2.2 then
			climbing = false
			holdY = here.Y + velocity.Y * 0.2
		end
	elseif up and not sink then
		climb = Config.VerticalSpeed * math.clamp((roof - here.Y) / 7, 0, 1)
		holdY = here.Y + velocity.Y * 0.22
	elseif sink then
		climbing = false
		climb = -Config.DescendSpeed
		holdY = here.Y + velocity.Y * 0.22
	else
		-- hold the height; ground rising ahead lifts the flight over it
		if ground.Magnitude > 5 then
			local ahead = floorAt(here + ground * 0.65 + Vector3.new(0, 14, 0)) or floor
			holdY = math.max(holdY, math.max(floor, ahead) + offset + Config.MinimumClearance)
		end
		holdY = math.min(holdY, math.max(roof, here.Y - 12))
		climb = math.clamp((holdY - here.Y) * 3, -11, Config.VerticalSpeed)
	end
	if climb < 0 then
		climb = math.max(climb, -math.max(4.5, height * 2.4)) -- slower near the ground: a soft touchdown
	end
	local rise = velocity.Y + math.clamp(climb - velocity.Y, -Config.VerticalAcceleration * dt, Config.VerticalAcceleration * (if climbing then 1.6 else 1) * dt)
	if rise > 4 and actual.Y < rise - 12 then
		rise = 0 -- something solid overhead
		holdY = here.Y
	end
	velocity = ground + Vector3.new(0, rise, 0)
	Own.velocity = velocity
	drive.VectorVelocity = velocity

	-- the body turns to where the camera looks once it moves (always, in first person)
	if move.Magnitude > 0.1 or player:GetAttribute("ThirdPerson") ~= true then
		local goal = math.atan2(-look.X, -look.Z)
		local gap = (goal - yaw + math.pi) % (2 * math.pi) - math.pi
		yaw += math.clamp(gap * (1 - math.exp(-dt * Config.TurnResponsiveness)), -5.2 * dt, 5.2 * dt)
	end
	turner.CFrame = CFrame.Angles(0, yaw, 0)

	-- touchdown
	if (sink or emergency) and height < 1 and now - Own.since > 0.6 then
		finish(true)
		return
	end

	local speed = ground.Magnitude
	local share = (tool:GetAttribute("Water") or 0) / math.max(tool:GetAttribute("Capacity") or 1, 1)
	if emergency then
		setState("EMERGENCY_DESCENT")
	elseif climbing then
		setState("TAKING_OFF")
	elseif tool:GetAttribute("Refilling") then
		setState("REFILLING")
	elseif share <= Config.LowWaterThreshold then
		setState("LOW_WATER")
	elseif rise > 5 then
		setState("ASCENDING")
	elseif rise < -5 then
		setState("DESCENDING")
	elseif speed < 5 then
		setState("HOVERING")
	elseif math.abs((math.atan2(-look.X, -look.Z) - yaw + math.pi) % (2 * math.pi) - math.pi) > 0.35 then
		setState("TURNING")
	elseif math.abs(move.X) > math.abs(move.Y) then
		setState("STRAFING")
	else
		setState("FLYING_FORWARD")
	end
end

RunService.PreSimulation:Connect(function(dt)
	if not tool then
		return
	end
	if not character.Parent or not root.Parent or humanoid.Health <= 0 or tool.Parent ~= character then
		finish(false)
		return
	end
	local up = upHeld()
	local pressed = up and not upWas
	upWas = up
	if Own.flying then
		if humanoid.Sit or not drive or not drive.Parent then
			finish(false)
		else
			fly(math.min(dt, 0.05))
		end
	else
		if pressed then
			takeOff()
		elseif os.clock() - Own.landed > 0.4 then
			setState(if tool:GetAttribute("Refilling") then "REFILLING" else "GROUNDED")
		end
	end
	-- Space is the takeoff while there is water for it; an empty jetpack leaves the normal jump
	jumping(not (tool and (tool:GetAttribute("Water") or 0) >= Config.MinimumWaterToTakeoff))
end)

-- a slightly wider view at boost speed
RunService:BindToRenderStep("JetpackCamera", Enum.RenderPriority.Camera.Value + 2, function(dt)
	local pace = if Own.flying then math.clamp(((velocity * FLAT).Magnitude - Config.FlightSpeed) / (Config.BoostSpeed - Config.FlightSpeed), 0, 1) else 0
	local before = field
	field += (pace * Config.BoostFieldOfView - field) * math.min(dt * 4, 1)
	if math.abs(field) < 0.02 then
		field = 0
	end
	if before == 0 and field == 0 then
		return
	end
	local camera = workspace.CurrentCamera
	if before == 0 then
		fieldWas = camera.FieldOfView
	end
	camera.FieldOfView = fieldWas + field
end)

remote.OnClientEvent:Connect(function(action)
	if action == "stop" then
		finish(false, true) -- the server did not allow it
	end
end)

-- ---------- putting it on and taking it off ----------
local function drop()
	if Own.flying then
		local held = tool
		tool = nil
		finish(false, held == nil)
	end
	jumping(true)
	unlockView()
	tool = nil
	Own.touch.up, Own.touch.down, Own.touch.boost = false, false, false
	setState("UNEQUIPPED")
end

local function onCharacter(new)
	drop()
	character = new
	humanoid = new:WaitForChild("Humanoid", 20)
	root = new:WaitForChild("HumanoidRootPart", 20)
	jumpOff = false
	if not humanoid or not root then
		return
	end
	local function wear(child)
		if child:IsA("Tool") and child:GetAttribute("WaterTool") == Config.ToolId then
			tool = child
			upWas = true -- a key already held does not take off
			if player:GetAttribute("ThirdPersonOnly") == true then -- the suit gives the view back a moment after it comes off
				task.delay(1, function()
					if tool == child then
						lockView()
					end
				end)
			else
				lockView()
			end
			setState("GROUNDED")
		end
	end
	new.ChildAdded:Connect(wear)
	new.ChildRemoved:Connect(function(child)
		if child == tool then
			drop()
		end
	end)
	humanoid.Died:Connect(drop)
	for _, child in new:GetChildren() do
		wear(child)
	end
end
player.CharacterAdded:Connect(onCharacter)
if player.Character then
	onCharacter(player.Character)
end
