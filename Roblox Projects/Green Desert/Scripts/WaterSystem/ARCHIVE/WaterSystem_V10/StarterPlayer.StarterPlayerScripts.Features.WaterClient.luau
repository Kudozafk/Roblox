-- WaterClient: aiming and holding to use a water tool (at its upgraded speed), the aim ring on the ground where the
-- water will land (within the tool's range), and "+coins" popping up where the player's own water restored ground.
-- Each tool's water stream, splash and sound are ToolEffects; notices are the main HUD's (GameUI).
-- (The water readout is the bottom-left card of the main HUD, GameUI.)
-- All decisions are the server's; this script only says where the player aims and shows what happened.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Water.Config)
local ToolStats = require(ReplicatedStorage.Shared.Water.ToolStats)
local events = ReplicatedStorage:WaitForChild("WaterEvents")
local useRemote = events:WaitForChild("Use")
local effect = events:WaitForChild("Effect")

local player = Players.LocalPlayer
local wired = setmetatable({}, { __mode = "k" })

-- Where the player is pointing: a ray from the camera through the cursor (the screen centre in first person, where
-- the mouse is locked, and on touch screens).
local function aimPoint()
	local camera = workspace.CurrentCamera
	local at = if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then camera.ViewportSize / 2 else UserInputService:GetMouseLocation()
	local ray = camera:ViewportPointToRay(at.X, at.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 300, params)
	return if hit then hit.Position else ray.Origin + ray.Direction * 300
end

-- Holding the button keeps using the tool, once per cooldown.
local function wire(tool)
	if not tool:IsA("Tool") or wired[tool] then
		return
	end
	wired[tool] = true
	local holding = false
	local run = 0
	tool.Activated:Connect(function()
		local id = tool:GetAttribute("WaterTool")
		local def = id and Config.Tools[id]
		if not def then
			return
		end
		holding = true
		run += 1
		local mine = run
		task.spawn(function()
			while holding and run == mine and tool.Parent == player.Character do
				useRemote:FireServer(tool, aimPoint())
				task.wait(ToolStats.cooldown(player, id))
			end
		end)
	end)
	tool.Deactivated:Connect(function()
		holding = false
	end)
	tool.Unequipped:Connect(function()
		holding = false
	end)
end

local function onCharacter(character)
	character.ChildAdded:Connect(wire)
	for _, child in character:GetChildren() do
		wire(child)
	end
end

player.CharacterAdded:Connect(onCharacter)
if player.Character then
	onCharacter(player.Character)
end

-- "+N" coins (with the coin icon) rising from where the player's water restored ground.
local COIN_IMAGE = "rbxassetid://84697600263846"
local function coinPop(position, amount)
	local anchor = Instance.new("Part")
	anchor.Name = "CoinPop"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.Position = position + Vector3.new(0, 2, 0)
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromOffset(120, 44)
	board.AlwaysOnTop = true
	board.LightInfluence = 0
	board.MaxDistance = 120
	board.Parent = anchor
	local icon = Instance.new("ImageLabel")
	icon.BackgroundTransparency = 1
	icon.Image = COIN_IMAGE
	icon.Size = UDim2.fromOffset(36, 36)
	icon.Position = UDim2.fromOffset(4, 4)
	icon.Parent = board
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.Text = "+" .. amount
	label.TextSize = 32
	label.TextColor3 = Color3.fromRGB(255, 208, 0)
	label.TextStrokeTransparency = 0
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Position = UDim2.fromOffset(44, 0)
	label.Size = UDim2.fromOffset(76, 44)
	label.Parent = board
	anchor.Parent = workspace
	local info = TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(anchor, info, { Position = anchor.Position + Vector3.new(0, 3.5, 0) }):Play()
	TweenService:Create(label, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	TweenService:Create(icon, info, { ImageTransparency = 1 }):Play()
	Debris:AddItem(anchor, 1.1)
end

-- Coins where the player's own water restored ground.
effect.OnClientEvent:Connect(function(_origin, target, _mode, _radius, _restoreRadius, restored, who)
	if who == player.UserId and restored and restored > 0 then
		coinPop(target, restored * Config.Economy.CoinsPerCell)
	end
end)

-- The aim ring: while a water tool is held, a ring on the ground where its water will land (pulled in to the
-- tool's range, sized to its restore patch). The server works out the same spot (ToolStats.clampAim).
local ToolStatsAim = ToolStats
-- A white rim of RIM_SEGMENTS short pieces, each laid on the terrain under it (so the ring bends over slopes and
-- bumps instead of cutting into them), a see-through blue middle and a white dot tilted to the ground's slope. On
-- grass they sit at the top of the blades (the terrain's tall grass would hide anything on the ground, even a
-- Highlight or an always-on-top SurfaceGui).
local RIM_SEGMENTS = 24
local aimRing = Instance.new("Model")
aimRing.Name = "AimRing"
local function aimDisc(name, color, material, transparency)
	local disc = Instance.new("Part")
	disc.Name = name
	disc.Shape = Enum.PartType.Cylinder
	disc.Color = color
	disc.Material = material
	disc.Transparency = transparency
	disc.Anchored = true
	disc.CanCollide = false
	disc.CanTouch = false
	disc.CanQuery = false
	disc.CastShadow = false
	disc.Parent = aimRing
	return disc
end
local rimPieces = {}
for index = 1, RIM_SEGMENTS do
	local piece = aimDisc("Rim" .. index, Color3.new(1, 1, 1), Enum.Material.Neon, 0.15)
	piece.Shape = Enum.PartType.Block
	rimPieces[index] = piece
end
local aimMiddle = aimDisc("Middle", Color3.fromRGB(90, 190, 255), Enum.Material.SmoothPlastic, 0.45)
local aimDot = aimDisc("Dot", Color3.new(1, 1, 1), Enum.Material.Neon, 0)
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { workspace.Terrain }

-- The ground under (x, z), searched from `fromY` down: its point lifted above the grass blades, and its normal.
local function groundAt(x, z, fromY)
	local hit = workspace:Raycast(Vector3.new(x, fromY + 20, z), Vector3.new(0, -80, 0), groundParams)
	if not hit then
		return Vector3.new(x, fromY, z), Vector3.yAxis
	end
	local lift = if hit.Material == Enum.Material.Grass or hit.Material == Enum.Material.LeafyGrass then 1.1 else 0.12
	return hit.Position + Vector3.new(0, lift, 0), hit.Normal
end

-- A flat cylinder (its axis is X) lying on a surface with this normal.
local function lying(at, normal)
	local side = normal:Cross(Vector3.zAxis)
	if side.Magnitude < 0.01 then
		side = normal:Cross(Vector3.xAxis)
	end
	return CFrame.fromMatrix(at, normal, side.Unit)
end

RunService.RenderStepped:Connect(function()
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	local id = tool and tool:GetAttribute("WaterTool")
	local def = id and Config.Tools[id]
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not def or not humanoid or not root then
		aimRing.Parent = nil
		return
	end
	local feet = root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	local spot = ToolStatsAim.clampAim(def, feet, aimPoint(), if look.Magnitude > 0.01 then look.Unit else Vector3.new(0, 0, -1))
	local centreHit = workspace:Raycast(spot + Vector3.new(0, 40, 0), Vector3.new(0, -120, 0), groundParams)
	local at, normal = groundAt(spot.X, spot.Z, if centreHit then centreHit.Position.Y else spot.Y)
	local size = math.max(def.restore * ToolStatsAim.power(player, id) * 2, 1.5)
	local radius = size / 2
	-- the rim: a point on the ground every 15 degrees, a piece from each to the next
	local points = {}
	for index = 1, RIM_SEGMENTS do
		local angle = (index - 1) / RIM_SEGMENTS * math.pi * 2
		points[index] = groundAt(at.X + math.cos(angle) * radius, at.Z + math.sin(angle) * radius, at.Y)
	end
	for index, piece in rimPieces do
		local a, b = points[index], points[index % RIM_SEGMENTS + 1]
		piece.Size = Vector3.new(0.24, 0.06, (b - a).Magnitude + 0.08)
		piece.CFrame = CFrame.lookAt((a + b) / 2, b)
	end
	aimMiddle.Size = Vector3.new(0.05, size - 0.45, size - 0.45)
	aimMiddle.CFrame = lying(at + normal * 0.02, normal)
	aimDot.Size = Vector3.new(0.05, 0.45, 0.45)
	aimDot.CFrame = lying(at + normal * 0.05, normal)
	aimRing.Parent = workspace
end)
