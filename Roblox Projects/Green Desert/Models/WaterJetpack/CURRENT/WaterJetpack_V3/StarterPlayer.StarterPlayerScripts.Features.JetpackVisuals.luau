-- JetpackVisuals: every worn water jetpack on this screen (one's own and other players'): poses the body with the flying
-- animations (Shared.Jetpack.JetpackPoses), turns the thrusters, and runs the effects (JetpackEffects). The poses follow
-- how each player is really moving, so nothing about them is sent over the network but the tool's Flight attribute.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local shared = ReplicatedStorage.Shared:WaitForChild("Jetpack")
local Config = require(shared:WaitForChild("JetpackConfig"))
local Poses = require(shared:WaitForChild("JetpackPoses"))
local Effects = require(shared:WaitForChild("JetpackEffects"))
local Own = require(shared:WaitForChild("JetpackState"))

local player = Players.LocalPlayer
local FLAT = Vector3.new(1, 0, 1)
local views = {} -- [tool] = view
local holder = Instance.new("Folder")
holder.Name = "JetpackVisuals"
holder.Parent = workspace

-- R6 bodies have fewer joints, under other names
local R6 = { Root = "RootJoint", RightShoulder = "Right Shoulder", LeftShoulder = "Left Shoulder", RightHip = "Right Hip", LeftHip = "Left Hip", Neck = "Neck" }
local JOINTS = { "Root", "Waist", "Neck", "RightShoulder", "LeftShoulder", "RightElbow", "LeftElbow", "RightHip", "LeftHip", "RightKnee", "LeftKnee", "RightAnkle", "LeftAnkle" }

-- the body's joints: { [name] = { joint, turn } }; `turn` is the joint's own frame, so one pose fits every rig
local function jointsOf(character)
	local found, r6 = {}, character:FindFirstChild("Torso") ~= nil
	for _, d in character:GetDescendants() do
		if (d:IsA("Motor6D") or d:IsA("AnimationConstraint")) and not d:FindFirstAncestorWhichIsA("Tool") and not d:FindFirstAncestorWhichIsA("Accessory") then
			found[d.Name] = found[d.Name] or d
		end
	end
	local joints, count = {}, 0
	for _, name in JOINTS do
		local joint = found[if r6 then R6[name] or "" else name]
		if joint then
			local turn = if joint:IsA("Motor6D") then joint.C0.Rotation elseif joint.Attachment0 then joint.Attachment0.CFrame.Rotation else CFrame.identity
			joints[name] = { joint = joint, turn = turn, back = turn:Inverse() }
			count += 1
		end
	end
	return joints, count >= (if r6 then 6 else 13)
end

local function remove(tool)
	local view = views[tool]
	views[tool] = nil
	if view then
		for _, c in view.connections do
			c:Disconnect()
		end
		view.effects:destroy()
	end
end

local function add(tool, character)
	local pack = tool:WaitForChild("Backpack", 15)
	if not pack or views[tool] or tool.Parent ~= character then
		return
	end
	for _, name in { "PackHandle", "ThrusterNozzle_Left", "ThrusterNozzle_Right", "ThrusterHousing_Left", "ThrusterHousing_Right", "ThrusterInnerRing_Left", "ThrusterInnerRing_Right",
		"StatusLight_Left", "StatusLight_Right", "TankWater_Left", "TankWater_Right", "TankWaterSurface", "TankGaugeScreen" } do
		if not pack:WaitForChild(name, 10) then
			return
		end
	end
	if views[tool] or tool.Parent ~= character then
		return
	end
	local joints, whole = jointsOf(character)
	local view = {
		tool = tool, character = character, mine = character == player.Character, joints = joints, whole = whole, retry = 0, weights = {}, on = 0, clock = math.random() * 9, connections = {},
		velocity = Vector3.zero, turn = 0, tookOff = -10, landedAt = -10, flying = false, level = (tool:GetAttribute("Water") or 0) / math.max(tool:GetAttribute("Capacity") or 1, 1),
		gimbals = { pack.ThrusterHousing_Left.ThrusterGimbal_Left, pack.ThrusterHousing_Right.ThrusterGimbal_Right }, pitch = 0, lean = Vector3.zero, slosh = Vector3.zero,
		straps = { pack:FindFirstChild("ShoulderStrap_Left"), pack:FindFirstChild("ShoulderStrap_Right"), pack:FindFirstChild("WaistStrap") },
	}
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	view.effects = Effects.new(pack, holder)
	views[tool] = view
	-- a death breaks the body's joints, the pack's too: everything ends there (a respawn starts afresh)
	table.insert(view.connections, humanoid.Died:Connect(function()
		remove(tool)
	end))
	table.insert(view.connections, tool:GetAttributeChangedSignal("RefillsDone"):Connect(function()
		view.effects:refillDone()
	end))
	table.insert(view.connections, tool.AncestryChanged:Connect(function()
		if tool.Parent ~= character then
			remove(tool)
		end
	end))
