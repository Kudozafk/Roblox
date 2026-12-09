-- MagicStaffIdle (2026-12-09, owner brief "Magic Water Staff"): the staff is alive in every player's hand, on every
-- screen (cosmetic only; nothing here goes to the server).
--   Idle: the water inside the orb turns slowly (the Motor6D OrbSpin that Water.Tools makes; five times faster for a
--     moment after each cast, MagicStaffFX.spinBoost), three tiny droplets circle the core on tilted paths, the orb
--     breathes a soft cyan light, the rune band brightens and dims, and a faint crystalline hum loops near it
--     (MagicStaffFX.SOUNDS.OrbIdle, the only looping staff sound).
--   Hold pose: Roblox's tool pose holds the arm straight out, which lifted the staff's foot 2 studs off the ground.
--     The right shoulder is lowered by ARM_DROP degrees and the wrist turned back by the same, so the staff stands
--     upright beside the player with its foot near the ground (eased in over RAISE seconds).
--   Equip: taking the staff in hand wakes the orb with a soft cyan pulse.
--   Unlock: getting the staff's pass (Pass_MagicStaff) plays MagicStaffFX.upgrade (the staff is never upgraded).
--   Completion: an area stage earned while holding it (AreaReward_<id> = "ready") plays MagicStaffFX.completion.
-- Tune here: SPIN (radians per second), DRAW_RANGE, ARM_DROP, RAISE. Cast poses are ToolEffects' (HAND "staffcast").
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

if require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then
	return -- lobby servers (pre-lobby) run none of this
end

local StaffFX = require(ReplicatedStorage:WaitForChild("WaterVFX"):WaitForChild("Modules"):WaitForChild("MagicStaffFX"))
local C = StaffFX.COLORS

local TOOL_ID = "MagicWaterStaff"
local PASS = "Pass_MagicStaff"
local SPIN = 0.9
local DRAW_RANGE = 150
local ARM_DROP = 50 -- degrees (measured: 45 puts the foot 0.9 studs above the ground with the staff upright)
local RAISE = 0.25

local staffs = {} -- [tool] = { owner, motor, muzzle, rune, runeColor, light, hum, drops, angle, phase }

local function detach(tool)
	local state = staffs[tool]
	if not state then
		return
	end
	staffs[tool] = nil
	for _, thing in { state.light, state.hum } do
		if thing then
			thing:Destroy()
		end
	end
	for _, drop in state.drops do
		drop:Destroy()
	end
	if state.rune and state.rune.Parent then
		state.rune.Color = state.runeColor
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
	local rune = tool:FindFirstChild("Staff_Rune")
	local state = { owner = owner, motor = tool:FindFirstChild("OrbSpin", true), muzzle = muzzle, rune = rune, runeColor = rune and rune.Color, angle = 0, phase = math.random() * 6, drops = {}, weight = 0 }
	local light = Instance.new("PointLight")
	light.Name = "OrbGlow"
	light.Color = C.glow
	light.Range = 7
	light.Brightness = 0.8
	light.Shadows = false
	light.Parent = muzzle
	state.light = light
	local def = StaffFX.SOUNDS.OrbIdle
	local hum = Instance.new("Sound")
	hum.Name = "MagicStaff_OrbIdle"
	hum.SoundId = def[1]
	hum.Volume = def[2]
	hum.PlaybackSpeed = def[3]
	hum.RollOffMode = Enum.RollOffMode.InverseTapered
	hum.RollOffMinDistance = def[4]
	hum.RollOffMaxDistance = def[5]
	hum.Looped = true
	hum.SoundGroup = SoundService:FindFirstChild("Effects")
	hum.Parent = muzzle
	hum:Play()
	state.hum = hum
	for k = 1, 3 do
		local drop = Instance.new("Part")
		drop.Name = "OrbDroplet"
		drop.Shape = Enum.PartType.Ball
		drop.Size = Vector3.one * 0.07
		drop.Color = C.glow
		drop.Material = Enum.Material.Neon
		drop.Anchored = true
		drop.CanCollide = false
		drop.CanTouch = false
		drop.CanQuery = false
		drop.CastShadow = false
		drop.Parent = StaffFX.holder
		state.drops[k] = drop
	end
	staffs[tool] = state
	-- the orb wakes: a soft cyan pulse
	local pulse = Instance.new("Part")
	pulse.Name = "OrbWake"
	pulse.Shape = Enum.PartType.Ball
	pulse.Size = Vector3.one * 0.8
	pulse.Color = C.glow
	pulse.Material = Enum.Material.Neon
	pulse.Transparency = 0.5
	pulse.Anchored = true
	pulse.CanCollide = false
	pulse.CanTouch = false
	pulse.CanQuery = false
	pulse.CastShadow = false
	pulse.CFrame = muzzle.CFrame
	pulse.Parent = StaffFX.holder
	TweenService:Create(pulse, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.one * 1.8, Transparency = 1 }):Play()
	Debris:AddItem(pulse, 0.6)
