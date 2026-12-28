-- LoadingScreen: the pre-lobby's full-screen loaders, in the game's look (a desert at dusk: indigo sky to a gold
-- horizon, twinkling stars, a low sun, dunes along the bottom; the "MAKE THE DESERT / GREEN" logo; Fredoka with black
-- outlines). Used by LobbyUI (joining the lobby, "Off to the desert...") and GameUI (landing in a party's desert,
-- "Back to the lobby...").
--   LoadingScreen.bar(opts)  logo, a water bar with a drop riding its end, status and percent, a tip, an optional Skip
--   LoadingScreen.trip(text) a drop circling the sun with one line of text (for teleports)
-- Both return a handle: setProgress(0-1), setStatus(text), setTip(text), onSkip(fn), finish() (fades out), gui.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local rgb = Color3.fromRGB
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")
local WHITE, BLACK = rgb(255, 255, 255), rgb(0, 0, 0)
local DROP = "rbxassetid://99524376445850"
local DROP_WATER = "rbxassetid://86584289910243"
local TIPS = {
	"Pour water on bare sand to bring it back to life: every cell pays a coin.",
	"Claim area rewards in your Restorer's Journal for more water capacity.",
	"Hidden springs refill your tools. Look for them near each area's centre.",
	"The Desert Villager in the market sells better water tools and upgrades.",
	"Each save slot is its own desert. Your party plays the leader's slot.",
	"Hold the button to keep pouring: bigger tools restore wider patches.",
}

local LoadingScreen = {}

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

local function label(parent, text, size, props)
	local l = new("TextLabel", {
		BackgroundTransparency = 1, FontFace = FONT, Text = text, TextSize = size, TextColor3 = WHITE,
		Size = UDim2.new(1, 0, 0, size + 8),
	}, parent)
	for key, value in props or {} do
		l[key] = value
	end
	new("UIStroke", { Color = BLACK, Thickness = if size >= 40 then 4 elseif size >= 24 then 3 else 2 }, l)
	return l
end

-- The backdrop: sky, stars, sun and dunes, on a ScreenGui above everything. Content is laid out on a 1920x1080 frame
-- scaled to fit the screen.
local function backdrop(name)
	local gui = new("ScreenGui", {
		Name = name, DisplayOrder = 100, IgnoreGuiInset = true, ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ScreenInsets = Enum.ScreenInsets.None,
	}, nil)
	local root = new("CanvasGroup", { Name = "Root", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, gui)
	-- the sky is its own frame: a gradient on the CanvasGroup would tint everything in it
	local sky = new("Frame", { Name = "Sky", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, root)
	new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, rgb(26, 22, 64)),
			ColorSequenceKeypoint.new(0.45, rgb(84, 48, 112)),
			ColorSequenceKeypoint.new(0.72, rgb(214, 104, 84)),
			ColorSequenceKeypoint.new(1, rgb(255, 196, 104)),
		}),
	}, sky)
	local stars = {}
	local rng = Random.new(11)
	for _ = 1, 46 do
		local size = rng:NextInteger(2, 4)
		local star = new("Frame", {
			BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(rng:NextNumber(0.02, 0.98), rng:NextNumber(0.02, 0.5)),
			Size = UDim2.fromOffset(size, size), BackgroundTransparency = rng:NextNumber(0, 0.5),
		}, root)
		round(star, 2)
		table.insert(stars, { frame = star, phase = rng:NextNumber(0, 6.28), speed = rng:NextNumber(1, 2.5) })
	end
	local sun = new("Frame", {
		Name = "Sun", BackgroundColor3 = rgb(255, 214, 120), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.78, 0.8), Size = UDim2.fromScale(0.16, 0.16),
	}, root)
	new("UIAspectRatioConstraint", {}, sun)
	round(sun, 999)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(255, 240, 170), rgb(255, 150, 70)) }, sun)
	-- three rows of dunes, far to near
	local DUNES = {
		{ rgb(196, 120, 82), 0.86, { { 0.1, 0.5 }, { 0.45, 0.6 }, { 0.85, 0.55 } } },
		{ rgb(150, 82, 64), 0.92, { { 0.25, 0.7 }, { 0.7, 0.75 } } },
		{ rgb(96, 50, 48), 0.98, { { 0.05, 0.6 }, { 0.5, 0.9 }, { 0.98, 0.55 } } },
	}
	for _, row in DUNES do
		for _, d in row[3] do
			local dune = new("Frame", {
				BackgroundColor3 = row[1], BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(d[1], row[2] - 0.06), Size = UDim2.fromScale(d[2], 0.5),
			}, root)
			round(dune, 999)
		end
		new("Frame", { BackgroundColor3 = row[1], BorderSizePixel = 0, Position = UDim2.fromScale(0, row[2]), Size = UDim2.fromScale(1, 0.2) }, root)
	end
	local content = new("Frame", { Name = "Content", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1920, 1080) }, root)
	local scale = new("UIScale", {}, content)
	local alive = true
	task.spawn(function()
		while alive do
			local now = os.clock()
			local camera = workspace.CurrentCamera
			local viewport = camera and camera.ViewportSize or Vector2.new(1920, 1080)
			scale.Scale = math.max(math.min(viewport.X / 1920, viewport.Y / 1080), 0.3)
			for _, s in stars do
				s.frame.BackgroundTransparency = 0.35 + 0.35 * math.sin(now * s.speed + s.phase)
			end
			RunService.RenderStepped:Wait()
		end
	end)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local handle = { gui = gui, root = root, content = content }
	function handle.finish()
		if not alive then
			return
		end
		local fade = TweenService:Create(root, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { GroupTransparency = 1 })
		fade.Completed:Connect(function()
			alive = false
			gui:Destroy()
		end)
		fade:Play()
	end
	function handle.alive()
		return alive
	end
	return handle