end

local function watch(who)
	local function onCharacter(character)
		local function check(child)
			if child:IsA("Tool") and child:GetAttribute("WaterTool") == Config.ToolId then
				task.spawn(add, child, character)
			end
		end
		character.ChildAdded:Connect(check)
		for _, child in character:GetChildren() do
			check(child)
		end
	end
	who.CharacterAdded:Connect(onCharacter)
	if who.Character then
		onCharacter(who.Character)
	end
end
Players.PlayerAdded:Connect(watch)
for _, who in Players:GetPlayers() do
	task.spawn(watch, who)
end

-- how much of each state, from how the player is moving
local function choose(view, root, now, emergency)
	local since = now - view.tookOff
	if emergency then
		return { EMERGENCY_DESCENT = 1 }
	end
	local moving = root.CFrame:VectorToObjectSpace(view.velocity)
	local ahead, side, up = -moving.Z / Config.FlightSpeed, moving.X / Config.FlightSpeed, moving.Y / Config.VerticalSpeed
	local want = { FLY_FORWARD = math.clamp(ahead * 1.05, 0, 1.12), FLY_BACKWARD = math.clamp(-ahead * 1.5, 0, 1), STRAFE_RIGHT = math.clamp(side * 1.25, 0, 1), STRAFE_LEFT = math.clamp(-side * 1.25, 0, 1) }
	local sharp = math.clamp((math.abs(view.turn) - 0.9) / 1.6, 0, 1) * math.clamp(math.max(ahead, 0) * 1.6 + 0.15, 0, 1)
	local busy = 0
	for name, w in want do
		want[name] = w * (1 - sharp)
		busy += want[name]
	end
	want[if view.turn < 0 then "SHARP_TURN_RIGHT" else "SHARP_TURN_LEFT"] = sharp
	busy += sharp
	if busy > 1.12 then
		for name, w in want do
			want[name] = w / busy
		end
		busy = 1
	end
	local rest = math.max(1 - busy, 0)
	local climb = math.clamp(math.abs(up) * 1.3, 0, 1)
	want[if up > 0 then "ASCEND" else "DESCEND"] = rest * climb
	want.HOVER = rest * (1 - climb)
	-- the takeoff braces first, then opens into the climb
	local launch = 1 - math.clamp((since - Config.ActivateTime - 0.35) / 0.55, 0, 1)
	if launch > 0 then
		for name, w in want do
			want[name] = w * (1 - launch)
		end
		want.TAKEOFF = launch
	end
	return want
end

local function targetOf(joint, degrees, bob)
	local turn = CFrame.Angles(math.rad(degrees.X), math.rad(degrees.Y), math.rad(degrees.Z))
	if bob then
		turn += Vector3.new(0, bob, 0)
	end
	return joint.back * turn * joint.turn
end

