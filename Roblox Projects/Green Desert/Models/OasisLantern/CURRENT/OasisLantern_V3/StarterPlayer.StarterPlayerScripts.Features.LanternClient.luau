-- LanternClient: the Oasis Lantern on this screen (2026-12-27, owner's board): the L key and the on-screen button, and for
-- every wearer near by the swing, warm glow, fireflies at night, the beam in a sandstorm, and its sounds.
-- Whether a lantern is lit is the server's (character attribute LanternOn, ServerScriptService.Gear.GearServer); the thinner
-- storm haze is Features.WorldClient's. Every number is in Shared.Gear.GearConfig.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Gear = require(ReplicatedStorage.Shared:WaitForChild("Gear"):WaitForChild("GearConfig"))
local GearSound = require(ReplicatedStorage.Shared.Gear:WaitForChild("GearSound"))
local ItemIcons = require(ReplicatedStorage.Shared:WaitForChild("ItemIcons"))
local Look = require(ReplicatedStorage.Shared:WaitForChild("UILook"))
local L = Gear.Lantern
local remote = ReplicatedStorage:WaitForChild("GearEvents"):WaitForChild("Lantern")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local ambience = SoundService:WaitForChild("Ambience", 20)

local function new(class, props, parent)
	local inst = Instance.new(class)
	for key, value in props do
		inst[key] = value
	end
	inst.Parent = parent
	return inst
end
local function tween(inst, seconds, goal, style)
	local t = TweenService:Create(inst, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad), goal)
	t:Play()
	return t
end
for _, soundId in L.Sounds do
	GearSound.try(soundId)
end

