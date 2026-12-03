-- While seated on the camel, sends move keys as throttle/steer, jingles its bells, and swishes on dismount.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Sfx = game:GetService("SoundService").Sfx
local SfxKit = require(Sfx.SfxKit)

local player = Players.LocalPlayer
local input = ReplicatedStorage:WaitForChild("GameEvents"):WaitForChild("CamelInput")

local riding = nil
local last = Vector2.zero
local jingle = 0

local function onCharacter(character)
	local humanoid = character:WaitForChild("Humanoid")
	humanoid.Seated:Connect(function(active, seatPart)
		if active and seatPart and seatPart.Name == "RideSeat" and seatPart.Parent.Name == "Camel" then
			riding = { humanoid = humanoid, camel = seatPart.Parent }
		elseif riding then
			local camel = riding.camel
			riding = nil
			last = Vector2.zero
			input:FireServer(0, 0)
			local root = character:FindFirstChild("HumanoidRootPart")
			SfxKit.play(Sfx.CamelRideJump, root and root.Position or camel:GetPivot().Position)
		end
	end)
end

player.CharacterAdded:Connect(onCharacter)
if player.Character then
	task.spawn(onCharacter, player.Character)
end

RunService.Heartbeat:Connect(function(dt)
	if not riding then
		return
	end
	local camel = riding.camel
	local cf = camel:GetPivot()
	-- keys relative to the camel: W forward, S back, A left, D right (server: +steer turns right)
	local function key(k)
		return UserInputService:IsKeyDown(k) and 1 or 0
	end
	local t = key(Enum.KeyCode.W) + key(Enum.KeyCode.Up) - key(Enum.KeyCode.S) - key(Enum.KeyCode.Down)
	local s = key(Enum.KeyCode.D) + key(Enum.KeyCode.Right) - key(Enum.KeyCode.A) - key(Enum.KeyCode.Left)
	local cmd = Vector2.new(math.clamp(t, -1, 1), math.clamp(s, -1, 1))
	if cmd ~= last then
		last = cmd
		input:FireServer(cmd.X, cmd.Y)
	end
	if cmd.X ~= 0 and Sfx:FindFirstChild("CamelBells") then
		jingle -= dt
		if jingle <= 0 then
			jingle = 0.6
			SfxKit.play(Sfx.CamelBells, camel.PrimaryPart or cf.Position)
		end
	end
end)
