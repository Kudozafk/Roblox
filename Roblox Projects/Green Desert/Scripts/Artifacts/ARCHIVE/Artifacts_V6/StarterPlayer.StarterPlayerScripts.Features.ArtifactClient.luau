-- ArtifactClient: digging up artifacts on this screen (2026-12-28, owner's "Artifact System" board and build guide).
--   1. the glint on every dig spot near by   2. the mini game: hold to keep the arrow on the green bar
--   3. the reveal: Shared.Artifacts.FindStage plays it (2027-01-01, owner's "Digging Artifact - Find Animations"), numbers in FindConfig   4. the "Sell" prompt at the Treasure Tent's counter
-- The server (ServerScriptService.Artifacts.ArtifactServer) decides everything; this only draws and says "done" or "stop".
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local Look = require(ReplicatedStorage.Shared:WaitForChild("Artifacts"):WaitForChild("ArtifactLook"))
local FindStage = require(ReplicatedStorage.Shared.Artifacts:WaitForChild("FindStage"))
local Theme = require(ReplicatedStorage.Shared:WaitForChild("Kits"):WaitForChild("Items"):WaitForChild("HotbarTheme"))
local events = ReplicatedStorage:WaitForChild("ArtifactEvents")
local digRemote, foundRemote, soldRemote = events:WaitForChild("Dig"), events:WaitForChild("Found"), events:WaitForChild("Sold")
local models = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Models"):WaitForChild("Artifacts")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local new, tween = Theme.new, Theme.tween
local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local CENTRE = UDim2.fromScale(0.5, 0.5)
local MIDDLE = Vector2.new(0.5, 0.5)

local function sound(name, volume, speed)
	local s = new("Sound", { Name = "Artifact" .. name, SoundId = Look.Sounds[name], Volume = volume or 0.6, PlaybackSpeed = speed or 1, SoundGroup = SoundService:FindFirstChild("Effects") }, SoundService)
	s:Play()
	task.delay(12, s.Destroy, s)
end
local function calm()
	return player:GetAttribute("ReducedEffects") == true
end
local function ghost(place, parent)
	return new("Part", { Name = "ArtifactFx", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one, CFrame = CFrame.new(place) }, parent or workspace)
end

-- ---------- the screen ----------
local gui = new("ScreenGui", { Name = "ArtifactHud", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 40, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ScreenInsets = Enum.ScreenInsets.None }, playerGui)
local stage = new("Frame", { Name = "Stage", BackgroundTransparency = 1, AnchorPoint = MIDDLE, Position = CENTRE, Size = UDim2.fromOffset(900, 700), ZIndex = 5 }, gui)
local stageScale = new("UIScale", {}, stage)
local function fit()
	local view = workspace.CurrentCamera.ViewportSize
	stageScale.Scale = math.clamp(math.min(view.X / 960, view.Y / 760), 0.42, 1.5)
end
fit()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

local function words(name, y, h, size, color)
	local text = Theme.text(stage, { Name = name, Size = UDim2.new(1, 0, 0, h), Position = UDim2.fromOffset(0, y), TextSize = size, TextColor3 = color or WHITE, TextWrapped = true, Visible = false, ZIndex = 7 })
	local edge = text:FindFirstChildOfClass("UIStroke")
	edge.Thickness, edge.Color = 3, rgb(24, 12, 4)
	return text
end
local label, title, note = words("Rarity", 62, 84, 60), words("Title", 520, 56, 46), words("Note", 574, 72, 27, rgb(255, 233, 168))
local function hideWords()
	label.Visible, title.Visible, note.Visible = false, false, false
end

-- ---------- the mini game's panel: the hotbar's green leaf look (owner, 2026-12-28: "make it match the games hud with
-- effects to make it exciting for its rarity"). The rarer the ground, the more goes on round it: see LEVELS ----------
local C = Theme.Colors
local W = 520
-- zone: the bar's two colours. sparks: a second while the arrow is on the bar. rays: light turning behind the panel.
-- edge: how strongly the screen's edges glow. shake: the panel and the camera tremble as it fills up.
local LEVELS = {
	Common = { zone = { rgb(170, 255, 130), rgb(40, 172, 40) }, word = "green", sparks = 5, rays = 0, edge = 0, shake = 0, cheer = { "Keep digging!", "Something is there!", "Almost!" } },
	Uncommon = { zone = { rgb(200, 255, 150), rgb(20, 190, 90) }, word = "green", sparks = 9, rays = 0, edge = 0.12, shake = 0, cheer = { "Something shiny!", "It is a good one!", "Almost!" } },
	Rare = { zone = { rgb(160, 226, 255), rgb(20, 120, 235) }, word = "blue", sparks = 15, rays = 0.55, edge = 0.28, shake = 0.35, cheer = { "Blue light!", "This is RARE!", "Do not let go!" } },
	Legendary = { zone = { rgb(255, 240, 150), rgb(240, 150, 20) }, word = "gold", sparks = 24, rays = 0.3, edge = 0.45, shake = 0.7, cheer = { "The sand turns to gold!", "LEGENDARY!", "Hold on! Hold on!" } },
	OneOfAKind = { zone = { rgb(236, 190, 255), rgb(142, 48, 226) }, word = "purple", sparks = 34, rays = 0.12, edge = 0.62, shake = 1, cheer = { "What IS this?!", "ONE OF A KIND!", "DO NOT LET GO!" } },
}
local level = LEVELS.Common
local bar = new("Frame", { Name = "MiniGame", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 5 }, stage)
local beams = {}
for i, picture in { Look.Images.Rays, Look.Images.Rays, Look.Images.Glow } do
	beams[i] = new("ImageLabel", { Name = "Beams" .. i, BackgroundTransparency = 1, Image = picture, ImageTransparency = 1, AnchorPoint = MIDDLE, Position = UDim2.new(0.5, 0, 0, 140), Size = UDim2.fromOffset(if i == 3 then 1100 else 980, if i == 3 then 620 else 980), ZIndex = 1 }, bar)
end
local board = new("Frame", { Name = "Board", BackgroundTransparency = 1, AnchorPoint = MIDDLE, Position = UDim2.new(0.5, 0, 0, 142), Size = UDim2.fromOffset(820, 208), ZIndex = 3 }, bar)
local boardScale = new("UIScale", {}, board)
Theme.fitPanel(Theme.panel(board, {}), 0.62)
for s = 1, 2 do -- vines at the ends, like the hotbar
	new("ImageLabel", { Name = "Vine" .. s, BackgroundTransparency = 1, Image = Theme.Images.Vine, AnchorPoint = MIDDLE, Position = UDim2.new(s - 1, if s == 1 then 2 else -2, 0.5, 0), Size = UDim2.fromOffset(120, 240), ImageRectOffset = Vector2.new(if s == 1 then 0 else 256, 0), ImageRectSize = Vector2.new(if s == 1 then 256 else -256, 512), ZIndex = 6 }, board)
end
-- the rarity's own name on a small panel over the top edge
local badge = new("Frame", { Name = "Badge", BackgroundTransparency = 1, AnchorPoint = MIDDLE, Position = UDim2.new(0.5, 0, 0, -4), Size = UDim2.fromOffset(300, 50), ZIndex = 7 }, board)
local badgeBack = Theme.panel(badge, {})
Theme.fitPanel(badgeBack, 0.3)
local badgeText = Theme.text(badge, { Name = "Rarity", TextSize = 34, Size = UDim2.fromScale(1, 1), ZIndex = 9 })
local badgeScale = new("UIScale", {}, badge)
-- left: the shovel. right: what is buried, a "?" that shines through more and more
local function slot(name, x)
	local frame = new("Frame", { Name = name, BackgroundTransparency = 1, AnchorPoint = MIDDLE, Position = UDim2.new(x, if x == 0 then 82 else -82, 0.5, 6), Size = UDim2.fromOffset(92, 92), ZIndex = 5 }, board)
	Theme.tile(frame).ZIndex = 4
	return frame
end
local shovelSlot, findSlot = slot("Shovel", 0), slot("Find", 1)
local shovelIcon = new("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, Image = Look.Images.Shovel or "", AnchorPoint = MIDDLE, Position = CENTRE, Size = UDim2.fromScale(0.94, 0.94), ZIndex = 6 }, shovelSlot)
local findGlow = new("ImageLabel", { Name = "Glow", BackgroundTransparency = 1, Image = Look.Images.Glow, ImageTransparency = 1, AnchorPoint = MIDDLE, Position = CENTRE, Size = UDim2.fromScale(1.9, 1.9), ZIndex = 5 }, findSlot)
local findMark = Theme.text(findSlot, { Name = "Mark", Text = "?", TextSize = 62, AnchorPoint = MIDDLE, Position = CENTRE, Size = UDim2.fromScale(1, 1), ZIndex = 6 })
local findScale = new("UIScale", {}, findMark)

local head = Theme.text(board, { Name = "Head", TextSize = 27, Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 28), RichText = true, ZIndex = 6 })
local track = new("Frame", { Name = "Track", BackgroundColor3 = C.ink, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 68), Size = UDim2.fromOffset(W, 50), ZIndex = 5 }, board)
new("UICorner", { CornerRadius = UDim.new(0, 14) }, track)
local trackEdge = new("UIStroke", { Color = C.edge, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, track)
local zone = new("Frame", { Name = "Zone", BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = MIDDLE, Position = CENTRE, Size = UDim2.new(0.4, 0, 1, -10), ZIndex = 6 }, track)
new("UICorner", { CornerRadius = UDim.new(0, 9) }, zone)
local zoneTint = new("UIGradient", { Rotation = 90 }, zone)
local zoneEdge = new("UIStroke", { Thickness = 2, Transparency = 0.1 }, zone)
local needle = new("Frame", { Name = "Needle", BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = MIDDLE, Position = CENTRE, Size = UDim2.new(0, 7, 1, -4), ZIndex = 8 }, track)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, needle)
new("UIStroke", { Color = C.ink, Thickness = 2 }, needle)
local arrow = Theme.text(track, { Name = "Arrow", Text = "▲", TextSize = 36, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(60, 40), ZIndex = 9 })
local arrowEdge = arrow:FindFirstChildOfClass("UIStroke")
arrowEdge.Color, arrowEdge.Thickness = C.ink, 3
local meter = new("Frame", { Name = "Meter", BackgroundColor3 = C.ink, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 146), Size = UDim2.fromOffset(W, 20), ZIndex = 5 }, board)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, meter)
new("UIStroke", { Color = C.edge, Thickness = 3 }, meter)
local fill = new("Frame", { Name = "Fill", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), ZIndex = 6 }, meter)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
local fillTint = new("UIGradient", {}, fill)
local hint = Theme.text(board, { Name = "Hint", TextSize = 19, TextColor3 = C.pale, Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 172), ZIndex = 6 })
local cheer = Theme.text(bar, { Name = "Cheer", TextSize = 46, AnchorPoint = MIDDLE, Position = UDim2.new(0.5, 0, 0, 304), Size = UDim2.fromOffset(800, 60), TextTransparency = 1, ZIndex = 7 })
cheer:FindFirstChildOfClass("UIStroke").Transparency = 1
local cheerScale = new("UIScale", {}, cheer)
-- the screen's edges glow in the rarity's colour
local edges = {}
for i, side in { { 0, 0, 0.16, 1, 0 }, { 0.84, 0, 0.16, 1, 180 }, { 0, 0, 1, 0.2, 90 }, { 0, 0.8, 1, 0.2, 270 } } do
	edges[i] = new("Frame", { Name = "Edge" .. i, BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromScale(side[1], side[2]), Size = UDim2.fromScale(side[3], side[4]), ZIndex = 2 }, gui)
	new("UIGradient", { Rotation = side[5], Transparency = NumberSequence.new(0, 1) }, edges[i])
