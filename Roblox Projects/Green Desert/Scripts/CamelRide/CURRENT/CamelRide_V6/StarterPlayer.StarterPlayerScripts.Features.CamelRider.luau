-- CamelRider: the rider's controls, and every camel's sounds.
-- (2026-11-30, owner: "camel animations/sounds/fix controls") Controls come from Roblox's own control module, so the
-- keyboard (WASD / arrows), a gamepad stick and the phone thumbstick all steer the camel: forward/back is the throttle,
-- left/right turns. Gallop: hold Shift (keyboard) or push the stick all the way (gamepad / phone). Jump gets off.
-- (2026-12-26, camel rework) The camel's footsteps, breathing and voice are in Features.CamelEffects now. The Ride prompt says "Unlock Ride" until the Camel Rider pass is owned.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local Sfx = SoundService:WaitForChild("Sfx")
local SfxKit = require(Sfx.SfxKit)
local Monetization = require(ReplicatedStorage.Shared.Monetization)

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

-- ---------- prompts ----------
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
	camels[camel] = true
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