-- ---------- the button: beside the goggles' one, under the coin pill ----------
local gui = new("ScreenGui", { Name = "LanternHud", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 1, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
local button = new("ImageButton", { Name = "Switch", AutoButtonColor = false, BackgroundColor3 = Look.panel, BorderSizePixel = 0, Size = UDim2.fromOffset(76, 76), Image = "" }, gui)
new("UICorner", { CornerRadius = UDim.new(0, 14) }, button)
local edge = new("UIStroke", { Color = Look.edge, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, button)
local press = new("UIScale", {}, button)
local shine = new("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.58), Size = UDim2.fromScale(1.1, 1.1), Image = L.Glow, ImageColor3 = L.Color, ImageTransparency = 1 }, button)
local art = new("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.96, 0.96), Image = ItemIcons.image("OasisLantern") or "", ScaleType = Enum.ScaleType.Fit, ZIndex = 2 }, button)
local keyHint = new("TextLabel", { BackgroundTransparency = 1, FontFace = Look.font, TextColor3 = Look.text, Text = L.Key.Name, TextSize = 20, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4, 1, -2), Size = UDim2.fromOffset(24, 24), ZIndex = 3 }, button)
new("UIStroke", { Color = Look.stroke, Thickness = 2 }, keyHint)

local pill
local function place()
	if not pill or not pill.Parent then
		pill = playerGui:FindFirstChild("CoinPill", true)
	end
	local top = gui.AbsolutePosition
	local s, x, y = 76, 16, 180
	if pill and pill.AbsoluteSize.Y > 0 then
		s = math.clamp(pill.AbsoluteSize.Y * 0.8, 48, 84)
		x, y = pill.AbsolutePosition.X - top.X, require(game:GetService("ReplicatedStorage").Shared.Gear:WaitForChild("GearRow"))(top, pill.AbsolutePosition.Y - top.Y + pill.AbsoluteSize.Y + 10)
	end
	if Gear.owns(player, "ScoutGoggles") then
		x += s + 10
	end
	button.Size = UDim2.fromOffset(s, s)
	button.Position = UDim2.fromOffset(x, y)
	keyHint.TextSize = math.floor(s * 0.26)
end

local function lit(character)
	return character ~= nil and character:GetAttribute("LanternOn") == true
end
local shown
local function showState()
	local on = lit(player.Character)
	if on ~= shown then
		shown = on
		tween(edge, 0.25, { Color = if on then L.Color else Look.edge })
		tween(shine, 0.25, { ImageTransparency = if on then 0.35 else 1 })
		tween(art, 0.25, { ImageColor3 = if on then Color3.new(1, 1, 1) else Color3.fromRGB(135, 135, 150) })
	end
end

local function titleOpen()
	local title = playerGui:FindFirstChild("TitleScreen")
	return title ~= nil and title:IsA("ScreenGui") and title.Enabled
end
local click = new("Sound", { Name = "LanternClick", Volume = 0.5, SoundGroup = ambience }, SoundService)
local asked = 0
local function ask()
	if not Gear.owns(player, "OasisLantern") or titleOpen() or os.clock() - asked < 0.3 then
		return
	end
	asked = os.clock()
	press.Scale = 0.9
	tween(press, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	click.SoundId = GearSound.pick(L.Sounds.Click)
	click:Play()
	remote:FireServer()
end
button.Activated:Connect(ask)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == L.Key then
		ask()
	end
end)

-- ---------- the lanterns near by ----------
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local near = {} -- [model] = what this screen added to it

local function dress(model)
	local frame, flame = model:FindFirstChild("Frame"), model:FindFirstChild("Flame")
	local joint = frame and frame:FindFirstChild("LanternJoint")
	local light = flame and flame:FindFirstChild("LanternLight", true)
	local character = model.Parent
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not joint or not light or not root then
		return nil
	end
	local size = frame.Size.Y / 1.497
	local at = new("Attachment", { Name = "LanternFx" }, flame)
	local fx = { model = model, character = character, root = root, joint = joint, light = light, at = at, on = false, phase = math.random() * 6, swing = 0, lean = 0, made = { at } }
	if not model:GetAttribute("Hidden") then
		fx.glow = new("ParticleEmitter", { Texture = L.Glow, Color = ColorSequence.new(L.Color), LightEmission = 1, LightInfluence = 0, Rate = 0, Lifetime = NumberRange.new(1.2), Speed = NumberRange.new(0), LockedToPart = true, ZOffset = 0.3,
			Size = NumberSequence.new(2.1 * size, 2.5 * size), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.72), NumberSequenceKeypoint.new(1, 1) }) }, at)
	end
	fx.flies = new("ParticleEmitter", { Texture = SPARKLE, Color = ColorSequence.new(Color3.fromRGB(255, 220, 120)), LightEmission = 1, LightInfluence = 0, Rate = 0, Lifetime = NumberRange.new(2.5, 4), Speed = NumberRange.new(0.6, 1.4), SpreadAngle = Vector2.new(180, 180), Drag = 0.6, Acceleration = Vector3.new(0, 0.35, 0),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.2), NumberSequenceKeypoint.new(0.5, 0.08), NumberSequenceKeypoint.new(0.75, 0.2), NumberSequenceKeypoint.new(1, 0) }) }, at)
	fx.rings = new("ParticleEmitter", { Texture = L.Ring, Color = ColorSequence.new(L.Color, L.Drop), LightEmission = 1, LightInfluence = 0, Rate = 0, Lifetime = NumberRange.new(0.9), Speed = NumberRange.new(1, 5), EmissionDirection = Enum.NormalId.Top, Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Size = NumberSequence.new(0.8, 4.5), Transparency = NumberSequence.new(0.2, 1) }, at)
	-- the soft beam ahead of the wearer in a storm
	local ahead = new("Attachment", { Name = "LanternAhead", Position = Vector3.new(0, -1.6, -26) }, root)
	fx.beam = new("Beam", { Name = "LanternBeam", Attachment0 = at, Attachment1 = ahead, FaceCamera = true, Segments = 8, Width0 = 1.4, Width1 = 13, Texture = L.Glow, TextureMode = Enum.TextureMode.Stretch, TextureLength = 1, LightEmission = 1, LightInfluence = 0,
		Color = ColorSequence.new(L.Color), Transparency = NumberSequence.new(1), Enabled = false }, at)
	fx.beamPower = 0
	table.insert(fx.made, ahead)
	local function sound(name, volume, looped)
		return new("Sound", { Name = "Lantern" .. name, SoundId = GearSound.pick(L.Sounds[name]), Volume = volume, Looped = looped, RollOffMode = Enum.RollOffMode.InverseTapered, RollOffMinDistance = 6, RollOffMaxDistance = 45, SoundGroup = ambience }, at)
	end
	fx.hum, fx.chime = sound("Hum", 0, true), sound("Chime", 0.5, false)
	return fx
end

local function undress(fx)
	for _, inst in fx.made do
		inst:Destroy()
	end
	if fx.joint.Parent then
		fx.joint.Transform = CFrame.identity
	end
end