end

-- sparks that jump off the arrow
local function spark(power)
	local x = needle.Position.X.Scale
	local size = math.random(10, 20) * power
	local s = new("ImageLabel", { BackgroundTransparency = 1, Image = Look.Images.Glow, ImageColor3 = if math.random() < 0.35 then WHITE else level.zone[1], AnchorPoint = MIDDLE, Position = UDim2.new(x, 0, 0.5, 0), Size = UDim2.fromOffset(size, size), ZIndex = 10 }, track)
	local a = math.random() * 6.283
	local r = (50 + math.random() * 80) * power
	tween(s, 0.55, { Position = UDim2.new(x, math.cos(a) * r, 0.5, math.sin(a) * r - 24), ImageTransparency = 1, Size = UDim2.fromOffset(3, 3) })
	task.delay(0.6, s.Destroy, s)
end
local function shout(text)
	cheer.Text, cheer.TextColor3 = text, level.zone[1]
	cheer.TextTransparency, cheerScale.Scale = 0, 0.5
	local edge = cheer:FindFirstChildOfClass("UIStroke")
	edge.Transparency = 0
	tween(cheerScale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(0.9, function()
		if cheer.Text == text then
			tween(cheer, 0.3, { TextTransparency = 1 })
			tween(edge, 0.3, { Transparency = 1 })
		end
	end)
end
-- the panel dresses for the rarity of this ground
local function dressBoard(rarityId)
	local look = Look.Rarity[rarityId] or Look.Rarity.Common
	level = LEVELS[rarityId] or LEVELS.Common
	local plain = rarityId == "Common"
	zoneTint.Color = ColorSequence.new(level.zone[1], level.zone[2])
	fillTint.Color = ColorSequence.new(level.zone[2], level.zone[1])
	zoneEdge.Color = level.zone[1]:Lerp(WHITE, 0.5)
	trackEdge.Color = if plain then C.edge else level.zone[2]
	badgeText.Text = string.upper(if rarityId == "OneOfAKind" then "One of a Kind" else rarityId or "Common")
	badgeText.TextColor3, findMark.TextColor3, findGlow.ImageColor3 = look.color, look.color, look.glow
	for i, beam in beams do
		beam.ImageColor3 = if i == 3 then look.glow else level.zone[1]
		beam.ImageTransparency = 1
	end
	for _, edge in edges do
		edge.BackgroundColor3, edge.BackgroundTransparency = look.glow, 1
	end
	head.Text = `Keep the arrow on the <font color="#{level.zone[1]:ToHex()}">{level.word} bar</font>!`
	cheer.TextTransparency, cheer:FindFirstChildOfClass("UIStroke").Transparency = 1, 1
	boardScale.Scale, badgeScale.Scale = 0.7, 0.2
	tween(boardScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(0.2, tween, badgeScale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
end
-- every frame of the game: amount 0..1, on: the arrow is on the bar
local sparkDebt = 0
local function driveBoard(amount, on, dt)
	local now, still = os.clock(), calm()
	local pulse = 0.5 + 0.5 * math.sin(now * (4 + amount * 9))
	local far = 0.25 + 0.75 * amount
	findScale.Scale = 1 + 0.12 * pulse * amount
	findGlow.ImageTransparency = 1 - (0.2 + 0.75 * amount) * (0.65 + 0.35 * pulse)
	findMark.Rotation = math.sin(now * 11) * 9 * amount
	shovelIcon.Rotation = if on then math.sin(now * 10) * 14 else 0
	trackEdge.Thickness = 4 + (if on then 2 * pulse else 0)
	if still then
		return
	end
	for i, beam in beams do
		beam.Rotation = if i == 1 then now * 14 elseif i == 2 then -now * 9 else 0
		beam.ImageTransparency = if level.rays == 0 then 1 else 1 - (1 - level.rays) * far * (if i == 3 then 0.7 else 0.55) * (0.8 + 0.2 * pulse)
	end
	for _, edge in edges do
		edge.BackgroundTransparency = 1 - level.edge * far * (0.7 + 0.3 * pulse)
	end
	local tremble = level.shake * amount * 4
	board.Position = UDim2.new(0.5, math.noise(now * 17, 3) * tremble * 2, 0, 142 + math.noise(now * 19, 8) * tremble * 2)
	board.Rotation = math.noise(now * 13, 5) * tremble * 0.5
	if on then
		sparkDebt += level.sparks * (0.5 + amount) * dt
		while sparkDebt >= 1 do
			sparkDebt -= 1
			spark(0.8 + amount * 0.6)
		end
	end
end
local function clearBoard()
	for _, edge in edges do
		tween(edge, 0.3, { BackgroundTransparency = 1 })
	end
end
-- the whole screen is the button, so a held press never pours the water tool
local hold = new("TextButton", { Name = "Hold", Text = "", BackgroundTransparency = 1, AutoButtonColor = false, Modal = true, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 3 }, gui)
local quit = new("TextButton", { Name = "Stop", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 622), Size = UDim2.fromOffset(200, 60), ZIndex = 6 }, bar)
Theme.fitPanel(Theme.panel(quit, {}), 0.34)
Theme.text(quit, { Name = "Label", Text = "Stop", TextSize = 28, Size = UDim2.fromScale(1, 1), ZIndex = 7 })

-- ---------- standing still, and the camera ----------
local controls
task.spawn(function()
	local ok, module = pcall(function()
		return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 20))
	end)
	controls = if ok then module:GetControls() else nil
end)
local held = false
local hidden = {}
local function hud(on)
	for _, name in { "GameHUD", "Crosshair", "ItemsHotbar", "ItemsCarried", "TutorialGui", "RefillArrow", "AreaScreen", "GogglesHud", "LanternHud", "JetpackHud", "WellBuilder" } do
		local other = playerGui:FindFirstChild(name)
		if other and other:IsA("ScreenGui") and (if on then hidden[name] else other.Enabled) then
			hidden[name] = if on then nil else true
			other.Enabled = on
		end
	end
