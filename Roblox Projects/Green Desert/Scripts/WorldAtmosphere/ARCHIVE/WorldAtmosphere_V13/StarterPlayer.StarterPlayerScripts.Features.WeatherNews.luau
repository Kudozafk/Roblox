-- WeatherNews (2027-01-01, owner: "a sandstorm in the first 5 minutes ... show off what could happen in the game"):
--   1. tells the server once that this player is really playing: past the title, and not in the story (remote GameEvents.Playing;
--      World.Atmosphere starts the first storm's clock with it, Water.Tools the heatwave's drain);
--   2. says what is coming while the Workspace attribute WeatherSoon is set (WorldConfig.Weather.Warn seconds), with a count;
--   3. before a sandstorm, a wall of sand rolls in from upwind and reaches the player as the storm begins.
-- The notice at the start itself (coins x2 and so on) comes from Water.Areas. Nothing here takes a click.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local WorldConfig = require(ReplicatedStorage.Shared.World.WorldConfig)
local Look = require(ReplicatedStorage.Shared:WaitForChild("UILook"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local WARN = WorldConfig.Weather.Warn
local rgb = Color3.fromRGB

local function playing()
	return player:GetAttribute("EnteredWorld") == true and player:GetAttribute("OnTitle") ~= true and player:GetAttribute("InIntro") ~= true and player:GetAttribute("IntroDue") ~= true
end
task.spawn(function()
	local remote = ReplicatedStorage:WaitForChild("GameEvents"):WaitForChild("Playing")
	local steady = 0
	while steady < 3 do -- the story may start a moment after the title
		task.wait(1)
		steady = if playing() then steady + 1 else 0
	end
	remote:FireServer()
end)

local function new(class, props, parent)
	local inst = Instance.new(class)
	for key, value in props do
		inst[key] = value
	end
	inst.Parent = parent
	return inst
end

-- ---------- the banner ----------
local NEWS = {
	Sandstorm = { title = "A sandstorm is coming!", text = "Coins x2 while it blows, but you walk slower.", color = rgb(255, 190, 92) },
	Heatwave = { title = "A heatwave is coming!", text = "Your tools will lose water. Stay near a refill.", color = rgb(255, 128, 64) },
}
local W, H = 470, 92
local gui = new("ScreenGui", { Name = "WeatherNews", ResetOnSpawn = false, DisplayOrder = 3, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
local card = new("Frame", { Name = "Card", AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Look.panel, BorderSizePixel = 0, Size = UDim2.fromOffset(W, H), Position = UDim2.new(0.5, 0, 0, -H - 20) }, gui)
new("UICorner", { CornerRadius = UDim.new(0, 14) }, card)
new("UIStroke", { Color = Look.edge, Thickness = 3 }, card)
local fit = new("UIScale", {}, card)
local function words(text, size, color, y, h)
	local label = new("TextLabel", { BackgroundTransparency = 1, FontFace = Look.font, Text = text, TextColor3 = color, TextSize = size, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(92, y), Size = UDim2.fromOffset(W - 104, h) }, card)
	new("UIStroke", { Color = Look.stroke, Thickness = 2 }, label)
	return label
end
local title = words("", 28, Look.text, 10, 32)
local text = words("", 19, Look.muted, 44, 24)
-- the count: a round seal on the left
local seal = new("Frame", { BackgroundColor3 = Look.track, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(48, 42), Size = UDim2.fromOffset(60, 60) }, card)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, seal)
local sealEdge = new("UIStroke", { Thickness = 4 }, seal)
local count = new("TextLabel", { BackgroundTransparency = 1, FontFace = Look.font, TextColor3 = Look.text, TextSize = 32, Size = UDim2.fromScale(1, 1), Text = "" }, seal)
new("UIStroke", { Color = Look.stroke, Thickness = 2 }, count)
local pop = new("UIScale", {}, seal)
local track = new("Frame", { BackgroundColor3 = Look.track, BorderSizePixel = 0, Position = UDim2.new(0, 14, 1, -14), Size = UDim2.new(1, -28, 0, 6) }, card)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, track)
local bar = new("Frame", { BorderSizePixel = 0, Size = UDim2.fromScale(0, 1) }, track)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)

local run = 0
local function busy() -- an artifact scene or the story has the screen
	local plate = playerGui:FindFirstChild("ArtifactCard")
	return playerGui:GetAttribute("ArtifactReveal") == true or (plate ~= nil and plate:IsA("ScreenGui") and plate.Enabled) or not playing()
end
local function hide()
	local mine = run
	TweenService:Create(card, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(0.5, 0, 0, -H - 20) }):Play()
	task.delay(0.4, function()
		if run == mine then
			gui.Enabled = false
		end
	end)
end

