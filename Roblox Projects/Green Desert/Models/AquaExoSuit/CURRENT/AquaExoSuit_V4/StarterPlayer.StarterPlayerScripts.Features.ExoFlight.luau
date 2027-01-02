-- ExoFlight (2027-01-01, owner: "able to fly around freely, even more freely than the jetpack"): this player's own Aqua Exo-Suit: every
-- control, the flight, the weapons of water, and the camera. It flies wherever the camera looks, up, down and sideways, as long as it likes;
-- water is only needed to make things grow. Everything that grows is decided by ServerScriptService.Exo.ExoServer.
--   Mouse: look. Left button: beam (hold). Right button or X: water bomb.
--   Keys: Space take off / up, Left Ctrl down (on into the ground: land), WASD, Shift boost, C roll, Z trail on and off, Left Alt frees the mouse.
--   A dive into the ground at speed is a slam.
--   Gamepad: R2 beam, L1 bomb, L2 boost, A up, B down, R3 roll, D-pad down trail. Touch: buttons (ExoHud).
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers run none of this
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local folder = Shared:WaitForChild("Exo")
local Config = require(folder:WaitForChild("ExoConfig"))
local State = require(folder:WaitForChild("ExoState"))
local Fx = require(folder:WaitForChild("ExoFx"))
local Sound = require(folder:WaitForChild("ExoSound"))
local Screen = require(folder:WaitForChild("ExoScreen"))
local Milestones = require(Shared:WaitForChild("Milestones"))
local StormSlow = require(Shared:WaitForChild("World"):WaitForChild("StormSlow"))
local remotes = ReplicatedStorage:WaitForChild("ExoRemotes")
local act, aimed = remotes:WaitForChild("Act"), remotes:WaitForChild("Aim")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local F = Config.Flight
local STUDIO = RunService:IsStudio()
local FLAT = Vector3.new(1, 0, 1)
local Key, PRIORITY = Enum.KeyCode, 6000
local clamp, exp, rad = math.clamp, math.exp, math.rad

local controls
task.spawn(function()
	local ok, module = pcall(function()
		return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 30))
	end)
	controls = if ok and module then module:GetControls() else nil
end)

local tool, character, humanoid, root
local drive, turner, anchor
local velocity = Vector3.zero
local since, landedAt, boostAt = 0, 0, 0
local upWas, jumpOff = false, false
local held = { beam = false, bomb = false, tapped = false } -- tapped: pressed since it was last looked at
local roll -- { at, side }
local holdUntil = 0
local bombHand = "R"
local sent = 0
local started = false -- the suit-up has ended once since it was put on

-- ---------- input ----------
local function typing()
	return UserInputService:GetFocusedTextBox() ~= nil
end
local function down(key)
	return UserInputService:IsKeyDown(key)
end
local function pad(key)
	return UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, key)
end
local function upHeld()
	if typing() then
		return false
	end
	if State.touch.up then
		return true -- (2027-01-02) the suit switches jumping off, and with it Roblox hides its jump button: ExoHud has its own
	end
	local touch = controls and controls.touchJumpController
	return down(Key.Space) or pad(Key.ButtonA) or (touch ~= nil and touch:GetIsJumping() == true)
end
local function downHeld()
	return State.touch.down or (not typing() and (down(Key.LeftControl) or pad(Key.ButtonB)))
end
local function boostHeld()
	return State.touch.boost or (not typing() and (down(Key.LeftShift) or down(Key.RightShift) or pad(Key.ButtonL2)))
end
local function steer() -- right (X) and forward (Y)
	local move = if controls then controls:GetMoveVector() else Vector3.zero
	return Vector2.new(clamp(move.X, -1, 1), clamp(-move.Z, -1, 1))
end

-- a menu is open: one of the game's own windows holds a button that is Modal (it frees the mouse), or Roblox's
local modals = {}
local function noteModal(thing)
	if thing:IsA("GuiButton") and thing.Modal then
		modals[thing] = true
	end
end
for _, thing in playerGui:GetDescendants() do
	noteModal(thing)
