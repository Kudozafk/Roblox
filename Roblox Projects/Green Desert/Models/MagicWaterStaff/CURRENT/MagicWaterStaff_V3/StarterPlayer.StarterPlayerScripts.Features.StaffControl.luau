-- StaffControl: the Magic Water Staff in every player's hand, on every screen (cosmetic only).
--   Poses: plays StaffAnim's clips on the character (Idle, Charging, FullCharge, Casting, QuickCast, Recovery): the staff
--     arm always, the rest of the body while a spell is cast, the legs only while standing still. The wrist is turned so
--     the staff keeps the lean the clip asks for, whatever the arm does.
--   First person: the body is hidden, so the staff is held in view at the clip's View spot, with a little sway and lag.
--   Idle life: the water heart turns, three droplets circle it, the orb breathes light and hums.
--   Equip: the orb wakes with a soft pulse. The staff's pass and a finished area stage play MagicStaffFX as before.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then
	return
end
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Staff = ReplicatedStorage.Shared:WaitForChild("Staff")
local StaffConfig = require(Staff:WaitForChild("StaffConfig"))
local StaffAnim = require(Staff:WaitForChild("StaffAnim"))
local StaffSFX = require(Staff:WaitForChild("StaffSFX"))
local StaffVFX = require(Staff:WaitForChild("StaffVFX"))
local StaffFX = require(ReplicatedStorage:WaitForChild("WaterVFX"):WaitForChild("Modules"):WaitForChild("MagicStaffFX"))

local me = Players.LocalPlayer
local C = StaffConfig.Colors
local PASS = "Pass_MagicStaff"
local DRAW_RANGE = 160
local BLEND = 11 -- how quickly one clip melts into the next (higher = quicker)
local rad = math.rad
local UPPER = { "Waist", "Neck", "LeftShoulder", "LeftElbow" }
local LEGS = { "RightHip", "LeftHip", "RightKnee", "LeftKnee", "RightAnkle", "LeftAnkle" }
local staffs = {} -- [tool] = state

local function turn(v)
	return CFrame.Angles(rad(v.X), rad(v.Y), rad(v.Z))
end

-- the character's joints by name, with their two frames (older Motor6D and newer AnimationConstraint rigs)
local function joints(character)
	local list = {}
	for _, d in character:GetDescendants() do
		if d:IsA("Motor6D") and d.Part0 and d.Part1 then
			list[d.Name] = { joint = d, c0 = d.C0, c1 = d.C1 }
		elseif d:IsA("AnimationConstraint") and d.Attachment0 and d.Attachment1 then
			list[d.Name] = { joint = d, c0 = d.Attachment0.CFrame, c1 = d.Attachment1.CFrame }
		end
	end
	return if list.RightShoulder and list.RightElbow and list.RightWrist and list.Root and list.Waist then list else nil
end

local function detach(tool)
	local state = staffs[tool]
	if not state then
		return
	end
	staffs[tool] = nil
	for _, thing in { state.light, state.hum, table.unpack(state.drops) } do
		thing:Destroy()
	end
	if state.grip and state.grip.Parent and state.gripC0 then
		state.grip.C0 = state.gripC0
	end
end

local function attach(tool, owner)
	if staffs[tool] then
		return
	end
	local muzzle = tool:WaitForChild("Muzzle", 3)
	if not muzzle or tool.Parent ~= owner.Character then
		return
	end
	local state = { owner = owner, muzzle = muzzle, angle = 0, phase = math.random() * 6, drops = {}, pose = nil, want = {}, spell = 0, still = 0, lag = CFrame.new() }
	state.light = Instance.new("PointLight")
	state.light.Name = "OrbGlow"
	state.light.Color, state.light.Range, state.light.Brightness, state.light.Shadows = C.water, 7, 0.8, false
	state.light.Parent = muzzle
	state.hum = StaffSFX.loop(muzzle, "IdleHum", 0.6)
	for k = 1, 3 do
		local drop = Instance.new("Part")
		drop.Name = "OrbDroplet"
		drop.Shape = Enum.PartType.Ball
		drop.Size = Vector3.one * 0.075
		drop.Color, drop.Material = C.vein, Enum.Material.Neon
		drop.Anchored, drop.CanCollide, drop.CanTouch, drop.CanQuery, drop.CastShadow = true, false, false, false, false
		drop.Parent = StaffFX.holder
		state.drops[k] = drop
	end
	staffs[tool] = state
	StaffAnim.play(owner.UserId, "Idle")
	local pulse = state.drops[1]:Clone()
	pulse.Name, pulse.Size, pulse.Transparency, pulse.CFrame = "OrbWake", Vector3.one * 0.9, 0.5, muzzle.CFrame
	pulse.Parent = StaffFX.holder
	TweenService:Create(pulse, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.one * 2.2, Transparency = 1 }):Play()
	Debris:AddItem(pulse, 0.6)
	task.spawn(StaffVFX.warm)
	task.spawn(StaffSFX.preload)
