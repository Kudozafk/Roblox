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
local Monetization = require(ReplicatedStorage.Shared:WaitForChild("Monetization"))
local Scarabs = require(ReplicatedStorage.Shared:WaitForChild("Scarabs"):WaitForChild("ScarabConfig"))
local events = ReplicatedStorage:WaitForChild("WaterEvents")
local useRemote = events:WaitForChild("Use")
local impactEvent = events:WaitForChild("Impact")

local player = Players.LocalPlayer
local wired = setmetatable({}, { __mode = "k" })
-- (2026-12-26, owner brief "Verdant Oasis Seal") the Magic Water Staff: holding the button charges its spell, letting go casts
-- it; a tap is the normal cast. The hold is Shared.Staff.StaffCharge's; this script hands it the presses and the aim.
local StaffCharge = require(ReplicatedStorage.Shared:WaitForChild("Staff"):WaitForChild("StaffCharge"))
-- (2026-12-28) the camel pours one stream while the button is down: its animation is told when that starts and stops
local CamelSignals = require(ReplicatedStorage.Shared:WaitForChild("Camel"):WaitForChild("CamelSignals"))
-- (2027-01-01) the Terraformer's Hydro Beam (Features.AbilityClient): it aims like the tools do; no normal shots while it charges
local AbilityLink = require(ReplicatedStorage.Shared:WaitForChild("ToolAbility"):WaitForChild("AbilityLink"))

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

-- (2026-12-26, owner: "mobile friendly on any device") where the touch hold button sits. A tablet's jump button is bigger and
-- further in than a phone's, so there the hold button moves further left and up: clear of jump and of the hotbar.
local HOLD_ACTION = "DualGunsFire"
local holdShown = false -- the button is on the screen
local function placeHoldButton(action)
	local view = workspace.CurrentCamera.ViewportSize
	local tablet = math.min(view.X, view.Y) > 500
	ContextActionService:SetPosition(action, if tablet then UDim2.new(1, -284, 1, -228) else UDim2.new(1, -200, 1, -180))
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	if holdShown then
		placeHoldButton(HOLD_ACTION)
	end
end)

-- (2026-12-09, owner: "fix everything for mobile") a finger on the world aims while it is down and for 1.5 s after;
-- after that the aim is the screen centre, so the POUR/FIRE button never throws water at an old tap far to one side
local activeTouch, lastTouchAt = nil, 0
local TOUCH_AIM_HOLD = 1.5
UserInputService.TouchStarted:Connect(function(touch, processed)
	if not processed then
		activeTouch = touch
		lastTouch = Vector2.new(touch.Position.X, touch.Position.Y)
		lastTouchAt = os.clock()
	end
end)
UserInputService.TouchMoved:Connect(function(touch)
	if touch == activeTouch then
		lastTouch = Vector2.new(touch.Position.X, touch.Position.Y)
		lastTouchAt = os.clock()
	end
end)
UserInputService.TouchEnded:Connect(function(touch)
	if touch == activeTouch then
		activeTouch = nil
		lastTouchAt = os.clock()
	end
end)
local function aimPoint()
	local camera = workspace.CurrentCamera
	local at
	-- (2026-12-31) in the sky view (Features.SkyView) the cursor still aims, from much farther away; a touch screen waters
	-- the way the player faces
	local high = player:GetAttribute("SkyStage") ~= nil
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if high and root and UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
		return root.Position + root.CFrame.LookVector * Vector3.new(1, 0, 1) * 300
	end
	if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
		local firstPerson = player:GetAttribute("ThirdPerson") ~= true
		if firstPerson or not lastTouch or (not activeTouch and os.clock() - lastTouchAt > TOUCH_AIM_HOLD) then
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
	for _, camel in if gameplay then gameplay:GetChildren() else {} do
		if camel.Name == "Camel" then -- (2026-12-29) there can be several
			table.insert(ignore, camel)
		end
	end
	local origin, direction = ray.Origin, ray.Direction * (if high then 9000 else 400)
	for _ = 1, 8 do
		aimParams.FilterDescendantsInstances = ignore
		local hit = workspace:Raycast(origin, direction, aimParams)
		if not hit then
			break
		end
		local part = hit.Instance
		if part:IsA("Terrain") or (part.Transparency < 0.9 and part.CanCollide) then
			return hit.Position
		end
		table.insert(ignore, part)
	end
	if high and root and ray.Direction.Y < -0.01 then -- past the edge of the land: the same way, level with the player
		return ray.Origin + ray.Direction * ((root.Position.Y - ray.Origin.Y) / ray.Direction.Y)
	end
	return ray.Origin + ray.Direction * 300
