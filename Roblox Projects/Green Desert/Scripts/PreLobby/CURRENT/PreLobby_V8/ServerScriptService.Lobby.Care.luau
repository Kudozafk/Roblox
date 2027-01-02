-- Care (2027-01-02, owner): small things only a lobby server does.
--   SPEED      "make the base speed in the lobby 20 instead of the usual 16"
--   rescue     the invisible wall (Workspace.Lobby.Colliders, parts named Edge) keeps everybody on the island; whoever gets off it all
--              the same (a glitch) is put back at the start
--   fireworks  "for new years ... when ur in the lobby and its night, fireworks every 2 minutes for 30 seconds". The Workspace attribute
--              LobbyShow is the server time a show ends; every screen draws it (Features.LobbyFireworks). FIREWORKS = false stops them
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local StarterPlayer = game:GetService("StarterPlayer")

local SPEED = 20
local FIREWORKS = true
local EVERY, SHOW = 120, 30 -- seconds from one show's start to the next, and how long it lasts
local NIGHT = { 18.2, 5.6 } -- from, to (hours)
local LOWEST, FARTHEST = 478, 240 -- studs: below this height or farther out than this is off the island

local Care = {}

local function isNight()
	return Lighting.ClockTime >= NIGHT[1] or Lighting.ClockTime < NIGHT[2]
end

function Care.start(lobby)
	StarterPlayer.CharacterWalkSpeed = SPEED
	local function onCharacter(character)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid then
			humanoid.WalkSpeed = SPEED
		end
	end
	local function onPlayer(player)
		player.CharacterAdded:Connect(onCharacter)
		if player.Character then
			onCharacter(player.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayer, player)
	end

	local spawn = lobby:FindFirstChildWhichIsA("SpawnLocation", true)
	local centre = Vector3.new(0, 500, 20000)
	task.spawn(function()
		while spawn do
			task.wait(0.5)
			for _, player in Players:GetPlayers() do
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				if root and player:GetAttribute("AdminFly") ~= true then
					local away = (root.Position - centre) * Vector3.new(1, 0, 1)
					if root.Position.Y < LOWEST or away.Magnitude > FARTHEST then
						character:PivotTo(spawn.CFrame * CFrame.new(0, 4, 0))
						root.AssemblyLinearVelocity = Vector3.zero
					end
				end
			end
		end
	end)

	task.spawn(function()
		while FIREWORKS do
			if isNight() then
				workspace:SetAttribute("LobbyShow", workspace:GetServerTimeNow() + SHOW)
				task.wait(EVERY)
			else
				task.wait(1)
			end
		end
	end)
end

return Care
