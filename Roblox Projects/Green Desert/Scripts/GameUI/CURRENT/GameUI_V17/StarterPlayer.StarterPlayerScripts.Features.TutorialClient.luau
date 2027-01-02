-- TutorialClient (2026-12-15, owner brief "Tutorial system build brief"). Draws the tutorial the server runs
-- (ServerScriptService.Tutorial) from the player's attributes TutStep / TutTotal / TutTarget / TutRadius / TutCount /
-- TutGoal / TutTool / TutPrice / TutIcon:
--   * the step bubble, top centre just under the Desert Restoration bar ("STEP 2 OF 6" + the instruction + progress)
--   * one objective card with a pin over the target (icon, name, progress, distance), always facing the camera
--   * a mint dashed path on the ground from the player to the target (PathfindingService, pooled dashes)
--   * a gold outline around the target: a square with corner posts for the sand patch, a ring for a point
--   * a green banner when a step with a banner begins, and the final banner; then everything is removed
-- It never decides that a step is done; it only shows what the server says. Look: Shared.TutorialConfig.Look.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local PathfindingService = game:GetService("PathfindingService")

local Config = require(ReplicatedStorage.Shared.TutorialConfig)
local Look = Config.Look
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local TOTAL = #Config.Steps
local DONE = TOTAL + 1
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")
local WHITE = Color3.new(1, 1, 1)

if not Config.Enabled then
	return
end

-- wait for the server to decide (TutStep), at most a while; DONE or nothing means no tutorial
local waited = 0
while player:GetAttribute("TutStep") == nil and waited < 40 do
	waited += task.wait(0.5)
end
if (tonumber(player:GetAttribute("TutStep")) or DONE) >= DONE then
	return
end

-- ---------- sounds (the game's own, through SfxKit so they never stack) ----------
local sfxFolder = SoundService:FindFirstChild("Sfx")
local Kit = sfxFolder and sfxFolder:FindFirstChild("SfxKit") and require(sfxFolder.SfxKit)
local SOUNDS = {
	StepStart = "LanternLit", -- light positive tick
	ObjectivePing = "LanternLit",
	Progress = "CoinCountUp",
	StepComplete = "QuestClaim",
	UnlockBanner = "RestorationMilestone",
}
local function sound(kind)
	local s = sfxFolder and sfxFolder:FindFirstChild(SOUNDS[kind] or "")
	if s and Kit then
		Kit.play(s)
	end
end

-- ---------- the HUD's own art ----------
local hud = playerGui:WaitForChild("GameHUD", 60)
local hudRoot = hud and hud:WaitForChild("Root", 30)
local function hudImage(...)
	local at = hudRoot
	for _, name in { ... } do
		at = at and at:FindFirstChild(name)
	end
	return at and at:IsA("ImageLabel") and at.Image or nil
end
local ICONS = {
	drop = "rbxassetid://" .. require(game:GetService("ReplicatedStorage").Shared:WaitForChild("UI"):WaitForChild("HudIcons")).Drop,
	leaf = "rbxassetid://" .. require(ReplicatedStorage.Shared.UI.HudIcons).Leaf,
	coin = "rbxassetid://" .. require(game:GetService("ReplicatedStorage").Shared:WaitForChild("UI"):WaitForChild("HudIcons")).Coin,
	cart = hudImage("ShopButton", "ImageLabel") or "",
	pin = hudImage("MapButton", "ImageLabel") or "",
}

local function canvasScale()
	local ui = hudRoot and hudRoot:FindFirstChild("UIScale")
	return if ui then ui.Scale else math.clamp(workspace.CurrentCamera.ViewportSize.Y / 1080, 0.6, 1.3)
end

local function new(className, props, parent)
	local inst = Instance.new(className)
	for k, v in props do
		inst[k] = v
	end
	inst.Parent = parent
	return inst
end
local function corner(obj, px)
	new("UICorner", { CornerRadius = UDim.new(0, px) }, obj)
end
local function label(parent, props)
	local l = new("TextLabel", { BackgroundTransparency = 1, FontFace = FONT, TextColor3 = WHITE, TextWrapped = true }, parent)
	for k, v in props do
		l[k] = v
	end
	new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 2, Transparency = 0.2 }, l)
	return l
