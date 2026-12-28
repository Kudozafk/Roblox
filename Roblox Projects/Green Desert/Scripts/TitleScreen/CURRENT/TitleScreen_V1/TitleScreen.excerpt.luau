-- The title screen on join: the logo, Play and Settings over a camera flying around the desert. The game's controls
-- and the HUD wait until Play. The Menu's "Title Screen" brings it back.
local function buildTitle()
	local camera = workspace.CurrentCamera
	local titleGui = new("ScreenGui", { Name = "TitleScreen", DisplayOrder = 1, IgnoreGuiInset = true, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false }, playerGui)
	local backdrop = new("TextButton", { Name = "Backdrop", Text = "", AutoButtonColor = false, BackgroundColor3 = BLACK, BackgroundTransparency = 0.7, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, titleGui)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.5, 1), NumberSequenceKeypoint.new(1, 0.2) }) }, backdrop)
	local canvas = new("Frame", { Name = "Root", BackgroundTransparency = 1 }, titleGui)
	local canvasScale = new("UIScale", {}, canvas)
	-- (2026-12-09, owner screenshot: PLAY cut off on a phone) a short screen shrinks the whole title (logo and both
	-- buttons) until it fits above the hint line
	local function fit()
		local short = CANVAS_H ~= nil and CANVAS_H < PHONE_CANVAS_H
		local need = if short then 530 else 790
		local k = if CANVAS_H then math.clamp((CANVAS_H - 70) / need, 0.4, 1) else 1
		canvasScale.Scale = live.scale.Scale * k
		canvas.Size = UDim2.fromScale(live.root.Size.X.Scale / k, live.root.Size.Y.Scale / k)
	end
	live.scale:GetPropertyChangedSignal("Scale"):Connect(fit)
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()
	-- (2026-12-27, owner: "fix the main menu hud to match the hud of the game") the logo sign and both buttons wear the
	-- in-game HUD's look: the hotbar's deep green panels with glowing leaf edges and its vines (HotbarTheme), the
	-- restoration bar's sand, dunes and grass, and the HUD's own lettering. No studs.
	local Theme = require(game:GetService("ReplicatedStorage").Shared:WaitForChild("Kits"):WaitForChild("Items"):WaitForChild("HotbarTheme"))
	local LEAF, PALE, INK_GREEN = Theme.Colors.leaf, Theme.Colors.pale, Theme.Colors.ink
	local logo = new("Frame", { Name = "Logo", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 40), Size = UDim2.fromOffset(1100, 470) }, canvas)
	-- the hotbar's vine picture at both ends (the right one mirrored), hanging a little outside
	local function vines(parent, h, out)
		for side = 1, 2 do
			new("ImageLabel", {
				Name = "Vine" .. side, BackgroundTransparency = 1, Image = Theme.Images.Vine, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 4,
				Position = UDim2.new(side - 1, if side == 1 then out else -out, 0.5, 0), Size = UDim2.fromOffset(h / 2, h),
				ImageRectOffset = Vector2.new(if side == 1 then 0 else 256, 0), ImageRectSize = Vector2.new(if side == 1 then 256 else -256, 512),
			}, parent)
		end
	end
	-- the sign: the restoration bar's sand, with dunes along its foot and tufts of new grass
	local SAND, SAND_DARK = rgb(226, 190, 124), rgb(160, 118, 64)
	local banner = new("Frame", { Name = "Banner", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, -30, 0, 14), Size = UDim2.fromOffset(760, 116), Rotation = -3 }, logo)
	Theme.fitPanel(Theme.panel(banner, {}), 0.62)
	local sand = new("CanvasGroup", { Name = "Sand", BackgroundColor3 = SAND, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -28, 1, -28), ZIndex = 1 }, banner)
	round(sand, 14)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, rgb(214, 200, 180)) }, sand)
	for _, d in { { 40, 150, 26 }, { 190, 210, 36 }, { 380, 170, 24 }, { 560, 220, 38 }, { 720, 140, 26 } } do
		round(new("Frame", { BackgroundColor3 = SAND_DARK, BackgroundTransparency = 0.55, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, d[1], 1, 4), Size = UDim2.fromOffset(d[2], d[3] * 2) }, sand), d[3] * 2)
	end
	for index, spot in { { 26, 10 }, { 92, 12 }, { 676, 12 }, { 734, 10 } } do
		local tuft = new("Frame", { Name = "Tuft", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(spot[1], spot[2]), Size = UDim2.fromOffset(34, 34), ZIndex = 5 }, banner)
		for blade, angle in { -26, 0, 24 } do
			round(new("Frame", { BackgroundColor3 = if blade == 2 then rgb(134, 220, 74) else rgb(62, 140, 40), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, (blade - 2) * 6, 1, 0), Size = UDim2.fromOffset(7, if blade == 2 then 30 else 22), Rotation = angle, ZIndex = 5 }, tuft), 4)
		end
		if index % 2 == 0 then
			local flower = new("Frame", { BackgroundColor3 = if index == 2 then rgb(255, 214, 70) else rgb(240, 120, 170), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.05), Size = UDim2.fromOffset(14, 14), ZIndex = 6 }, tuft)
			round(flower, 7)
			edge(flower, rgb(120, 70, 30), 2)
		end
	end
	local bannerText = text(banner, "MAKE THE DESERT", 74, { Name = "Line1", TextWrapped = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -20, 0, 84), ZIndex = 3 })
	bannerText:FindFirstChildOfClass("UIStroke").Color = rgb(92, 54, 22)
	bannerText:FindFirstChildOfClass("UIStroke").Thickness = 6

	vines(banner, 196, 12)

	-- GREEN in one family: from the restoration bar's fresh green up to the leaf edge's yellow-green, water in the middle
	local word = new("Frame", { Name = "Word", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, -60, 0, 134), Size = UDim2.fromOffset(760, 250) }, logo)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, -4), SortOrder = Enum.SortOrder.LayoutOrder }, word)
	local LETTERS = {
		{ "G", 160, rgb(150, 238, 84), -6 },
		{ "R", 146, rgb(126, 224, 76), 4 },
		{ "E", 132, rgb(104, 208, 70), -3 },
		{ "E", 132, rgb(126, 224, 76), 5 },
		{ "N", 160, rgb(150, 238, 84), -4 },
	}
	for index, letter in LETTERS do
		local holder = new("Frame", { Name = "Letter" .. index, BackgroundTransparency = 1, Size = UDim2.fromOffset(letter[2], 250), LayoutOrder = index }, word)
		-- Text stops at size 100, so each letter is drawn at 100 and doubled by a UIScale.
		local bob = new("Frame", { Name = "Bob", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(letter[2] / 2, 125), Rotation = letter[4] }, holder)
		new("UIScale", { Scale = 2 }, bob)
		local under = text(bob, letter[1], 100, { Name = "Under", TextColor3 = INK_GREEN, TextWrapped = false, Position = UDim2.fromOffset(3, 7), Size = UDim2.fromScale(1, 1) })
		under:FindFirstChildOfClass("UIStroke").Color = INK_GREEN
		under:FindFirstChildOfClass("UIStroke").Thickness = 5
		local face = text(bob, letter[1], 100, { Name = "Face", TextColor3 = letter[3], TextWrapped = false, Size = UDim2.fromScale(1, 1) })
		face:FindFirstChildOfClass("UIStroke").Color = INK_GREEN
		face:FindFirstChildOfClass("UIStroke").Thickness = 5
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.45, WHITE), ColorSequenceKeypoint.new(1, rgb(120, 190, 120)) }) }, face)
		-- A gentle bounce, each letter a beat after the last.
		task.delay(index * 0.14, function()
			TweenService:Create(bob, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.new(0.5, 0, 0.5, -10) }):Play()
		end)
	end
	cactusIcon(logo, 210, { Name = "Cactus", AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0.5, 280, 0, 156), Rotation = 10 })
	local buttons = new("Frame", { Name = "Buttons", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 540), Size = UDim2.fromOffset(480, 230) }, canvas)
	new("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 24) }, buttons)
	-- a button cut from the hotbar: its panel, a glowing leaf rim that brightens under the pointer, white lettering
	local function leafButton(name, label, w, h, size, iconId, lit)
		local b = tapTarget(buttons, w, h)
		b.Name = name
		b.BackgroundTransparency = 1
		Theme.fitPanel(Theme.panel(b, { Name = "Panel" }), if h > 100 then 0.62 else 0.5)
		local shine = new("Frame", { Name = "Shine", BackgroundColor3 = if lit then rgb(74, 176, 52) else rgb(20, 78, 46), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -26, 1, -26), ZIndex = 1 }, b)
		round(shine, 14)
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(if lit then rgb(255, 255, 255) else rgb(235, 255, 235), if lit then rgb(120, 170, 120) else rgb(120, 150, 130)) }, shine)
		edge(shine, if lit then LEAF else Theme.Colors.edge, 3)
		if iconId then
			icon(b, iconId, h - 40, { Name = "Icon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 34, 0.5, 0), ZIndex = 3 })
		end
		local words = text(b, label, size, { Name = "Label", TextWrapped = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, if iconId then 26 else 0, 0.5, 0), Size = UDim2.new(1, -80, 0, size + 8), ZIndex = 3 })
		words:FindFirstChildOfClass("UIStroke").Color = INK_GREEN
		vines(b, h * 1.5, 8)
		pressable(b)
		return b
	end
	local play = leafButton("Play", "PLAY", 470, 116, 70, nil, true)
	local settings = leafButton("Settings", "SETTINGS", 470, 92, 44, ICONS.Settings, false)
	local hint = text(canvas, "Restore the desert, one drop at a time.", 30, { Name = "Hint", TextColor3 = MIST, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -30), Size = UDim2.fromOffset(1100, 40) })
	-- The all-time total, once the server has read it.
	local function showGlobal()
		local cells = tonumber(workspace:GetAttribute("GlobalRestored")) or 0
		hint.Text = if cells > 0 then `Players have restored {commas(cells)} cells of desert so far.` else "Restore the desert, one drop at a time."
	end
	workspace:GetAttributeChangedSignal("GlobalRestored"):Connect(showGlobal)
	showGlobal()
	-- Short screens (phones): PLAY and SETTINGS side by side under the logo, so both fit
	local buttonList = buttons:FindFirstChildOfClass("UIListLayout")
	local function layoutTitle()
		local short = CANVAS_H ~= nil and CANVAS_H < PHONE_CANVAS_H
		buttonList.FillDirection = if short then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
		buttonList.VerticalAlignment = if short then Enum.VerticalAlignment.Center else Enum.VerticalAlignment.Top
		buttons.Size = if short then UDim2.fromOffset(1000, 110) else UDim2.fromOffset(480, 230)
		buttons.Position = UDim2.new(0.5, 0, 0, if short then 420 else 540)
		logo.Position = UDim2.new(0.5, 0, 0, if short then 16 else 40)
		fit()
	end
	layoutTitle()
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutTitle)

	local controls = nil
	task.spawn(function()
		local ok, module = pcall(function()
			return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule"))
		end)
		if ok then
			controls = module:GetControls()
			if fx.titleOpen then
				controls:Disable()
			end
		end
	end)
	local hidden = {}
	local function hide(g)
		if g:IsA("ScreenGui") and g ~= titleGui and g ~= gui and g.Name ~= "FxLayer" and not fx.cover[g.Name] and g.Enabled then
			g.Enabled = false
			hidden[g] = true
		end
	end
	playerGui.ChildAdded:Connect(function(g)
		if fx.titleOpen then
			task.defer(hide, g)
		end
	end)
	local started = os.clock()
	local function fly()
		camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Scriptable
		local a = (os.clock() - started) * 0.045
		local position = Vector3.new(math.cos(a) * 430, 150, math.sin(a) * 430 - 30)
		local target = Vector3.new(math.cos(a + 0.9) * 230, 10, math.sin(a + 0.9) * 230 - 30)
		camera.CFrame = CFrame.lookAt(position, target)
	end

	function fx.showTitle()
		if fx.titleOpen then
			return
		end
		fx.titleOpen = true
		-- (2026-12-06, owner: "no refill / storm cloud on the main menu") other scripts read OnTitle (RefillIndicator,
		-- ThunderCloud); every proximity prompt (Refill, Ride, Talk) is off while the title shows
		player:SetAttribute("OnTitle", true)
		game:GetService("ProximityPromptService").Enabled = false
		if openWrap then
			closePanel(openWrap)
		end
		root.Visible = false
		for _, g in playerGui:GetChildren() do
			hide(g)
		end
		if controls then
			controls:Disable()
		end
		titleGui.Enabled = true
		started = os.clock()
		Services.RunService:BindToRenderStep("TitleFlyover", Enum.RenderPriority.Camera.Value + 2, fly)
		fx.pop(logo, 0.7)
	end

	local function startPlaying()
		if not fx.titleOpen then
			return
		end
		fx.titleOpen = false
		player:SetAttribute("OnTitle", false)
		game:GetService("ProximityPromptService").Enabled = true
		Services.RunService:UnbindFromRenderStep("TitleFlyover")
		if openWrap then
			closePanel(openWrap)
		end
		workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
		if controls then
			controls:Enable()
		end
		for g in hidden do
			g.Enabled = true
		end
		table.clear(hidden)
		titleGui.Enabled = false
		root.Visible = true
		fx.sound("QuestClaim")
	end
	play.MouseButton1Click:Connect(startPlaying)
	settings.MouseButton1Click:Connect(function()
		fx.open(fx.wraps.Settings)
	end)

	-- Pre-lobby: a party's desert (made by the lobby) skips the title screen and shows "Landing..." until the player's
	-- save has loaded; the lobby link carries notices, the leader leaving, and the trip back ("Back to the lobby...").
	local LoadingScreen = require(game:GetService("ReplicatedStorage").Shared.UI.LoadingScreen)
	local TeleportService = game:GetService("TeleportService")
	local lobbyRemote = nil
	function fx.toLobby()
		if lobbyRemote then
			lobbyRemote:FireServer("lobby")
		end
	end
	task.spawn(function()
		local lobbyEvents = game:GetService("ReplicatedStorage"):WaitForChild("LobbyEvents", 30)
		lobbyRemote = lobbyEvents and lobbyEvents:WaitForChild("Lobby", 30)
		if not lobbyRemote then
			return
		end
		lobbyRemote.OnClientEvent:Connect(function(kind, data)
			if kind == "notice" then
				fx.notify(ICONS.Info, data, 4)
			elseif kind == "leaderLeft" then
				fx.notify(ICONS.Warning, `The leader left. Back to the lobby in {data} s.`, data)
			elseif kind == "leaving" then
				local trip = LoadingScreen.trip(data)
				pcall(function()
					TeleportService:SetTeleportGui(trip.gui)
				end)
			end
		end)
	end)
	local function landing()
		local screen = LoadingScreen.bar({ status = "Landing..." })
		task.spawn(function()
			local started = os.clock()
			while os.clock() - started < 15 do
				local loaded = player:GetAttribute("DataLoaded") == true
				local p = math.clamp((os.clock() - started) / 3, 0, if loaded then 1 else 0.9)
				screen.setProgress(p)
				if loaded and p >= 1 then
					break
				end
				task.wait(0.1)
			end
			screen.setProgress(1)
			screen.setStatus("Welcome to the desert!")
			task.wait(0.6)
			screen.finish()
		end)
	end
	if workspace:GetAttribute("PartyServer") == true then
		landing()
	else
		fx.showTitle()
	end
end
