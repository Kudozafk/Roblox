-- ScarabMenu: choosing a scarab (2026-12-28). A panel with the five scarabs: what each gives, how many of its artifacts were
-- found, and Call or Send away. It opens at the Scarab Shrine, with K, or with the button beside the gear once a scarab is
-- open. The server checks every choice (remote ScarabEvents.Choose). A newly opened scarab is announced here too.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(shared:WaitForChild("Scarabs"):WaitForChild("ScarabConfig"))
local Theme = require(shared:WaitForChild("Kits"):WaitForChild("Items"):WaitForChild("HotbarTheme"))
local ArtifactLook = require(shared:WaitForChild("Artifacts"):WaitForChild("ArtifactLook"))
local Gear = require(shared:WaitForChild("Gear"):WaitForChild("GearConfig"))
local Look = require(shared:WaitForChild("UILook"))
local events = ReplicatedStorage:WaitForChild("ScarabEvents")
local chooseRemote = events:WaitForChild("Choose")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local new, tween, text = Theme.new, Theme.tween, Theme.text
local C = Theme.Colors
local MIDDLE, CENTRE = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)

local function isOpen(id)
	return player:GetAttribute("ScarabOpen_" .. id) == true
end
local function anyOpen()
	for _, id in Config.Order do
		if isOpen(id) then
			return true
		end
	end
	return false
end
local function titleOpen()
	local title = playerGui:FindFirstChild("TitleScreen")
	return title ~= nil and title:IsA("ScreenGui") and title.Enabled
end
-- (2027-01-01) an artifact scene (ArtifactClient) or its nameplate is on the screen: the button and the news wait for it
local function finding(card)
	local plate = card and playerGui:FindFirstChild("ArtifactCard")
	return playerGui:GetAttribute("ArtifactReveal") == true or (plate ~= nil and plate.Enabled)
end
local function sound(id, volume, speed)
	local s = new("Sound", { Name = "ScarabUi", SoundId = id, Volume = volume, PlaybackSpeed = speed or 1, SoundGroup = SoundService:FindFirstChild("Effects") }, SoundService)
	s:Play()
	task.delay(6, s.Destroy, s)
end

-- ---------- the panel ----------
local gui = new("ScreenGui", { Name = "ScarabMenu", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 60, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ScreenInsets = Enum.ScreenInsets.None }, playerGui)
local shade = new("TextButton", { Name = "Shade", Text = "", AutoButtonColor = false, Modal = true, BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.45, Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 }, gui)
local W, H = 1060, 520
local board = new("TextButton", { Name = "Board", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, AnchorPoint = MIDDLE, Position = CENTRE, Size = UDim2.fromOffset(W, H) }, shade)
local scale = new("UIScale", {}, board)
Theme.fitPanel(Theme.panel(board, {}), 0.7)
text(board, { Name = "Title", Text = "Scarabs", TextSize = 46, Size = UDim2.new(1, 0, 0, 54), Position = UDim2.fromOffset(0, 18), TextColor3 = ArtifactLook.Gold, ZIndex = 3 })
local note = text(board, { Name = "Note", Text = `Find {Config.Need} different artifacts of a rarity to unlock its scarab. One walks with you at a time.`, TextSize = 21, Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 72), TextColor3 = C.pale, ZIndex = 3 })
local close = text(board, { Name = "CloseMark", Text = "X", TextSize = 34, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 16), Size = UDim2.fromOffset(48, 48), ZIndex = 4 })
local closeButton = new("TextButton", { Name = "Close", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5 }, close)