end
-- in first person the body is hidden from its owner (Features.FirstPerson): the dig camera stands outside, so show it
local function showBody(on)
	if player:GetAttribute("ThirdPerson") == true or not player.Character then
		return
	end
	for _, part in player.Character:GetDescendants() do
		if part:IsA("BasePart") and not part:FindFirstAncestorWhichIsA("Tool") then
			part.LocalTransparencyModifier = if on then 0 else 1
		end
	end
end
-- the tool goes away while digging (its aim ring too) and comes back into the hand after
local put = nil
local function hands(free)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if free then
		put = character and character:FindFirstChildOfClass("Tool")
		if put and humanoid then
			humanoid:UnequipTools()
		end
	else
		if put and humanoid and put.Parent == player:FindFirstChild("Backpack") and not character:FindFirstChildOfClass("Tool") then
			humanoid:EquipTool(put)
		end
		put = nil
	end
end
RunService.RenderStepped:Connect(function()
	if held then -- other scripts hide the body and take the camera back
		if workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable then
			workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
		end
		showBody(true)
	end
end)
local function takeScreen(on)
	if on == held then
		return
	end
	held = on
	playerGui:SetAttribute("Digging", on or nil) -- the goggles and lantern buttons stay away too
	hands(on)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.AutoRotate = not on -- keeps facing the mound, whatever the camera does
	end
	if controls then
		if on then
			controls:Disable()
		else
			controls:Enable()
		end
	end
	workspace.CurrentCamera.CameraType = if on then Enum.CameraType.Scriptable else Enum.CameraType.Custom
	if not on then
		hud(true)
		showBody(false)
	end
