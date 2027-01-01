-- ToolTanks (2027-01-01, owner's boards, "Visual States"): the tank, the light in it and every lamp of the Terraformer and the
-- Dual Water Guns show how much water is left: blue, yellow at 25% or less, red when empty. On every screen, for every player's
-- tool. While the Hydro Beam charges the Terraformer's lamps burn up to white.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Ability = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ToolAbility")
local A = require(Ability:WaitForChild("AbilityConfig"))
local BeamFx = require(Ability:WaitForChild("BeamFx"))
local ToolStats = require(ReplicatedStorage.Shared.Water.ToolStats)
local KINDS = { _Water = "water", _Caustic = "web", _Glow = "glow", _Glass = "glass" }
local CHANGE = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local tanks = {} -- [tool] = { player, parts = { { part, kind } }, light, state }

local function paint(tool, at_once)
	local tank = tanks[tool]
	local capacity = math.max(ToolStats.capacity(tank.player, tool:GetAttribute("WaterTool")), 1)
	local name = A.stateOf((tool:GetAttribute("Water") or 0) / capacity)
	if tank.state == name then
		return
	end
	tank.state = name
	local colors = A.States[name]
	for _, entry in tank.parts do
		local goal = { Color = colors[entry[2]] }
		if entry[2] == "glass" then
			goal.Transparency = if name == "Out" then 0.62 else 0.78 -- an empty tank's glass shows red itself
		end
		if at_once then
			for key, value in goal do
				entry[1][key] = value
			end
		else
			TweenService:Create(entry[1], CHANGE, goal):Play()
		end
	end
	for _, light in tank.lights do
		light.Color = colors.glow
		light.Brightness = if name == "Out" then 0.9 else 0.7
	end
end

local function add(player, tool)
	local id = tool:GetAttribute("WaterTool")
	if not A.abilityOf(id) or tanks[tool] then
		return
	end
	local tank = { player = player, parts = {}, lights = {} }
	for _, part in tool:GetDescendants() do
		if part:IsA("BasePart") then
			for ending, kind in KINDS do
				if string.sub(part.Name, -#ending) == ending then
					-- the light in the water is a see-through picture on its own skin: its tint is the SurfaceAppearance's
					table.insert(tank.parts, { part:FindFirstChildOfClass("SurfaceAppearance") or part, kind })
					if kind == "water" then
						local light = Instance.new("PointLight")
						light.Name, light.Range, light.Shadows = "TankGlow", 6, false
						light.Parent = part
						table.insert(tank.lights, light)
					end
				end
			end
		end
	end
	tanks[tool] = tank
	tank.link = tool:GetAttributeChangedSignal("Water"):Connect(function()
		paint(tool)
	end)
	paint(tool, true)
end
local function drop(tool)
	local tank = tanks[tool]
	if tank then
		tanks[tool] = nil
		tank.link:Disconnect()
		for _, light in tank.lights do
			light:Destroy()
		end
	end
end

RunService.Heartbeat:Connect(function()
	for tool, tank in tanks do
		local k = BeamFx.charging(tank.player.UserId)
		if k or tank.hot then
			local colors = A.States[tank.state]
			local beat = if k then k * (0.72 + 0.28 * math.sin(os.clock() * (10 + 22 * k))) else 0
			for _, entry in tank.parts do
				if entry[2] ~= "glass" then
					entry[1].Color = colors[entry[2]]:Lerp(A.Colors.white, beat * (if entry[2] == "water" then 0.55 else 0.9))
				end
			end
			for _, light in tank.lights do
				light.Brightness = 0.7 + 2.5 * beat
			end
			tank.hot = k ~= nil
		end
	end
end)

local function watchPlayer(player)
	local function onCharacter(character)
		local function check(child)
			if child:IsA("Tool") then
				task.defer(add, player, child) -- its parts come with it
			end
		end
		character.ChildAdded:Connect(check)
		character.ChildRemoved:Connect(drop)
		for _, child in character:GetChildren() do
			check(child)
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
