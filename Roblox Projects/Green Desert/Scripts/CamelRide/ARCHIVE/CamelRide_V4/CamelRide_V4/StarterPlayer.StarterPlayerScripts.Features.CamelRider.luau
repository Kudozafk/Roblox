-- CamelRider: the rider's controls, and every camel's sounds.
-- (2026-11-30, owner: "camel animations/sounds/fix controls") Controls come from Roblox's own control module, so the
-- keyboard (WASD / arrows), a gamepad stick and the phone thumbstick all steer the camel: forward/back is the throttle,
-- left/right turns. Gallop: hold Shift (keyboard) or push the stick all the way (gamepad / phone). Jump gets off.
-- Sounds for every camel nearby: soft footfalls in time with its stride (2026-12-06, owner: "remove jingle SFX from
-- camel": the bells are gone), a snort when a
-- rider gets on and now and then while it stands. The Ride prompt says "Unlock Ride" until the Camel Rider pass is owned.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local Sfx = SoundService:WaitForChild("Sfx")
local SfxKit = require(Sfx.SfxKit)
local WorldConfig = require(ReplicatedStorage.Shared.World.WorldConfig)
local Monetization = require(ReplicatedStorage.Shared.Monetization)
local S = WorldConfig.Sounds

local player = Players.LocalPlayer
local input = ReplicatedStorage:WaitForChild("GameEvents"):WaitForChild("CamelInput")

local controls
task.spawn(function()
	local ok, module = pcall(function()
		return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls()
	end)
	if ok then
		controls = module
	end
end)

local riding = nil
local last = { 0, 0, false }

local function onCharacter(character)
	local humanoid = character:WaitForChild("Humanoid")
	humanoid.Seated:Connect(function(active, seatPart)
		if active and seatPart and seatPart.Name == "RideSeat" and seatPart.Parent.Name == "Camel" then
			riding = { humanoid = humanoid, camel = seatPart.Parent }
		elseif riding then
			local camel = riding.camel
			riding = nil
			last = { 0, 0, false }
			input:FireServer(0, 0, false)
			local root = character:FindFirstChild("HumanoidRootPart")
			SfxKit.play(Sfx.CamelRideJump, root and root.Position or camel:GetPivot().Position)
		end
	end)
end
player.CharacterAdded:Connect(onCharacter)
if player.Character then
	task.spawn(onCharacter, player.Character)
end

-- the move input: (forward, right, gallop)
local function moveInput()
	local mv = if controls then controls:GetMoveVector() else Vector3.zero
	if mv.Magnitude < 0.01 then
		-- fallback before the control module is ready
		local function key(k)
			return if UserInputService:IsKeyDown(k) then 1 else 0
		end
		mv = Vector3.new(key(Enum.KeyCode.D) + key(Enum.KeyCode.Right) - key(Enum.KeyCode.A) - key(Enum.KeyCode.Left), 0,
			key(Enum.KeyCode.S) + key(Enum.KeyCode.Down) - key(Enum.KeyCode.W) - key(Enum.KeyCode.Up))
	end
	local forward, right = -mv.Z, mv.X
	local kind = UserInputService:GetLastInputType()
	local keyboard = kind == Enum.UserInputType.Keyboard or kind == Enum.UserInputType.MouseMovement or kind.Name:find("MouseButton") ~= nil
	local gallop
	if keyboard then
		gallop = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
	else
		gallop = mv.Magnitude > 0.92
	end
	return math.clamp(math.floor(forward * 10 + 0.5) / 10, -1, 1), math.clamp(math.floor(right * 10 + 0.5) / 10, -1, 1), gallop and forward > 0.3
end

RunService.Heartbeat:Connect(function()
	if not riding then
		return
	end
	local t, s, g = moveInput()
	if t ~= last[1] or s ~= last[2] or g ~= last[3] then
		last = { t, s, g }
		input:FireServer(t, s, g)
	end
end)

-- ---------- sounds for every camel ----------
local function oneShot(id, at, volume, pitch, maxDistance)
	local point = Instance.new("Attachment")
	point.WorldPosition = at
	point.Parent = workspace.Terrain
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = volume
	sound.PlaybackSpeed = pitch
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 8
	sound.RollOffMaxDistance = maxDistance or 90
	sound.SoundGroup = SoundService:FindFirstChild("Effects")
	sound.Parent = point
	sound:Play()
	task.delay(4, function()
		point:Destroy()
	end)
end

local function pooled(state, id, volume, pitch)
	local s = state.pool[state.nextSound]
	if not s then
		return
	end
	state.nextSound = state.nextSound % #state.pool + 1
	if s.SoundId ~= id then
		s.SoundId = id
	end
	s.Volume = volume
	s.PlaybackSpeed = pitch
	s.TimePosition = 0
	s:Play()
end

local camels = {}
-- (2026-12-06) the Robux sign by the camel (CamelRide): its Buy prompt is hidden once this player owns the pass
local function watchSign(sign)
	local buy = sign:FindFirstChild("BuyCamelPrompt", true)
	if not buy then
		return
	end
	local function show()
		buy.Enabled = not Monetization.owns(player, "Camel")
	end
	show()
	player:GetAttributeChangedSignal("Pass_Camel"):Connect(show)
end

local function watch(camel)
	if camel.Name == "CamelSign" then
		watchSign(camel)
		return
	end
	if camels[camel] or camel.Name ~= "Camel" or not camel:IsA("Model") then
		return
	end
	local state = { stride = 0, foot = 0, nextSnort = os.clock() + math.random(6, 14), bells = 0, pool = {}, nextSound = 1 }
	-- (review) footsteps and bells reuse a small pool of sounds on the camel instead of a new one per step
	local body = camel.PrimaryPart or camel:FindFirstChildWhichIsA("BasePart", true)
	if body then
		for index = 1, 6 do
			local s = Instance.new("Sound")
			s.Name = "CamelSound" .. index
			s.RollOffMode = Enum.RollOffMode.InverseTapered
			s.RollOffMinDistance = 8
			s.RollOffMaxDistance = 70
			s.SoundGroup = SoundService:FindFirstChild("Effects")
			s.Parent = body
			state.pool[index] = s
		end
	end
	camels[camel] = state
	camel:GetAttributeChangedSignal("Riding"):Connect(function()
		if camel:GetAttribute("Riding") then
			oneShot(S.CamelSnort, camel:GetPivot().Position, 0.55, 0.85 + math.random() * 0.15)
		end
	end)
	-- the prompt reads "Unlock Ride" for a player without the pass
	local prompt = camel:FindFirstChild("RidePrompt", true)
	if prompt then
		local function label()
			if Monetization.owns(player, "Camel") then
				prompt.ActionText = "Ride"
				prompt.ObjectText = "Camel"
			else
				prompt.ActionText = "Unlock Ride"
				prompt.ObjectText = `Camel ({Monetization.Passes.Camel.price} R$)`
			end
		end
		label()
		player:GetAttributeChangedSignal("Pass_Camel"):Connect(label)
	end
	camel.Destroying:Connect(function()
		camels[camel] = nil
	end)
end
local gameplay = workspace:WaitForChild("Gameplay", 30)
if gameplay then
	gameplay.ChildAdded:Connect(watch)
	for _, child in gameplay:GetChildren() do
		watch(child)
	end
end

RunService.Heartbeat:Connect(function(dt)
	local camera = workspace.CurrentCamera
	for camel, state in camels do
		local at = camel:GetPivot().Position
		if camera and (camera.CFrame.Position - at).Magnitude < 120 then
			local speed = camel:GetAttribute("Speed") or 0
			if speed > 0.5 then
				-- two footfalls heard per stride (a camel paces: both feet of a side land together)
				local gallop = camel:GetAttribute("Gait") == "Gallop"
				local strideLength = if gallop then 5.5 else 3.4
				state.foot += dt * speed / strideLength * 2
				while state.foot >= 1 do
					state.foot -= 1
					local loud = if gallop then 0.55 else 0.35
					pooled(state, S.CamelStep, loud, (if gallop then 0.75 else 0.85) + math.random() * 0.15)
				end
			elseif os.clock() > state.nextSnort then
				state.nextSnort = os.clock() + math.random(10, 22)
				oneShot(S.CamelSnort, at + Vector3.new(0, 4, 0), 0.4, 0.8 + math.random() * 0.2)
			end
		end
	end
end)