end
-- a place to look at the mound from: beside the digger, with nothing in between
local eyes = RaycastParams.new()
eyes.FilterType = Enum.RaycastFilterType.Exclude
local function sideOf(place)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local from = if root then (root.Position - place) * Vector3.new(1, 0, 1) else Vector3.zAxis
	from = if from.Magnitude > 0.5 then from.Unit else Vector3.zAxis
	eyes.FilterDescendantsInstances = { player.Character }
	for _, turn in { 105, -105, 80, -80, 140, -140 } do
		local way = CFrame.Angles(0, math.rad(turn), 0) * from
		if not workspace:Raycast(place + Vector3.new(0, 2.6, 0), way * 11 + Vector3.new(0, 3.4, 0), eyes) then
			return way
		end
	end
	return CFrame.Angles(0, math.rad(105), 0) * from
end
local function viewFrom(place, way, back, up, look)
	return CFrame.lookAt(place + way * back + Vector3.new(0, up, 0), place + Vector3.new(0, look, 0))
end

-- ---------- 1. the glint on dig spots, and the diggers' arms ----------
local function glint(model)
	local point = model:WaitForChild("DigPoint", 10)
	if not point or point:FindFirstChild("Glint") then
		return
	end
	local look = Look.Mounds[model:GetAttribute("Look")] or Look.Mounds.Common
	local low = new("Attachment", { Name = "Glint", Position = Vector3.new(0, look.y - 1, 0) }, point) -- the point is 1 stud over the sand
	new("ParticleEmitter", { Name = "Stars", Texture = Look.Sparkle, Color = ColorSequence.new(rgb(255, 244, 200), look.color), LightEmission = 1, LightInfluence = 0, Rate = look.stars, Lifetime = NumberRange.new(0.9, 1.7), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(28, 28), EmissionDirection = Enum.NormalId.Top,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.35, look.size), NumberSequenceKeypoint.new(1, 0) }) }, low)
	local high = if look.beam then new("Attachment", { Name = "GlintTop", Position = Vector3.new(0, 11, 0) }, point) else nil
	local _ = high and new("Beam", { Name = "GlintBeam", Attachment0 = low, Attachment1 = high, FaceCamera = true, Segments = 1, Width0 = 2.6, Width1 = 1.2, Texture = Look.Images.Glow, TextureMode = Enum.TextureMode.Stretch, TextureLength = 1, LightEmission = 1, LightInfluence = 0, Color = ColorSequence.new(Look.Gold),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1 - look.beam), NumberSequenceKeypoint.new(1, 1) }) }, low)
	-- dirt flying while somebody digs
	local dirt = new("ParticleEmitter", { Name = "Dirt", Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(rgb(206, 160, 100), rgb(236, 200, 144)), Enabled = false, Rate = 26, Lifetime = NumberRange.new(0.5, 1), Speed = NumberRange.new(6, 12), SpreadAngle = Vector2.new(42, 42), Acceleration = Vector3.new(0, -26, 0), EmissionDirection = Enum.NormalId.Top,
		Size = NumberSequence.new(0.5, 1.3), Transparency = NumberSequence.new(0.25, 1), RotSpeed = NumberRange.new(-90, 90), Rotation = NumberRange.new(0, 360) }, low)
	new("ParticleEmitter", { Name = "Clods", Texture = Look.Images.Glow, Color = ColorSequence.new(rgb(172, 122, 68), rgb(214, 166, 104)), LightEmission = 0, LightInfluence = 0.6, Enabled = false, Rate = 60, Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(9, 17), SpreadAngle = Vector2.new(34, 34), Acceleration = Vector3.new(0, -42, 0), EmissionDirection = Enum.NormalId.Top,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55, 0.3), NumberSequenceKeypoint.new(1, 0.3) }), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.8, 0), NumberSequenceKeypoint.new(1, 1) }) }, low)
	local function busy()
		local digger = model:GetAttribute("Digger")
		if digger ~= player.UserId then
			dirt.Enabled = digger ~= nil
			low.Clods.Enabled = dirt.Enabled
		end
	end
	model:GetAttributeChangedSignal("Digger"):Connect(busy)
	busy()