end

-- ---------- screen: step bubble and banner ----------
local gui = new("ScreenGui", { Name = "TutorialGui", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 4, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
local screenRoot = new("Frame", { Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)

local bubble = new("Frame", { Name = "StepBubble", AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Look.Panel, BackgroundTransparency = 0.12, Size = UDim2.fromOffset(Look.StepBubbleWidthDesktop, 0), AutomaticSize = Enum.AutomaticSize.Y }, screenRoot)
corner(bubble, 18)
new("UIStroke", { Color = Color3.fromRGB(0, 0, 0), Thickness = 2, Transparency = 0.4 }, bubble)
local bubbleScale = new("UIScale", {}, bubble)
local content = new("Frame", { Name = "Content", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y }, bubble)
new("UIPadding", { PaddingLeft = UDim.new(0, 58), PaddingRight = UDim.new(0, 18), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 12) }, content)
new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, content)
local stepLabel = label(content, { Name = "StepLabel", LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 28), TextSize = 24, TextColor3 = Look.Accent, TextXAlignment = Enum.TextXAlignment.Left })
local instructionLabel = label(content, { Name = "InstructionLabel", LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 30, TextXAlignment = Enum.TextXAlignment.Left })
local hintLabel = label(content, { Name = "Hint", LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 24), TextSize = 21, TextColor3 = Color3.fromRGB(190, 230, 220), TextXAlignment = Enum.TextXAlignment.Left, Visible = false })
local progressRow = new("Frame", { Name = "OptionalProgress", LayoutOrder = 4, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), Visible = false }, content)
local track = new("Frame", { Name = "Track", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.new(1, -110, 0, 12), BackgroundColor3 = Color3.fromRGB(40, 56, 46), BorderSizePixel = 0 }, progressRow)
corner(track, 6)
local fillBar = new("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Look.Active, BorderSizePixel = 0 }, track)
corner(fillBar, 6)
local countLabel = label(progressRow, { Name = "Count", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.new(0, 104, 1, 0), TextSize = 21, TextXAlignment = Enum.TextXAlignment.Right })
local dot = new("Frame", { Name = "Dot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 30, 0, 38), Size = UDim2.fromOffset(26, 26), BackgroundColor3 = Look.Active, BorderSizePixel = 0 }, bubble)
corner(dot, 13)
new("UIStroke", { Color = WHITE, Thickness = 2, Transparency = 0.3 }, dot)
local check = label(dot, { Name = "Check", Size = UDim2.fromScale(1, 1), Text = "\u{2714}", TextSize = 18, Visible = false })
local skip = new("TextButton", { Name = "Skip", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Size = UDim2.fromOffset(78, 26), BackgroundTransparency = 1, FontFace = FONT, Text = "Skip", TextSize = 19, TextColor3 = Color3.fromRGB(170, 190, 180), TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Top, Visible = Config.CanSkip }, bubble)

-- banner
local banner = new("CanvasGroup", { Name = "CompletionBanner", AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Look.BannerFill, Size = UDim2.fromOffset(680, 150), Visible = false, GroupTransparency = 1 }, screenRoot)
corner(banner, 22)
new("UIStroke", { Color = Look.BannerRim, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, banner)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(190, 220, 190)) }, banner)
local bannerScale = new("UIScale", {}, banner)
local bannerIcon = new("ImageLabel", { Name = "ItemIcon", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 22, 0.5, 0), Size = UDim2.fromOffset(100, 100), ScaleType = Enum.ScaleType.Fit }, banner)
local headline = label(banner, { Name = "Headline", Position = UDim2.fromOffset(136, 14), Size = UDim2.new(1, -156, 0, 46), TextSize = 40, TextColor3 = Color3.fromRGB(255, 226, 70), TextXAlignment = Enum.TextXAlignment.Left })
local description = label(banner, { Name = "Description", Position = UDim2.fromOffset(136, 62), Size = UDim2.new(1, -156, 0, 34), TextSize = 28, TextXAlignment = Enum.TextXAlignment.Left })
-- (2027-01-01) a long line gets smaller instead of losing its end ("...TO GREEN THE")
for line, most in { [headline] = 40, [description] = 28 } do
	line.TextScaled = true
	new("UITextSizeConstraint", { MaxTextSize = most }, line)
