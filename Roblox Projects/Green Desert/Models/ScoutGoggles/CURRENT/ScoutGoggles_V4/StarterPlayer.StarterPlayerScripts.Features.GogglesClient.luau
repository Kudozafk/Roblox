-- GogglesClient: the Scout Goggles on this screen (2026-12-27; 2027-01-01 V2, owner's board "Scout Goggles"): the G key and the
-- on-screen button, the scan, scan mode (from the third ability upgrade on: G turns it on and off) and the buried artifacts it finds. The
-- server decides whether a scan is allowed, which ground is dry and which artifacts are in reach (ServerScriptService.Gear.GearServer);
-- every number is in Shared.Gear.GearConfig, everything drawn in Shared.Gear.GogglesFx.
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
local Fx = require(ReplicatedStorage.Shared.Gear:WaitForChild("GogglesFx"))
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
local function owns()
	return Gear.owns(player, "ScoutGoggles")
end
local function tier()
	return Gear.goggles(player)
end

local sounds = {}
for name, soundId in G.Sounds do
	GearSound.try(soundId)
	sounds[name] = new("Sound", { Name = "Goggles" .. name, Volume = if name == "Ping" then 0.55 else 0.45, SoundGroup = ambience }, SoundService)
end
local function play(name, volume, speed)
	sounds[name].SoundId = GearSound.pick(G.Sounds[name])
	sounds[name].Volume, sounds[name].PlaybackSpeed = volume or (if name == "Ping" then 0.55 else 0.45), speed or 1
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
	props.TextColor3 = props.TextColor3 or Look.text
	local label = new("TextLabel", props, parent)
	new("UIStroke", { Color = Look.stroke, Thickness = 2 }, label)
	return label
end
local count = words({ Text = "", TextSize = 30, Size = UDim2.fromScale(1, 1), ZIndex = 3 }, button)
local keyHint = words({ Text = G.Key.Name, TextSize = 20, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4, 1, -2), Size = UDim2.fromOffset(24, 24), ZIndex = 3 }, button)
-- scan mode: "SCAN ON" under the button, and a light that breathes in its corner
local mode = words({ Name = "Mode", Text = "SCAN ON", TextSize = 16, TextColor3 = G.Color, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 3), Size = UDim2.fromOffset(90, 20), Visible = false, ZIndex = 3 }, button)
local lamp = new("Frame", { Name = "Lamp", BackgroundColor3 = G.Color, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -9, 0, 9), Size = UDim2.fromOffset(11, 11), Visible = false, ZIndex = 4 }, button)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, lamp)
new("UIStroke", { Color = Look.stroke, Thickness = 2 }, lamp)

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

local function scanning()
	return player.Character ~= nil and player.Character:GetAttribute("ScanMode") == true
end
local waiting = false
local function left()
	return (player:GetAttribute("ScanReadyAt") or 0) - workspace:GetServerTimeNow()