end

-- The logo, as on the title screen: a tilted sand banner and a bouncing multicolour GREEN.
local function logo(parent)
	local holder = new("Frame", { Name = "Logo", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 170), Size = UDim2.fromOffset(760, 300) }, parent)
	local banner = new("Frame", { BackgroundColor3 = rgb(250, 204, 100), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(520, 84), Rotation = -4 }, holder)
	round(banner, 16)
	new("UIStroke", { Color = rgb(110, 62, 18), Thickness = 6 }, banner)
	local text = label(banner, "MAKE THE DESERT", 54, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -16, 0, 62) })
	text:FindFirstChildOfClass("UIStroke").Color = rgb(110, 62, 18)
	local word = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 92), Size = UDim2.fromOffset(600, 190) }, holder)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, word)
	local LETTERS = { { "G", rgb(52, 210, 70), -7 }, { "R", rgb(150, 226, 40), 5 }, { "E", rgb(255, 204, 30), -4 }, { "E", rgb(40, 190, 240), 6 }, { "N", rgb(30, 168, 96), -5 } }
	for index, letter in LETTERS do
		local box = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(112, 190), LayoutOrder = index }, word)
		local bob = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(60, 95), Rotation = letter[3] }, box)
		new("UIScale", { Scale = 1.8 }, bob)
		local under = label(bob, letter[1], 100, { TextColor3 = rgb(16, 52, 24), Position = UDim2.fromOffset(3, 6), Size = UDim2.fromScale(1, 1) })
		under:FindFirstChildOfClass("UIStroke").Color = rgb(16, 52, 24)
		under:FindFirstChildOfClass("UIStroke").Thickness = 5
		local face = label(bob, letter[1], 100, { TextColor3 = letter[2], Size = UDim2.fromScale(1, 1) })
		face:FindFirstChildOfClass("UIStroke").Color = rgb(16, 52, 24)
		face:FindFirstChildOfClass("UIStroke").Thickness = 5
		task.delay(index * 0.14, function()
			if bob.Parent then
				TweenService:Create(bob, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.new(0.5, 0, 0.5, -8) }):Play()
			end
		end)
	end
	return holder
end

