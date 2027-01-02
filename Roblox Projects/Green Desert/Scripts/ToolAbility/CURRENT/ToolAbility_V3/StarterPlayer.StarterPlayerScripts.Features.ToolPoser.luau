-- ToolPoser (2027-01-01): plays the guns' Blender animations (GunAnims.blend, ToolAbility.Clips) on every player's body, on every
-- screen (looks only). Terraformer: always held with both hands, one on the grip and one on the carry handle; its charge, blast,
-- recovery and refill. Dual Water Guns: the dash and the refill (their normal hold stays Features.DualGunsPose).
-- It also starts the refill animation, when the water of a gun in the hand jumps up.
-- In first person the body is hidden, so the gun itself is held in view and moves there instead.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Ability = Shared:WaitForChild("ToolAbility")
local ToolAnim = require(Ability:WaitForChild("ToolAnim"))
local DashFx = require(Ability:WaitForChild("DashFx"))
local BeamFx = require(Ability:WaitForChild("BeamFx"))
local ToolStats = require(Shared.Water.ToolStats)
local me = Players.LocalPlayer
local rad = math.rad

local DRAW_RANGE = 180
local REFILL_SHARE = 0.3 -- a jump of this much of the tank is a refill
local OWN = { -- the clips each gun knows
	Terraformer = { CannonHold = true, BeamCharge = true, BeamFull = true, BeamFire = true, BeamRecover = true, CannonRefill = true },
	DualWaterGuns = { Dash = true, DashEnd = true, PistolRefill = true },
}
local WHOLE = { BeamCharge = true, BeamFull = true, BeamFire = true, BeamRecover = true, Dash = true, DashEnd = true } -- clips that also move the legs
local QUICK = { BeamFire = true, Dash = true }
local UPPER = { "Waist", "Neck", "RightShoulder", "RightElbow", "RightWrist", "LeftShoulder", "LeftElbow", "LeftWrist" }
local LEGS = { "RightHip", "RightKnee", "RightAnkle", "LeftHip", "LeftKnee", "LeftAnkle" }
local ALL = { "Root", table.unpack(UPPER) }
for _, name in LEGS do
	table.insert(ALL, name)
end

local held = {} -- [character] = state

local function jointsOf(character)
	local list = {}
	for _, d in character:GetDescendants() do
		if d:IsA("Motor6D") or d:IsA("AnimationConstraint") then
			list[d.Name] = list[d.Name] or d
		end
	end
	return if list.RightWrist and list.LeftWrist and list.Root and list.Waist and list.LeftAnkle then list else nil
end

local function firstPerson(state)
	return state.player == me and me:GetAttribute("ThirdPerson") ~= true
end

-- after the animator has posed the body this frame (and after DualGunsPose, which runs on Stepped)
RunService.PreSimulation:Connect(function(dt)
	dt = math.min(dt, 0.1)
	local camera = workspace.CurrentCamera
	for character, state in held do
		if not character.Parent then
			held[character] = nil
			continue
		end
		local clip, t = ToolAnim.now(state.player.UserId)
		if clip and not (state.id and OWN[state.id][clip]) then
			ToolAnim.stop(state.player.UserId)
			clip = nil
		end
		if not clip and state.id == "Terraformer" then
			clip, t = "CannonHold", os.clock() + state.phase
		end
		state.clip, state.t = clip, t
		state.kick *= math.exp(-dt * 9)
		local root = character:FindFirstChild("HumanoidRootPart")
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid or (camera.CFrame.Position - root.Position).Magnitude > DRAW_RANGE then
			continue
		end
		if clip then
			ToolAnim.sample(clip, t, state.want)
			local k = 1 - math.exp(-dt * (if QUICK[clip] then 45 else 15))
			if state.upper < 0.02 then
				k = 1
			end
			for name, value in state.want do
				state.pose[name] = if state.pose[name] then state.pose[name]:Lerp(value, k) else value
			end
		end
		-- the dual guns' body is left alone in first person (their hands are what is seen: below)
		local goal = if clip and not (state.id == "DualWaterGuns" and firstPerson(state)) then 1 else 0
		state.upper += (goal - state.upper) * (1 - math.exp(-dt * (if clip and QUICK[clip] then 40 else 13)))
		local flat = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
		local still = flat < 1.5 and humanoid.FloorMaterial ~= Enum.Material.Air and not humanoid.Sit
		local legs = if goal == 0 or humanoid.Sit then 0 elseif WHOLE[clip] then 1 elseif clip ~= "CannonHold" and still then 1 else 0
		state.legs += (legs - state.legs) * (1 - math.exp(-dt * (if clip and QUICK[clip] then 40 else 11)))
		if state.upper < 0.01 then
			if not state.id then
				held[character] = nil
			end
			continue
		end
		if not state.joints or not state.joints.RightWrist.Parent then
			if os.clock() < state.retry then
				continue
			end
			state.retry = os.clock() + 0.5
			state.joints = jointsOf(character)
			if not state.joints then
				continue
			end
		end
		local J, pose = state.joints, state.pose
		for _, name in UPPER do
			local joint, turn = J[name], pose[name]
			if joint and turn then
				if name == "Waist" and state.kick > 0.01 then
					turn = turn * CFrame.Angles(rad(11) * state.kick, 0, 0) -- a normal blast pushes the body back
				end
				joint.Transform = joint.Transform:Lerp(turn, state.upper)
			end
		end
		if state.legs > 0.01 then
			local size = math.clamp(humanoid.HipHeight / 2, 0.6, 1.6)
			J.Root.Transform = J.Root.Transform:Lerp(CFrame.new(pose.move * size) * pose.Root, state.legs)
			for _, name in LEGS do
				if J[name] then
					J[name].Transform = J[name].Transform:Lerp(pose[name], state.legs)
				end
			end
		end
	end
end)