end
local function showWait()
	local now = tier()
	local seconds = if now.toggle then 0 else left() -- with scan mode there is no wait
	if seconds > 0 then
		waiting = true
		cover.Size = UDim2.fromScale(1, math.clamp(seconds / now.cooldown, 0, 1))
		count.Text = tostring(math.ceil(seconds))
		art.ImageTransparency = 0.35
	elseif waiting then
		waiting = false
		cover.Size, count.Text, art.ImageTransparency = UDim2.fromScale(1, 0), "", 0
		if owns() then
			play("Ready")
			edge.Color = G.Color
			tween(edge, 0.9, { Color = Look.edge })
			press.Scale = 1.18
			tween(press, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end
	local on = scanning()
	if mode.Visible ~= on then
		mode.Visible, lamp.Visible = on, on
		tween(edge, 0.3, { Color = if on then G.Color else Look.edge })
	end
	if on then
		lamp.BackgroundTransparency = 0.35 + 0.35 * math.sin(os.clock() * 4)
	end
end

local function titleOpen()
	local title = playerGui:FindFirstChild("TitleScreen")
	return title ~= nil and title:IsA("ScreenGui") and title.Enabled
end

local asked = 0
local function ask()
	if not owns() or titleOpen() or os.clock() - asked < 0.3 then
		return
	end
	asked = os.clock()
	press.Scale = 0.9
	tween(press, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	if not tier().toggle and left() > 0 then -- the server would refuse it too: just say so
		edge.Color = Look.warn
		tween(edge, 0.4, { Color = Look.edge })
		return
	end
	play("Click", nil, if scanning() then 0.8 else 1)
	remote:FireServer()
end
button.Activated:Connect(ask)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and (input.KeyCode == G.Key or input.KeyCode == G.Pad) then
		ask()
	end
end)

-- ---------- what the server says ----------
-- a beam over every buried artifact the goggles see (2027-01-01: every scan, not by luck any more)
local beams = {} -- [place] = { stop, till }
local function placeOf(position)
	return `{math.floor(position.X + 0.5)} {math.floor(position.Z + 0.5)}`
end
local function endBeam(key)
	local beam = beams[key]
	if beam then
		beams[key] = nil
		beam.stop()
	end
end
-- a line under the button: what the scan found (also when that is nothing, so nobody waits for a beam)
local found = words({ Name = "Found", Text = "", TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0, 0, 1, 26), Size = UDim2.fromOffset(460, 26), TextTransparency = 1, ZIndex = 3 }, button)
local foundLine = found:FindFirstChildOfClass("UIStroke")
foundLine.Transparency = 1
local said = 0
local function say(str, color)
	said += 1
	local mine = said
	found.Text, found.TextColor3 = str, color
	found.TextTransparency, foundLine.Transparency = 0, 0
	task.delay(4, function()
		if said == mine then
			tween(found, 0.5, { TextTransparency = 1 })
			tween(foundLine, 0.5, { Transparency = 1 })
		end
	end)
end
-- keep: scan mode, the beams stand until a look no longer names them
local function showFinds(finds, keep)
	local named, new_ = {}, 0
	for i, find in finds do
		local key = placeOf(find[1])
		named[key] = true
		if not beams[key] then
			new_ += 1
			local beam = {}
			beams[key] = beam
			beam.stop = function()
				beam.over = true
			end
			task.delay((i - 1) * 0.3, function() -- one strike after the other, the nearest first
				if not beam.over then
					beam.stop = Fx.ping(find[1], { rarityName = find[2], color = find[3], seconds = if keep then math.huge else G.Ping.Seconds })
					play("Ping", 0.9, 1.25)
					task.delay(G.Ping.Strike, play, "Ready", 0.8, 0.8)
				end
			end)
			if not keep then
				task.delay(G.Ping.Seconds + (i - 1) * 0.3, function()
					if beams[key] == beam then
						beams[key] = nil
					end
				end)
			end
		end
	end
	if keep then
		for key in beams do
			if not named[key] then
				endBeam(key)
			end
		end
	end
	return new_