end
local nextAction = label(banner, { Name = "NextAction", Position = UDim2.fromOffset(136, 98), Size = UDim2.new(1, -156, 0, 32), TextSize = 25, TextColor3 = Color3.fromRGB(210, 255, 190), TextXAlignment = Enum.TextXAlignment.Left })
for i, spot in { { UDim2.new(1, -40, 0, -6), 20 }, { UDim2.new(1, -78, 1, -36), -30 }, { UDim2.new(0, 112, 1, -34), 40 } } do
	new("ImageLabel", { Name = "Leaf" .. i, BackgroundTransparency = 1, Image = ICONS.leaf, Position = spot[1], Size = UDim2.fromOffset(34, 34), Rotation = spot[2], ImageTransparency = 0.15 }, banner)
end

-- (2027-01-01, release test) The bubble lay over every open panel; on phones it covered the Watering Can's Buy button. It hides
-- while a panel is open (GameUI tags it OpenPanel); in the merchant's book the "buy" step shows only its line, above the wares.
local CollectionService = game:GetService("CollectionService")
local openPanel, compact = nil, false

-- ---------- placing the bubble and banner: under the Desert Restoration bar ----------
local function place()
	local s = canvasScale()
	bubbleScale.Scale = s
	-- (2026-12-25) Skip stays a comfortable touch target on screen (at least 48 x 44 px) however small the HUD scale is
	skip.Size = UDim2.fromOffset(math.max(78, math.ceil(96 / s)), math.max(26, math.ceil(44 / s)))
	skip.TextSize = math.max(19, math.ceil(14 / s))
	bannerScale.Scale = s * (bannerScale:GetAttribute("Pop") or 1)
	local bar = hudRoot and hudRoot:FindFirstChild("DesertGreenBar")
	local origin = screenRoot.AbsolutePosition
	local x, y
	if bar and bar.Visible then
		x = bar.AbsolutePosition.X + bar.AbsoluteSize.X / 2 - origin.X
		y = bar.AbsolutePosition.Y + bar.AbsoluteSize.Y - origin.Y + Look.StepBubbleTopOffset * s
	else
		x, y = screenRoot.AbsoluteSize.X / 2, 130 * s
	end
	-- keep it on screen (a narrow phone centres the bar between the coins and the buttons)
	local half = Look.StepBubbleWidthDesktop * s / 2
	x = math.clamp(x, half + 8, math.max(half + 8, screenRoot.AbsoluteSize.X - half - 8))
	if compact and openPanel then
		bubble.Position = UDim2.fromOffset(screenRoot.AbsoluteSize.X / 2, math.max(2, openPanel.AbsolutePosition.Y - origin.Y - bubble.AbsoluteSize.Y - 4))
	else
		bubble.Position = UDim2.fromOffset(x, y)
	end
	banner.Position = UDim2.fromOffset(screenRoot.AbsoluteSize.X / 2, y)
end