-- a column of light and rising rings as it is lit in a storm (the board's "Storm Beam")
local function burst(fx)
	local foot = new("Attachment", { Position = Vector3.new(0, -2.8, 0) }, fx.root)
	local top = new("Attachment", { Position = Vector3.new(0, 13, 0) }, fx.root)
	local column = new("Beam", { Attachment0 = foot, Attachment1 = top, FaceCamera = true, Segments = 1, Width0 = 3, Width1 = 3, Texture = L.Glow, TextureMode = Enum.TextureMode.Stretch, TextureLength = 1, LightEmission = 1, LightInfluence = 0, Brightness = 2, Color = ColorSequence.new(L.Color, L.Drop), Transparency = NumberSequence.new(0.35) }, foot)
	tween(column, 0.8, { Width0 = 0, Width1 = 0 })
	fx.rings:Emit(3)
	task.delay(0.85, function()
		foot:Destroy()
		top:Destroy()
	end)
end

local function setLit(fx, on, quiet)
	fx.on = on
	if on and not quiet then
		fx.chime.SoundId = GearSound.pick(L.Sounds.Chime)
		fx.chime:Play()
		if workspace:GetAttribute("Weather") == "Sandstorm" and player:GetAttribute("ReducedEffects") ~= true then
			burst(fx)
		end
	end
	if on then
		fx.hum:Play()
	end
	tween(fx.hum, 0.6, { Volume = if on then L.HumVolume else 0 })
end

local function look()
	local eye = workspace.CurrentCamera.CFrame.Position
	local seen = {}
	for _, other in Players:GetPlayers() do
		local model = other.Character and other.Character:FindFirstChild("OasisLantern")
		if model and model.PrimaryPart and (model.PrimaryPart.Position - eye).Magnitude < L.DrawRange then
			seen[model] = true
			if not near[model] then
				local fx = dress(model)
				if fx then
					near[model] = fx
					setLit(fx, lit(fx.character), true)
				end
			end
		end
	end
	for model, fx in near do
		if not seen[model] then
			undress(fx)
			near[model] = nil
		end
	end
	local reduced = player:GetAttribute("ReducedEffects") == true
	local night, weather = Gear.isNight(Lighting.ClockTime), workspace:GetAttribute("Weather")
	for _, fx in near do
		local on = lit(fx.character)
		if on ~= fx.on then
			setLit(fx, on)
		end
		if fx.glow then
			fx.glow.Rate = if on then 2.5 else 0
		end
		fx.flies.Rate = if on and night and weather ~= "Sandstorm" and not reduced then L.Fireflies else 0
		fx.beamGoal = if on and weather == "Sandstorm" then 1 else 0
	end
end

-- the swing: it trails behind a runner and rocks with the steps; set after the animations, before the frame is drawn
RunService.PreSimulation:Connect(function(dt)
	local clock = os.clock()
	for model, fx in near do
		if not fx.joint.Parent or not fx.root.Parent then
			continue
		end
		local velocity = fx.root.CFrame:VectorToObjectSpace(fx.root.AssemblyLinearVelocity)
		local pace = math.min(Vector3.new(velocity.X, 0, velocity.Z).Magnitude / 16, 1.4)
		fx.phase += dt * (1.6 + 8 * pace)
		local ease = math.min(1, dt * 6)
		fx.swing += (pace - fx.swing) * ease
		fx.lean += (math.clamp(velocity.Z / 16, -1.3, 1.3) - fx.lean) * ease
		local rock = math.sin(fx.phase) * (0.03 + 0.16 * fx.swing)
		local out = 0.02 + 0.10 * fx.swing + 0.05 * fx.swing * math.sin(fx.phase * 2) -- always outward, never into the leg
		fx.joint.Transform = CFrame.Angles(rock + fx.lean * 0.10, 0, out)
		if fx.on then
			fx.light.Brightness = L.Brightness * (1 + 0.10 * math.noise(clock * 3, fx.phase * 0.01, 4))
		end
		local goal = fx.beamGoal or 0
		if fx.beamPower ~= goal then
			fx.beamPower += math.clamp(goal - fx.beamPower, -dt * 1.5, dt * 1.5)
			fx.beam.Enabled = fx.beamPower > 0.01
			fx.beam.Transparency = NumberSequence.new(1 - 0.32 * fx.beamPower)
		end
	end
end)

local clock = 0
RunService.Heartbeat:Connect(function(dt)
	clock += dt
	if clock < 0.1 then
		return
	end
	clock = 0
	local show = Gear.owns(player, "OasisLantern") and not titleOpen() and playerGui:GetAttribute("ArtifactReveal") ~= true and playerGui:GetAttribute("Digging") ~= true
	if gui.Enabled ~= show then
		gui.Enabled = show
	end
	if show then
		keyHint.Visible = UserInputService.KeyboardEnabled and player:GetAttribute("ForceMobileHud") ~= true
		place()
		showState()
	end
	look()
end)