end
local looks = 0
local function tellFinds(finds, fresh)
	if #finds == 0 then
		if fresh then
			say("No artifacts nearby", Look.text)
		end
	else
		-- how far the nearest is, and which way from where you look
		local root, eye = player.Character and player.Character:FindFirstChild("HumanoidRootPart"), workspace.CurrentCamera.CFrame
		local way = finds[1][1] - (if root then root.Position else eye.Position)
		local side, front = way:Dot(eye.RightVector), way:Dot(Vector3.new(eye.LookVector.X, 0, eye.LookVector.Z))
		local where = if math.abs(side) > math.abs(front) then (if side > 0 then "to your right" else "to your left") elseif front > 0 then "ahead" else "behind you"
		say((if #finds == 1 then `{finds[1][2]} artifact` else `{#finds} artifacts! Nearest`) .. ` {math.floor(way.Magnitude + 0.5)} studs {where}`, finds[1][3])
	end
end
remote.OnClientEvent:Connect(function(kind, patches, far, finds)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if kind == "show" and root then -- one scan
		local centre = root.Position - Vector3.new(0, 2.4, 0)
		play("Ping")
		Fx.pulse(centre, tier().radius, if player:GetAttribute("ReducedEffects") == true then 1 else tier().rings, 0.85)
		Fx.patches.show(patches, G.ShowSeconds, centre)
		if far then
			Fx.far(far, G.ShowSeconds)
		end
		if tier().level >= 1 then
			Fx.timer(player.Character, tier().cooldown)
		end
		showFinds(finds or {}, false)
		tellFinds(finds or {}, true)
	elseif kind == "sweep" and root then -- scan mode looks again
		local centre = root.Position - Vector3.new(0, 2.4, 0)
		Fx.pulse(centre, tier().radius, 1, 0.4)
		Fx.patches.keep(patches, centre)
		if far then
			Fx.far(far, G.Sweep - 0.5)
		end
		looks += 1
		if showFinds(finds or {}, true) > 0 or looks == 1 then
			tellFinds(finds or {}, looks == 1)
		end
	elseif kind == "off" then
		Fx.patches.clear(0.4)
		if patches == true then
			play("Click", nil, 0.75)
		end
		looks = 0
		for key in beams do
			endBeam(key)
		end
	elseif kind == "finds" then
		showFinds(patches, false)
		tellFinds(patches, true)
	elseif kind == "dug" then -- somebody has it
		endBeam(placeOf(patches))
	end
end)

-- ---------- the tap on the goggles and the lens flash, on every wearer near ----------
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
	Fx.watch(character)
	character:GetAttributeChangedSignal("ScanAt"):Connect(function()
		local head = character:FindFirstChild("Head")
		if head and (head.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < 150 then
			tap(character)
			task.delay(0.12, Fx.flash, character, 1)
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
player.CharacterAdded:Connect(function()
	Fx.patches.clear(0)
end)

-- ---------- the filter at the edge of the glass, while a storm blows (sandstorm upgrades) ----------
local rim = new("ScreenGui", { Name = "GogglesRim", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = -15, Enabled = false }, playerGui)
local sides = {}
for _, side in { { UDim2.fromScale(1, 0.2), UDim2.fromScale(0, 0), 90 }, { UDim2.fromScale(1, 0.2), UDim2.fromScale(0, 0.8), -90 }, { UDim2.fromScale(0.13, 1), UDim2.fromScale(0, 0), 0 }, { UDim2.fromScale(0.13, 1), UDim2.fromScale(0.87, 0), 180 } } do
	local frame = new("Frame", { Size = side[1], Position = side[2], BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1 }, rim)
	new("UIGradient", { Rotation = side[3], Color = ColorSequence.new(G.Amber, G.Color), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 0.7), NumberSequenceKeypoint.new(1, 1) }) }, frame)
	table.insert(sides, frame)
end

local clock, shimmer, before = 0, 0, 0
RunService.Heartbeat:Connect(function(dt)
	clock += dt
	local storm = player:GetAttribute("StormStrength") or 0
	local level = if owns() then tier().storm else 0
	if storm > 0.5 and before <= 0.5 and level >= 1 then
		shimmer = 1 -- the storm begins: the coating flares up once
	end
	before = storm
	shimmer = math.max(0, shimmer - dt / 2.5)
	local seen = storm > 0.02 and level > 0
	if rim.Enabled ~= seen then
		rim.Enabled = seen
	end
	if seen then
		local strength = storm * ({ 0.05, 0.09, 0.14 })[level] + shimmer * 0.25 * storm
		for _, frame in sides do
			frame.BackgroundTransparency = 1 - strength * (1 + 0.15 * math.sin(os.clock() * 1.7))
		end
	end
	if clock < 0.1 then
		return
	end
	clock = 0
	local shown = owns() and not titleOpen() and playerGui:GetAttribute("ArtifactReveal") ~= true and playerGui:GetAttribute("Digging") ~= true
	if gui.Enabled ~= shown then
		gui.Enabled = shown
	end
	if shown then
		keyHint.Visible = UserInputService.KeyboardEnabled and player:GetAttribute("ForceMobileHud") ~= true and not waiting
		place()
		showWait()
	end
end)
