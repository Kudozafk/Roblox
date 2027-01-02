-- LobbyUI: the screens of the pre-lobby (lobby servers only; GameUI runs on desert servers).
--   joining   the loading screen (logo, water bar with a riding drop, tips, Skip) while the outpost loads
--   HUD       coins, and a hint to step into a spring
--   spring    "START A DESERT" (party size 1 Solo, 2 Duo, 3 Trio, 4 Squad; closes after 30 s; Create) beside
--             "YOUR DESERT" (the slot's % restored and when it was last played; Slot 1 / 2 / 3)
--   party bar "Your party: 1/3 - JOIN!" / "STARTING IN 3", the slot, Leave (and Start now for the leader)
--   trip      "Off to the desert..." kept through the teleport (TeleportService:SetTeleportGui)
--   boards    the "YOU" row of each leaderboard tablet shows this player's own value
-- The server (ServerScriptService.Lobby) decides everything; this only shows it and sends choices.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")

local GameMode = require(ReplicatedStorage.Shared.GameMode)
if not GameMode.isLobby() then
	return
end
local LoadingScreen = require(ReplicatedStorage.Shared.UI.LoadingScreen)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remote = ReplicatedStorage:WaitForChild("LobbyEvents"):WaitForChild("Lobby")

local rgb = Color3.fromRGB
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")
local WHITE, BLACK = rgb(255, 255, 255), rgb(0, 0, 0)
local SOIL, SOIL_RIM, SOIL_DARK = rgb(74, 35, 17), rgb(48, 22, 10), rgb(56, 26, 12)
local GOLD, GOLD_RIM = rgb(255, 196, 40), rgb(170, 110, 0)
local WATER, WATER_RIM = rgb(60, 170, 240), rgb(20, 96, 180)
local GREEN, GREEN_RIM = rgb(36, 210, 36), rgb(16, 120, 16)
local RED, RED_RIM = rgb(226, 40, 40), rgb(140, 16, 16)
local SAND = rgb(236, 200, 136)
local COIN = "rbxassetid://" .. require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("UI"):WaitForChild("HudIcons")).Coin
local SIZES = { { 1, "SOLO" }, { 2, "DUO" }, { 3, "TRIO" }, { 4, "SQUAD" } }

-- ---------- helpers ----------
local function new(className, props, parent)
	local object = Instance.new(className)
	for key, value in props do
		object[key] = value
	end
	object.Parent = parent
	return object
end
local function round(obj, px)
	new("UICorner", { CornerRadius = UDim.new(0, px) }, obj)
end
local function rim(obj, color, px)
	return new("UIStroke", { Color = color, Thickness = px, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, obj)
end
local function text(parent, str, size, props)
	local l = new("TextLabel", {
		BackgroundTransparency = 1, FontFace = FONT, Text = str, TextSize = size, TextColor3 = WHITE,
		TextWrapped = true, Size = UDim2.new(1, 0, 0, size + 6),
	}, parent)
	for key, value in props or {} do
		l[key] = value
	end
	new("UIStroke", { Color = BLACK, Thickness = if size >= 30 then 3 else 2 }, l)
	return l
end
local function button(parent, str, w, h, fill, edge, size)
	local b = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = fill, BorderSizePixel = 0, Size = UDim2.fromOffset(w, h) }, parent)
	round(b, 12)
	rim(b, edge, 4)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, rgb(210, 210, 210)) }, b)
	local px = size or math.floor(h * 0.5)
	local label = text(b, str, px, { Name = "Label", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -8, 0, px + 6) })
	local scale = new("UIScale", {}, b)
	b.MouseEnter:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.07 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.15), { Scale = 1 }):Play()
	end)
	b.MouseButton1Down:Connect(function()
		scale.Scale = 0.94
	end)
	b.MouseButton1Up:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end)
	return b, label
end
-- One UIScale per object: a fitted holder pops from its own "Fit" scale, anything else gets a "Pop" scale.
local function pop(obj)
	local scale = obj:FindFirstChild("Fit") or obj:FindFirstChild("Pop") or new("UIScale", { Name = "Pop" }, obj)
	local base = if scale.Name == "Fit" then scale.Scale else 1
	scale.Scale = base * 0.6
	TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = base }):Play()