-- ---------- first person ----------
local function bump(t, a, b, seconds) -- 0 up to 1 at a, held to b, back to 0 at the end
	local function s(x)
		x = math.clamp(x, 0, 1)
		return x * x * (3 - 2 * x)
	end
	return s(t / a) * (1 - s((t - b) / (seconds - b)))
end
local VIEW = CFrame.new(1.02, -1.42, -1.62) * CFrame.Angles(rad(2), rad(3), 0)
local function viewOf(clip, t, kick)
	local now = os.clock()
	if clip == "BeamCharge" or clip == "BeamFull" then
		local k = if clip == "BeamFull" then 1 else math.clamp(t / 1.6, 0, 1)
		local shiver = 0.012 * k * k
		return VIEW * CFrame.new(-0.22 * k + math.sin(now * 61) * shiver, 0.1 * k + math.sin(now * 73) * shiver, 0.42 * k) * CFrame.Angles(rad(1.5 * k), 0, 0)
	elseif clip == "BeamFire" then
		local push = math.exp(-t * 2.4)
		return VIEW * CFrame.new(-0.2 * push + math.sin(now * 67) * 0.03 * push, 0.12 * push + math.sin(now * 79) * 0.03 * push, 1.0 * push) * CFrame.Angles(rad(9 * push), 0, 0)
	elseif clip == "CannonRefill" then
		local k = bump(t, 0.4, 1.35, 1.9)
		return VIEW * CFrame.new(-0.1 * k, -0.25 * k, -0.3 * k) * CFrame.Angles(rad(-30 * k), rad(14 * k), rad(12 * k))
	end
	return VIEW * CFrame.new(0, 0.06 * kick, 0.5 * kick) * CFrame.Angles(rad(7 * kick), 0, 0)
end
local function dualOf(clip, t, side)
	if clip == "Dash" then
		local k = math.clamp(t / 0.1, 0, 1)
		return CFrame.new(0, -0.15 * k, 0.35 * k) * CFrame.Angles(rad(8 * k), rad(-34 * k * side), rad(-24 * k * side))
	elseif clip == "DashEnd" then
		local k = 1 - math.clamp(t / 0.3, 0, 1)
		return CFrame.new(0, -0.15 * k, 0.35 * k) * CFrame.Angles(rad(8 * k), rad(-34 * k * side), rad(-24 * k * side))
	elseif clip == "PistolRefill" then
		local k = bump(t, 0.35, 1.15, 1.65)
		return CFrame.new(0, -0.1 * k, 0.1 * k) * CFrame.Angles(rad(-38 * k), rad(10 * k * side), 0)
	end
	return nil
end

local lag, lastEye = CFrame.identity, nil
local moved = setmetatable({}, { __mode = "k" }) -- grips this script holds away from their rest
local function rest(grip)
	local c = grip:GetAttribute("RestC0")
	if not c then
		c = grip.C0
		grip:SetAttribute("RestC0", c) -- (ToolEffects takes it from here too)
	end
	return c