end
playerGui.DescendantAdded:Connect(noteModal)
playerGui.DescendantRemoving:Connect(function(thing)
	modals[thing] = nil
end)
local function seen(thing)
	while thing and thing ~= playerGui do
		if thing:IsA("GuiObject") and not thing.Visible or thing:IsA("ScreenGui") and not thing.Enabled then
			return false
		end
		thing = thing.Parent
	end
	return thing ~= nil
end
local function menuOpen()
	if player:GetAttribute("PanelOpen") == true or player:GetAttribute("BagOpen") == true then
		return true -- (UI.GameUI and the hotbar's backpack say so)
	end
	if GuiService.MenuIsOpen or typing() or GuiService.SelectedObject ~= nil or down(Key.LeftAlt) then
		return true
	end
	for thing in modals do
		if thing.Modal and seen(thing) then
			return true
		end
	end
	return false
end

-- ---------- the world around ----------
local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Exclude
rays.IgnoreWater = false
rays.RespectCanCollide = true
local function floorAt(position, up)
	local hit = workspace:Raycast(position + Vector3.new(0, up or 2, 0), Vector3.new(0, -360, 0), rays)
	if hit then
		return hit.Position.Y, hit.Material == Enum.Material.Water
	end
	return nil, false
end
local function feetOffset()
	return humanoid.HipHeight + root.Size.Y / 2
end
local function water()
	return if tool then tool:GetAttribute("Water") or 0 else 0
end
local function myBody()
	return State.bodies[player]
end

-- ---------- the view ----------
-- (as the jetpack does it) third person while it is worn; the player's own view comes back with the avatar
local viewBefore = nil
local view = { on = false, yaw = 0, pitch = rad(-8), zoom = 13, far = 13, side = 2.1, high = 0.9, wide = 0, clean = nil, mix = 1, from = nil, swing = 0 }
local fieldBefore
local leaving = 0
local function lockView()
	leaving += 1 -- (still taking the last one off: the view just stays)
	if viewBefore ~= nil then
		return
	end
	viewBefore = player:GetAttribute("ThirdPerson") == true
	local look = workspace.CurrentCamera.CFrame.LookVector
	view.yaw, view.pitch = math.atan2(-look.X, -look.Z), clamp(math.asin(clamp(look.Y, -1, 1)), rad(-40), rad(30))
	view.from = workspace.CurrentCamera.CFrame
	player:SetAttribute("ThirdPersonOnly", true)
	player:SetAttribute("ThirdPerson", true)
	fieldBefore = workspace.CurrentCamera.FieldOfView
	view.on = true
end
local function unlockView(now)
	if viewBefore == nil then
		return
	end
	if not now and root and root.Parent and humanoid.Health > 0 then -- the suit bursts off first, seen from here
		leaving += 1
		local mine = leaving
		task.delay(0.9, function()
			if leaving == mine then
				unlockView(true)
			end
		end)
		return
	end
	local before = viewBefore
	viewBefore = nil
	view.on, view.clean = false, nil
	Screen.rest()
	workspace.CurrentCamera.FieldOfView = fieldBefore or 70
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	player:SetAttribute("ThirdPersonOnly", nil)
	if not before then
		player:SetAttribute("ThirdPerson", false)
	end
end

UserInputService.InputChanged:Connect(function(input, processed)
	if view.on and not processed and input.UserInputType == Enum.UserInputType.MouseWheel then
		view.zoom = clamp(view.zoom - input.Position.Z * 1.6, 8, 26)
	end
end)

-- Roblox's own camera turns from the clean view of the last frame (no shake, no tilt), so sticks and fingers keep their feel
RunService:BindToRenderStep("ExoViewBefore", Enum.RenderPriority.Camera.Value - 2, function()
	if view.on and view.clean and workspace.CurrentCamera.CameraType == Enum.CameraType.Custom then
		workspace.CurrentCamera.CFrame = view.clean
	end
end)

local function smooth(x)
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
-- the suit-up seen from outside: low and circling while the plates fly in, shaken by the slam, and round to the face as the visor lights up
local function showView(body, here)
	local t = body.up.at
	local _, facing = root.CFrame:ToOrientation()
	local turn = 165 - 95 * smooth(t / 1.8) - 52 * smooth((t - 1.98) / 1.0)
	local far = 12 + 2.5 * smooth(t / 1.2) - 3.6 * smooth((t - 1.9) / 0.9) - 2.2 * smooth((t - 2.3) / 0.7)
	local high = 4.5 - 3.2 * smooth(t / 1.3) + 1.7 * smooth((t - 2.1) / 0.8)
	local up = 2.8 + 2.4 * smooth(t / 1.2) * (1 - smooth((t - 1.72) / 0.2)) + 0.6 * smooth((t - 2.8) / 0.5)
	local middle = here + Vector3.new(0, up, 0)
	if not view.round or t < view.roundAt then -- round the side with more room
		local best = -1
		for _, side in { 1, -1 } do
			local free = 0
			for _, a in { 110, 70, 40, 18 } do
				local out = CFrame.Angles(0, facing + rad(180 + a * side), 0):VectorToWorldSpace(Vector3.new(0, 0.15, 14))
				local hit = workspace:Raycast(here + Vector3.new(0, 3, 0), out, rays)
				free += if hit then hit.Distance else 14
			end
			if free > best + 2 then
				best, view.round = free, side
			end
		end
	end
	view.roundAt = t
	local way = CFrame.Angles(0, facing + rad(180 + turn * view.round), 0):VectorToWorldSpace(Vector3.new(0, 0, far))
	-- (facing + 180: seen from the front at a turn of 0)
	local eye = here + way + Vector3.new(0, high, 0)
	local hit = workspace:Raycast(middle, eye - middle, rays)
	if hit then
		eye = hit.Position - (eye - middle).Unit * 0.6
	end
	return CFrame.lookAt(eye, middle)
end

RunService:BindToRenderStep("ExoView", Enum.RenderPriority.Camera.Value + 2, function(dt)
	if not view.on or not root or not root.Parent then
		return
	end
	local camera = workspace.CurrentCamera
	local shake = Screen.step(dt)
	if camera.CameraType ~= Enum.CameraType.Custom then
		view.clean = nil -- something else shows the player something
		State.free = true
		return
	end
	State.free = menuOpen() or tool == nil
	rays.FilterDescendantsInstances = { character, Fx.place }
	UserInputService.MouseBehavior = if State.free then Enum.MouseBehavior.Default else Enum.MouseBehavior.LockCenter
	local last = UserInputService:GetLastInputType()
	if last == Enum.UserInputType.Touch or last.Name:find("Gamepad") then
		if view.clean then
			local look = camera.CFrame.LookVector
			view.yaw, view.pitch = math.atan2(-look.X, -look.Z), math.asin(clamp(look.Y, -1, 1))
		end
	elseif not State.free then
		local delta = UserInputService:GetMouseDelta()
		local feel = rad(0.36) * camera.FieldOfView / 70
		view.yaw -= delta.X * feel
		view.pitch -= delta.Y * feel * 0.85
	end
	view.pitch = clamp(view.pitch, rad(-84), rad(80))
	local turn = CFrame.Angles(0, view.yaw, 0) * CFrame.Angles(view.pitch, 0, 0)
	State.look = turn.LookVector

	local speed = if State.flying then velocity.Magnitude else 0
	local fast = clamp((speed - F.Cruise * 0.6) / (F.Boost - F.Cruise * 0.6), 0, 1)
	local aiming = State.beam ~= nil
	local raised = if State.bombStage == "charge" then State.bombShare else 0
	local far = view.zoom * (1 + fast * 0.28 + raised * 0.3) * (if aiming then 0.82 else 1)
	view.far += (far - view.far) * (1 - exp(-dt * 5))
	view.side += ((if aiming then 2.9 else 2.1 + raised * 2.6) - view.side) * (1 - exp(-dt * 6))
	local here = root.Position - Vector3.new(0, feetOffset(), 0)
	local pivot = here + Vector3.new(0, 4.6, 0)
	view.high += ((if State.flying then 1.2 + fast * 1.9 else 0.9) - view.high) * (1 - exp(-dt * 4)) -- from a little above: the jets do not hide the body
	local shoulder = pivot + turn.RightVector * view.side + turn.UpVector * view.high
	local blocked = workspace:Spherecast(pivot, 0.5, shoulder - pivot, rays)
	if blocked then
		shoulder = pivot + (shoulder - pivot).Unit * math.max(0, blocked.Distance - 0.1)
	end
	local back = workspace:Spherecast(shoulder, 0.45, -turn.LookVector * view.far, rays)
	local reach = if back then math.max(1.5, back.Distance - 0.2) else view.far
	view.reach = if view.reach and view.reach < reach then view.reach + (reach - view.reach) * (1 - exp(-dt * 7)) else reach
	local clean = CFrame.new(shoulder - turn.LookVector * view.reach) * turn
	view.clean = clean

	-- where the middle of the screen points
	local from = shoulder
	local hit = workspace:Raycast(from, turn.LookVector * Config.Beam.Range, rays)
	State.aim = if hit then hit.Position else from + turn.LookVector * Config.Beam.Range
	State.aimSolid = hit ~= nil

	local body = if tool then myBody() else nil
	view.swing += ((if State.flying and body then -body.turning * 1.5 - (body.bank or 0) * 0.06 else 0) - view.swing) * (1 - exp(-dt * 5))
	local shown = clean * CFrame.Angles(0, 0, rad(clamp(view.swing, -9, 9)))
	if body and body.up then
		local t = body.up.at
		local show = showView(body, here)
		view.fromShare = (view.fromShare or 0) + dt / 0.35
		if view.fromShare < 1 and view.from then
			show = view.from:Lerp(show, smooth(view.fromShare))
		end
		shown = show:Lerp(shown, smooth((t - 3.05) / 0.62))
	else
		view.fromShare = 0
	end
	local eye = STUDIO and workspace:GetAttribute("ExoEye") -- (Studio only: a place beside the suit to look at it from)
	if typeof(eye) == "CFrame" then
		shown = CFrame.new(here) * CFrame.Angles(0, view.yaw, 0) * eye
	end
	camera.CFrame = shown * shake
	camera.Focus = CFrame.new(pivot)
	-- the light goes as it does for the Terraformer's beam
	Screen.hush(if State.beam == "fire" then 0.6 elseif State.beam then clamp((os.clock() - State.beamSince) / Config.Beam.Charge, 0, 1) * 0.7 elseif State.bombStage == "charge" then 0.2 + 0.7 * State.bombShare elseif State.bombStage == "throw" then 0.9 else 0)
	local wide = fast * 22 + (if aiming then -5 else 0)
	view.wide += (wide - view.wide) * (1 - exp(-dt * 5))
	camera.FieldOfView = clamp((fieldBefore or 70) + view.wide + Screen.kick, 40, 112)
end)

-- ---------- flying ----------
local function jumping(allowed)
	if humanoid and jumpOff == allowed then
		jumpOff = not allowed
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, allowed)
	end