end
CollectionService:GetInstanceAddedSignal("DigSpot"):Connect(glint)
for _, model in CollectionService:GetTagged("DigSpot") do
	task.spawn(glint, model)
end

local ring -- a flat ring of light on the ground (section 3)
-- everyone who digs holds a shovel in both hands (2026-12-28): thrust, lever, lift, toss. Drawn on every screen by itself,
-- set after their animations. The shovel is only a picture: nothing is given to the character.
local STROKE = 0.95 -- seconds for one scoop
local shovels = {} -- [character] = MeshPart
-- where the shovel is at a moment of the stroke, in the digger's own space (its grip in the middle of the shaft, blade down)
local KEYS_OF_STROKE = { -- time, height, forward, blade angle (degrees forward), roll
	{ 0.00, 0.35, -1.35, 34, 0 }, { 0.26, -0.55, -1.75, 30, 0 }, { 0.36, -0.60, -1.80, 34, 0 }, { 0.52, -0.35, -1.55, 66, 0 }, { 0.72, 0.55, -1.35, 92, 0 }, { 0.82, 0.70, -1.30, 88, 55 }, { 1.00, 0.35, -1.35, 34, 0 },
}
local function stroke(clock)
	local t = (clock / STROKE) % 1
	for i = 2, #KEYS_OF_STROKE do
		local a, b = KEYS_OF_STROKE[i - 1], KEYS_OF_STROKE[i]
		if t <= b[1] then
			local k = (t - a[1]) / (b[1] - a[1])
			k = k * k * (3 - 2 * k)
			local function mix(n)
				return a[n] + (b[n] - a[n]) * k
			end
			return CFrame.new(0.15, mix(2), mix(3)) * CFrame.Angles(math.rad(mix(4)), 0, 0) * CFrame.Angles(0, math.rad(mix(5)), 0), t
		end
	end
	return CFrame.new(0.15, 0.35, -1.35), t
end
local function jointOf(part, name)
	local joint = part and part:FindFirstChild(name)
	if joint and joint:IsA("Motor6D") then
		return joint, joint.C0, joint.C1
	elseif joint and joint:IsA("AnimationConstraint") and joint.Attachment0 and joint.Attachment1 then
		return joint, joint.Attachment0.CFrame, joint.Attachment1.CFrame
	end
	return nil
end
-- bends one R15 arm so its hand is at `goal`
local DOWN = Vector3.new(0, -1, 0)
local function reach(character, side, goal)
	local torso, upper, lower, hand = character:FindFirstChild("UpperTorso"), character:FindFirstChild(side .. "UpperArm"), character:FindFirstChild(side .. "LowerArm"), character:FindFirstChild(side .. "Hand")
	local shoulder, s0, s1 = jointOf(upper, side .. "Shoulder")
	local elbow, e0, e1 = jointOf(lower, side .. "Elbow")
	if not (torso and hand and shoulder and elbow) then
		return
	end
	local from = torso.CFrame * s0
	local a = (s1.Position - e0.Position).Magnitude
	local b = e1.Position.Magnitude + hand.Size.Y * 0.9
	local to = torso.CFrame:VectorToObjectSpace(goal - from.Position)
	local d = math.clamp(to.Magnitude, math.abs(a - b) + 0.05, a + b - 0.02)
	to = to.Unit
	local axis, turn = DOWN:Cross(to), math.acos(math.clamp(DOWN:Dot(to), -1, 1))
	local aim = if axis.Magnitude > 1e-3 then CFrame.fromAxisAngle(axis.Unit, turn) else CFrame.identity
	local alpha = math.acos(math.clamp((a * a + d * d - b * b) / (2 * a * d), -1, 1))
	local gamma = math.acos(math.clamp((b * b + d * d - a * a) / (2 * b * d), -1, 1))
	shoulder.Transform = s0.Rotation:Inverse() * aim * CFrame.Angles(-alpha, 0, 0) * s1.Rotation
	elbow.Transform = e0.Rotation:Inverse() * CFrame.Angles(alpha + gamma, 0, 0) * e1.Rotation