end
RunService:BindToRenderStep("ToolPoserView", Enum.RenderPriority.Camera.Value + 4, function(dt)
	local character = me.Character
	local state = character and held[character]
	local hand = character and character:FindFirstChild("RightHand")
	local grip = hand and hand:FindFirstChild("RightGrip")
	if not state or not state.id or not grip or not grip:IsA("JointInstance") then
		lastEye = nil
		return
	end
	local base = rest(grip)
	local left = state.id == "DualWaterGuns" and character:FindFirstChild("LeftGunGrip", true)
	local leftBase = left and rest(left)
	local clip, t = state.clip, state.t
	if not firstPerson(state) then
		for g, c in { [grip] = base, [left or grip] = leftBase or base } do
			if moved[g] then
				moved[g] = nil
				g.C0 = c
			end
		end
		lastEye = nil
		return
	end
	if state.id == "Terraformer" then
		local eye = workspace.CurrentCamera.CFrame
		lag = if lastEye then lag * eye:ToObjectSpace(lastEye) else CFrame.identity
		lag = lag:Lerp(CFrame.identity, 1 - math.exp(-dt * 14))
		lastEye = eye
		local x, y = lag:ToOrientation()
		local root = character:FindFirstChild("HumanoidRootPart")
		local speed = if root and clip == "CannonHold" then math.min((root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude / 16, 1.3) else 0
		local now = os.clock()
		local bob = CFrame.new(math.sin(now * 8.5) * 0.04 * speed, -math.abs(math.cos(now * 8.5)) * 0.06 * speed, 0)
		local want = viewOf(clip, t, state.kick)
		state.view = if state.view then state.view:Lerp(want, 1 - math.exp(-dt * (if clip == "BeamFire" then 45 else 18))) else want
		grip.C0 = hand.CFrame:ToObjectSpace(eye * CFrame.Angles(math.clamp(x, -0.12, 0.12) * 0.6, math.clamp(y, -0.16, 0.16) * 0.6, 0) * bob * state.view) * grip.C1
		moved[grip] = true
	else
		local a, b = dualOf(clip, t, 1), dualOf(clip, t, -1)
		if a then
			grip.C0 = base * a
			moved[grip] = true
			if left then
				left.C0 = leftBase * b
				moved[left] = true
			end
		elseif moved[grip] then
			moved[grip] = nil
			grip.C0 = base
			if left then
				moved[left] = nil
				left.C0 = leftBase
			end
		end
	end
end)

-- ---------- who holds one ----------
local function take(player, character, tool)
	local id = tool:GetAttribute("WaterTool")
	if not OWN[id or ""] then
		return
	end
	local state = held[character] or { player = player, want = {}, pose = {}, upper = 0, legs = 0, kick = 0, retry = 0, phase = math.random() * 5 }
	held[character] = state
	state.id, state.tool, state.view = id, tool, nil
	ToolAnim.stop(player.UserId)
	if state.link then
		state.link:Disconnect()
	end
	local before = tool:GetAttribute("Water") or 0
	local taken = os.clock()
	state.link = tool:GetAttributeChangedSignal("Water"):Connect(function()
		local now = tool:GetAttribute("Water") or 0
		local rise = now - before
		before = now
		if rise >= ToolStats.capacity(player, id) * REFILL_SHARE and tool.Parent == character and os.clock() - taken > 1 then
			local clip = ToolAnim.now(player.UserId)
			if not clip or clip == "BeamRecover" or clip == "DashEnd" then
				ToolAnim.play(player.UserId, if id == "Terraformer" then "CannonRefill" else "PistolRefill")
			end
			DashFx.refill(player, tool)
		end
	end)
end
local function watchPlayer(player)
	local function onCharacter(character)
		character.ChildAdded:Connect(function(child)
			if child:IsA("Tool") then
				take(player, character, child)
			end
		end)
		character.ChildRemoved:Connect(function(child)
			local state = held[character]
			if state and state.tool == child then
				if state.link then
					state.link:Disconnect()
				end
				state.id, state.tool, state.link = nil, nil, nil
				ToolAnim.stop(player.UserId)
				BeamFx.cancel(player)
			end
		end)
		for _, child in character:GetChildren() do
			if child:IsA("Tool") then
				take(player, character, child)
			end
		end
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		onCharacter(player.Character)
	end
end
Players.PlayerAdded:Connect(watchPlayer)
for _, player in Players:GetPlayers() do
	watchPlayer(player)
end
Players.PlayerRemoving:Connect(function(player)
	ToolAnim.stop(player.UserId)
end)

-- the Terraformer's normal blast pushes its holder back a little
ReplicatedStorage:WaitForChild("WaterEvents"):WaitForChild("Effect").OnClientEvent:Connect(function(_, _, _, _, _, _, who, toolId)
	if toolId == "Terraformer" then
		for _, state in held do
			if state.player.UserId == who then
				state.kick = 1
			end
		end
	end
end)