end

local function still(on) -- held in place (suit-up, slam)
	if root and root.Parent and root.Anchored ~= on then
		root.Anchored = on
		if not on then
			root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
		end
	end
	State.locked = on
end

local function setBoost(on)
	if State.boost ~= on then
		State.boost = on
		act:FireServer("boost", on)
	end
end

-- how: "land" (feet at the ground), "slam", "drop" (it just falls)
local function finish(how, silent)
	if not State.flying then
		return
	end
	State.hard = how == "slam"
	State.flying, landedAt = false, os.clock()
	setBoost(false)
	for _, inst in { drive, turner, anchor } do
		inst:Destroy()
	end
	drive, turner, anchor = nil, nil, nil
	roll = nil
	local alive = humanoid and humanoid.Parent and humanoid.Health > 0
	if alive then
		humanoid.PlatformStand = false
		root.AssemblyAngularVelocity = Vector3.zero
		root.AssemblyLinearVelocity = if how == "drop" then velocity * 0.7 elseif how == "land" then velocity * FLAT * 0.4 else Vector3.zero
		humanoid:ChangeState(if how == "drop" then Enum.HumanoidStateType.Freefall else Enum.HumanoidStateType.Landed)
	end
	velocity = Vector3.zero
	State.velocity = velocity
	if not silent then
		act:FireServer("flight", false)
	end
	if how == "slam" and alive then
		act:FireServer("slam")
		holdUntil = os.clock() + 0.72
		local feet = root.Position - Vector3.new(0, feetOffset(), 0)
		local floor = floorAt(feet + Vector3.new(0, 2, 0))
		if floor then
			root.CFrame += Vector3.new(0, floor - feet.Y, 0)
			feet = Vector3.new(feet.X, floor, feet.Z)
		end
		still(true)
		Sound.play("LandHard", root)
		Fx.slam(feet, true)
		Screen.shake(1)
		Screen.punch(14)
		local body = myBody()
		task.delay(0.02, function()
			Screen.impact(feet + Vector3.new(0, 2, 0), body, 3)
		end)
	end