end
AbilityLink.aim = aimPoint

-- Holding the button keeps using the tool, once per cooldown.
local function wire(tool)
	if not tool:IsA("Tool") or wired[tool] then
		return
	end
	wired[tool] = true
	local holding = false
	local run = 0
	-- one firing loop per tool: a new press ends the old loop (run), so two loops never send shots together
	local function feetNow()
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		return if humanoid and root then root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0) else nil
	end
	local function startFiring()
		local id = tool:GetAttribute("WaterTool")
		local def = id and Config.Tools[id]
		if not def or def.wearable then
			return
		end
		if holding then
			return -- already firing (the touch button and a screen tap both held)
		end
		holding = true
		run += 1
		local mine = run
		if def.charged then
			StaffCharge.begin(tool, aimPoint, feetNow)
			return
		end
		if def.stream then
			CamelSignals.fire("Hold", true)
		end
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
					if def.stream then
						CamelSignals.fire("Empty") -- the canister ran dry in the middle of a hold
					end
					break -- (2026-12-07) out of water: stop the run (the first press still asks, for the "empty" notice)
				end
				if not AbilityLink.busy then
					useRemote:FireServer(tool, aimPoint(), feet, fresh)
					fresh = false
				end
				task.wait(ToolStats.cooldown(player, id))
			end
			if run == mine then
				holding = false -- the loop ended by itself (tool put away): the next press starts a new one
				if def.stream then
					CamelSignals.fire("Hold", false)
				end
			end
		end)
	end
	-- released: true when the button was let go (cast), false when the hold was cut off (cancel)
	local function stopFiring(released)
		local id = tool:GetAttribute("WaterTool")
		local def = id and Config.Tools[id]
		if def and def.charged and holding then
			if not StaffCharge.finish(tool, released == true) and tool.Parent == player.Character then
				useRemote:FireServer(tool, aimPoint(), feetNow(), true) -- a tap: the normal quick cast
			end
		end
		holding = false
		if def and def.stream then
			CamelSignals.fire("Hold", false)
		end
	end
	tool.Activated:Connect(startFiring)
	tool.Deactivated:Connect(function()
		stopFiring(true)
	end)
	-- (2026-12-07, owner brief "Dual Water Guns") phones and tablets get a clear hold-to-fire button for the guns
	local ACTION = HOLD_ACTION
	tool.Equipped:Connect(function()
		-- (2026-12-09) every water tool gets the hold button on touch screens (it was the Dual Water Guns only)
		local waterId = tool:GetAttribute("WaterTool")
		if not waterId or not Config.Tools[waterId] or Config.Tools[waterId].wearable or not UserInputService.TouchEnabled then
			return
		end
		ContextActionService:BindAction(ACTION, function(_, state)
			if state == Enum.UserInputState.Begin then
				startFiring()
			elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
				stopFiring(state == Enum.UserInputState.End)
			end
			return Enum.ContextActionResult.Sink
		end, true)
		ContextActionService:SetTitle(ACTION, if waterId == "DualWaterGuns" then "FIRE" elseif waterId == "MagicWaterStaff" then "CAST" else "POUR")
		-- (2026-12-15) up and to the left of the jump button: clear of jump, of the Shop / Collection / Achievements rail
		-- on the right edge and of the hotbar at the bottom, on landscape phones down to 640 x 360
		holdShown = true
		placeHoldButton(ACTION)
		local button = ContextActionService:GetButton(ACTION)
		if button then
			button.Size = UDim2.fromOffset(96, 96)
			button.ImageColor3 = Color3.fromRGB(85, 200, 245)
		end
	end)
	tool.Unequipped:Connect(function()
		stopFiring(false)
		holdShown = false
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
local COIN_IMAGE = "rbxassetid://" .. require(game:GetService("ReplicatedStorage").Shared:WaitForChild("UI"):WaitForChild("HudIcons")).Coin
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
impactEvent.OnClientEvent:Connect(function(target, restored, who, toolId)
	if who == player.UserId and restored and restored > 0 then
		local now = os.clock()
		streak = if now - lastPop <= STREAK_GAP then streak + 1 else 0
		lastPop = now
		-- (2027-01-01) as the server pays it: a milestone's extra coins, and the share a bought drone pays
		local times = require(ReplicatedStorage.Shared.Milestones).coins(player, true) * (if toolId == "WateringDrone" then require(ReplicatedStorage.Shared.Helpers.HelperConfig).DroneCoinShare else 1)
		coinPop(target, math.floor(restored * times * Config.Economy.CoinsPerCell * (Config.Economy.weather().coins or 1) * Scarabs.times(player, "Coins") * require(ReplicatedStorage.Shared.Monetization).times(player, "DoubleGold") + 0.5))
		playChime()
	end
end)

-- The aim ring (2026-11-30): while a water tool is held, a ring on the ground round everything its next use will water
-- (ToolStats.patches, the same list the server waters). The ground turns green in whole 4x4 cells (any cell the patch
-- touches), so each circle is drawn at the patch's radius plus half a cell, the size of the green it leaves.
-- (2026-12-27, owner: "fix custom circles showing on ground") Circles that touch are drawn as ONE shape: only the outer
-- edge is drawn (never a line through the middle) and the blue inside is one even sheet (it used to be a disc per circle,
-- darker wherever two overlapped). The rim lies on the ground piece by piece; the sheet is flat, so it fades out where the
-- ground is too uneven for it instead of cutting through the dunes.
local PIECE = 1.1 -- studs: about how long each piece of the rim is
local MAX_PIECES = 170
local TAU = math.pi * 2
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

local aimDot = piece("Dot", Color3.new(1, 1, 1), Enum.Material.Neon, 0, Enum.PartType.Cylinder)
aimDot.Parent = aimRing

-- The parts of circle i's edge that no other circle covers: { { from, to }, ... } in radians (from < to).
local function openArcs(circles, i)
	local me = circles[i]
	local covered = {}
	for j, other in circles do
		if j ~= i then
			local dx, dz = other.x - me.x, other.z - me.z
			local d = math.sqrt(dx * dx + dz * dz)
			if d + me.r <= other.r + 0.01 and (other.r > me.r + 0.01 or j < i) then
				return {} -- all of it lies inside the other one
			elseif d < me.r + other.r and d > math.abs(me.r - other.r) then
				local middle = math.atan2(dz, dx) % TAU
				local half = math.acos(math.clamp((me.r * me.r + d * d - other.r * other.r) / (2 * me.r * d), -1, 1))
				local from, to = middle - half, middle + half
				if from < 0 then
					table.insert(covered, { from + TAU, TAU })
					from = 0
				end
				if to > TAU then
					table.insert(covered, { 0, to - TAU })
					to = TAU
				end
				table.insert(covered, { from, to })
			end
		end
	end
	table.sort(covered, function(p, q)
		return p[1] < q[1]
	end)
	local open, at = {}, 0
	for _, c in covered do
		if c[1] > at + 0.001 then
			table.insert(open, { at, c[1] })
		end
		at = math.max(at, c[2])
	end
	if at < TAU - 0.001 then
		table.insert(open, { at, TAU })
	end
	return open
end

-- The circles sorted into groups that touch each other.
local function groupsOf(circles)
	local group, groups = {}, {}
	for i = 1, #circles do
		if not group[i] then
			local mine, look = {}, { i }
			group[i] = mine
			while #look > 0 do
				local a = table.remove(look)
				table.insert(mine, a)
				for b = 1, #circles do
					if not group[b] and (circles[a].x - circles[b].x) ^ 2 + (circles[a].z - circles[b].z) ^ 2 < (circles[a].r + circles[b].r) ^ 2 then
						group[b] = mine
						table.insert(look, b)
					end
				end
			end
			table.insert(groups, mine)
		end
	end
	return groups
end

local rim = {}
local function rimPiece(index)
	local p = rim[index]
	if not p then
		p = piece("Rim" .. index, Color3.new(1, 1, 1), Enum.Material.Neon, 0.15)
		rim[index] = p
	end
	return p
end

-- One even blue sheet per group, on a flat see-through part: a lone circle is one round frame; circles that overlap are
-- filled row by row, so no spot is ever painted twice (a CanvasGroup's transparency does nothing on a part).
local SHEET_PIXELS = 24 -- a stud
local BLUE = Color3.fromRGB(90, 190, 255)
local ROW_PIXELS = 5
local sheets = {}
local function sheetAt(index)
	local sheet = sheets[index]
	if not sheet then
		local part = piece("Middle" .. index, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, 1)
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Top
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.LightInfluence = 1
		gui.Active = false
		local disc = Instance.new("Frame")
		disc.BorderSizePixel = 0
		disc.BackgroundColor3 = BLUE
		disc.Size = UDim2.fromScale(1, 1)
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = disc
		disc.Parent = gui
		gui.Parent = part
		sheet = { part = part, gui = gui, disc = disc, rows = {}, shape = nil, see = nil }
		sheets[index] = sheet
	end
	return sheet
end

-- Fills the shape of `spots` ({ along, across, radius } in pixels) with rows that never overlap.
local function fillRows(sheet, spots, width, height)
	local used = 0
	for top = 0, height - 1, ROW_PIXELS do
		local y = top + ROW_PIXELS / 2
		local spans = {}
		for _, s in spots do
			local half = s[3] * s[3] - (y - s[2]) ^ 2
			if half > 0 then
				half = math.sqrt(half)
				table.insert(spans, { s[1] - half, s[1] + half })
			end
		end
		table.sort(spans, function(a, b)
			return a[1] < b[1]
		end)
		local k = 1
		while k <= #spans do
			local from, to = spans[k][1], spans[k][2]
			while k < #spans and spans[k + 1][1] <= to do
				k += 1
				to = math.max(to, spans[k][2])
			end
			k += 1
			used += 1
			local row = sheet.rows[used]
			if not row then
				row = Instance.new("Frame")
				row.BorderSizePixel = 0
				row.BackgroundColor3 = BLUE
				row.Parent = sheet.gui
				sheet.rows[used] = row
			end
			row.Visible = true
			from, to = math.floor(from + 0.5), math.floor(to + 0.5)
			row.Position = UDim2.fromOffset(from, top)
			row.Size = UDim2.fromOffset(to - from, ROW_PIXELS)
		end
	end
	for index = used + 1, #sheet.rows do
		sheet.rows[index].Visible = false
	end
end

local function drawSheet(sheet, circles, group, points, direction)
	-- the plane through the rim's points
	local centre = Vector3.zero
	for _, p in points do
		centre += p
	end
	centre /= #points
	local normal = Vector3.zero
	for k, p in points do
		local across = (p - centre):Cross(points[k % #points + 1] - centre)
		normal += if across.Y < 0 then -across else across
	end
	normal = if normal.Magnitude > 0.01 then normal.Unit else Vector3.yAxis
	-- how far the ground leaves it
	local worst = 0
	for _, p in points do
		worst = math.max(worst, math.abs((p - centre):Dot(normal)))
	end
	local middle = groundAt(centre.X, centre.Z, centre.Y)
	worst = math.max(worst, (middle - centre):Dot(normal), (centre - middle):Dot(normal) * 0.6)
	local see = 0.62 + 0.38 * math.clamp((worst - 0.3) / 0.5, 0, 1)
	if see >= 0.99 then
		sheet.part.Parent = nil
		return
	end
	local right = direction:Cross(normal).Unit
	local ahead = normal:Cross(right)
	local halfX, halfZ, spots = 0, 0, {}
	for n, i in group do
		local c = circles[i]
		local flat = Vector3.new(c.x - centre.X, 0, c.z - centre.Z)
		local x, z = flat:Dot(right), flat:Dot(ahead)
		spots[n] = { x, z, c.r }
		halfX, halfZ = math.max(halfX, math.abs(x) + c.r), math.max(halfZ, math.abs(z) + c.r)
	end
	local pixels = math.min(SHEET_PIXELS, 1000 / (2 * math.max(halfX, halfZ)))
	sheet.part.Size = Vector3.new(halfX * 2, 0.05, halfZ * 2)
	sheet.part.CFrame = CFrame.fromMatrix(centre + normal * 0.08, right, normal, -ahead)
	-- a picture on a part's top face runs with its x along the part's -Z (here: ahead) and its y along +X (here: right)
	sheet.gui.CanvasSize = Vector2.new(math.ceil(halfZ * 2 * pixels), math.ceil(halfX * 2 * pixels))
	local lone = #spots == 1
	local shape = if lone then "disc" else ""
	if not lone then
		for n, spot in spots do
			spot[1], spot[2], spot[3] = math.floor((halfZ + spot[2]) * pixels + 0.5), math.floor((halfX + spot[1]) * pixels + 0.5), math.floor(spot[3] * pixels + 0.5)
			shape ..= `{spot[1]},{spot[2]},{spot[3]};`
		end
	end
	if sheet.shape ~= shape then -- the same tool on even ground keeps its shape: nothing to redraw
		sheet.shape = shape
		sheet.disc.Visible = lone
		if lone then
			for _, row in sheet.rows do
				row.Visible = false
			end
		else
			fillRows(sheet, spots, sheet.gui.CanvasSize.X, sheet.gui.CanvasSize.Y)
		end
		sheet.see = nil
	end
	see = math.floor(see * 50 + 0.5) / 50
	if sheet.see ~= see then
		sheet.see = see
		sheet.disc.BackgroundTransparency = see
		for _, row in sheet.rows do
			row.BackgroundTransparency = see
		end
	end
	sheet.part.Parent = aimRing
end

local function drawShape(patches, feet, direction)
	local circles = {}
	for index, p in patches do
		circles[index] = { x = p.pos.X, z = p.pos.Z, r = p.r + ToolStats.CELL / 2 }
	end
	local groups = groupsOf(circles)
	local used = 0
	local around = 0
	for _, c in circles do
		around += TAU * c.r
	end
	local length = math.max(PIECE, around / MAX_PIECES) -- the camel's huge circle gets longer pieces, not more of them
	for g, group in groups do
		local points = {}
		for _, i in group do
			local c = circles[i]
			local y = groundAt(c.x, c.z, feet.Y).Y
			for _, arc in openArcs(circles, i) do
				local count = math.max(1, math.ceil((arc[2] - arc[1]) * c.r / length))
				local before
				for k = 0, count do
					local angle = arc[1] + (arc[2] - arc[1]) * k / count
					local at = groundAt(c.x + math.cos(angle) * c.r, c.z + math.sin(angle) * c.r, y)
					if before and (at - before).Magnitude > 0.02 then
						used += 1
						local p = rimPiece(used)
						p.Size = Vector3.new(0.22, 0.06, (at - before).Magnitude + 0.08)
						p.CFrame = CFrame.lookAt((before + at) / 2, at)
						p.Parent = aimRing
					end
					if k > 0 or count == 1 or arc[2] - arc[1] < TAU - 0.01 then
						table.insert(points, at)
					end
					before = at
				end
			end
		end
		if #points >= 3 then
			drawSheet(sheetAt(g), circles, group, points, direction)
		end
	end
	for index = used + 1, #rim do
		rim[index].Parent = nil
	end
	for index = #groups + 1, #sheets do
		sheets[index].part.Parent = nil
	end
end

local lastBuild, shownKey = 0, nil
RunService.RenderStepped:Connect(function()
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	local id = tool and tool:GetAttribute("WaterTool")
	local def = id and Config.Tools[id]
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local beam = AbilityLink.patches and AbilityLink.patches() -- while the Hydro Beam charges: where it will run
	if not def or def.wearable or StaffCharge.casting(def) or (AbilityLink.busy and not beam) or not humanoid or not root then
		aimRing.Parent = nil
		shownKey = nil
		return
	end
	local feet = root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	look = if look.Magnitude > 0.01 then look.Unit else Vector3.new(0, 0, -1)
	local spot, direction, distance = ToolStats.clampAim(def, feet, aimPoint(), look)
	-- redrawn at most 30 times a second (every rim piece asks where the ground is)
	local now = os.clock()
	if now - lastBuild > 1 / 30 or shownKey == nil then
		lastBuild = now
		shownKey = id
		local patches = ToolStats.patches(def, ToolStats.power(player, id), feet, spot, direction, distance)
		if def.charged then
			-- while the staff charges, the rings show where its orbs will come down
			local ahead = (spot - feet) * Vector3.new(1, 0, 1)
			patches = StaffCharge.patches(def, spot, if ahead.Magnitude > 1 then ahead.Unit else look) or patches
		end
		if beam then
			patches, spot = beam, beam[#beam].pos
		end
		local wide = {} -- (2027-01-02) the Restoration Boost makes them wider, as the server does
		for i, p in patches do
			wide[i] = { pos = p.pos, r = Monetization.widen(player, p.r, p.more) }
		end
		drawShape(wide, feet, direction)
		local at, normal = groundAt(spot.X, spot.Z, feet.Y)
		aimDot.Size = Vector3.new(0.05, 0.45, 0.45)
		aimDot.CFrame = lying(at + normal * 0.14, normal)
	end
	aimRing.Parent = workspace
end)