end

local TILTS = { CFrame.Angles(math.rad(25), 0, 0), CFrame.Angles(math.rad(-35), 0, math.rad(20)), CFrame.Angles(0, 0, math.rad(-50)) }
RunService.RenderStepped:Connect(function(dt)
	local camera = workspace.CurrentCamera
	local now = os.clock()
	for tool, state in staffs do
		local character = state.owner.Character
		if tool.Parent ~= character or not character or not state.muzzle.Parent then
			detach(tool)
			continue
		end
		local centre = state.muzzle.Position
		local far = camera ~= nil and (camera.CFrame.Position - centre).Magnitude > DRAW_RANGE
		local boost = StaffFX.spinBoost(state.owner.UserId)
		state.angle = (state.angle + dt * SPIN * boost) % (math.pi * 2)
		local breath = 0.5 + 0.5 * math.sin(now * 1.3 + state.phase)
		state.light.Brightness = 0.5 + breath * 0.9 + (if boost > 1 then 1.5 else 0)
		if state.rune and state.runeColor then
			state.rune.Color = state.runeColor:Lerp(Color3.new(1, 1, 1), breath * 0.4)
		end
		for k, drop in state.drops do
			if far then
				drop.Transparency = 1
			else
				local a = now * (1.4 + k * 0.35) + k * 2.1
				local offset = TILTS[k]:VectorToWorldSpace(Vector3.new(math.cos(a) * 0.22, 0, math.sin(a) * 0.22))
				drop.Transparency = 0.1
				drop.CFrame = CFrame.new(centre + offset)
			end
		end
	end
end)

-- the hold pose and the orb's turning water, after the animator has posed the character this frame (the animator
-- resets every joint in the character, the staff's OrbSpin included, so both are written here)
RunService.Stepped:Connect(function(_, dt)
	for tool, state in staffs do
		if not (state.motor and state.motor.Parent) then
			state.motor = tool:FindFirstChild("OrbSpin", true) -- it can replicate a moment after the rest of the staff
		end
		if state.motor then
			state.motor.Transform = CFrame.Angles(0, state.angle, 0)
		end
		local character = state.owner.Character
		local arm = character and character:FindFirstChild("RightUpperArm")
		local hand = character and character:FindFirstChild("RightHand")
		local shoulder = arm and arm:FindFirstChild("RightShoulder")
		local wrist = hand and hand:FindFirstChild("RightWrist")
		if shoulder and wrist and (shoulder:IsA("Motor6D") or shoulder:IsA("AnimationConstraint")) and (wrist:IsA("Motor6D") or wrist:IsA("AnimationConstraint")) then
			state.weight = math.min(state.weight + dt / RAISE, 1)
			local w = state.weight * state.weight * (3 - 2 * state.weight)
			local drop = math.rad(-ARM_DROP) * w
			shoulder.Transform = shoulder.Transform * CFrame.Angles(drop, 0, 0)
			wrist.Transform = wrist.Transform * CFrame.Angles(-drop, 0, 0)
		end
	end
end)

local function isStaff(thing)
	return thing:IsA("Tool") and thing:GetAttribute("WaterTool") == TOOL_ID
end

local function watchPlayer(who)
	local function onCharacter(character)
		character.ChildAdded:Connect(function(child)
			if isStaff(child) then
				task.spawn(attach, child, who)
			end
		end)
		character.ChildRemoved:Connect(function(child)
			detach(child)
		end)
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
			task.delay(0.5, StaffFX.upgrade, who) -- after the staff reaches the backpack or hand
		elseif string.sub(name, 1, 11) == "AreaReward_" and value == "ready" and StaffFX.staffOf(who.Character) then
			StaffFX.completion(who)
		end
	end)
end

Players.PlayerAdded:Connect(watchPlayer)
for _, who in Players:GetPlayers() do
	watchPlayer(who)
end
