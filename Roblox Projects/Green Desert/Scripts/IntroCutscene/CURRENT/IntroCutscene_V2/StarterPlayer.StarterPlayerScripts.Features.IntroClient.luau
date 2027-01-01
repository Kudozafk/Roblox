-- IntroClient: plays the first-time story cutscene on this screen (2026-12-29, owner's "Intro cutscene" brief).
-- The server (ServerScriptService.Intro.IntroServer) decides if and when; this script asks once ("ready") when the player
-- has left the title or landing screen (GameUI sets the attribute EnteredWorld) and the server marked the intro as due
-- (IntroDue). From Config.SkipAt seconds on, a Skip button ends it (2027-01-01 owner; Shared.Intro.SkipButton); no other button or
-- key does, and Reset Character is off while it plays. Chat stays usable.
-- However it ends (finished, an error, the server's stop) everything is put back: camera, controls, HUD, sound, light.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local ContentProvider = game:GetService("ContentProvider")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Intro = ReplicatedStorage.Shared:WaitForChild("Intro")
local Config = require(Intro:WaitForChild("IntroConfig"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remote = ReplicatedStorage:WaitForChild("IntroEvents"):WaitForChild("Intro")
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")

-- ---------- the screen: black cover, bars, words ----------
local function new(class, props, parent)
	local thing = Instance.new(class)
	for key, value in props do
		thing[key] = value
	end
	thing.Parent = parent
	return thing
end
local gui = new("ScreenGui", { Name = "IntroScreen", DisplayOrder = 5000, ScreenInsets = Enum.ScreenInsets.None, ClipToDeviceSafeArea = false, ResetOnSpawn = false, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
local shut = new("Frame", { Name = "Shut", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Active = true }, gui) -- takes every tap and click
local black = Color3.new(0, 0, 0)
local top = new("Frame", { Name = "Top", Size = UDim2.fromScale(1, 0.11), BackgroundColor3 = black, BorderSizePixel = 0, ZIndex = 2 }, gui)
local bottom = new("Frame", { Name = "Bottom", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.13), BackgroundColor3 = black, BorderSizePixel = 0, ZIndex = 2 }, gui)
local function words(name, position, size, max, color)
	local label = new("TextLabel", { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = size, BackgroundTransparency = 1, FontFace = FONT, TextColor3 = color, TextScaled = true, TextTransparency = 1, Text = "", ZIndex = 5 }, gui)
	new("UITextSizeConstraint", { MaxTextSize = max, MinTextSize = 10 }, label)
	new("UIStroke", { Color = black, Thickness = 1.5, Transparency = 1 }, label)
	return label
end
local line = words("Line", UDim2.new(0.5, 0, 0.932, 0), UDim2.fromScale(0.8, 0.066), 34, Color3.fromRGB(255, 244, 220))
local title = words("Title", UDim2.fromScale(0.5, 0.32), UDim2.fromScale(0.84, 0.17), 96, Color3.new(1, 1, 1))
title.UIStroke.Color, title.UIStroke.Thickness = Color3.fromRGB(92, 48, 8), 3
new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 250, 214)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 214, 94)), ColorSequenceKeypoint.new(1, Color3.fromRGB(236, 150, 34)) }) }, title)
local cover = new("Frame", { Name = "Cover", Size = UDim2.fromScale(1, 1), BackgroundColor3 = black, BorderSizePixel = 0, ZIndex = 4 }, gui)
local skip = require(Intro:WaitForChild("SkipButton")).new(gui, Config.SkipAt)

local function show(label, alpha)
	label.TextTransparency = 1 - alpha
	label.UIStroke.Transparency = 1 - 0.8 * alpha
end
-- 0..1..0: in over `a` seconds, out over `b`
local function window(t, from, to, a, b)
	return math.clamp(math.min((t - from) / a, (to - t) / b), 0, 1)
end
local function drawScreen(t)
	local dark = math.max(1 - t / 1.6, 0)
	if t >= Config.Cut then
		dark = if t < Config.Back then 1 else math.max(1 - (t - Config.Back) / 2.2, 0)
	end
	dark = math.max(dark, math.clamp((t - (Config.Duration - 1.6)) / 1.4, 0, 1))
	cover.BackgroundTransparency = 1 - dark
	local text, alpha = "", 0
	if Config.Subtitles then
		for _, entry in Config.Lines do
			if t >= entry[1] and t <= entry[2] then
				text, alpha = entry[3], window(t, entry[1], entry[2], 0.5, 0.5)
			end
		end
	end
	line.Text = text
	show(line, alpha)
	title.Text = Config.Title
	local shown = window(t, Config.TitleAt, Config.TitleEnd, 0.9, 0.9)
	show(title, shown)
	title.Size = UDim2.fromScale(0.84 + 0.03 * math.clamp((t - Config.TitleAt) / 5, 0, 1), 0.17)