function LoadingScreen.bar(opts)
	opts = opts or {}
	local h = backdrop("LoadingScreen")
	logo(h.content)
	local W = 640
	local panel = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 560), Size = UDim2.fromOffset(W, 220) }, h.content)
	local track = new("Frame", { BackgroundColor3 = rgb(120, 70, 40), BorderSizePixel = 0, Position = UDim2.fromOffset(0, 30), Size = UDim2.fromOffset(W, 30) }, panel)
	round(track, 15)
	new("UIStroke", { Color = BLACK, Thickness = 4 }, track)
	local fill = new("Frame", { BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1) }, track)
	round(fill, 15)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(130, 220, 255), rgb(30, 130, 230)) }, fill)
	local shine = new("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 0.6, BorderSizePixel = 0, Position = UDim2.new(0, 8, 0, 5), Size = UDim2.new(1, -16, 0, 5) }, fill)
	round(shine, 3)
	local rider = new("ImageLabel", { BackgroundTransparency = 1, Image = DROP, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0, 0, 0, 34), Size = UDim2.fromOffset(42, 54), ZIndex = 3 }, panel)
	new("ImageLabel", { BackgroundTransparency = 1, Image = DROP_WATER, Size = UDim2.fromScale(1, 1), ZIndex = 2 }, rider)
	local status = label(panel, opts.status or "Loading...", 26, { TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(4, 70), Size = UDim2.fromOffset(W * 0.7, 34) })
	local percent = label(panel, "0%", 40, { TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = rgb(255, 214, 70), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 64), Size = UDim2.fromOffset(160, 46) })
	local tipRow = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 122), Size = UDim2.fromOffset(W, 30) }, panel)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, tipRow)
	local tag = new("TextLabel", { BackgroundColor3 = rgb(255, 196, 40), FontFace = FONT, Text = "TIP", TextSize = 18, TextColor3 = rgb(90, 50, 10), Size = UDim2.fromOffset(48, 26), LayoutOrder = 1 }, tipRow)
	round(tag, 6)
	local tip = label(tipRow, opts.tip or TIPS[math.random(#TIPS)], 20, { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 28), LayoutOrder = 2 })
	local skip = nil
	if opts.skip then
		skip = new("TextButton", { BackgroundColor3 = rgb(40, 34, 60), AutoButtonColor = true, FontFace = FONT, Text = "Skip", TextSize = 24, TextColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 168), Size = UDim2.fromOffset(120, 44) }, panel)
		round(skip, 10)
		new("UIStroke", { Color = BLACK, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, skip)
	end
	local shown, target = 0, 0
	task.spawn(function()
		while h.alive() do
			local dt = RunService.RenderStepped:Wait()
			shown += (target - shown) * math.min(1, dt * 5)
			fill.Size = UDim2.fromScale(math.max(shown, 0.04), 1)
			rider.Position = UDim2.new(0, math.max(shown, 0.04) * W, 0, 34 + math.sin(os.clock() * 4) * 3)
			rider.Rotation = math.sin(os.clock() * 3) * 8
			percent.Text = math.floor(shown * 100 + 0.5) .. "%"
		end
	end)
	task.spawn(function()
		while h.alive() and not opts.tip do
			task.wait(4)
			tip.Text = TIPS[math.random(#TIPS)]
		end
	end)
	function h.setProgress(p)
		target = math.clamp(p, 0, 1)
	end
	function h.setStatus(text)
		status.Text = text
	end
	function h.setTip(text)
		tip.Text = text
	end
	function h.onSkip(fn)
		if skip then
			skip.MouseButton1Click:Connect(fn)
		end
	end
	function h.shown()
		return shown
	end
	return h
end

function LoadingScreen.trip(text)
	local h = backdrop("TripScreen")
	local centre = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -60), Size = UDim2.fromOffset(200, 200) }, h.content)
	local sun = new("Frame", { BackgroundColor3 = rgb(255, 214, 120), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(96, 96) }, centre)
	round(sun, 999)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(255, 240, 170), rgb(255, 150, 70)) }, sun)
	local ring = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(170, 170) }, centre)
	round(ring, 999)
	new("UIStroke", { Color = rgb(130, 220, 255), Thickness = 3, Transparency = 0.3 }, ring)
	local orbit = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(170, 170) }, centre)
	local drop = new("ImageLabel", { BackgroundTransparency = 1, Image = DROP, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(34, 44) }, orbit)
	new("ImageLabel", { BackgroundTransparency = 1, Image = DROP_WATER, Size = UDim2.fromScale(1, 1) }, drop)
	local line = label(h.content, text or "Off to the desert...", 44, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 70), Size = UDim2.fromOffset(900, 52) })
	task.spawn(function()
		while h.alive() do
			RunService.RenderStepped:Wait()
			orbit.Rotation = (os.clock() * 120) % 360
			drop.Rotation = -orbit.Rotation
		end
	end)
	function h.setStatus(t)
		line.Text = t
	end
	function h.setProgress() end
	function h.setTip() end
	function h.onSkip() end
	return h
end

LoadingScreen.TIPS = TIPS
return LoadingScreen