end
local function sound(name)
	local sfx = game:GetService("SoundService"):FindFirstChild("Sfx")
	local s = sfx and sfx:FindFirstChild(name)
	if s and s:IsA("Sound") then
		local copy = s:Clone()
		copy.Parent = sfx
		copy:Play()
		game:GetService("Debris"):AddItem(copy, 4)
	end
end
local function ago(seconds)
	if seconds < 90 then
		return "just now"
	elseif seconds < 3600 then
		return math.floor(seconds / 60) .. " min ago"
	elseif seconds < 86400 then
		return math.floor(seconds / 3600) .. " h ago"
	end
	local days = math.floor(seconds / 86400)
	return days .. (if days == 1 then " day ago" else " days ago")
end
local function commas(n)
	local s = tostring(math.floor(n))
	while true do
		local changed
		s, changed = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
		if changed == 0 then
			return s
		end
	end
end

-- ---------- the screen ----------
local gui = new("ScreenGui", { Name = "LobbyUI", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
local scaled = {}
local function fit()
	local size = gui.AbsoluteSize
	local s = math.clamp(math.min(size.X / 1920, size.Y / 1080) * 1.25, 0.55, 1.3)
	for _, scale in scaled do
		scale.Scale = s
	end
end
local function holder(className, props)
	local f = new(className, props, gui)
	local inner = new("UIScale", { Name = "Fit" }, f)
	table.insert(scaled, inner)
	return f
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

-- HUD: coins and the hint
local top = holder("Frame", { Name = "Top", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12), Size = UDim2.fromOffset(760, 110) })
local coinPill = new("Frame", { Name = "Coins", BackgroundColor3 = SOIL, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(220, 56) }, top)
round(coinPill, 28)
rim(coinPill, SOIL_RIM, 4)
new("ImageLabel", { BackgroundTransparency = 1, Image = COIN, Position = UDim2.fromOffset(8, 4), Size = UDim2.fromOffset(48, 48) }, coinPill)
local coinText = text(coinPill, "0", 32, { TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(64, 10), Size = UDim2.new(1, -72, 0, 38), TextColor3 = rgb(255, 214, 70) })
local hint = text(top, "Step into a spring to start a desert", 24, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 66), Size = UDim2.fromOffset(760, 30) })

-- notices
local noticeBox = holder("Frame", { Name = "Notices", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 130), Size = UDim2.fromOffset(760, 200) })
new("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, noticeBox)
local noticeCount = 0
local function notify(str)
	noticeCount += 1
	local card = new("Frame", { BackgroundColor3 = SOIL, BorderSizePixel = 0, Size = UDim2.fromOffset(700, 54), LayoutOrder = noticeCount }, noticeBox)
	round(card, 12)
	rim(card, GOLD, 3)
	text(card, str, 24, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -24, 0, 30) })
	pop(card)
	task.delay(4, function()
		if card.Parent then
			card:Destroy()
		end
	end)
	local cards = {}
	for _, child in noticeBox:GetChildren() do
		if child:IsA("Frame") then
			table.insert(cards, child)
		end
	end
	table.sort(cards, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	for index = 1, #cards - 3 do
		cards[index]:Destroy()
	end
end

-- ---------- START A DESERT and YOUR DESERT ----------
local chooser = holder("Frame", { Name = "Chooser", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -40), Size = UDim2.fromOffset(980, 364), Visible = false })
local function panelFrame(name, title, x, w, band, bandRim)
	local p = new("Frame", { Name = name, BackgroundColor3 = SOIL, BorderSizePixel = 0, Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(w, 364) }, chooser)
	round(p, 16)
	rim(p, SOIL_RIM, 5)
	local head = new("Frame", { Name = "Head", BackgroundColor3 = band, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 62) }, p)
	round(head, 14)
	rim(head, bandRim, 4)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, rgb(220, 220, 220)) }, head)
	text(head, title, 34, { TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(20, 12), Size = UDim2.new(1, -90, 0, 40) })
	return p