local cards = {}
local CARD, GAP = 192, 12
for i, id in Config.Order do
	local def = Config.List[id]
	local card = new("Frame", { Name = id, BackgroundColor3 = C.ink, BackgroundTransparency = 0.15, BorderSizePixel = 0, Position = UDim2.fromOffset((W - 5 * CARD - 4 * GAP) / 2 + (i - 1) * (CARD + GAP), 112), Size = UDim2.fromOffset(CARD, 384), ZIndex = 2 }, board)
	new("UICorner", { CornerRadius = UDim.new(0, 14) }, card)
	local edge = new("UIStroke", { Color = def.line, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
	local glow = new("ImageLabel", { BackgroundTransparency = 1, Image = ArtifactLook.Images.Glow, ImageColor3 = def.line, ImageTransparency = 0.55, AnchorPoint = MIDDLE, Position = UDim2.new(0.5, 0, 0, 84), Size = UDim2.fromOffset(190, 170), ZIndex = 3 }, card)
	local icon = new("ImageLabel", { BackgroundTransparency = 1, Image = Config.Icons[id], AnchorPoint = MIDDLE, Position = UDim2.new(0.5, 0, 0, 84), Size = UDim2.fromOffset(164, 164), ScaleType = Enum.ScaleType.Fit, ZIndex = 4 }, card)
	local down = 0 -- a long name takes two lines: the name, and under it what he is (def.short)
	text(card, { Text = def.short or def.name, TextSize = 24, TextColor3 = def.line, Position = UDim2.fromOffset(0, 164), Size = UDim2.new(1, 0, 0, 28), ZIndex = 5 })
	if def.short then
		down = 17
		text(card, { Name = "Epithet", Text = def.name:sub(#def.short + 2), TextSize = 17, TextColor3 = def.line, Position = UDim2.fromOffset(0, 189), Size = UDim2.new(1, 0, 0, 20), ZIndex = 5 })
	end
	text(card, { Text = def.rarity, TextSize = 17, TextColor3 = C.pale, Position = UDim2.fromOffset(0, 190 + down), Size = UDim2.new(1, 0, 0, 20), ZIndex = 5 })
	local bonus = text(card, { Name = "Bonus", Text = "", TextSize = if #def.gives > 1 or def.ride then 17 else 21, Position = UDim2.fromOffset(6, 214 + down * 0.6), Size = UDim2.new(1, -12, 0, 100 - down * 0.6), TextWrapped = true, ZIndex = 5 })
	local button = new("TextButton", { Name = "Choose", Text = "", AutoButtonColor = false, BackgroundColor3 = C.edge, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(CARD - 28, 46), ZIndex = 5 }, card)
	new("UICorner", { CornerRadius = UDim.new(0, 10) }, button)
	new("UIStroke", { Color = C.ink, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, button)
	local label = text(button, { TextSize = 23, Size = UDim2.fromScale(1, 1), ZIndex = 6 })
	local press = new("UIScale", {}, button)
	Theme.press(button, press, function()
		return 1
	end)
	cards[id] = { bonus = bonus, edge = edge, glow = glow, icon = icon, button = button, label = label }
	button.Activated:Connect(function()
		if isOpen(id) then
			local out = player:GetAttribute("Scarab") == id
			chooseRemote:FireServer(if out then nil else id)
			sound(Config.Sounds.Chirp, 0.35, if out then 0.8 else 1.1)
		end
	end)
end

local SOLO = note.Text
local function show()
	-- (2026-12-31) the numbers are those of now: with friends each scarab gives a little less
	local together = Config.together()
	note.Text = if together > 1 then `{together} players here: everyone can have the same scarab out, and each gives a little less than alone.` else SOLO
	for id, card in cards do
		local lines = Config.bonusLines(id)
		if Config.List[id].ride then
			table.insert(lines, if UserInputService.KeyboardEnabled then `Ride: {Config.RideKey.Name}   Hover: {Config.HoverKey.Name}` else "You can ride it and hover")
		end
		card.bonus.Text = table.concat(lines, "\n")
		local def, open, out = Config.List[id], isOpen(id), player:GetAttribute("Scarab") == id
		local found = math.min(player:GetAttribute("ScarabFound_" .. id) or 0, Config.Need)
		card.icon.ImageColor3 = if open then Color3.new(1, 1, 1) else Color3.fromRGB(14, 16, 14)
		card.glow.ImageTransparency = if out then 0.15 elseif open then 0.55 else 0.8
		card.edge.Color = if open then def.line else Color3.fromRGB(64, 84, 66)
		card.edge.Thickness = if out then 5 else 3
		card.button.BackgroundColor3 = if out then Color3.fromRGB(150, 60, 44) elseif open then Color3.fromRGB(46, 146, 44) else Color3.fromRGB(34, 48, 38)
		card.label.Text = if out then "Send away" elseif open then "Call" else `{found} / {Config.Need} found`
		card.label.TextColor3 = if open then C.white else Color3.fromRGB(170, 186, 168)
	end
end

local function fit()
	local view = workspace.CurrentCamera.ViewportSize
	return math.clamp(math.min(view.X / (W + 90), view.Y / (H + 80)), 0.3, 1.35)
end
local opened = false
local function setOpen(on)
	if on == opened or (on and titleOpen()) then
		return
	end
	opened = on
	if on then
		show()
		gui.Enabled = true
		scale.Scale = fit() * 0.9
		tween(scale, 0.22, { Scale = fit() }, Enum.EasingStyle.Back)
		Theme.sound("Lift")
	else
		Theme.sound("Drop")
		gui.Enabled = false
	end
end
shade.Activated:Connect(function()
	setOpen(false)
end)
closeButton.Activated:Connect(function()
	setOpen(false)
end)
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	scale.Scale = fit()
end)

-- ---------- the button beside the gear ----------
local hud = new("ScreenGui", { Name = "ScarabHud", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 1, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
local button = new("ImageButton", { Name = "Scarabs", AutoButtonColor = false, BackgroundColor3 = Look.panel, BorderSizePixel = 0, Size = UDim2.fromOffset(76, 76), Image = "" }, hud)
new("UICorner", { CornerRadius = UDim.new(0, 14) }, button)
local buttonEdge = new("UIStroke", { Color = Look.edge, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, button)
local buttonIcon = new("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = MIDDLE, Position = CENTRE, Size = UDim2.fromScale(0.96, 0.96), ScaleType = Enum.ScaleType.Fit, ZIndex = 2 }, button)
local keyHint = new("TextLabel", { BackgroundTransparency = 1, FontFace = Look.font, TextColor3 = Look.text, Text = Config.MenuKey.Name, TextSize = 20, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4, 1, -2), Size = UDim2.fromOffset(24, 24), ZIndex = 3 }, button)
new("UIStroke", { Color = Look.stroke, Thickness = 2 }, keyHint)
button.Activated:Connect(function()
	setOpen(not opened)
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode == Config.MenuKey and not UserInputService:GetFocusedTextBox() and (not processed or opened) and (opened or anyOpen()) then
		setOpen(not opened)
	elseif opened and input.KeyCode == Enum.KeyCode.ButtonB then
		setOpen(false)
	end
end)

local pill
local function place()
	if not pill or not pill.Parent then
		pill = playerGui:FindFirstChild("CoinPill", true)
	end
	local top = hud.AbsolutePosition
	local s, x, y = 76, 16, 180
	if pill and pill.AbsoluteSize.Y > 0 then
		s = math.clamp(pill.AbsoluteSize.Y * 0.8, 48, 84)
		x, y = pill.AbsolutePosition.X - top.X, require(game:GetService("ReplicatedStorage").Shared.Gear:WaitForChild("GearRow"))(top, pill.AbsolutePosition.Y - top.Y + pill.AbsoluteSize.Y + 10)
	end
	for _, gear in { "ScoutGoggles", "OasisLantern" } do
		if Gear.owns(player, gear) then
			x += s + 10
		end
	end
	button.Size, button.Position = UDim2.fromOffset(s, s), UDim2.fromOffset(x, y)
	keyHint.TextSize = math.floor(s * 0.26)
end
local function showButton()
	local out = player:GetAttribute("Scarab")
	local pick = out
	for _, id in Config.Order do
		pick = pick or (isOpen(id) and id) or nil
	end
	if pick then
		buttonIcon.Image = Config.Icons[pick]
		buttonIcon.ImageColor3 = if out then Color3.new(1, 1, 1) else Color3.fromRGB(120, 120, 125)
		buttonEdge.Color = if out then Config.List[out].line else Look.edge
	end
end

-- ---------- a new scarab ----------
local news, telling = {}, false
local function tell()
	if telling then
		return
	end
	telling = true
	while #news > 0 do
		while titleOpen() or finding(true) do
			task.wait(0.5)
		end
		local id = table.remove(news, 1)
		local def = Config.List[id]
		local layer = new("ScreenGui", { Name = "ScarabNews", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 45, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
		local holder = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, -0.4), Size = UDim2.fromOffset(620, 150) }, layer)
		new("UIScale", { Scale = math.clamp(workspace.CurrentCamera.ViewportSize.X / 1300, 0.5, 1.1) }, holder)
		Theme.fitPanel(Theme.panel(holder, {}), 0.5)
		new("ImageLabel", { BackgroundTransparency = 1, Image = ArtifactLook.Images.Glow, ImageColor3 = def.line, ImageTransparency = 0.2, AnchorPoint = MIDDLE, Position = UDim2.new(0, 84, 0.5, 0), Size = UDim2.fromOffset(230, 210), ZIndex = 2 }, holder)
		new("ImageLabel", { BackgroundTransparency = 1, Image = Config.Icons[id], AnchorPoint = MIDDLE, Position = UDim2.new(0, 88, 0.5, -4), Size = UDim2.fromOffset(150, 150), ScaleType = Enum.ScaleType.Fit, ZIndex = 3 }, holder)
		local function line(words, y, size, color)
			text(holder, { Text = words, TextSize = size, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, Position = UDim2.fromOffset(178, y), Size = UDim2.fromOffset(426, size + 6), ZIndex = 3 })
		end
		line(`{def.name} unlocked!`, if def.short then 30 else 24, if def.short then 25 else 36, def.line)
		line(def.says .. ".", 70, 20, C.white)
		line(if player:GetAttribute("Scarab") == id then "It walks with you now." elseif UserInputService.KeyboardEnabled then `Press {Config.MenuKey.Name} to call it.` else "Tap the scarab button to call it.", 100, 20, C.pale)
		sound(ArtifactLook.Sounds[if def.ride then "OneOfAKind" elseif id == "Legendary" then "Legendary" else "Rare"], 0.5)
		sound(Config.Sounds.Chirp, 0.5, if def.ride then 0.62 else 1)
		tween(holder, 0.5, { Position = UDim2.fromScale(0.5, 0.24) }, Enum.EasingStyle.Back)
		task.wait(5)
		tween(holder, 0.4, { Position = UDim2.fromScale(0.5, -0.4) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.wait(0.5)
		layer:Destroy()
	end
	telling = false
end
workspace:GetAttributeChangedSignal("ScarabPlayers"):Connect(function()
	if opened then
		show()
	end
end)
player.AttributeChanged:Connect(function(name)
	if name:sub(1, 6) ~= "Scarab" then
		return
	end
	showButton()
	if opened then
		show()
	end
end)
showButton()
events:WaitForChild("News").OnClientEvent:Connect(function(id)
	if Config.List[id] then
		table.insert(news, id)
		task.delay(0.4, tell)
	end
end)

-- ---------- the shrine ----------
task.spawn(function()
	local market = workspace:WaitForChild("Map"):WaitForChild("Market")
	local function watch(shrine)
		if shrine.Name == "ScarabShrine" then
			local stone = shrine:WaitForChild("Obelisk", 60)
			local prompt = stone and stone:WaitForChild("ShrinePrompt", 60)
			if prompt then
				prompt.Triggered:Connect(function()
					setOpen(true)
				end)
			end
		end
	end
	market.ChildAdded:Connect(watch)
	for _, child in market:GetChildren() do
		task.spawn(watch, child)
	end
end)

while true do
	local on = anyOpen() and not titleOpen() and not finding()
	if hud.Enabled ~= on then
		hud.Enabled = on
	end
	if on then
		keyHint.Visible = UserInputService.KeyboardEnabled and player:GetAttribute("ForceMobileHud") ~= true
		place()
	end
	if opened and titleOpen() then
		setOpen(false)
	end
	task.wait(0.15)
end