end

-- the clip the owner is in, melted into what was shown before
local function pose(state, dt)
	local clip, t = StaffAnim.now(state.owner.UserId)
	local want = StaffAnim.sample(clip, t, state.want)
	if not state.pose then
		state.pose = table.clone(want)
	end
	-- a fast clip is followed closely, so its snap is not lost
	local k = 1 - math.exp(-dt * (if clip == "Casting" or clip == "QuickCast" then 34 else BLEND))
	for name, v in want do
		state.pose[name] = state.pose[name]:Lerp(v, k)
	end
	state.spell += ((if clip == "Idle" then 0 else 1) - state.spell) * (1 - math.exp(-dt * 9))
	return clip, t
end

-- after the animator has posed the character this frame, write the staff's pose over it
RunService.Stepped:Connect(function(_, dt)
	dt = math.min(dt, 0.1)
	local camera = workspace.CurrentCamera
	for tool, state in staffs do
		local character = state.owner.Character
		if not character or tool.Parent ~= character then
			continue
		end
		if not (state.motor and state.motor.Parent) then
			state.motor = tool:FindFirstChild("OrbSpin", true)
		end
		if state.motor then
			state.motor.Transform = CFrame.Angles(0, state.angle, 0)
		end
		if not state.joints or not state.joints.RightWrist.joint.Parent or state.rigOf ~= character then
			state.joints, state.rigOf = joints(character), character
		end
		pose(state, dt)
		local J, root = state.joints, character:FindFirstChild("HumanoidRootPart")
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not J or not root or not humanoid or (camera and (camera.CFrame.Position - root.Position).Magnitude > DRAW_RANGE) then
			continue
		end
		local p, w = state.pose, state.spell
		local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
		local standing = speed < 1.5 and humanoid.FloorMaterial ~= Enum.Material.Air and not humanoid.Sit
		state.still += ((if standing then 1 else 0) - state.still) * (1 - math.exp(-dt * 10))
		local legs = w * state.still
		local function set(name, weight)
			local j = J[name]
			if j then
				j.joint.Transform = j.joint.Transform:Lerp(turn(p[name]), weight)
			end
		end
		J.Root.joint.Transform = J.Root.joint.Transform:Lerp(CFrame.new(p.Lift) * turn(p.Root), legs)
		for _, name in UPPER do
			set(name, w)
		end
		for _, name in LEGS do
			set(name, legs)
		end
		set("RightShoulder", 1)
		set("RightElbow", 1)
		-- where the forearm points now, then the wrist that gives the staff the lean the clip wants
		local r = root.CFrame.Rotation
		for _, name in { "Root", "Waist", "RightShoulder", "RightElbow" } do
			local j = J[name]
			r = r * j.c0.Rotation * j.joint.Transform.Rotation * j.c1.Rotation:Inverse()
		end
		local lean = p.Staff
		if w < 0.5 and speed > 1.5 then
			lean += Vector3.new(math.sin(os.clock() * 9) * 2.2 - 3, 0, 0) -- it rocks a little in step while walking
		end
		local hand = root.CFrame.Rotation * turn(lean) * CFrame.Angles(math.pi / 2, 0, 0)
		local wrist = J.RightWrist
		wrist.joint.Transform = CFrame.new(wrist.joint.Transform.Position) * (wrist.c0.Rotation:Inverse() * r:Inverse() * hand * wrist.c1.Rotation)
	end
end)