end
local startPanel = panelFrame("Start", "START A DESERT", 0, 520, GOLD, GOLD_RIM)
local closeChooser = button(startPanel, "X", 46, 46, RED, RED_RIM, 28)
closeChooser.Name = "Close"
closeChooser.AnchorPoint = Vector2.new(1, 0)
closeChooser.Position = UDim2.new(1, -10, 0, 8)
text(startPanel, "How many in your party?", 24, { TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(22, 74), Size = UDim2.fromOffset(300, 30) })
local timerText = text(startPanel, "closes in 30 s", 22, { TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = rgb(255, 120, 110), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -22, 0, 76), Size = UDim2.fromOffset(170, 28) })
local sizeRow = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(22, 124), Size = UDim2.fromOffset(476, 100) }, startPanel)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }, sizeRow)
local sizeButtons = {}
local chosenSize, chosenSlot = 1, 1
local function paintSizes()
	for n, b in sizeButtons do
		local on = n == chosenSize
		b.BackgroundColor3 = if on then GOLD else SOIL_DARK
		b:FindFirstChildOfClass("UIStroke").Color = if on then WHITE else SOIL_RIM
	end
end
for _, entry in SIZES do
	local b = button(sizeRow, tostring(entry[1]), 110, 100, SOIL_DARK, SOIL_RIM, 46)
	b.Name = "Size" .. entry[1]
	b.LayoutOrder = entry[1]
	b.Label.Position = UDim2.new(0.5, 0, 0, 38)
	text(b, entry[2], 18, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, 0, 0, 22) })
	sizeButtons[entry[1]] = b
	b.MouseButton1Click:Connect(function()
		chosenSize = entry[1]
		paintSizes()
		sound("ButtonClick")
	end)
end
local createButton = button(startPanel, "CREATE", 260, 64, GREEN, GREEN_RIM, 32)
createButton.Name = "Create"
createButton.AnchorPoint = Vector2.new(0.5, 1)
createButton.Position = UDim2.new(0.5, 0, 1, -18)

local slotPanel = panelFrame("Slot", "YOUR DESERT", 540, 440, WATER, WATER_RIM)
-- (2027-01-02, owner: "make the status bar on the players save file work correctly and look nice") a little desert that turns green from the
-- bottom, exactly as far as the slot is restored, and the same number as a bar. (A CanvasGroup cuts what is in it to its round shape; a
-- Frame does not, so the green used to stick out square, and it was drawn four times too high.)
local globeBack = new("Frame", { Name = "Globe", BackgroundColor3 = rgb(110, 66, 28), BorderSizePixel = 0, Position = UDim2.fromOffset(22, 84), Size = UDim2.fromOffset(112, 112) }, slotPanel)
round(globeBack, 999)
local globeRim = rim(globeBack, rgb(150, 100, 50), 5)
local globe = new("CanvasGroup", { Name = "Inside", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, globeBack)
round(globe, 999)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(252, 226, 168), rgb(214, 164, 92)) }, globe)
local function blob(x, y, w, h, colour, parent, z)
	local b = new("Frame", { BackgroundColor3 = colour, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(w, h), ZIndex = z or 1 }, parent)
	round(b, 999)
	return b