-- ---------- world: anchor, card, path, outline ----------
local fx = new("Folder", { Name = "TutorialFx" }, workspace)
local anchor = new("Part", { Name = "TutorialAnchor", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2) }, fx)
local card = new("BillboardGui", { Name = "ObjectiveCard", Adornee = anchor, AlwaysOnTop = true, LightInfluence = 0, Size = UDim2.fromOffset(230, 140), SizeOffset = Vector2.new(0, 0.5), MaxDistance = Look.ObjectiveCardMaxDistance, Enabled = false, ResetOnSpawn = false }, playerGui)
-- the card is drawn at 230 x 140 inside Holder; the billboard and Holder's scale follow the screen (cardPx)
local holder = new("Frame", { Name = "Holder", BackgroundTransparency = 1, Size = UDim2.fromOffset(230, 140) }, card)
local cardScale = new("UIScale", {}, holder)
local cardPx = 1
local panel = new("Frame", { Name = "Card", BackgroundColor3 = Look.Panel, BackgroundTransparency = 0.08, Size = UDim2.new(1, 0, 0, 84) }, holder)
corner(panel, 14)
new("UIStroke", { Color = Look.Accent, Thickness = 2, Transparency = 0.25 }, panel)
local cardIcon = new("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(56, 56), ScaleType = Enum.ScaleType.Fit }, panel)
local cardTitle = label(panel, { Name = "Title", Position = UDim2.fromOffset(70, 6), Size = UDim2.new(1, -76, 0, 26), TextSize = 21, TextXAlignment = Enum.TextXAlignment.Left, TextScaled = false })
local cardProgress = label(panel, { Name = "Progress", Position = UDim2.fromOffset(70, 32), Size = UDim2.new(1, -76, 0, 22), TextSize = 18, TextColor3 = Color3.fromRGB(190, 235, 220), TextXAlignment = Enum.TextXAlignment.Left })
local cardDistance = label(panel, { Name = "Distance", Position = UDim2.fromOffset(70, 56), Size = UDim2.new(1, -76, 0, 22), TextSize = 18, TextColor3 = Look.Accent, TextXAlignment = Enum.TextXAlignment.Left })
local pin = new("ImageLabel", { Name = "Pin", BackgroundTransparency = 1, Image = ICONS.pin, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.fromOffset(46, 46), ScaleType = Enum.ScaleType.Fit }, holder)
new("Frame", { Name = "Stem", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 84), Size = UDim2.new(0, 3, 1, -120), BackgroundColor3 = Look.Accent, BorderSizePixel = 0 }, holder)

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = false
local function refreshFilter()
	local list = { fx }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	rayParams.FilterDescendantsInstances = list
end
local function groundAt(point, up)
	local hit = workspace:Raycast(point + Vector3.new(0, up or 8, 0), Vector3.new(0, -((up or 8) + 30), 0), rayParams)
	return hit
end

local function flatPart(name, color, size)
	return new("Part", { Name = name, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Color = color, Size = size }, nil)
end

-- dashes: a fixed pool, parked under the map when unused
local dashes = {}
local shownDashes = 0
local PARK = CFrame.new(0, -5000, 0)
for i = 1, Look.PathMaxDashes do
	local d = flatPart("Dash", Look.PathDashColor, Look.PathDashSize)
	d.Transparency = 1
	d.CFrame = PARK
	d.Parent = fx
	dashes[i] = d
end
local outline = new("Folder", { Name = "Outline" }, fx)

local function hideDashes()
	for i = 1, shownDashes do
		dashes[i].Transparency = 1
		dashes[i].CFrame = PARK
	end
	shownDashes = 0
end

-- lay dashes along points (world positions), starting a few studs ahead and stopping short of the end
local function layDashes(points)
	refreshFilter()
	local spacing = Look.PathDashSpacing
	local total = 0
	for i = 2, #points do
		total += (points[i] - points[i - 1]).Magnitude
	end
	local stopAt = total - Look.PathStopShort
	local n = 0
	local travelled = 0
	local nextAt = 3
	local maxDashes = if Look.VFXQuality == "Low" then math.floor(Look.PathMaxDashes / 2) else Look.PathMaxDashes
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		local seg = (b - a).Magnitude
		while seg > 0 and nextAt <= travelled + seg and nextAt <= stopAt and n < maxDashes do
			local t = (nextAt - travelled) / seg
			local p = a:Lerp(b, t)
			local dir = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
			local hit = groundAt(p, 6)
			if hit and dir.Magnitude > 0.01 then
				n += 1
				local normal = hit.Normal
				local pos = hit.Position + normal * (Look.PathGroundOffset + Look.PathDashSize.Y / 2)
				local forward = (dir - normal * dir:Dot(normal)).Unit
				local d = dashes[n]
				d.CFrame = CFrame.lookAt(pos, pos + forward, normal)
				d:SetAttribute("Base", Look.PathDashTransparency + math.max(0, (nextAt - (stopAt - 3 * spacing)) / (3 * spacing)) * 0.6)
				d.Transparency = d:GetAttribute("Base")
			end
			nextAt += spacing
		end
		travelled += seg
	end
	for i = n + 1, shownDashes do
		dashes[i].Transparency = 1
		dashes[i].CFrame = PARK
	end
	shownDashes = n