local TILTS = { CFrame.Angles(rad(25), 0, 0), CFrame.Angles(rad(-35), 0, rad(20)), CFrame.Angles(0, 0, rad(-50)) }
RunService:BindToRenderStep("StaffControl", Enum.RenderPriority.Camera.Value + 2, function(dt)
	local camera = workspace.CurrentCamera
	local now = os.clock()
	for tool, state in staffs do
		local character = state.owner.Character
		if not character or tool.Parent ~= character or not state.muzzle.Parent then
			detach(tool)
			continue
		end
		-- first person: hold the staff in view
		local hand = character:FindFirstChild("RightHand")
		local grip = hand and hand:FindFirstChild("RightGrip")
		if state.owner == me and grip and grip:IsA("JointInstance") and state.pose then
			if state.grip ~= grip then
				state.grip, state.gripC0 = grip, grip.C0
			end
			if me:GetAttribute("ThirdPerson") ~= true then
				local eye = camera.CFrame
				-- it trails the view a touch when the player looks round
				state.lag = if state.eye then state.lag * (eye:ToObjectSpace(state.eye)) else CFrame.new()
				state.lag = state.lag:Lerp(CFrame.new(), 1 - math.exp(-dt * 14))
				state.eye = eye
				local x, y = state.lag:ToOrientation()
				local root = character:FindFirstChild("HumanoidRootPart")
				local speed = if root then math.min((root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude / 16, 1.3) else 0
				local bob = Vector3.new(math.sin(now * 8.5) * 0.05, -math.abs(math.cos(now * 8.5)) * 0.07, 0) * speed
				local held = eye * CFrame.Angles(math.clamp(x, -0.12, 0.12) * 0.6, math.clamp(y, -0.16, 0.16) * 0.6, 0) * CFrame.new(state.pose.View + bob) * turn(state.pose.ViewTilt)
				grip.C0 = hand.CFrame:ToObjectSpace(held) * grip.C1
				state.held = true
			elseif state.held then
				state.held = false
				grip.C0 = state.gripC0
			end
		end
		local centre = state.muzzle.Position
		local far = (camera.CFrame.Position - centre).Magnitude > DRAW_RANGE
		local clip = StaffAnim.now(state.owner.UserId)
		local quick = StaffFX.spinBoost(state.owner.UserId) * (if clip == "FullCharge" then 9 elseif clip == "Charging" then 4.5 else 1)
		state.angle = (state.angle + dt * 0.9 * quick) % (math.pi * 2)
		local breath = 0.5 + 0.5 * math.sin(now * 1.3 + state.phase)
		local calm = 1 - state.spell
		state.light.Brightness = (0.5 + breath * 0.9) * calm
		for k, drop in state.drops do
			local a = now * (1.4 + k * 0.35) * (1 + state.spell) + k * 2.1
			drop.Transparency = if far then 1 else 0.1
			drop.Color = C.vein:Lerp(C.bright, state.spell)
			drop.CFrame = CFrame.new(centre + TILTS[k]:VectorToWorldSpace(Vector3.new(math.cos(a), 0, math.sin(a)) * 0.30))
		end
	end
end)

local function isStaff(thing)
	return thing:IsA("Tool") and thing:GetAttribute("WaterTool") == StaffConfig.ToolId
end
local function watchPlayer(who)
	local function onCharacter(character)
		character.ChildAdded:Connect(function(child)
			if isStaff(child) then
				task.spawn(attach, child, who)
			end
		end)
		character.ChildRemoved:Connect(detach)
		for _, child in character:GetChildren() do
			if isStaff(child) then
				task.spawn(attach, child, who)
			end
		end
	end
	who.CharacterAdded:Connect(onCharacter)
	if who.Character then
		onCharacter(who.Character)
	end
	-- the save sets Pass_ and AreaReward_ when it loads: only changes after that (and a short settle) are news
	local loadedAt = if who:GetAttribute("DataLoaded") == true then 0 else math.huge
	who:GetAttributeChangedSignal("DataLoaded"):Connect(function()
		if who:GetAttribute("DataLoaded") == true then
			loadedAt = os.clock()
		end
	end)
	who.AttributeChanged:Connect(function(name)
		if os.clock() - loadedAt < 3 then
			return
		end
		local value = who:GetAttribute(name)
		if name == PASS and value == true then
			task.delay(0.5, StaffFX.upgrade, who)
		elseif string.sub(name, 1, 11) == "AreaReward_" and value == "ready" and StaffFX.staffOf(who.Character) then
			StaffFX.completion(who)
		end
	end)
end
Players.PlayerAdded:Connect(watchPlayer)
for _, who in Players:GetPlayers() do
	watchPlayer(who)
end