end
blob(0.25, 0.5, 1.1, 0.9, rgb(226, 180, 108), globe) -- dunes
blob(0.85, 0.62, 1.0, 0.9, rgb(206, 154, 84), globe)
local meadow = new("Frame", { Name = "Green", BackgroundColor3 = WHITE, BorderSizePixel = 0, Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 1.1), ZIndex = 2 }, globe)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(134, 226, 74), rgb(34, 130, 44)) }, meadow)
local crest = new("Frame", { Name = "Crest", BackgroundColor3 = rgb(206, 255, 140), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 3), ZIndex = 3 }, meadow)
local shine = blob(0.34, 0.07, 0.42, 0.2, WHITE, globe, 4)
shine.BackgroundTransparency, shine.Rotation = 0.62, -24
local slotTitle = text(slotPanel, "A NEW DESERT", 30, { TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(152, 78), Size = UDim2.fromOffset(276, 36), TextColor3 = rgb(130, 220, 255) })
local meter = new("Frame", { Name = "Meter", BackgroundColor3 = rgb(34, 15, 6), BorderSizePixel = 0, Position = UDim2.fromOffset(154, 120), Size = UDim2.fromOffset(262, 20) }, slotPanel)
round(meter, 10)
rim(meter, SOIL_RIM, 3)
local meterCut = new("CanvasGroup", { Name = "Inside", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, meter)
round(meterCut, 10)
local meterFill = new("Frame", { Name = "Fill", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1) }, meterCut)
round(meterFill, 10)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(170, 244, 96), rgb(52, 172, 56)) }, meterFill)
local slotLine = text(slotPanel, "No saved desert yet: your party starts one.", 20, { TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(152, 150), Size = UDim2.fromOffset(276, 50), TextColor3 = rgb(230, 220, 200) })
-- (2027-01-02, owner: "add a delete save/slot button")
local deleteButton = button(slotPanel, "DELETE SAVE", 262, 50, RED, RED_RIM, 24)
deleteButton.Name = "DeleteSave"
deleteButton.Position = UDim2.fromOffset(154, 214)
deleteButton.Visible = false
local slotRow = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -22), Size = UDim2.fromOffset(396, 60) }, slotPanel)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, slotRow)
local slotButtons = {}
local slots = {}
local function paintSlot()
	for n, b in slotButtons do
		local on = n == chosenSlot
		b.BackgroundColor3 = if on then GOLD else SOIL_DARK
		b:FindFirstChildOfClass("UIStroke").Color = if on then WHITE else SOIL_RIM
	end
	local s = slots[chosenSlot]
	local exists = s and s.exists
	local green = exists and s.green or 0
	local part = math.clamp(green, 0, 1)
	local seen = if part > 0 then math.max(part, 0.03) else 0 -- a first patch of green is never invisible
	local ease = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	crest.Visible = part > 0
	TweenService:Create(meadow, ease, { Position = UDim2.fromScale(0, 1 - seen) }):Play()
	TweenService:Create(meterFill, ease, { Size = UDim2.fromScale(seen, 1) }):Play()
	globeRim.Color = if part >= 0.99999 then GOLD else rgb(150, 100, 50)
	deleteButton.Visible = exists == true
	if exists then
		slotTitle.Text = if s.green and s.green >= 0.99999 then "100% RESTORED" elseif s.green then string.format("%s%% RESTORED", if s.green < 0.1 then string.format("%.2f", s.green * 100) else string.format("%.1f", math.min(s.green * 100, 99.9))) else "SAVED DESERT"
		slotLine.Text = "Last played " .. (if s.lastPlayed then ago(os.time() - s.lastPlayed) else "a while ago") .. ". Your party carries on there."
	else
		slotTitle.Text = "A NEW DESERT"
		slotLine.Text = "Everyone starts fresh here. Your other slots stay safe."
	end
end
for n = 1, 3 do
	local b = button(slotRow, "SLOT " .. n, 124, 56, SOIL_DARK, SOIL_RIM, 24)
	b.Name = "Slot" .. n
	b.LayoutOrder = n
	slotButtons[n] = b
	b.MouseButton1Click:Connect(function()
		chosenSlot = n
		paintSlot()
		sound("ButtonClick")
	end)
end

-- deleting a slot: asks first, and the red button waits three seconds
local ask = new("Frame", { Name = "AskDelete", BackgroundColor3 = SOIL, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 1, -62), ZIndex = 10, Active = true, Visible = false }, slotPanel)
round(ask, 14)
local askTitle = text(ask, "Delete slot 1?", 32, { TextColor3 = rgb(255, 120, 110), Position = UDim2.fromOffset(0, 16), ZIndex = 11 })
local askLine = text(ask, "", 20, { TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(22, 64), Size = UDim2.new(1, -44, 0, 130), TextColor3 = rgb(240, 230, 212), ZIndex = 11 })
local keepButton = button(ask, "KEEP IT", 190, 60, GREEN, GREEN_RIM, 26)
keepButton.Name = "Keep"
keepButton.AnchorPoint, keepButton.Position = Vector2.new(0, 1), UDim2.new(0, 22, 1, -22)
local sureButton, sureLabel = button(ask, "DELETE", 190, 60, RED, RED_RIM, 26)
sureButton.Name = "Delete"
sureButton.AnchorPoint, sureButton.Position = Vector2.new(1, 1), UDim2.new(1, -22, 1, -22)
for _, b in { keepButton, sureButton } do
	b.ZIndex = 11
	b.Label.ZIndex = 12