end

-- one pass of corner cutting so turns are smooth
local function smooth(points)
	if #points < 3 then
		return points
	end
	local out = { points[1] }
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		table.insert(out, a:Lerp(b, 0.25))
		table.insert(out, a:Lerp(b, 0.75))
	end
	table.insert(out, points[#points])
	return out
end

local outlineKey = nil
local function drawOutline(target, radius)
	local key = if target then `{math.floor(target.X)},{math.floor(target.Z)},{radius}` else nil
	if key == outlineKey then
		return
	end
	outlineKey = key
	outline:ClearAllChildren()
	if not target then
		return
	end
	refreshFilter()
	local color = Look.TargetOutlineColor
	local thick = Look.TargetOutlineThickness
	local function segment(a, b)
		local mid = (a + b) / 2
		local hit = groundAt(mid, 10)
		local y = if hit then hit.Position.Y else mid.Y
		local p0, p1 = Vector3.new(a.X, y, a.Z), Vector3.new(b.X, y, b.Z)
		local len = (p1 - p0).Magnitude
		local seg = flatPart("Edge", color, Vector3.new(thick, 0.14, len + thick))
		seg.CFrame = CFrame.lookAt((p0 + p1) / 2 + Vector3.new(0, Look.PathGroundOffset + 0.07, 0), p1 + Vector3.new(0, Look.PathGroundOffset + 0.07, 0))
		seg.Transparency = 0.1
		seg.Parent = outline
	end
	if radius > 0 then
		-- the sand patch: a square, its edges in short pieces that follow the ground, and a glowing post at each corner
		local r = radius
		local corners = { Vector3.new(-r, 0, -r), Vector3.new(r, 0, -r), Vector3.new(r, 0, r), Vector3.new(-r, 0, r) }
		for i = 1, 4 do
			local a, b = target + corners[i], target + corners[i % 4 + 1]
			for k = 0, 4 do
				segment(a:Lerp(b, k / 5), a:Lerp(b, (k + 1) / 5))
			end
			local hit = groundAt(a, 10)
			local base = if hit then hit.Position else a
			local post = new("Part", { Name = "Post", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Wood, Color = Color3.fromRGB(120, 78, 40), Size = Vector3.new(0.5, 1.6, 0.5), CFrame = CFrame.new(base + Vector3.new(0, 0.8, 0)) }, outline)
			local cap = flatPart("Cap", color, Vector3.new(0.7, 0.7, 0.7))
			cap.Shape = Enum.PartType.Ball
			cap.CFrame = CFrame.new(base + Vector3.new(0, 1.8, 0))
			cap.Parent = outline
			new("PointLight", { Color = color, Range = 8, Brightness = 1.2 }, cap)
			local _ = post
		end
	else
		-- a point: a compact ring
		local hit = groundAt(target, 12)
		local centre = if hit then hit.Position else target
		local r, count = 3.5, 16
		for k = 0, count - 1 do
			local a0, a1 = k / count * math.pi * 2, (k + 1) / count * math.pi * 2
			segment(centre + Vector3.new(math.cos(a0) * r, 0, math.sin(a0) * r), centre + Vector3.new(math.cos(a1) * r, 0, math.sin(a1) * r))
		end
	end
end

-- ---------- state ----------
local current = { step = nil, target = nil, radius = 0 }
local pathFrom, pathAt, pathTarget, pathBusy = nil, 0, nil, false
local hidden = false -- the title screen is up

local function stepDef(step)
	return Config.Steps[step]
end
local function fill(text)
	return Config.fill(text, player:GetAttribute("TutTool"), player:GetAttribute("TutPrice"))
end

local function inputHint(def)
	if not def or def.id ~= "grow" then
		return nil
	end
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		return "Equip your bottle and hold POUR"
	elseif UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled then
		return "Equip your bottle and hold R2"
	end
	return "Equip your bottle and click the sand"
end

local function refreshText()
	local step = current.step
	local def = stepDef(step)
	if not def then
		return
	end
	stepLabel.Text = `STEP {step} OF {player:GetAttribute("TutTotal") or TOTAL}`
	instructionLabel.Text = fill(def.instruction)
	local hint = inputHint(def)
	hintLabel.Visible = hint ~= nil
	hintLabel.Text = hint or ""
	local count, goal = tonumber(player:GetAttribute("TutCount")), tonumber(player:GetAttribute("TutGoal"))
	local showing = count ~= nil and goal ~= nil and goal > 0
	progressRow.Visible = showing and not compact
	local text = ""
	if showing then
		local f = math.clamp(count / goal, 0, 1)
		TweenService:Create(fillBar, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(f, 1) }):Play()
		text = if def.id == "grow" then `{math.floor(f * 100)}%` else `{math.min(count, goal)} / {goal}`
		countLabel.Text = text
	end
	cardTitle.Text = fill(def.card)
	cardIcon.Image = ICONS[def.icon] or ""
	cardProgress.Text = if showing then (if def.id == "grow" then `Grass grown: {text}` else `Coins: {text}`) else (if def.id == "refill" then "Stand in the water" elseif def.id == "shop" then "Talk to Korran" else "")
	-- (2026-12-16 play test) out of water during a patch step: the server points the line at water (TutNote = "dry")
	local dry = Config.DryNote
	if player:GetAttribute("TutNote") == "dry" and dry then
		instructionLabel.Text = dry.instruction
		hintLabel.Visible = false
		cardTitle.Text = dry.card
		cardIcon.Image = ICONS.drop or cardIcon.Image
		cardProgress.Text = dry.progress
	end
end

local function setVisible()
	local on = not hidden and current.step ~= nil and current.step < DONE
	openPanel = CollectionService:GetTagged("OpenPanel")[1]
	local def = stepDef(current.step)
	compact = openPanel ~= nil and openPanel.Name == "MerchantBook" and def ~= nil and def.id == "buy"
	stepLabel.Visible = not compact
	skip.Visible = Config.CanSkip and not compact
	dot.Visible = not compact
	if compact then
		progressRow.Visible = false
	end
	bubble.Visible = on and not banner.Visible and (openPanel == nil or compact)
	place()
	card.Enabled = on and current.target ~= nil
	outline.Parent = if on then fx else nil
	if not on then
		hideDashes()
	end
end

local function rootPart()
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

-- the path: pathfinding when it can, a straight line on open ground, nothing through walls
local function computePath()
	local root = rootPart()
	local target = current.target
	if pathBusy or not root or not target or hidden then
		return
	end
	pathBusy = true
	pathFrom, pathAt, pathTarget = root.Position, os.clock(), target
	local feet = root.Position - Vector3.new(0, 2.5, 0)
	local goal = target
	if current.radius > 0 then
		-- a patch: lead to its near edge, not its middle
		local flat = Vector3.new(feet.X - target.X, 0, feet.Z - target.Z)
		if flat.Magnitude > current.radius then
			goal = target + flat.Unit * current.radius
		end
	end
	local points
	local path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 4 })
	local ok = pcall(function()
		path:ComputeAsync(feet, goal)
	end)
	if ok and path.Status == Enum.PathStatus.Success then
		points = {}
		for _, w in path:GetWaypoints() do
			table.insert(points, w.Position)
		end
		points = smooth(points)
	else
		-- no path (water goal, far away): a straight line if nothing but ground is in the way
		refreshFilter()
		local from = root.Position
		local to = Vector3.new(goal.X, from.Y, goal.Z)
		local blocked = workspace:Raycast(from, to - from, rayParams)
		if not blocked or blocked.Instance == workspace.Terrain then
			points = { feet, goal }
		end
	end
	pathBusy = false
	if current.target ~= target or hidden then
		return
	end
	if points then
		layDashes(points)
	else
		hideDashes()
	end