end

local function takeOff(burst)
	if State.flying or not tool or not root or humanoid.Health <= 0 or humanoid.Sit or humanoid.SeatPart or os.clock() < holdUntil then
		return
	end
	State.flying, State.hard, since = true, false, os.clock() - (if burst then 0 else 0.5)
	velocity = root.AssemblyLinearVelocity * (if burst then FLAT * 0.4 else Vector3.one * 0.5)
	anchor = Instance.new("Attachment")
	anchor.Name = "ExoDrive"
	anchor.Parent = root
	local mass = root.AssemblyMass
	drive = Instance.new("LinearVelocity")
	drive.Name = "ExoVelocity"
	drive.Attachment0 = anchor
	drive.RelativeTo = Enum.ActuatorRelativeTo.World
	drive.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	drive.ForceLimitsEnabled = true
	drive.MaxForce = mass * 1100
	drive.VectorVelocity = velocity
	drive.Parent = root
	turner = Instance.new("AlignOrientation")
	turner.Name = "ExoTurn"
	turner.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turner.Attachment0 = anchor
	turner.MaxTorque = mass * 15000
	turner.Responsiveness = 60
	turner.CFrame = CFrame.Angles(0, view.yaw, 0)
	turner.Parent = root
	humanoid.PlatformStand = true
	act:FireServer("flight", true)