end
local askTurn, sureReady = 0, false
local function closeAsk()
	askTurn += 1
	sureReady = false
	ask.Visible = false
end
deleteButton.MouseButton1Click:Connect(function()
	local s = slots[chosenSlot]
	if not s or not s.exists then
		return
	end
	askTurn += 1
	local mine = askTurn
	sureReady = false
	askTitle.Text = `Delete slot {chosenSlot}?`
	askLine.Text = `{if s.green then string.format("%.1f", s.green * 100) .. "% restored" else "Saved desert"}, {commas(s.coins or 0)} coins.\nIts desert, coins, tools, upgrades and artifacts are gone for good. Things bought with Robux and your other slots stay.`
	ask.Visible = true
	sound("ButtonClick")
	task.spawn(function()
		for left = 3, 1, -1 do
			sureLabel.Text = `DELETE ({left})`
			sureButton.BackgroundColor3 = SOIL_DARK
			task.wait(1)
			if askTurn ~= mine then
				return
			end
		end
		sureLabel.Text = "DELETE"
		sureButton.BackgroundColor3 = RED
		sureReady = true
	end)
end)
keepButton.MouseButton1Click:Connect(function()
	closeAsk()
	sound("ButtonClick")
end)
sureButton.MouseButton1Click:Connect(function()
	if not sureReady then
		return
	end
	sureReady = false
	sureLabel.Text = "DELETING..."
	remote:FireServer("delete", chosenSlot, "yes") -- the answer is a new "choose" (see showChooser) and a notice
end)

local deadline = 0
local choosing = false
local function showChooser(data)
	closeAsk()
	if not data then
		choosing = false
		chooser.Visible = false
		hint.Visible = true -- the party bar hides it again when a party opens
		return
	end
	hint.Visible = false
	slots = data.slots or {}
	-- start on the desert played most recently, or slot 1
	chosenSlot = 1
	local latest = -1
	for n = 1, 3 do
		local s = slots[n]
		if s and s.exists and (s.lastPlayed or 0) > latest then
			latest = s.lastPlayed or 0
			chosenSlot = n
		end
	end
	chosenSlot = data.keep or chosenSlot -- after deleting, the same slot stays picked
	if not data.keep then
		chosenSize = 1
	end
	paintSizes()
	paintSlot()
	deadline = os.clock() + (data.seconds or 30)
	if not chooser.Visible then
		chooser.Visible = true
		pop(chooser)
		sound("ShopOpen")
	end
	if not choosing then
		choosing = true
		task.spawn(function()
			while choosing do
				timerText.Text = "closes in " .. math.max(0, math.ceil(deadline - os.clock())) .. " s"
				task.wait(0.25)
			end
		end)
	end
end
createButton.MouseButton1Click:Connect(function()
	remote:FireServer("create", chosenSize, chosenSlot)
	sound("QuestClaim")
end)
closeChooser.MouseButton1Click:Connect(function()
	remote:FireServer("cancel")
end)

-- ---------- the party bar ----------
local bar = holder("Frame", { Name = "PartyBar", BackgroundColor3 = SOIL, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -30), Size = UDim2.fromOffset(760, 86), Visible = false })
round(bar, 16)
rim(bar, SOIL_RIM, 5)
local barTitle = text(bar, "Your party: 1/1", 30, { RichText = true, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(20, 8), Size = UDim2.fromOffset(440, 36) })
local barLine = text(bar, "", 20, { TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(20, 48), Size = UDim2.fromOffset(440, 26), TextColor3 = rgb(130, 220, 255) })
local leaveButton = button(bar, "LEAVE", 130, 56, RED, RED_RIM, 26)
leaveButton.Name = "Leave"
leaveButton.AnchorPoint = Vector2.new(1, 0.5)
leaveButton.Position = UDim2.new(1, -16, 0.5, 0)
local startButton = button(bar, "START NOW", 160, 56, GREEN, GREEN_RIM, 24)
startButton.Name = "StartNow"
startButton.AnchorPoint = Vector2.new(1, 0.5)
startButton.Position = UDim2.new(1, -158, 0.5, 0)
leaveButton.MouseButton1Click:Connect(function()
	remote:FireServer("leave")
end)
startButton.MouseButton1Click:Connect(function()
	remote:FireServer("start")
end)
local lastState = nil
local function showParty(data)
	if not data then
		bar.Visible = false
		lastState = nil
		hint.Visible = true
		return
	end
	hint.Visible = false
	if not bar.Visible then
		bar.Visible = true
		pop(bar)
	end
	local status = if data.state == "starting" then `<font color="#7CE0FF">STARTING IN {data.seconds}</font>`
		elseif data.state == "teleporting" then `<font color="#7CE0FF">OFF WE GO</font>`
		else `<font color="#FFD23C">JOIN!</font>`
	barTitle.Text = `Your party: {data.count}/{data.size} · {status}`
	barLine.Text = data.slotLine .. (if data.isLeader then " (you lead)" else " · Leader: " .. data.leader)
	startButton.Visible = data.isLeader and data.state == "open" and data.count < data.size
	if data.state == "starting" and lastState ~= "starting" then
		sound("CoinCountUp")
	end
	lastState = data.state