end

-- ---------- the lock: every entry in `undo` puts one thing back ----------
local function lock(undo)
	local function restore(fn)
		table.insert(undo, fn)
	end
	-- HUD: every other ScreenGui off; what a script asks for meanwhile is remembered and given back
	local wanted, links = {}, {}
	local function hide(g)
		if not g:IsA("LayerCollector") or g == gui or wanted[g] ~= nil then
			return
		end
		wanted[g] = g.Enabled
		g.Enabled = false
		table.insert(links, g:GetPropertyChangedSignal("Enabled"):Connect(function()
			if g.Enabled then
				wanted[g] = true
				g.Enabled = false
			end
		end))
	end
	for _, g in playerGui:GetChildren() do
		hide(g)
	end
	table.insert(links, playerGui.ChildAdded:Connect(hide))
	restore(function()
		for _, link in links do
			link:Disconnect()
		end
		for g, on in wanted do
			if on and g.Parent then
				g.Enabled = true
			end
		end
	end)
	-- Roblox's own screens: all but the chat
	for _, kind in { Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.EmotesMenu, Enum.CoreGuiType.SelfView, Enum.CoreGuiType.Captures } do
		local ok, on = pcall(StarterGui.GetCoreGuiEnabled, StarterGui, kind)
		if ok and on then
			StarterGui:SetCoreGuiEnabled(kind, false)
			restore(function()
				StarterGui:SetCoreGuiEnabled(kind, true)
			end)
		end
	end
	-- Reset Character would end nothing, but it would respawn the player under the film
	if pcall(StarterGui.SetCore, StarterGui, "ResetButtonCallback", false) then
		restore(function()
			StarterGui:SetCore("ResetButtonCallback", true)
		end)
	end
	local prompts = ProximityPromptService.Enabled
	ProximityPromptService.Enabled = false
	restore(function()
		ProximityPromptService.Enabled = prompts or player:GetAttribute("OnTitle") ~= true
	end)
	local touch = GuiService.TouchControlsEnabled
	GuiService.TouchControlsEnabled = false
	restore(function()
		GuiService.TouchControlsEnabled = touch
	end)
	GuiService.SelectedObject = nil
	local mouse = UserInputService.MouseIconEnabled
	UserInputService.MouseIconEnabled = false
	restore(function()
		UserInputService.MouseIconEnabled = mouse
	end)
	-- controls: keys, sticks, pads and touches stop here. "/" goes on to the chat; Roblox's menu keys never come this way.
	local ok, controls = pcall(function()
		return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls()
	end)
	if ok and controls then
		controls:Disable()
		restore(function()
			controls:Enable()
		end)
	end
	local inputs = { Enum.UserInputType.MouseButton1, Enum.UserInputType.MouseButton2, Enum.UserInputType.MouseButton3, Enum.UserInputType.MouseWheel, Enum.UserInputType.Touch }
	for _, key in Enum.KeyCode:GetEnumItems() do
		if key ~= Enum.KeyCode.Unknown and key ~= Enum.KeyCode.Slash then
			table.insert(inputs, key)
		end
	end
	ContextActionService:BindActionAtPriority("IntroLock", function(_, state, input)
		skip.key(state, input)
		return Enum.ContextActionResult.Sink
	end, false, 100000, table.unpack(inputs))
	restore(function()
		ContextActionService:UnbindAction("IntroLock")
	end)
	-- the game's own music and world sounds are held down; the intro has its own
	for _, group in SoundService:GetDescendants() do
		if group:IsA("SoundGroup") then
			local volume = group.Volume
			TweenService:Create(group, TweenInfo.new(0.6), { Volume = 0 }):Play()
			restore(function()
				TweenService:Create(group, TweenInfo.new(1.5), { Volume = volume }):Play()
			end)
		end
	end
	-- camera and light (WorldClient stands still while InIntro is set and paints its own light again after)
	local camera = workspace.CurrentCamera
	local fov, clock = camera.FieldOfView, Lighting.ClockTime
	restore(function()
		camera.FieldOfView = fov
		camera.CameraType = Enum.CameraType.Custom
		Lighting.ClockTime = clock
	end)
end

-- ---------- playing ----------
local playing = false
local stopped = false

local function sound(def, attribute, default)
	local s = Instance.new("Sound")
	s.Name = "Intro"
	s.SoundId = def.id
	s.Volume = def.volume * math.clamp(tonumber(player:GetAttribute(attribute)) or default, 0, 1)
	s.Parent = SoundService
	return s
end