end

local function startRoll()
	local now = os.clock()
	if not State.flying or roll or now - State.rollAt < F.RollCooldown then
		return
	end
	State.rollAt = now
	local side = if steer().X < -0.1 then -1 else 1
	roll = { at = now, side = side }
	local body = myBody()
	if body then
		body:roll(side)
		Sound.play("Boost", body.root, 0.5, 1.35)
	end
	Screen.punch(5)
	act:FireServer("roll", side)
end

local function fly(dt)
	local now = os.clock()
	local here = root.Position
	local offset = feetOffset()
	rays.FilterDescendantsInstances = { character, Fx.place }
	local floor, pool = floorAt(here)
	floor = floor or here.Y - 200
	local height = here.Y - offset - floor
	State.height = height
	local age = now - since
	if age < 0.16 then -- down into the knees first
		drive.VectorVelocity = Vector3.zero
		return
	end
	local move, up, sink = steer(), upHeld(), downHeld()
	if State.free then
		up, sink = up and not GuiService.MenuIsOpen, sink and not GuiService.MenuIsOpen
	end
	local boost = boostHeld()
	local look = State.look
	local right = Vector3.new(-look.Z, 0, look.X)
	right = if right.Magnitude > 0.05 then right.Unit else CFrame.Angles(0, view.yaw, 0).RightVector
	local wish = look * (if move.Y < 0 then move.Y * 0.75 else move.Y) + right * move.X * 0.9
	if wish.Magnitude > 1 then
		wish = wish.Unit
	end
	if boost and wish.Magnitude < 0.1 and not up and not sink then
		wish = look -- Shift alone: straight ahead
	end
	local top = if boost then F.Boost else F.Cruise
	wish *= top
	if up then
		wish += Vector3.new(0, F.Vertical * (if boost then 2.2 else 1), 0)
	elseif sink then
		wish -= Vector3.new(0, F.Vertical * (if boost then 2.8 else 1), 0)
	end
	if wish.Magnitude > top then
		wish = wish.Unit * top
	end
	local boosting = boost and wish.Magnitude > 20
	if boosting and not State.boost then
		if now - boostAt > 0.5 then
			velocity += wish.Unit * 34 -- the kick
		end
		boostAt = now
	end
	setBoost(boosting)
	wish *= StormSlow.share(player, here)

	-- the edge of the map and the ceiling: what leads out fades away
	local function edge(speed, at, least, most, soft)
		if speed > 0 then
			return if at > most then -10 else speed * clamp((most - at) / soft, 0, 1)
		elseif speed < 0 then
			return if at < least then 10 else speed * clamp((at - least) / soft, 0, 1)
		end
		return 0
	end
	local low, high = F.MapBounds.min, F.MapBounds.max
	wish = Vector3.new(edge(wish.X, here.X, low.X, high.X, 50), if wish.Y > 0 then edge(wish.Y, here.Y, -1e4, F.Ceiling, 40) else wish.Y, edge(wish.Z, here.Z, low.Y, high.Y, 50))

	-- a wall stops the body: the speed follows, so it does not strain against it
	local actual = root.AssemblyLinearVelocity
	if (velocity - actual).Magnitude > 22 and age > 0.3 then
		velocity = velocity:Lerp(actual, 0.3)
	end
	local rate = if wish.Magnitude < 4 then F.Brake elseif State.boost then F.BoostSteer else F.Steer
	velocity = velocity:Lerp(wish, 1 - exp(-dt * rate))
	if age < 0.62 and not sink then -- the take-off
		velocity = Vector3.new(velocity.X, math.max(velocity.Y, 64 * (1 - (age - 0.16) / 0.62)), velocity.Z)
	end

	-- the ground: it is only touched on purpose
	local diving = (sink or velocity.Y < -14 and wish.Y < -0.58 * wish.Magnitude) and not pool -- (looking a little down only skims the ground)
	if not diving then
		local clear = if pool then 2.6 else 2.4
		local need = floor + clear
		local pace = velocity * FLAT
		if pace.Magnitude > 6 then
			for _, ahead in { 0.12, 0.3 } do
				local front, wetFront = floorAt(here + pace * ahead, 12)
				if front and front - (here.Y - offset) < 16 then
					need = math.max(need, front + (if wetFront then 2.6 else 2.4))
				end
			end
		end
		local gap = need - (here.Y - offset)
		if gap > 0 then
			velocity = Vector3.new(velocity.X, math.max(velocity.Y, math.min(gap * 7, 70)), velocity.Z)
		elseif velocity.Y < 0 then
			velocity = Vector3.new(velocity.X, math.max(velocity.Y, gap * 9), velocity.Z)
		end
	elseif height < 1.3 + math.max(0, -velocity.Y * dt) and age > 0.5 and velocity.Y < 1 then
		State.velocity = velocity
		finish(if -velocity.Y > F.HardLanding then "slam" else "land")
		return
	elseif sink and not boost and velocity.Y < 0 then
		velocity = Vector3.new(velocity.X, math.max(velocity.Y, -math.max(9, height * 3.2)), velocity.Z) -- a soft touchdown
	end
	local push = velocity
	if roll then
		local p = (now - roll.at) / F.RollSeconds
		if p >= 1 then
			roll = nil
		else
			push += right * roll.side * F.RollSpeed * (1 - p) ^ 0.6
		end
	end
	State.velocity, State.speed = push, push.Magnitude
	drive.VectorVelocity = push
	turner.CFrame = CFrame.Angles(0, view.yaw, 0)