end
local function bend(character, clock)
	local scoop = math.sin(clock * 9)
	local torso, upper = character:FindFirstChild("Torso"), character:FindFirstChild("UpperTorso")
	local function turn(part, name, value)
		local joint = part and part:FindFirstChild(name)
		if joint and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) then
			joint.Transform = value
		end
	end
	if upper then
		local root = character:FindFirstChild("HumanoidRootPart")
		local pose, t = stroke(clock)
		turn(upper, "Waist", CFrame.Angles(-0.42 - 0.22 * math.cos((t - 0.3) * 2 * math.pi), 0.12 * math.sin(t * 2 * math.pi), 0))
		local shovel = shovels[character]
		if root and shovel then
			shovel.CFrame = root.CFrame * pose
			reach(character, "Right", (shovel.CFrame * CFrame.new(0, 0.05, 0)).Position)
			reach(character, "Left", (shovel.CFrame * CFrame.new(0, 1.25, 0)).Position)
		end
	elseif torso then
		turn(torso, "Right Shoulder", CFrame.Angles(0, 0, 1.3 + scoop * 0.5))
		turn(torso, "Left Shoulder", CFrame.Angles(0, 0, -1.3 + scoop * 0.5))
	end
end
RunService.PreSimulation:Connect(function()
	local busy = {}
	for _, model in CollectionService:GetTagged("DigSpot") do
		local digger = model:GetAttribute("Digger")
		local who = digger and Players:GetPlayerByUserId(digger)
		local character = who and who.Character
		if character then
			busy[character] = true
			if not shovels[character] then
				local source = models:FindFirstChild("Shovel")
				local shovel = source and source:Clone()
				if shovel then
					shovel.Anchored, shovel.CanCollide, shovel.CanQuery, shovel.CanTouch = true, false, false, false
					shovel.Parent = workspace
					shovels[character] = shovel
				end
			end
			bend(character, os.clock())
		end
	end
	for character, shovel in shovels do
		if not busy[character] then
			shovel:Destroy()
			shovels[character] = nil
		end
	end
end)

-- ---------- 2. the mini game ----------
local dig = nil -- { model, place, set, cursor, speed, amount, clock, empty, scoop, pivot, from, view, awake }
local side = Vector3.zAxis -- where the camera stands; the reveal keeps it
local pressed = false
local KEYS = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.E] = true, [Enum.KeyCode.ButtonA] = true, [Enum.KeyCode.ButtonR2] = true, [Enum.KeyCode.ButtonX] = true }
local function isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch or KEYS[input.KeyCode] == true
end
UserInputService.InputBegan:Connect(function(input)
	if dig and isPress(input) then
		pressed = true
	elseif isPress(input) then
		FindStage.skip() -- (does nothing before the reveal, or when no find is shown)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if isPress(input) then
		pressed = false
	end
end)
UserInputService.WindowFocusReleased:Connect(function()
	pressed = false
end)

local function dirtOf(model, on)
	local dirt = model:FindFirstChild("Dirt", true)
	if dirt then
		dirt.Enabled = on
		dirt.Parent.Clods.Enabled = on
	end
end
local function endGame()
	if dig then
		dirtOf(dig.model, false)
	end
	dig, pressed = nil, false
	clearBoard()
	bar.Visible, hold.Visible = false, false
end
local function giveUp(tell)
	if dig then
		dig.model:PivotTo(dig.pivot)
		endGame()
		takeScreen(false)
		if tell then
			digRemote:FireServer("stop")
		end
	end
end
quit.Activated:Connect(function()
	giveUp(true)
end)

local function notice(text, seconds)
	note.Text, note.Visible, note.Position = text, true, UDim2.fromOffset(0, 420) -- above the hotbar
	task.delay(seconds, function()
		if note.Text == text and not held then
			note.Visible = false
		end
	end)
end

local function startGame(model, set)
	if not model or not model.Parent or type(set) ~= "table" or held then
		digRemote:FireServer("stop")
		return
	end
	local place = model:GetPivot().Position
	side = sideOf(place)
	dig = { model = model, place = place, set = set, cursor = 0.5, speed = 0, amount = 0, clock = 0, empty = 0, scoop = 0, pivot = model:GetPivot(), sink = math.clamp((model.Sand.Size.Y - 0.6) * 0.4, 0.04, 0.5) }
	pressed = false
	zone.Size = UDim2.new(set.bar, 0, 1, -10)
	dressBoard(set.rarity)
	if set.lucky then -- (2026-12-30) the Luck Boost made this plain mound something better
		task.delay(0.5, notice, "Lucky! There is something better down here.", 3)
	end
	hint.Text = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "Hold the screen: right.  Let go: left." else "Hold the mouse or Space: right.  Let go: left."
	hideWords()
	bar.Visible, hold.Visible = true, true
	takeScreen(true)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then -- a shovel's length from the mound, facing it
		local out = (root.Position - place) * Vector3.new(1, 0, 1)
		out = if out.Magnitude > 0.3 then out.Unit else Vector3.zAxis
		eyes.FilterDescendantsInstances = { character }
		local here = workspace:Raycast(root.Position, Vector3.new(0, -12, 0), eyes)
		local goal = place + out * 4.3
		local there = workspace:Raycast(goal + Vector3.new(0, 6, 0), Vector3.new(0, -14, 0), eyes)
		local y = if here and there then there.Position.Y + (root.Position.Y - here.Position.Y) else root.Position.Y
		goal = Vector3.new(goal.X, y, goal.Z)
		root.CFrame = CFrame.lookAt(goal, Vector3.new(place.X, y, place.Z))
	end
	hud(false)
	showBody(true)
	dig.from, dig.view = workspace.CurrentCamera.CFrame, viewFrom(place, side, 11.5, 5.2, 4.1) -- the digger stands under the panel
end

