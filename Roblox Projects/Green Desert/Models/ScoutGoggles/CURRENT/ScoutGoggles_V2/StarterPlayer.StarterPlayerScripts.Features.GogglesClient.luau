-- GogglesClient: the Scout Goggle Wrap on this screen (2026-12-27, owner's board): the G key and the on-screen button with
-- its cooldown, the scan ring, and the glowing dry patches only this player sees. The server decides whether a scan is
-- allowed and which ground is dry (ServerScriptService.Gear.GearServer); every number is in Shared.Gear.GearConfig.
-- Every screen also plays the tap on the goggles and the lens flash of players nearby (character attribute ScanAt).
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Gear = require(ReplicatedStorage.Shared:WaitForChild("Gear"):WaitForChild("GearConfig"))
local Look = require(ReplicatedStorage.Shared:WaitForChild("UILook"))
local ItemIcons = require(ReplicatedStorage.Shared:WaitForChild("ItemIcons"))
local GearSound = require(ReplicatedStorage.Shared.Gear:WaitForChild("GearSound"))
local G = Gear.Goggles
local remote = ReplicatedStorage:WaitForChild("GearEvents"):WaitForChild("Scan")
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
local function tween(inst, seconds, goal, style, direction)
	local t = TweenService:Create(inst, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end

local sounds = {}
for name, soundId in G.Sounds do
	GearSound.try(soundId)
	sounds[name] = new("Sound", { Name = "Goggles" .. name, Volume = if name == "Ping" then 0.55 else 0.45, SoundGroup = ambience }, SoundService)
end
local function play(name)
	sounds[name].SoundId = GearSound.pick(G.Sounds[name])
	sounds[name]:Play()
end

-- ---------- the button ----------
local gui = new("ScreenGui", { Name = "GogglesHud", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 1, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
local button = new("ImageButton", { Name = "Scan", AutoButtonColor = false, BackgroundColor3 = Look.panel, BorderSizePixel = 0, Size = UDim2.fromOffset(76, 76), Image = "" }, gui)
new("UICorner", { CornerRadius = UDim.new(0, 14) }, button)
local edge = new("UIStroke", { Color = Look.edge, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, button)
local press = new("UIScale", {}, button)
local art = new("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.98, 0.98), Image = ItemIcons.image("ScoutGoggles") or "", ScaleType = Enum.ScaleType.Fit }, button)
-- the wait: a dark cover that drains away, and the seconds left
local cover = new("Frame", { Name = "Wait", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), ZIndex = 2 }, button)
new("UICorner", { CornerRadius = UDim.new(0, 14) }, cover)
local function words(props, parent)
	props.BackgroundTransparency = 1
	props.FontFace = Look.font
	props.TextColor3 = Look.text
	local label = new("TextLabel", props, parent)
	new("UIStroke", { Color = Look.stroke, Thickness = 2 }, label)
	return label
end
local count = words({ Text = "", TextSize = 30, Size = UDim2.fromScale(1, 1), ZIndex = 3 }, button)
local keyHint = words({ Text = G.Key.Name, TextSize = 20, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4, 1, -2), Size = UDim2.fromOffset(24, 24), ZIndex = 3 }, button)

-- under the coin pill, wherever the HUD's layout (or the player's own HUD edit) has put it; never under 48 px
local pill
local function place()
	if not pill or not pill.Parent then
		pill = playerGui:FindFirstChild("CoinPill", true)
	end
	local top = gui.AbsolutePosition
	if pill and pill.AbsoluteSize.Y > 0 then
		local s = math.clamp(pill.AbsoluteSize.Y * 0.8, 48, 84)
		button.Size = UDim2.fromOffset(s, s)
		button.Position = UDim2.fromOffset(pill.AbsolutePosition.X - top.X, require(game:GetService("ReplicatedStorage").Shared.Gear:WaitForChild("GearRow"))(top, pill.AbsolutePosition.Y - top.Y + pill.AbsoluteSize.Y + 10))
		count.TextSize, keyHint.TextSize = math.floor(s * 0.42), math.floor(s * 0.26)
	else
		button.Position = UDim2.fromOffset(16, 180)
	end
end

local waiting = false
local function left()
	return (player:GetAttribute("ScanReadyAt") or 0) - workspace:GetServerTimeNow()
end
local function showWait()
	local seconds = left()
	if seconds > 0 then
		waiting = true
		cover.Size = UDim2.fromScale(1, math.clamp(seconds / G.Cooldown, 0, 1))
		count.Text = tostring(math.ceil(seconds))
		art.ImageTransparency = 0.35
	elseif waiting then
		waiting = false
		cover.Size, count.Text, art.ImageTransparency = UDim2.fromScale(1, 0), "", 0
		if Gear.owns(player, "ScoutGoggles") then
			play("Ready")
			edge.Color = G.Color
			tween(edge, 0.9, { Color = Look.edge })
			press.Scale = 1.18
			tween(press, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end
end

local function titleOpen()
	local title = playerGui:FindFirstChild("TitleScreen")
	return title ~= nil and title:IsA("ScreenGui") and title.Enabled
end

local asked = 0
local function ask()
	if not Gear.owns(player, "ScoutGoggles") or titleOpen() or os.clock() - asked < 0.3 then
		return
	end
	asked = os.clock()
	press.Scale = 0.9
	tween(press, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	if left() > 0 then -- the server would refuse it too: just say so
		edge.Color = Look.warn
		tween(edge, 0.4, { Color = Look.edge })
		return
	end
	play("Click")
	remote:FireServer()
end
button.Activated:Connect(ask)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == G.Key then
		ask()
	end
end)

-- ---------- the glow ----------
local folder = new("Folder", { Name = "GogglesGlow" }, workspace)
local function sheet(cf, size, image, color, onTop)
	local part = new("Part", { Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Transparency = 1, Size = Vector3.new(size, 0.1, size), CFrame = cf }, folder)
	local face = new("SurfaceGui", { Face = Enum.NormalId.Top, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(256, 256), LightInfluence = 0, Brightness = 2.2, AlwaysOnTop = onTop, Active = false, MaxDistance = 1000 }, part)
	local picture = new("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = image, ImageColor3 = color, ImageTransparency = 1 }, face)
	return part, picture
end
local FADE = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.35, 0.45), NumberSequenceKeypoint.new(1, 1) })
local function pillar(part, height, width)
	local low = new("Attachment", { Position = Vector3.zero }, part)
	local high = new("Attachment", {}, part)
	high.WorldPosition = part.Position + Vector3.new(0, height, 0)
	return new("Beam", { Attachment0 = low, Attachment1 = high, FaceCamera = true, Segments = 1, Width0 = 0, Width1 = 0, LightEmission = 1, LightInfluence = 0, Brightness = 2, Color = ColorSequence.new(G.White, G.Color), Transparency = FADE }, part), width
end
local function lie(position, normal)
	local up = normal or Vector3.yAxis
	local side = up:Cross(Vector3.new(math.cos(position.X), 0.01, math.sin(position.Z))).Unit -- each patch turned its own way
	return CFrame.fromMatrix(position + up * 0.7, side, up)
end

local showing = 0
local function show(patches, far)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	showing += 1
	local mine = showing
	folder:ClearAllChildren()
	play("Ping")
	local reduced = player:GetAttribute("ReducedEffects") == true
	local centre = root.Position - Vector3.new(0, 2.4, 0)
	local sweep = G.Radius / G.PulseSpeed
	for i = 1, if reduced then 1 else 2 do
		task.delay((i - 1) * 0.16, function()
			local part, picture = sheet(CFrame.new(centre), 6, G.Ring, G.Color, true)
			picture.ImageTransparency = 0.15 + (i - 1) * 0.3
			tween(part, sweep, { Size = Vector3.new(G.Radius * 2, 0.1, G.Radius * 2) }, Enum.EasingStyle.Linear)
			tween(picture, sweep, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Once(function()
				part:Destroy()
			end)
		end)
	end
	local function light(position, normal, size, height, width, wait)
		local part, picture = sheet(lie(position, normal), size, G.Marker, G.Color, false)
		local beam = pillar(part, height, width)
		task.delay(wait, function()
			tween(picture, 0.25, { ImageTransparency = 0 })
			tween(beam, 0.35, { Width0 = width, Width1 = width * 0.5 }, Enum.EasingStyle.Back)
		end)
		task.delay(G.ShowSeconds - 0.45, function()
			tween(picture, 0.4, { ImageTransparency = 1 })
			tween(beam, 0.4, { Width0 = 0, Width1 = 0 })
		end)
	end
	for index, patch in patches do
		local position, normal, size = patch[1], patch[2], patch[3]
		light(position, normal, size, if size > 20 then 15 else 11, if reduced and index % 2 == 0 then 0 else 0.7, math.min((position - centre).Magnitude / G.PulseSpeed, 1.2))
	end
	if far then
		light(far, nil, 20, 170, 6, 0.6)
	end
	task.delay(G.ShowSeconds, function()
		if showing == mine then
			folder:ClearAllChildren()
		end
	end)
end

remote.OnClientEvent:Connect(function(kind, patches, far)
	if kind == "show" then
		show(patches, far)
	end
end)

-- ---------- the tap on the goggles and the lens flash, on every wearer near ----------
local function flash(character)
	local wrap = character:FindFirstChild("ScoutGoggleWrap")
	local handle = wrap and wrap:FindFirstChild("Handle")
	local lens = handle and handle:FindFirstChild("Lens")
	if not lens or lens:GetAttribute("Lit") then
		return
	end
	lens:SetAttribute("Lit", true)
	local color, material = lens.Color, lens.Material
	lens.Material, lens.Color = Enum.Material.Neon, G.White
	tween(lens, 0.6, { Color = G.Color })
	local lamp = new("PointLight", { Color = G.Color, Range = 12, Brightness = 3, Shadows = false }, lens)
	tween(lamp, G.ShowSeconds, { Brightness = 0 })
	local at = new("Attachment", { Position = Vector3.new(0, 0, -lens.Size.Z) }, lens)
	for _, spec in { { G.Rays, 2.6, 0.35 }, { G.Glow, 3.4, 0.5 } } do
		local burst = new("ParticleEmitter", { Texture = spec[1], Color = ColorSequence.new(G.White, G.Color), LightEmission = 1, LightInfluence = 0, Rate = 0, Speed = NumberRange.new(0), Lifetime = NumberRange.new(spec[3]), Rotation = NumberRange.new(0, 360),
			Size = NumberSequence.new(spec[2] * 0.4, spec[2]), Transparency = NumberSequence.new(0.1, 1), LockedToPart = true, ZOffset = 0.6 }, at)
		burst:Emit(1)
	end
	task.delay(G.ShowSeconds, function()
		if lens.Parent then
			lens.Material, lens.Color = material, color
			lens:SetAttribute("Lit", nil)
			lamp:Destroy()
			at:Destroy()
		end
	end)
end

local function tap(character)
	local humanoid, head = character:FindFirstChildOfClass("Humanoid"), character:FindFirstChild("Head")
	local hand, arm = character:FindFirstChild("LeftHand"), character:FindFirstChild("LeftUpperArm")
	if not humanoid or not head or not hand or not arm or humanoid.SeatPart then
		return -- R6 arms do not bend: the flash alone
	end
	local target = new("Attachment", { Name = "GogglesTap", CFrame = CFrame.new(-head.Size.X * 0.62, head.Size.Y * 0.02, -head.Size.Z * 0.72) }, head)
	local ik = new("IKControl", { Name = "GogglesTap", Type = Enum.IKControlType.Position, ChainRoot = arm, EndEffector = hand, Target = target, SmoothTime = 0, Weight = 0, Priority = 5 }, humanoid)
	tween(ik, 0.14, { Weight = 1 })
	task.delay(0.42, function()
		tween(ik, 0.28, { Weight = 0 }).Completed:Once(function()
			ik:Destroy()
			target:Destroy()
		end)
	end)
end

local function follow(character)
	character:GetAttributeChangedSignal("ScanAt"):Connect(function()
		local head = character:FindFirstChild("Head")
		if head and (head.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < 150 then
			tap(character)
			task.delay(0.12, flash, character)
		end
	end)
end
local function onPlayer(other)
	other.CharacterAdded:Connect(follow)
	if other.Character then
		follow(other.Character)
	end
end
Players.PlayerAdded:Connect(onPlayer)
for _, other in Players:GetPlayers() do
	onPlayer(other)
end

local clock = 0
RunService.Heartbeat:Connect(function(dt)
	clock += dt
	if clock < 0.1 then
		return
	end
	clock = 0
	local shown = Gear.owns(player, "ScoutGoggles") and not titleOpen()
	if gui.Enabled ~= shown then
		gui.Enabled = shown
	end
	if shown then
		keyHint.Visible = UserInputService.KeyboardEnabled and player:GetAttribute("ForceMobileHud") ~= true and not waiting
		place()
		showWait()
	end
end)