-- ---------- the wall of sand ----------
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local FAR, LONG = 620, 900
local function wall()
	local wind = WorldConfig.Storm.wind
	local way = Vector3.new(wind.X, 0, wind.Z).Unit
	local camera = workspace.CurrentCamera
	local base = camera.CFrame.Position
	local thin = if player:GetAttribute("ReducedEffects") == true then 0.5 else 1
	local day = math.clamp(1 - math.max(0, math.abs(Lighting.ClockTime - 12) - 5.5) / 1.5, 0, 1)
	local shade = 0.24 + 0.76 * day
	local function sand(r, g, b)
		return Color3.fromRGB(r * shade, g * shade, b * shade)
	end
	local part = new("Part", { Name = "SandWall", Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Transparency = 1, Size = Vector3.new(LONG, 70, 40) }, workspace)
	local function cloud(size, life, rate, clear, color, height, rise)
		local at = new("Part", { Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Transparency = 1, Size = Vector3.new(LONG, height, 50) }, part)
		return at, new("ParticleEmitter", {
			Texture = SMOKE, Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, LockedToPart = true, LightEmission = 0, LightInfluence = 0.4, Color = color, Rate = rate * thin,
			Lifetime = NumberRange.new(life * 0.8, life * 1.2), Speed = NumberRange.new(rise * 0.5, rise), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(25, 25), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-22, 22),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.7), NumberSequenceKeypoint.new(1, size * 1.25) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, clear), NumberSequenceKeypoint.new(0.7, clear + 0.1), NumberSequenceKeypoint.new(1, 1) }),
		}, at)
	end
	local low, lowDust = cloud(95, 4.5, 46, 0.12, ColorSequence.new(sand(206, 148, 92), sand(190, 128, 76)), 26, 9)
	local high, highDust = cloud(130, 5.5, 34, 0.3, ColorSequence.new(sand(226, 176, 120), sand(214, 160, 104)), 60, 13)
	local howl = new("Sound", { SoundId = WorldConfig.Sounds.Sandstorm, Looped = true, Volume = 0, PlaybackSpeed = 0.7, RollOffMode = Enum.RollOffMode.Linear, RollOffMinDistance = 60, RollOffMaxDistance = 900, SoundGroup = SoundService:FindFirstChild("Ambience") }, part)
	howl:Play()
	lowDust:Emit(30)
	highDust:Emit(20)
	local t, link, ending = 0, nil, false
	link = RunService.RenderStepped:Connect(function(dt)
		t += dt
		local k = t / (WARN + 2)
		local eye = camera.CFrame.Position
		local away = FAR * (1 - k) + 40 -- upwind of where the player is now, closer every moment
		local place = Vector3.new(eye.X, base.Y * 0.5 + 12, eye.Z) - way * away
		local cf = CFrame.lookAt(place, place + way)
		part.CFrame, low.CFrame, high.CFrame = cf, cf * CFrame.new(0, 6, 0), cf * CFrame.new(0, 48, 30)
		howl.Volume = 0.9 * math.min(k * 1.3, 1)
		if k >= 0.94 and not ending then
			ending = true
			lowDust.Enabled, highDust.Enabled = false, false
			TweenService:Create(howl, TweenInfo.new(4), { Volume = 0 }):Play()
			task.delay(5, function()
				link:Disconnect()
				part:Destroy()
			end)
		end
	end)
end

-- under the restoration bar, and under the tutorial's step while there is one
local function below(y)
	local tutorial = playerGui:FindFirstChild("TutorialGui")
	local bubble = tutorial and tutorial:FindFirstChild("StepBubble", true)
	if tutorial and tutorial.Enabled and bubble and bubble.Visible and bubble.AbsoluteSize.Y > 0 then
		y = math.max(y, bubble.AbsolutePosition.Y + bubble.AbsoluteSize.Y + 12)
	end
	return y
end

local function soon()
	local kind = workspace:GetAttribute("WeatherSoon")
	local news = NEWS[kind]
	run += 1
	if not news then
		if gui.Enabled then
			hide()
		end
		return
	end
	local mine, began = run, os.clock()
	if kind == "Sandstorm" and playing() then
		task.spawn(wall)
	end
	while run == mine and busy() and os.clock() - began < WARN - 3 do
		task.wait(0.25)
	end
	if run ~= mine or busy() then
		return
	end
	title.Text, text.Text = news.title, news.text
	title.TextColor3, sealEdge.Color, bar.BackgroundColor3 = news.color, news.color, news.color
	local screen = workspace.CurrentCamera.ViewportSize
	fit.Scale = math.clamp(math.min((screen.X - 24) / W, screen.Y / 620), 0.55, 1.1)
	gui.Enabled = true
	TweenService:Create(card, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Position = UDim2.new(0.5, 0, 0, below(math.floor(screen.Y * 0.09))) }):Play()
	local last
	while run == mine do
		local left = WARN - (os.clock() - began)
		if left <= 0 or busy() then
			break
		end
		bar.Size = UDim2.fromScale(1 - left / WARN, 1)
		if math.ceil(left) ~= last then
			last = math.ceil(left)
			count.Text = tostring(last)
			pop.Scale = 1.15
			TweenService:Create(pop, TweenInfo.new(0.3), { Scale = 1 }):Play()
		end
		task.wait()
	end
	if run == mine then
		hide()
	end
end
workspace:GetAttributeChangedSignal("WeatherSoon"):Connect(soon)
if workspace:GetAttribute("WeatherSoon") then
	task.spawn(soon)
end