RunService.RenderStepped:Connect(function(dt)
	if not dig then
		return
	end
	dt = math.min(dt, 0.05)
	local d, set = dig, dig.set
	if not d.model.Parent then
		giveUp(true)
		return
	end
	d.clock += dt
	local ease = 1 - (1 - math.min(d.clock / 0.45, 1)) ^ 3
	workspace.CurrentCamera.CFrame = d.from:Lerp(d.view, ease)
	if d.clock < 0.5 then
		return -- the camera settles first
	end
	-- the arrow: a push while held, a pull while not; it waits in the middle until the first press (or 1.5 s)
	if pressed ~= (d.was or false) then -- (2026-12-29) every press and release, for the server to play it again
		d.was = pressed
		d.presses = d.presses or {}
		table.insert(d.presses, d.clock)
	end
	d.awake = d.awake or pressed or d.clock > 2
	d.speed = (d.speed + (if not d.awake then 0 elseif pressed then 2.3 else -2) * dt) * 0.05 ^ dt
	d.cursor += d.speed * dt
	if d.cursor < 0 or d.cursor > 1 then
		d.cursor, d.speed = math.clamp(d.cursor, 0, 1), 0
	end
	local t = d.clock - 0.5
	local at = 0.5 + (0.5 - set.bar / 2) * 0.8 * math.sin(t * set.speed * 4) * math.cos(t * set.speed * 1.7)
	local on = math.abs(d.cursor - at) < set.bar / 2 + 0.012
	d.amount = math.max(0, d.amount + (if on then 1 else -set.drain) * dt / set.seconds)
	d.empty = if d.amount <= 0 then d.empty + dt else 0
	zone.Position = UDim2.fromScale(at, 0.5)
	arrow.Position = UDim2.new(d.cursor, 0, 1, -16)
	needle.Position = UDim2.fromScale(d.cursor, 0.5)
	arrow.TextColor3 = if on then WHITE else C.dry
	needle.BackgroundColor3 = arrow.TextColor3
	fill.Size = UDim2.fromScale(math.min(d.amount, 1), 1)
	driveBoard(math.min(d.amount, 1), on, dt)
	local third = math.min(math.floor(d.amount * 4), 3) -- a shout at a quarter, a half and three quarters
	if third > (d.third or 0) then
		d.third = third
		shout(level.cheer[third])
		if level.edge > 0 then
			ring(d.place, level.zone[1], 6 + third * 3, 0.7)
		end
	end
	if level.shake > 0 and not calm() then
		local power = 0.07 * level.shake * d.amount
		workspace.CurrentCamera.CFrame = d.view:Lerp(viewFrom(d.place, side, 9.4, 4.4, 3.6), d.amount * 0.6) * CFrame.new(math.noise(os.clock() * 17, 2) * power, math.noise(os.clock() * 19, 7) * power, 0)
	end
	-- the mound shakes, sinks and throws sand while it goes well
	dirtOf(d.model, on)
	if on then
		d.scoop -= dt
		if d.scoop <= 0 then
			d.scoop = 0.62
			sound("Dig", 0.5, 0.9 + math.random() * 0.12 + 0.35 * d.amount * (0.3 + level.shake)) -- higher and higher
		end
		d.model:PivotTo(d.pivot * CFrame.new(0, -d.sink * d.amount, 0) * CFrame.Angles(math.sin(t * 31) * 0.02, 0, math.cos(t * 27) * 0.02))
	end
	if d.amount >= 1 then
		endGame()
		digRemote:FireServer("done", d.presses or {}, d.clock)
		task.delay(3, function() -- the reveal keeps the screen; if no answer comes, give it back
			if held and not dig and not playerGui:GetAttribute("ArtifactReveal") then
				takeScreen(false)
			end
		end)
	elseif d.empty > 2 and t > 4 then -- two seconds with nothing left in the meter
		giveUp(true)
		notice("The sand fell back in. Try again!", 2.5)
	end
end)

digRemote.OnClientEvent:Connect(function(what, model, set)
	if what == "start" then
		startGame(model, set)
	elseif what == "stop" then
		giveUp(false)
		takeScreen(false)
	end
end)