end

-- ---------- the step changes ----------
local function flashDone()
	check.Visible = true
	dot.BackgroundColor3 = Color3.fromRGB(80, 210, 90)
	task.delay(0.7, function()
		check.Visible = false
		dot.BackgroundColor3 = Look.Active
	end)
end

local bannerToken = 0
local function showBanner(info, iconKey, after)
	bannerToken += 1
	local token = bannerToken
	headline.Text = fill(info.headline)
	description.Text = fill(info.text)
	nextAction.Text = fill(info.next)
	nextAction.Visible = nextAction.Text ~= ""
	bannerIcon.Image = ICONS[iconKey] or ICONS.leaf
	banner.Visible = true
	bubble.Visible = false
	bannerScale:SetAttribute("Pop", 0.8)
	place()
	sound("UnlockBanner")
	TweenService:Create(banner, TweenInfo.new(0.25), { GroupTransparency = 0 }):Play()
	local s = canvasScale()
	TweenService:Create(bannerScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = s }):Play()
	bannerScale:SetAttribute("Pop", 1)
	task.delay(Look.CompletionBannerDuration, function()
		if token ~= bannerToken then
			return
		end
		local fade = TweenService:Create(banner, TweenInfo.new(0.4), { GroupTransparency = 1 })
		fade:Play()
		fade.Completed:Wait()
		if token ~= bannerToken then
			return
		end
		banner.Visible = false
		setVisible()
		if after then
			after()
		end
	end)