-- the set the server handed over (a ScreenGui, so only this player receives it), once all of it is here
local function package(name, count)
	local holder = playerGui:WaitForChild(name, 30)
	local kit = holder and holder:WaitForChild("Kit", 30)
	local waited = 0
	while kit and #kit:GetDescendants() < count and waited < 30 do
		waited += task.wait(0.1)
	end
	if not kit or #kit:GetDescendants() < count then
		error("the set did not arrive")
	end
	return kit
end

local function play(name, count)
	if playing then
		return
	end
	playing, stopped = true, false
	skip.reset()
	local undo, scene, sounds = {}, nil, {}
	cover.BackgroundTransparency = 0
	line.Text, title.Text = "", ""
	gui.Enabled = true
	local ok, why = xpcall(function()
		lock(undo)
		local kit = package(name, count)
		local light = player:GetAttribute("ReducedEffects") == true or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
		scene = require(Intro:WaitForChild("IntroScene")).new(kit, light)
		sounds = { sound(Config.Music, "MusicVolume", 0.6), sound(Config.Sounds, "SfxVolume", 1), sound(Config.Voice, "SfxVolume", 1) }
		scene:update(0, 1 / 60)
		-- the pictures and sounds it needs, at most 8 seconds (it plays without what did not load)
		local ready = false
		task.spawn(function()
			pcall(ContentProvider.PreloadAsync, ContentProvider, { sounds[1], sounds[2], sounds[3], scene.cast })
			ready = true
		end)
		local waited = 0
		while not ready and waited < 8 do
			waited += task.wait()
		end
		for _, s in sounds do
			s:Play()
		end
		local started, last = os.clock(), os.clock()
		local thread, problem = coroutine.running(), nil
		local over = false
		RunService:BindToRenderStep("IntroScene", Enum.RenderPriority.Last.Value, function()
			if over then
				return
			end
			local now = os.clock()
			local t = now - started
			local good, err = pcall(function()
				if not stopped and t < Config.Duration then
					scene:update(t, math.min(now - last, 0.1))
					drawScreen(t)
					skip.update(t)
					for _, s in sounds do -- a hitch or a slow load: the sound catches up with the picture
						if s.IsLoaded and s.TimeLength > 0 and t < s.TimeLength - 0.5 then
							if not s.IsPlaying then
								s:Play()
							end
							if math.abs(s.TimePosition - t) > 0.25 then
								s.TimePosition = t
							end
						end
					end
				end
			end)
			last = now
			if not good or stopped or skip.asked or t >= Config.Duration then
				over = true
				problem = if not good then err else nil
				task.spawn(thread)
			end
		end)
		coroutine.yield()
		if problem then
			error(problem, 0)
		end
	end, function(message)
		return debug.traceback(tostring(message), 2)
	end)
	-- the way out is the same for a good end, an error and a stop
	RunService:UnbindFromRenderStep("IntroScene")
	local skipped = skip.asked
	skip.reset()
	cover.BackgroundTransparency = 0
	show(line, 0)
	show(title, 0)
	for _, s in sounds do
		s:Destroy()
	end
	if scene then
		local gone, err = pcall(scene.destroy, scene)
		if not gone then
			warn("[Intro] clean-up: " .. tostring(err))
		end
	end
	local left = workspace:FindFirstChild("IntroStage")
	if left then
		left:Destroy()
	end
	for i = #undo, 1, -1 do
		local fine, err = pcall(undo[i])
		if not fine then
			warn("[Intro] putting back: " .. tostring(err))
		end
	end
	if not ok then
		warn("[Intro] ended early: " .. tostring(why))
	end
	if not stopped then
		remote:FireServer(if not ok then "failed" elseif skipped then "skipped" else "finished")
	end
	TweenService:Create(cover, TweenInfo.new(1), { BackgroundTransparency = 1 }):Play()
	top.Visible, bottom.Visible = false, false
	task.wait(1)
	gui.Enabled = false
	top.Visible, bottom.Visible = true, true
	playing = false
end

remote.OnClientEvent:Connect(function(kind, name, count)
	if kind == "play" then
		play(name, count)
	elseif kind == "stop" then
		stopped = true
		if not playing then
			gui.Enabled = false
		end
	end
end)

-- ---------- the first time ----------
local asked = false
local function ask()
	if asked or playing or player:GetAttribute("EnteredWorld") ~= true or player:GetAttribute("IntroDue") ~= true then
		return
	end
	asked = true
	-- black at once, so the desert does not flash by before the story
	cover.BackgroundTransparency = 0
	gui.Enabled = true
	remote:FireServer("ready")
	task.delay(12, function() -- the server said nothing: give the screen back
		if not playing then
			gui.Enabled = false
			asked = false
		end
	end)
end
player:GetAttributeChangedSignal("EnteredWorld"):Connect(ask)
player:GetAttributeChangedSignal("IntroDue"):Connect(function()
	if player:GetAttribute("IntroDue") ~= true then
		asked = false
	end
	ask()
end)
ask()