-- ---------- 3. the reveal ----------
function ring(place, color, size, seconds)
	local part = ghost(place + Vector3.new(0, 0.5, 0))
	part.Size = Vector3.new(1, 0.05, 1)
	local face = new("SurfaceGui", { Face = Enum.NormalId.Top, LightInfluence = 0, Brightness = 2, CanvasSize = Vector2.new(256, 256) }, part)
	local image = new("ImageLabel", { BackgroundTransparency = 1, Image = Look.Images.Ring, ImageColor3 = color, Size = UDim2.fromScale(1, 1) }, face)
	tween(part, seconds, { Size = Vector3.new(size, 0.05, size) })
	tween(image, seconds, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(seconds, part.Destroy, part)
end
local function cloneOf(name)
	local model = models:WaitForChild(name):Clone()
	if model:FindFirstChild("Pedestal") then
		model.Pedestal:Destroy()
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CastShadow = false
		end
	end
	return model
end

-- the finder's own scene (FindStage): the screen is taken, the body turns to the hole, and everything comes back however it ends
local function reveal(info)
	playerGui:SetAttribute("ArtifactReveal", true)
	takeScreen(true)
	hud(false)
	showBody(true)
	hideWords()
	hold.Visible = true -- a press skips to the end once the find is out, and never pours
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	FindStage.play(info, { side = side, alive = function()
		return humanoid ~= nil and humanoid.Parent ~= nil and humanoid.Health > 0 and player.Character == character
	end })
end

local revealing = false
-- what friends dug up, one card after another: the thing itself turning in its light, its name and who found it
local gifts, giving = {}, false
local function showGifts()
	if giving then
		return
	end
	giving = true
	while #gifts > 0 do
		while held or revealing or player:GetAttribute("InIntro") == true or player:GetAttribute("OnTitle") == true do
			task.wait(0.5)
		end
		local info = table.remove(gifts, 1)
		local look = Look.Rarity[info.rarity] or Look.Rarity.Common
		local layer = new("ScreenGui", { Name = "ArtifactShared", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 44, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
		local card = new("Frame", { Name = "Card", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, -0.4), Size = UDim2.fromOffset(620, 150) }, layer)
		new("UIScale", { Scale = math.clamp(workspace.CurrentCamera.ViewportSize.X / 1300, 0.5, 1.1) }, card)
		Theme.fitPanel(Theme.panel(card, {}), 0.5)
		new("ImageLabel", { BackgroundTransparency = 1, Image = Look.Images.Glow, ImageColor3 = look.color, ImageTransparency = 0.2, AnchorPoint = MIDDLE, Position = UDim2.new(0, 84, 0.5, 0), Size = UDim2.fromOffset(230, 210), ZIndex = 2 }, card)
		local view = new("ViewportFrame", { BackgroundTransparency = 1, AnchorPoint = MIDDLE, Position = UDim2.new(0, 86, 0.5, 0), Size = UDim2.fromOffset(146, 136), Ambient = rgb(190, 180, 170), LightColor = rgb(255, 246, 230), LightDirection = Vector3.new(0.5, -0.8, 0.9), ZIndex = 3 }, card)
		local ok, model = pcall(cloneOf, info.model)
		local turn
		if ok and model then
			model:PivotTo(CFrame.new())
			model.Parent = view
			local box, size = model:GetBoundingBox()
			local camera = new("Camera", { FieldOfView = 30 }, view)
			view.CurrentCamera = camera
			local away = size.Magnitude * 1.9
			turn = RunService.RenderStepped:Connect(function()
				local angle = math.sin(os.clock() * 1.2) * 0.7
				camera.CFrame = CFrame.lookAt(box.Position + Vector3.new(math.sin(angle) * away, away * 0.2, -math.cos(angle) * away), box.Position)
			end)
		end
		local function line(words, y, size, color)
			Theme.text(card, { Text = words, TextSize = size, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(178, y), Size = UDim2.fromOffset(424, size + 6), ZIndex = 3 })
		end
		line(`{info.finder} found {if info.rarityName == "One of a Kind" then "a One of a Kind" else if info.rarity == "Uncommon" then "an Uncommon" else "a " .. info.rarityName} artifact`, 20, 20, look.color)
		line(info.name, 46, 36, WHITE)
		line(`{if info.first then "New!  " else ""}You got one too. It sells for {Look.commas(info.price)} coins.`, 94, 20, rgb(236, 224, 200))
		sound(look.sound, 0.4)
		tween(card, 0.5, { Position = UDim2.fromScale(0.5, 0.17) }, Enum.EasingStyle.Back)
		task.wait(4.5)
		tween(card, 0.4, { Position = UDim2.fromScale(0.5, -0.4) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.wait(0.5)
		if turn then
			turn:Disconnect()
		end
		layer:Destroy()
	end
	giving = false
end
foundRemote.OnClientEvent:Connect(function(what, a, b, c)
	if what == "mine" then
		endGame()
		if revealing then
			return
		end
		revealing = true
		local ok, problem = pcall(reveal, a)
		if not ok then -- never leave the player stuck in a scene
			warn("[ArtifactClient] reveal: " .. tostring(problem))
		end
		pcall(FindStage.stop)
		hold.Visible = false
		takeScreen(false)
		playerGui:SetAttribute("ArtifactReveal", nil)
		revealing = false
	elseif what == "burst" then
		FindStage.witness(a, b, c) -- the real artifact over its hole and one small burst; nobody else's camera or body moves
	elseif what == "shared" then -- (2026-12-31) a friend dug it up, and this player has one of their own now
		table.insert(gifts, a)
		task.spawn(showGifts)
	elseif what == "news" and not held then
		label.Position = UDim2.fromOffset(0, 330) -- below the tutorial's card
		label.Text, label.TextColor3, label.TextSize, label.Visible = "RELIC FOUND", Look.Rarity.OneOfAKind.color, 40, true
		notice(a, 6)
		task.delay(6, function()
			if not held then
				label.Visible = false
			end
		end)
	end
end)

-- ---------- 4. selling ----------
local function carried()
	local count = 0
	for name, value in player:GetAttributes() do
		if name:sub(1, 4) == "Art_" and type(value) == "number" then
			count += value
		end
	end
	return count
end
task.spawn(function()
	local prompt = workspace:WaitForChild("Map"):WaitForChild("Market"):WaitForChild("ArtifactSellSpot"):WaitForChild("SellArtifacts")
	local function show()
		local count = carried()
		prompt.ActionText = if count == 0 then "Talk" elseif count == 1 then "Sell 1 artifact" else `Sell {count} artifacts` -- on this screen only
	end
	player.AttributeChanged:Connect(function(name)
		if name:sub(1, 4) == "Art_" then
			show()
		end
	end)
	show()
end)
soldRemote.OnClientEvent:Connect(function(coins, count, fresh, shelf)
	sound("Sold", 0.7)
	local text = `Sold {if count == 1 then "1 artifact" else count .. " artifacts"} for {Look.commas(coins)} coins!`
	if shelf >= Look.Total and #fresh > 0 then
		label.Position = UDim2.fromOffset(0, 330)
		label.Text, label.TextColor3, label.TextSize, label.Visible = "COLLECTION COMPLETE!", Look.Gold, 58, true
		task.delay(7, function()
			if not held then
				label.Visible = false
			end
		end)
		sound("Legendary", 0.8)
		notice(text .. "  All 12 stand in your Treasure Tent.", 7)
	elseif #fresh > 0 then
		notice(text .. `  New on your shelf: {table.concat(fresh, ", ")}.`, 5)
	else
		notice(text, 3.5)
	end
end)