end

-- ---------- beam and bombs ----------
local function stopBeam()
	if State.beam then
		State.beam = nil
		act:FireServer("beam", false)
	end
end
local bombs -- (below)
local function emptyHanded()
	local now = os.clock()
	if now - (State.emptyAt or 0) > 0.6 then
		State.emptyAt = now -- (ExoHud shows it)
		Sound.play("Empty", root)
	end
end
-- where a bomb from there must go to come down where the middle of the screen points
local function throwTo(origin)
	local B = Config.Bomb
	local way = State.aim - origin
	if State.aimSolid then
		local t = clamp(way.Magnitude / B.Speed, 0.16, 2.4)
		return way / t + Vector3.new(0, 0.5 * B.Gravity * t, 0)
	end
	return way.Unit * B.Speed + Vector3.new(0, 14, 0) + velocity * 0.6
end
local function launch(body, origin, which, power)
	if (origin - root.Position).Magnitude > 20 then
		origin = root.Position + State.look * 3
	end
	local speed = throwTo(origin)
	act:FireServer("bomb", origin, speed, which, power)
	Screen.shake(0.16 + 0.16 * power)
	Screen.punch(5 + 9 * power)
	Fx.bomb(origin, speed, character, true, power, function(at)
		if tool and (at - root.Position).Magnitude < 220 then
			Screen.impact(at, State.bodies[player], 3)
		end
	end)
