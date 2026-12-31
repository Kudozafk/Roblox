-- WaterClient: aiming and holding to use a water tool (at its upgraded speed), the aim ring on the ground where the
-- water will land (within the tool's range), and "+coins" popping up where the player's own water restored ground.
-- Each tool's water stream, splash and sound are ToolEffects; notices are the main HUD's (GameUI).
-- (The water readout is the bottom-left card of the main HUD, GameUI.)
-- All decisions are the server's; this script only says where the player aims and shows what happened.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")

local Config = require(ReplicatedStorage.Shared.Water.Config)
local ToolStats = require(ReplicatedStorage.Shared.Water.ToolStats)
local events = ReplicatedStorage:WaitForChild("WaterEvents")
local useRemote = events:WaitForChild("Use")
local impactEvent = events:WaitForChild("Impact")

local player = Players.LocalPlayer
local wired = setmetatable({}, { __mode = "k" })

-- Where the player is pointing: a ray from the camera through the cursor (the screen centre in first person, where
-- the mouse is locked, and on touch screens).
-- (2026-12-06, owner: "aim has to be fixed to where the cursor is aiming but limited distance") The ray now passes
-- through things the eye does not stop at: see-through parts, parts nothing collides with (grass tufts, flowers, the
-- coin pops, the storm cloud, other players' rings), other players and the camel the player rides, so the spot is
-- the ground under the cursor. Touch screens in third person aim where the finger last tapped the world (the screen
-- centre in first person). ToolStats.clampAim then pulls the spot in to the tool's range along the same line.
local aimParams = RaycastParams.new()
aimParams.FilterType = Enum.RaycastFilterType.Exclude
local lastTouch = nil
UserInputService.TouchStarted:Connect(function(touch, processed)
	if not processed then
		lastTouch = Vector2.new(touch.Position.X, touch.Position.Y)
	end
end)
local function aimPoint()
	local camera = workspace.CurrentCamera
	local at
	if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
		local firstPerson = player:GetAttribute("ThirdPerson") ~= true
		if firstPerson or not lastTouch then
			at = camera.ViewportSize / 2
			local ray = camera:ViewportPointToRay(at.X, at.Y)
			at = nil
			local params = aimParams
			params.FilterDescendantsInstances = { player.Character, workspace:FindFirstChild("AimRing") }
			local hit = workspace:Raycast(ray.Origin, ray.Direction * 300, params)
			return if hit then hit.Position else ray.Origin + ray.Direction * 300
		end
		-- a touch position is in screen space (under the top bar); the ray wants viewport space
		at = lastTouch + game:GetService("GuiService"):GetGuiInset()
	else
		at = UserInputService:GetMouseLocation()
	end
	local ray = camera:ViewportPointToRay(at.X, at.Y)
	local ignore = { player.Character, workspace:FindFirstChild("AimRing") }
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(ignore, other.Character)
		end
	end
	local gameplay = workspace:FindFirstChild("Gameplay")
	local camel = gameplay and gameplay:FindFirstChild("Camel")
	if camel then
		table.insert(ignore, camel)
	end
	local origin, direction = ray.Origin, ray.Direction * 400
	for _ = 1, 8 do
		aimParams.FilterDescendantsInstances = ignore
		local hit = workspace:Raycast(origin, direction, aimParams)
		if not hit then
			return ray.Origin + ray.Direction * 300
		end
		local part = hit.Instance
		if part:IsA("Terrain") or (part.Transparency < 0.9 and part.CanCollide) then
			return hit.Position
		end
		table.insert(ignore, part)
	end
	return ray.Origin + ray.Direction * 300
end

-- Holding the button keeps using the tool, once per cooldown.
local function wire(tool)
	if not tool:IsA("Tool") or wired[tool] then
		return
	end
	wired[tool] = true
	local holding = false
	local run = 0
	-- one firing loop per tool: a new press ends the old loop (run), so two loops never send shots together
	local function startFiring()
		local id = tool:GetAttribute("WaterTool")
		local def = id and Config.Tools[id]
		if not def then
			return
		end
		if holding then
			return -- already firing (the touch button and a screen tap both held)
		end
		holding = true
		run += 1
		local mine = run
		local fresh = true -- (2026-12-07) the first shot of a hold: Dual Water Guns start on the left gun
		task.spawn(function()
			while holding and run == mine and tool.Parent == player.Character do
				-- (2026-11-30) also where this screen has the feet, so the server waters exactly the footprint shown
				-- (it accepts them only within a few studs of where it has the player)
				local character = player.Character
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				local root = character and character:FindFirstChild("HumanoidRootPart")
				local feet = if humanoid and root then root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0) else nil
				if not fresh and (tool:GetAttribute("Water") or 0) <= 0 then
					break -- (2026-12-07) out of water: stop the run (the first press still asks, for the "empty" notice)
				end
				useRemote:FireServer(tool, aimPoint(), feet, fresh)
				fresh = false
				task.wait(ToolStats.cooldown(player, id))
			end
			if run == mine then
				holding = false -- the loop ended by itself (tool put away): the next press starts a new one
			end
		end)
	end
	local function stopFiring()
		holding = false
	end
	tool.Activated:Connect(startFiring)
	tool.Deactivated:Connect(stopFiring)
	-- (2026-12-07, owner brief "Dual Water Guns") phones and tablets get a clear hold-to-fire button for the guns
	local ACTION = "DualGunsFire"
	tool.Equipped:Connect(function()
		if tool:GetAttribute("WaterTool") ~= "DualWaterGuns" or not UserInputService.TouchEnabled then
			return
		end
		ContextActionService:BindAction(ACTION, function(_, state)
			if state == Enum.UserInputState.Begin then
				startFiring()
			elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
				stopFiring()
			end
			return Enum.ContextActionResult.Sink
		end, true)
		ContextActionService:SetTitle(ACTION, "FIRE")
		ContextActionService:SetPosition(ACTION, UDim2.new(1, -150, 1, -190))
		local button = ContextActionService:GetButton(ACTION)
		if button then
			button.Size = UDim2.fromOffset(96, 96)
			button.ImageColor3 = Color3.fromRGB(85, 200, 245)
		end
	end)
	tool.Unequipped:Connect(function()
		stopFiring()
		ContextActionService:UnbindAction(ACTION)
	end)
	tool.AncestryChanged:Connect(function()
		if not tool:IsDescendantOf(game) then
			stopFiring()
			ContextActionService:UnbindAction(ACTION)
		end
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

-- the streak of pours that restored ground (see playChime below)
local STREAK_GAP, STREAK_MAX = 2.5, 10
local streak, lastPop = 0, 0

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
	label.TextSize = 32 + math.min(streak, STREAK_MAX)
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

-- (2026-12-05, owner: "show a quick +cells popup and a short sound on each pour") A soft coin chime with each pop. Pours
-- that keep restoring ground within STREAK_GAP seconds of each other build a streak: the chime climbs in pitch (up to
-- STREAK_MAX steps) and the popup grows a little, so a good run feels good. A sandstorm's bonus shows in the popup.
local SoundService = game:GetService("SoundService")
local chime = SoundService:FindFirstChild("Sfx") and SoundService.Sfx:FindFirstChild("CoinCountUp")
local function playChime()
	if not chime then
		return
	end
	local s = chime:Clone()
	s.Volume = chime.Volume * 0.45
	s.PlaybackSpeed = 1 + math.min(streak, STREAK_MAX) * 0.05
	s.Parent = SoundService
	s:Play()
	task.delay(0.6, function()
		s:Destroy() -- only the start of the chime: a short tick
	end)
end

-- Coins where the player's own water restored ground, when the water reaches it (2026-12-06: WaterEvents.Impact, sent
-- by the server at contact, not when the tool is used).
impactEvent.OnClientEvent:Connect(function(target, restored, who)
	if who == player.UserId and restored and restored > 0 then
		local now = os.clock()
		streak = if now - lastPop <= STREAK_GAP then streak + 1 else 0
		lastPop = now
		coinPop(target, restored * Config.Economy.CoinsPerCell * (Config.Economy.weather().coins or 1))
		playChime()
	end
end)

-- The aim ring (2026-11-30): while a water tool is held, a round ring on the ground round everything its next use will
-- water (ToolStats.patches, the same list the server waters); a jet shows a small ring on each spot along its line. Owner: first "the ring doesn't match the area", then "make the cursor back to a
-- circle": the ground turns green in whole 4x4 cells (any cell the patch touches), so each ring is drawn at the
-- patch's radius plus half a cell, the size of the green it leaves. A white rim of RIM_SEGMENTS pieces laid on the
-- terrain (so it bends over slopes), a see-through blue middle, and a white dot at the aim spot.
local RIM_SEGMENTS = 24
local MAX_RINGS = 12
local aimRing = Instance.new("Model")
aimRing.Name = "AimRing"
local function piece(name, color, material, transparency, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Color = color
	p.Material = material
	p.Transparency = transparency
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	return p
end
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

local rings = {}
local function ringAt(index)
	local ring = rings[index]
	if not ring then
		local model = Instance.new("Model")
		model.Name = "Ring" .. index
		local rim = {}
		for k = 1, RIM_SEGMENTS do
			rim[k] = piece("Rim" .. k, Color3.new(1, 1, 1), Enum.Material.Neon, 0.15)
			rim[k].Parent = model
		end
		local middle = piece("Middle", Color3.fromRGB(90, 190, 255), Enum.Material.SmoothPlastic, 0.5, Enum.PartType.Cylinder)
		middle.Parent = model
		ring = { model = model, rim = rim, middle = middle }
		rings[index] = ring
	end
	return ring
end
local aimDot = piece("Dot", Color3.new(1, 1, 1), Enum.Material.Neon, 0, Enum.PartType.Cylinder)
aimDot.Parent = aimRing

local function drawRing(ring, centre, radius, fromY)
	local at, normal = groundAt(centre.X, centre.Z, fromY)
	local points = {}
	for k = 1, RIM_SEGMENTS do
		local angle = (k - 1) / RIM_SEGMENTS * math.pi * 2
		points[k] = groundAt(at.X + math.cos(angle) * radius, at.Z + math.sin(angle) * radius, at.Y)
	end
	for k, p in ring.rim do
		local a, b = points[k], points[k % RIM_SEGMENTS + 1]
		p.Size = Vector3.new(0.22, 0.06, (b - a).Magnitude + 0.08)
		p.CFrame = CFrame.lookAt((a + b) / 2, b)
	end
	local size = radius * 2
	ring.middle.Size = Vector3.new(0.05, size - 0.4, size - 0.4)
	ring.middle.CFrame = lying(at + normal * 0.02, normal)
	ring.model.Parent = aimRing
end

local lastBuild, shownKey = 0, nil
RunService.RenderStepped:Connect(function()
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	local id = tool and tool:GetAttribute("WaterTool")
	local def = id and Config.Tools[id]
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not def or not humanoid or not root then
		aimRing.Parent = nil
		shownKey = nil
		return
	end
	local feet = root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	look = if look.Magnitude > 0.01 then look.Unit else Vector3.new(0, 0, -1)
	local spot, direction, distance = ToolStats.clampAim(def, feet, aimPoint(), look)
	-- redrawn at most 30 times a second (each ring lays 25 rays on the ground)
	local now = os.clock()
	if now - lastBuild > 1 / 30 or shownKey == nil then
		lastBuild = now
		shownKey = id
		local patches = ToolStats.patches(def, ToolStats.power(player, id), feet, spot, direction, distance)
		local used = 0
		-- (2026-12-06, owner: "make the water tool's cursor on the ground follow its spray pattern (Watering Can: 3
		-- decently spaced circles instead of one big one)") every patch of the pattern gets its own circle, for every tool
		if true then
			for _, p in patches do
				if used >= MAX_RINGS then
					break
				end
				used += 1
				drawRing(ringAt(used), p.pos, p.r + ToolStats.CELL / 2, feet.Y)
			end
		else
			-- one circle round everything the use waters (a fan's three patches, a splash and its drops)
			local centre = Vector3.zero
			for _, p in patches do
				centre += p.pos
			end
			centre /= #patches
			local radius = 0
			for _, p in patches do
				radius = math.max(radius, ((p.pos - centre) * Vector3.new(1, 0, 1)).Magnitude + p.r)
			end
			used = 1
			drawRing(ringAt(1), centre, radius + ToolStats.CELL / 2, feet.Y)
		end
		for index = used + 1, #rings do
			rings[index].model.Parent = nil
		end
	end
	local at, normal = groundAt(spot.X, spot.Z, feet.Y)
	aimDot.Size = Vector3.new(0.05, 0.45, 0.45)
	aimDot.CFrame = lying(at + normal * 0.05, normal)
	aimRing.Parent = workspace
end)