end

-- ---------- the trip ----------
local trip = nil
local function startTrip()
	showChooser(nil)
	bar.Visible = false
	trip = LoadingScreen.trip("Off to the desert...")
	pcall(function()
		TeleportService:SetTeleportGui(trip.gui)
	end)
	sound("QuestClaim")
end

-- ---------- the leaderboard tablets' YOU row ----------
local lastStats = nil
local function fillYou(stats)
	lastStats = stats
	local lobby = workspace:FindFirstChild("Lobby")
	local boards = lobby and lobby:FindFirstChild("Boards")
	if not boards then
		return
	end
	for name, key in { Cells = "cells", Areas = "areas", Water = "water" } do
		local board = boards:FindFirstChild(name)
		local you = board and board:FindFirstChild("You", true)
		if you and you:FindFirstChild("Value") then
			you.Value.Text = commas(stats[key] or 0)
		end
	end
end

-- (2026-12-06, streaming) a board that streams in after the profile came still gets the YOU row
do
	local lobby = workspace:FindFirstChild("Lobby")
	local boards = lobby and lobby:FindFirstChild("Boards")
	if boards then
		local pending = false
		boards.DescendantAdded:Connect(function()
			if lastStats and not pending then
				pending = true
				task.delay(0.2, function()
					pending = false
					fillYou(lastStats)
				end)
			end
		end)
	end
end

-- ---------- messages ----------
remote.OnClientEvent:Connect(function(kind, data)
	if kind == "profile" then
		coinText.Text = commas(data.coins or 0)
		fillYou(data.stats or {})
	elseif kind == "choose" then
		showChooser(data)
	elseif kind == "party" then
		if data then
			showChooser(nil)
		end
		showParty(data)
	elseif kind == "notice" then
		notify(data)
	elseif kind == "teleporting" then
		startTrip()
	elseif kind == "teleportFailed" then
		if trip then
			trip.finish()
			trip = nil
		end
		notify(data)
	end
end)

fit()

-- ---------- joining: the loading screen ----------
local loading = LoadingScreen.bar({ status = "Loading the oasis...", skip = true })
local done = false
loading.onSkip(function()
	done = true
end)
task.spawn(function()
	local lobby = workspace:WaitForChild("Lobby", 15)
	local list = {}
	if lobby then
		for _, d in lobby:GetDescendants() do
			if d:IsA("Decal") or d:IsA("Texture") or d:IsA("MeshPart") or d:IsA("ParticleEmitter") then
				table.insert(list, d)
			end
		end
	end
	local total = math.max(#list, 1)
	local loaded = 0
	task.spawn(function()
		pcall(ContentProvider.PreloadAsync, ContentProvider, list, function()
			loaded += 1
		end)
		loaded = total
	end)
	local started = os.clock()
	while not done do
		local timeShare = math.clamp((os.clock() - started) / 3.5, 0, 1)
		local p = math.min(timeShare, 0.25 + 0.75 * loaded / total)
		loading.setProgress(p)
		if p >= 1 then
			loading.setStatus("Ready!")
			task.wait(0.4)
			break
		end
		task.wait(0.1)
	end
	loading.setProgress(1)
	loading.finish()
end)