end
-- a click: a small one from either hand. Held: it grows over the raised hand (State.bombStage "charge", State.bombShare) and flies when let go.
local function dropBomb()
	if State.bombStage == "charge" then
		act:FireServer("charge", false)
	end
	State.bombStage, State.bombShare = nil, 0
end
function bombs(now, ready)
	local B = Config.Bomb
	local press = held.bomb or State.touch.bomb
	local tapped = held.tapped
	held.tapped = false
	local body = myBody()
	if State.bombStage == nil then
		if not ready or State.beam or not body or not (press or tapped) or now < holdUntil or now - State.bombAt < B.Cooldown * Milestones.pace(player) then
			return
		end
		if water() <= 0 then
			emptyHanded()
			held.bomb, State.touch.bomb = false, false
			return
		end
		State.bombStage, State.bombSince, State.bombShare = "press", now, 0
	end
	if not body or (not ready and State.bombStage ~= "throw") then
		dropBomb()
		return
	end
	if State.bombStage == "press" then
		if press and now - State.bombSince > B.Hold then
			State.bombStage, State.bombSince = "charge", now
			act:FireServer("charge", true)
		elseif not press then
			State.bombStage, State.bombAt = nil, now
			bombHand = if bombHand == "R" then "L" else "R"
			local which = bombHand
			body:bomb(which)
			Fx.gather(body, which, 0.27)
			Sound.play("BombThrow", root)
			task.delay(0.27, function()
				if tool and not body.gone and body.world.Chest then
					launch(body, body:at("Bomb" .. which).Position, which, 0)
				end
			end)
		end
	elseif State.bombStage == "charge" then
		local most = clamp((water() - B.Cost) / (B.BigCost - B.Cost), 0, 1) -- no bigger than there is water for
		State.bombShare = clamp((now - State.bombSince) / (B.Charge * Milestones.pace(player)), 0, most)
		State.bombFull = State.bombShare >= most
		if not press and now - State.bombSince > 0.2 then
			State.bombStage, State.bombAt = "throw", now
			local power = State.bombShare
			body:hurl()
			Sound.play("BombHurl", root, 0.75 + 0.35 * power, 1.1 - 0.15 * power)
			task.delay(0.19, function()
				local thrown = State.bombStage == "throw"
				State.bombStage, State.bombShare = nil, 0
				if thrown and tool and not body.gone and body.world.Chest then
					local small, big = B.Orb[1], B.Orb[2]
					launch(body, (body:ball(small + (big - small) * power)), "R", power)
				end
			end)
		end
	end
end
local function weapons()
	local now = os.clock()
	local ready = State.ready and not State.free and humanoid.Health > 0
	local beam = ready and (held.beam or State.touch.beam) and now > holdUntil and State.bombStage == nil
	if beam and not State.beam then
		if water() <= 0 then
			emptyHanded()
			held.beam, State.touch.beam = false, false
		else
			State.beam, State.beamSince = "charge", now
			act:FireServer("beam", true)
		end
	elseif State.beam then
		if not beam or water() <= 0 then
			if water() <= 0 then
				emptyHanded()
				held.beam = false
			end
			stopBeam()
		elseif State.beam == "charge" and now - State.beamSince >= Config.Beam.Charge then
			State.beam = "fire"
		end
	end
	if State.beam and now - sent > 1 / 15 then
		sent = now
		aimed:FireServer(State.aim)
	end
	bombs(now, ready)
end

-- facing where it aims while it stands or walks
local facer
local function face(on)
	if on and not facer and root then
		facer = Instance.new("AlignOrientation")
		facer.Name = "ExoFace"
		facer.Mode = Enum.OrientationAlignmentMode.OneAttachment
		facer.Attachment0 = root:FindFirstChild("RootAttachment") or root:FindFirstChildOfClass("Attachment")
		facer.MaxTorque = root.AssemblyMass * 9000
		facer.Responsiveness = 45
		facer.Parent = root
		humanoid.AutoRotate = false
	elseif not on and facer then
		facer:Destroy()
		facer = nil
		if humanoid and humanoid.Parent then
			humanoid.AutoRotate = true
		end
	end
	if facer then
		facer.CFrame = CFrame.Angles(0, view.yaw, 0)
	end