-- before physics and after the animations: the flying pose goes over the walking one
RunService.PreSimulation:Connect(function(dt)
	local now = os.clock()
	local camera = workspace.CurrentCamera
	for tool, view in views do
		local root = view.character:FindFirstChild("HumanoidRootPart")
		if not root then
			continue
		end
		local flight = tool:GetAttribute("Flight")
		local flying = if view.mine then Own.flying else flight == "ON" or flight == "EMERGENCY"
		local emergency = flying and flight == "EMERGENCY" and (not view.mine or Own.state == "EMERGENCY_DESCENT")
		if flying ~= view.flying then
			view.flying = flying
			if flying then
				view.tookOff, view.burst = now, false
				view.effects:activate()
			else
				view.landedAt = now
				if view.burst then
					view.effects:land(emergency)
				end
			end
		end
		if flying and not view.burst and now - view.tookOff > Config.ActivateTime then
			view.burst = true
			view.effects:takeoff()
		end
		view.emergency = emergency

		-- how it moves
		local at = root.CFrame
		local actual = if view.mine and Own.flying then Own.velocity else root.AssemblyLinearVelocity
		view.velocity += (actual - view.velocity) * math.min(dt * 9, 1)
		local look = at.LookVector * FLAT
		if view.lookWas and look.Magnitude > 0.1 then
			local spin = math.atan2(view.lookWas.Z * look.X - view.lookWas.X * look.Z, view.lookWas:Dot(look)) / math.max(dt, 0.001)
			view.turn += (math.clamp(spin, -6, 6) - view.turn) * math.min(dt * 6, 1)
		end
		view.lookWas = look

		local want = if flying then choose(view, root, now, emergency) else { LANDING = 1 }
		local rate = 1 - math.exp(-dt * (if not flying then 12 elseif now - view.tookOff < 0.4 then 13 else 5.5))
		for name in Poses.States do
			local old = view.weights[name] or 0
			local new = old + ((want[name] or 0) - old) * rate
			view.weights[name] = if new > 0.002 then new else nil
		end
		-- on: how much the flying pose covers the walking one; a landing holds its bent knees a moment, then lets go
		local hold = flying or (now - view.landedAt < 0.22)
		view.on = math.clamp(view.on + (if hold then dt * 7 else -dt * 3.6), 0, 1)
		view.clock += dt

		local joints, bob, left, right, pitch = Poses.mix(view.weights, view.clock)
		view.left, view.right = left, right
		if view.on > 0 and (at.Position - camera.CFrame.Position).Magnitude < Config.PoseRange then
			if not view.whole and now > view.retry then
				view.retry = now + 0.5 -- a body still loading: look again
				view.joints, view.whole = jointsOf(view.character)
			end
			local k = view.on * view.on * (3 - 2 * view.on)
			for name, joint in view.joints do
				if joint.joint.Parent then
					joint.joint.Transform = joint.joint.Transform:Lerp(targetOf(joint, joints[name] or Vector3.zero, if name == "Root" then bob else nil), k)
				end
			end
		end
		-- each thruster turns by itself: pitch from the pose, and a little toward where the player is going
		view.pitch += ((if flying then pitch else 0) - view.pitch) * math.min(dt * 7, 1)
		for index, gimbal in view.gimbals do
			local sign = if index == 1 then -1 else 1
			local power = if index == 1 then left else right
			local outward = Config.ConeAngle * view.on * (0.75 + 0.35 * power) * sign
			local live = math.sin(now * 7 + index * 2) * 0.8 * view.on
			gimbal.Transform = CFrame.Angles(math.rad(view.pitch + live), 0, math.rad(outward))
		end
	end
end)

RunService.PreRender:Connect(function(dt)
	local now = os.clock()
	local eye = workspace.CurrentCamera.CFrame.Position
	for tool, view in views do
		local root = view.character:FindFirstChild("HumanoidRootPart")
		if not root then
			continue
		end
		local distance = (root.Position - eye).Magnitude
		local share = (tool:GetAttribute("Water") or 0) / math.max(tool:GetAttribute("Capacity") or 1, 1)
		view.level += (share - view.level) * math.min(dt * 5, 1)
		local burning = view.flying and view.burst
		-- warnings, once each time (heard by the wearer only)
		if view.mine then
			local low = share <= Config.LowWaterThreshold and share > 0
			if low and not view.low and view.flying then
				view.low = true
				view.effects:lowWater()
			elseif share > Config.LowWaterThreshold + 0.05 then
				view.low = false
			end
		end
		if view.emergency and not view.wasEmergency then
			view.effects:empty()
		end
		view.wasEmergency = view.emergency
		-- the water leans in the tanks as the player speeds up and turns
		local pull = root.CFrame:VectorToObjectSpace(view.velocity - (view.velocityWas or view.velocity)) / math.max(dt, 0.004)
		view.velocityWas = view.velocity
		view.slosh += (Vector3.new(math.clamp(pull.Z / 5, -9, 9), 0, math.clamp(-pull.X / 5, -9, 9)) - view.slosh) * math.min(dt * 4, 1)
		local tilt = if view.slosh.Magnitude > 0.4 then CFrame.Angles(math.rad(view.slosh.X), 0, math.rad(view.slosh.Z)) else CFrame.identity
		view.effects:setLevel(view.level, tilt)
		view.effects:step(dt, now, {
			left = if burning then view.left or 0 else 0, right = if burning then view.right or 0 else 0, velocity = view.velocity, near = distance < Config.EffectRange, distance = distance,
			share = view.level, refilling = tool:GetAttribute("Refilling") == true, refillPoint = tool:GetAttribute("RefillPoint"), dry = view.emergency == true, mine = view.mine,
		})
		-- first person: the straps on the hidden chest are hidden too
		if view.mine then
			local hide = if player:GetAttribute("ThirdPerson") == true then 0 else 1
			for _, strap in view.straps do
				strap.LocalTransparencyModifier = hide
			end
		end
	end
end)