end

local finished = false
local connections = {}
local function finish()
	if finished then
		return
	end
	finished = true
	for _, c in connections do
		c:Disconnect()
	end
	hideDashes()
	card:Destroy()
	fx:Destroy()
	gui:Destroy()
end

local function onStep()
	local step = tonumber(player:GetAttribute("TutStep"))
	local before = current.step
	if step == before then
		return
	end
	current.step = step
	if not step or step >= DONE then
		card.Enabled = false
		hideDashes()
		outline:ClearAllChildren()
		if before then
			sound("StepComplete")
			flashDone()
			showBanner(Config.FinalBanner, "leaf", finish)
		else
			finish()
		end
		return
	end
	local def = stepDef(step)
	if before then
		sound("StepComplete")
		flashDone()
	end
	task.delay(if before then 0.5 else 0, function()
		if current.step ~= step then
			return
		end
		refreshText()
		if before and def.banner then
			showBanner(def.banner, if def.id == "refill" then "cart" elseif def.id == "shop" then "coin" else "leaf")
		else
			sound("StepStart")
		end
		setVisible()
		-- the bubble slides in a little
		local s = canvasScale()
		bubbleScale.Scale = s * 0.92
		TweenService:Create(bubbleScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = s }):Play()
	end)
end

local function onTarget()
	local target = player:GetAttribute("TutTarget")
	local radius = tonumber(player:GetAttribute("TutRadius")) or 0
	current.target = if typeof(target) == "Vector3" then target else nil
	current.radius = radius
	local def = stepDef(current.step)
	if current.target then
		local lift = if def and def.target == "villager" then 5 else 1.5
		anchor.CFrame = CFrame.new(current.target + Vector3.new(0, lift, 0))
		sound("ObjectivePing")
		-- the card pops once when a new target is shown
		cardScale.Scale = 0.7 * cardPx
		TweenService:Create(cardScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = cardPx }):Play()
	end
	drawOutline(current.target, radius)
	hideDashes()
	setVisible()
	task.spawn(computePath)
end

local lastCount = nil
local function onProgress()
	local count = tonumber(player:GetAttribute("TutCount"))
	if count and lastCount and count > lastCount then
		local def = stepDef(current.step)
		if def and def.id == "grow" then
			sound("Progress")
		end
	end
	lastCount = count
	refreshText()
end

for _, name in { "TutStep" } do
	table.insert(connections, player:GetAttributeChangedSignal(name):Connect(function()
		onStep()
		onTarget()
	end))
end
for _, name in { "TutTarget", "TutRadius" } do
	table.insert(connections, player:GetAttributeChangedSignal(name):Connect(onTarget))
end
for _, name in { "TutCount", "TutGoal", "TutTool", "TutPrice", "TutNote" } do
	table.insert(connections, player:GetAttributeChangedSignal(name):Connect(onProgress))
end