end

RunService.PreSimulation:Connect(function(dt)
	if not tool then
		return
	end
	if not character.Parent or not root.Parent or humanoid.Health <= 0 or tool.Parent ~= character then
		finish("drop")
		return
	end
	local now = os.clock()
	local body = myBody()
	-- the suit-up: standing still until it is over
	local dressing = body == nil and now - State.putOn < 1.5 or body ~= nil and body.up ~= nil and body.up.at < Config.SuitUp - 0.25
	State.ready = not dressing
	local up = upHeld()
	local pressed = up and not upWas
	upWas = up
	if dressing then
		still(true)
		return
	elseif not started then
		started = true
		still(false)
		local floor = floorAt(root.Position)
		if not floor or root.Position.Y - feetOffset() - floor > 5 then
			takeOff(false) -- put on in the air: it stays there
		end
	end
	if State.locked and now > holdUntil then
		still(false)
	end
	if State.flying then
		if humanoid.Sit or not drive or not drive.Parent then
			finish("drop")
		else
			fly(math.min(dt, 0.05))
		end
	elseif not State.locked then
		if pressed and not State.free then
			takeOff(humanoid.FloorMaterial ~= Enum.Material.Air)
		end
		State.velocity, State.speed = root.AssemblyLinearVelocity, (root.AssemblyLinearVelocity * FLAT).Magnitude
		State.height = 0
	end
	face(not State.flying and not State.locked and (State.beam ~= nil or State.bombStage ~= nil or now - State.bombAt < 0.7))
	jumping(false) -- Space is the take-off
	weapons()
end)

-- ---------- keys ----------
local function onKey(name, state, input)
	local began = state == Enum.UserInputState.Begin
	if name == "ExoBeam" then
		held.beam = began
	elseif name == "ExoBomb" then
		held.bomb = began
		held.tapped = held.tapped or began
	elseif name == "ExoRoll" and began then
		startRoll()
	elseif name == "ExoTrail" and began and tool then
		local on = tool:GetAttribute("Trail") ~= true
		act:FireServer("trail", on)
		Sound.play("Servo", root)
	end
	return Enum.ContextActionResult.Sink
end
local BOUND = { ExoBomb = { Key.X, Key.ButtonL1 }, ExoBeam = { Key.ButtonR2 }, ExoRoll = { Key.C, Key.ButtonR3 }, ExoTrail = { Key.Z, Key.DPadDown }, ExoHold = { Key.LeftShift, Key.RightShift, Key.ButtonL2, Key.ButtonB } }
local function bind(on)
	for name, keys in BOUND do
		if on then
			ContextActionService:BindActionAtPriority(name, onKey, false, PRIORITY, table.unpack(keys))
		else
			ContextActionService:UnbindAction(name)
		end
	end
end
UserInputService.InputBegan:Connect(function(input, processed)
	if not tool or processed or State.free then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		held.beam = true
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		held.bomb, held.tapped = true, true
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		held.beam = false
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		held.bomb = false
	end
end)
State.roll = startRoll
function State.trail() -- (2027-01-02) the touch button
	onKey("ExoTrail", Enum.UserInputState.Begin)
end

-- ---------- on and off ----------
local function drop()
	if not tool then
		return
	end
	stopBeam()
	State.bombStage, State.bombShare = nil, 0
	finish("drop", true)
	still(false)
	face(false)
	jumping(true)
	bind(false)
	unlockView(false)
	tool = nil
	held.beam, held.bomb, held.tapped = false, false, false
	for name in State.touch do
		State.touch[name] = false
	end
	State.worn, State.tool, State.ready, State.velocity = false, nil, false, Vector3.zero
end

local function onCharacter(new)
	drop()
	unlockView(true)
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
			started = false
			upWas = true
			State.putOn = os.clock()
			State.worn, State.tool, State.ready = true, child, false
			lockView()
			bind(true)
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
State.putOn = 0
player.CharacterAdded:Connect(onCharacter)
if player.Character then
	onCharacter(player.Character)
end