-- skip: a second tap within 3 s confirms (the server ends the tutorial)
-- (2027-01-01) in first person the mouse is locked on a computer, so X does the same there
local skipArmed = 0
local skipKey = if UserInputService.KeyboardEnabled then " [X]" else ""
skip.Text = "Skip" .. skipKey
local function askSkip()
	if os.clock() - skipArmed < 3 then
		local remote = ReplicatedStorage:FindFirstChild("TutorialSkip")
		if remote then
			remote:FireServer()
		end
	else
		skipArmed = os.clock()
		skip.Text = "Skip?" .. skipKey
		task.delay(3, function()
			if skip.Parent then
				skip.Text = "Skip" .. skipKey
			end
		end)
	end
end
table.insert(connections, skip.Activated:Connect(askSkip))
table.insert(connections, UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.X and skip.Visible and bubble.Visible and not hidden then
		askSkip()
	end
end))

-- the title screen hides the tutorial like every other screen
local function watchTitle()
	local title = playerGui:FindFirstChild("TitleScreen")
	local function sync()
		hidden = title ~= nil and title.Enabled
		setVisible()
		if not hidden then
			task.spawn(computePath)
		end
	end
	if title then
		table.insert(connections, title:GetPropertyChangedSignal("Enabled"):Connect(sync))
	end
	sync()
end
watchTitle()
table.insert(connections, playerGui.ChildAdded:Connect(function(child)
	if child.Name == "TitleScreen" then
		watchTitle()
	end
end))

-- panels opening and closing
local function panelChanged()
	task.defer(function()
		if not finished then
			setVisible()
			refreshText()
		end
	end)
end
table.insert(connections, CollectionService:GetInstanceAddedSignal("OpenPanel"):Connect(panelChanged))
table.insert(connections, CollectionService:GetInstanceRemovedSignal("OpenPanel"):Connect(panelChanged))
table.insert(connections, bubble:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	if compact then
		place()
	end
end))

-- place the bubble with the HUD
table.insert(connections, workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(place))
local bar = hudRoot and hudRoot:FindFirstChild("DesertGreenBar")
if bar then
	table.insert(connections, bar:GetPropertyChangedSignal("AbsolutePosition"):Connect(place))
	table.insert(connections, bar:GetPropertyChangedSignal("AbsoluteSize"):Connect(place))
end

-- ~8 times a second: distance, card size near the target, the path when the player has moved, the dash shimmer
local phase = 0
task.spawn(function()
	while not finished do
		task.wait(0.12)
		if finished then
			break
		end
		local root = rootPart()
		if root and current.target and not hidden then
			local d = (Vector3.new(current.target.X, 0, current.target.Z) - Vector3.new(root.Position.X, 0, root.Position.Z)).Magnitude
			cardDistance.Text = `{math.floor(d + 0.5)} studs away`
			local near = d < Look.ObjectiveCardNearDistance
			local px = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 900, 0.62, 1) * (if near then 1.12 else 1)
			if math.abs(cardPx - px) > 0.01 then
				cardPx = px
				card.Size = UDim2.fromOffset(230 * px, 140 * px)
				TweenService:Create(cardScale, TweenInfo.new(0.2), { Scale = px }):Play()
			end
			pin.ImageColor3 = if near then Color3.fromRGB(255, 240, 150) else WHITE
			-- the path follows the player
			local moved = pathFrom == nil or (root.Position - pathFrom).Magnitude > Look.PathRecalculateDistance
			if (moved and os.clock() - pathAt > 0.6) or os.clock() - pathAt > 5 or pathTarget ~= current.target then
				task.spawn(computePath)
			end
			-- close to a point target the path is just clutter
			if d < Look.PathStopShort + 2 and current.radius == 0 then
				hideDashes()
			end
			if Look.VFXQuality ~= "Low" then
				phase += 0.7
				for i = 1, shownDashes do
					local dash = dashes[i]
					local base = dash:GetAttribute("Base") or Look.PathDashTransparency
					dash.Transparency = math.min(1, base + 0.3 * (0.5 + 0.5 * math.sin(phase - i * 0.55)))
				end
			end
		end
		-- the active dot breathes
		dot.BackgroundTransparency = 0.15 + 0.15 * math.sin(os.clock() * 3)
	end
end)

table.insert(connections, player.CharacterAdded:Connect(function()
	pathFrom = nil
	hideDashes()
end))

place()
onStep()
onTarget()
refreshText()
setVisible()
