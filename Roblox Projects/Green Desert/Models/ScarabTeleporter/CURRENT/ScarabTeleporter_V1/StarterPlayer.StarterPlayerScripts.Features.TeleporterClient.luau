-- TeleporterClient (2026-12-30, owner's "Handheld Teleporter" sheet): the Scarab Teleporter on this screen.
--   1. in every player's hand: how it is held, the glowing glass, and the swing before a jump (first person: held in view)
--   2. the beam where somebody leaves and where they arrive   3. this player's list of places (click with it in hand)
-- The server (ServerScriptService.Teleporter) decides everything; this only draws and names a place.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers run none of this
local ContextActionService = game:GetService("ContextActionService")
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local T = require(Shared:WaitForChild("Teleporter"))
local Look = require(Shared:WaitForChild("Artifacts"):WaitForChild("ArtifactLook")) -- its ring, glow and sparkle pictures
local Theme = require(Shared:WaitForChild("Kits"):WaitForChild("Items"):WaitForChild("HotbarTheme"))
local remote = ReplicatedStorage:WaitForChild("GameEvents"):WaitForChild("Teleport")
local me = Players.LocalPlayer
local playerGui = me:WaitForChild("PlayerGui")
local new, tween = Theme.new, Theme.tween
local rad = math.rad
local DRAW_RANGE = 220

local function calm()
	return me:GetAttribute("ReducedEffects") == true
end
local function sound(id, volume, at)
	if id == "rbxassetid://0" then
		return
	end
	local holder = at
	if typeof(at) == "Vector3" then
		holder = new("Attachment", { WorldPosition = at }, workspace.Terrain)
	end
	local s = new("Sound", { SoundId = id, Volume = volume, RollOffMinDistance = 14, RollOffMaxDistance = 170, SoundGroup = SoundService:FindFirstChild("Effects") }, holder or SoundService)
	s:Play()
	Debris:AddItem(s, 5)
	if holder and holder ~= at then
		Debris:AddItem(holder, 5)
	end
end

-- ---------- 1. in the hand ----------
-- A pose: joints in degrees as in Staff.StaffAnim (x+ swings a limb forward, y+ turns left, z+ moves the right arm outwards);
-- Lean: the item's own lean against the player's facing (x+ top back, z+ top to the left); View / Tilt: first person only,
-- where the grip is from the camera (right, up, back) and how it leans there.
local NAMES = { "RightShoulder", "RightElbow", "LeftShoulder", "LeftElbow", "Waist", "Neck", "Lean", "View", "Tilt" }
local POSE = {
	hold = { { 38, 0, 7 }, { 46, 0, 0 }, { -3, 0, -6 }, { 9, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }, { 8, 0, 4 }, { 1.36, -1.86, -2.75 }, { 4, -8, 6 } },
	back = { { 58, -32, 62 }, { 74, 0, 0 }, { 26, 10, -16 }, { 34, 0, 0 }, { 3, -24, -3 }, { 0, 16, 0 }, { 24, 0, -46 }, { 2.2, -1.3, -2.5 }, { 22, -14, -44 } },
	across = { { 88, 34, -8 }, { 16, 0, 0 }, { -22, 0, -24 }, { 24, 0, 0 }, { -6, 26, 3 }, { 4, -14, 0 }, { -34, 0, 58 }, { -1.1, -1.6, -2.8 }, { -20, 12, 62 } },
	over = { { 142, 20, 4 }, { 40, 0, 0 }, { -12, 0, -26 }, { 22, 0, 0 }, { 2, 8, 0 }, { 14, -4, 0 }, { 6, 0, 16 }, { -0.15, -0.95, -2.6 }, { 4, 0, 20 } },
	high = { { 170, 0, 5 }, { 7, 0, 0 }, { -20, 0, -34 }, { 20, 0, 0 }, { 6, 0, 0 }, { 20, 0, 0 }, { 5, 0, 0 }, { 0.35, -0.9, -3.0 }, { -6, 0, 0 } },
}
local S = T.Swing
local SWING = { { 0, "hold" }, { S * 0.24, "back" }, { S * 0.34, "back" }, { S * 0.60, "across" }, { S * 0.80, "over" }, { S, "high" }, { S + T.Leap + 0.35, "high" }, { S + T.Leap + 0.8, "hold" } }
local SWING_END = SWING[#SWING][1]
local function mix(a, b, u)
	local out = {}
	for i, name in NAMES do
		local x, y = POSE[a][i], POSE[b][i]
		out[name] = Vector3.new(x[1] + (y[1] - x[1]) * u, x[2] + (y[2] - x[2]) * u, x[3] + (y[3] - x[3]) * u)
	end
	return out
end
local function sample(t)
	if not t or t >= SWING_END then
		local breath = math.sin(os.clock() * 1.7)
		local p = mix("hold", "hold", 0)
		p.View += Vector3.new(0, breath * 0.02, 0)
		p.RightShoulder += Vector3.new(breath * 1.2, 0, 0)
		return p, 0
	end
	local i = 1
	while SWING[i + 1] and SWING[i + 1][1] <= t do
		i += 1
	end
	local a, b = SWING[i], SWING[math.min(i + 1, #SWING)]
	local u = if b[1] > a[1] then (t - a[1]) / (b[1] - a[1]) else 0
	u = u * u * (3 - 2 * u)
	local weight = math.min(t / 0.12, 1) * math.clamp((SWING_END - t) / 0.35, 0, 1) -- how much of the rest of the body joins in
	return mix(a[2], b[2], u), weight
end
local function turn(v)
	return CFrame.Angles(rad(v.X), rad(v.Y), rad(v.Z))
end

-- the character's joints by name (older Motor6D and newer AnimationConstraint rigs), as in StaffControl
local function joints(character)
	local list = {}
	for _, d in character:GetDescendants() do
		if d:IsA("Motor6D") and d.Part0 and d.Part1 then
			list[d.Name] = { joint = d, c0 = d.C0, c1 = d.C1 }
		elseif d:IsA("AnimationConstraint") and d.Attachment0 and d.Attachment1 then
			list[d.Name] = { joint = d, c0 = d.Attachment0.CFrame, c1 = d.Attachment1.CFrame }
		end
	end
	return if list.RightShoulder and list.RightElbow and list.RightWrist and list.Root and list.Waist then list else nil
end

local held = {} -- [tool] = state
local function detach(tool)
	local state = held[tool]
	if not state then
		return
	end
	held[tool] = nil
	for _, thing in state.things do
		thing:Destroy()
	end
	if state.pin and state.pin.Parent then
		state.pin.C0 = state.pinC0
	end
	if state.lens and state.lens.Parent then
		state.lens.Color = state.lensColor
	end
	if state.grip and state.grip.Parent and state.gripC0 then
		state.grip.C0 = state.gripC0
	end
end
local function attach(tool, owner)
	if held[tool] then
		return
	end
	local handle, lens, pin = tool:WaitForChild("Handle", 3), tool:WaitForChild("Lens", 3), tool:WaitForChild("Pin", 3)
	if not handle or not lens or not pin or tool.Parent ~= owner.Character or held[tool] then
		return
	end
	local joint = pin:FindFirstChild("Joint")
	local state = { owner = owner, handle = handle, lens = lens, lensColor = lens.Color, pin = joint, pinC0 = joint and joint.C0, phase = math.random() * 6, things = {}, lag = CFrame.new() }
	local span = lens.Size.X * 0.9
	state.light = new("PointLight", { Name = "PortalGlow", Color = T.Green, Range = 9, Brightness = 0.9, Shadows = false }, lens)
	state.spark = new("ParticleEmitter", { Name = "PortalDust", Texture = Look.Sparkle, Color = ColorSequence.new(T.Pale, T.Green), LightEmission = 1, LightInfluence = 0, Rate = 5, Lifetime = NumberRange.new(0.5, 1),
		Speed = NumberRange.new(0.4, 1.1), SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.13), NumberSequenceKeypoint.new(1, 0) }) }, lens)
	local up, down = new("Attachment", { Position = Vector3.new(0, span, 0) }, lens), new("Attachment", { Position = Vector3.new(0, -span * 0.6, 0) }, lens)
	state.trail = new("Trail", { Attachment0 = up, Attachment1 = down, Color = ColorSequence.new(T.Pale, T.Green), LightEmission = 1, LightInfluence = 0, Lifetime = 0.34, MinLength = 0.02, FaceCamera = false, Enabled = false,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) }) }, lens)
	state.things = { state.light, state.spark, state.trail, up, down }
	held[tool] = state
end
local function stateOf(player)
	for _, state in held do
		if state.owner == player then
			return state
		end
	end
	return nil
end

RunService.Stepped:Connect(function(_, dt)
	local camera = workspace.CurrentCamera
	for tool, state in held do
		local character = state.owner.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or tool.Parent ~= character or (camera.CFrame.Position - root.Position).Magnitude > DRAW_RANGE then
			continue
		end
		if state.rigOf ~= character or not state.joints or not state.joints.RightWrist.joint.Parent then
			state.joints, state.rigOf = joints(character), character
		end
		local J = state.joints
		if not J then
			continue
		end
		local p, weight = sample(state.swing and os.clock() - state.swing)
		for _, name in { "RightShoulder", "RightElbow" } do
			local joint = J[name].joint
			joint.Transform = turn(p[name])
		end
		for _, name in { "LeftShoulder", "LeftElbow", "Waist", "Neck" } do
			local j = J[name]
			if j and weight > 0 then
				j.joint.Transform = j.joint.Transform:Lerp(turn(p[name]), weight)
			end
		end
		-- the wrist that gives the item the lean the pose asks for
		local r = root.CFrame.Rotation
		for _, name in { "Root", "Waist", "RightShoulder", "RightElbow" } do
			local j = J[name]
			r = r * j.c0.Rotation * j.joint.Transform.Rotation * j.c1.Rotation:Inverse()
		end
		local hand = root.CFrame.Rotation * turn(p.Lean) * CFrame.Angles(math.pi / 2, 0, 0)
		local wrist = J.RightWrist
		wrist.joint.Transform = CFrame.new(wrist.joint.Transform.Position) * (wrist.c0.Rotation:Inverse() * r:Inverse() * hand * wrist.c1.Rotation)
	end
end)

RunService:BindToRenderStep("ScarabTeleporter", Enum.RenderPriority.Camera.Value + 2, function(dt)
	local camera, now = workspace.CurrentCamera, os.clock()
	for tool, state in held do
		local character = state.owner.Character
		if not character or tool.Parent ~= character or not state.handle.Parent then
			detach(tool)
			continue
		end
		local t = state.swing and now - state.swing
		if t and t >= SWING_END then
			state.swing, t = nil, nil
		end
		local p = sample(t)
		-- first person: the body is hidden, so it is held in view
		local hand = character:FindFirstChild("RightHand")
		local grip = hand and hand:FindFirstChild("RightGrip")
		if state.owner == me and grip and grip:IsA("JointInstance") then
			if state.grip ~= grip then
				state.grip, state.gripC0 = grip, grip.C0
			end
			if me:GetAttribute("ThirdPerson") ~= true then
				local eye = camera.CFrame
				state.lag = if state.eye then state.lag * eye:ToObjectSpace(state.eye) else CFrame.new()
				state.lag = state.lag:Lerp(CFrame.new(), 1 - math.exp(-dt * 14))
				state.eye = eye
				local x, y = state.lag:ToOrientation()
				local root = character:FindFirstChild("HumanoidRootPart")
				local speed = if root then math.min((root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude / 16, 1.3) else 0
				local bob = Vector3.new(math.sin(now * 8.5) * 0.05, -math.abs(math.cos(now * 8.5)) * 0.06, 0) * speed
				grip.C0 = hand.CFrame:ToObjectSpace(eye * CFrame.Angles(math.clamp(x, -0.12, 0.12) * 0.6, math.clamp(y, -0.16, 0.16) * 0.6, 0) * CFrame.new(p.View + bob) * turn(p.Tilt))
				state.inView = true
			elseif state.inView then
				state.inView = false
				grip.C0 = state.gripC0
			end
		end
		-- the glass breathes, the pin floats; both wake up in the swing
		local power = if t then math.clamp(t / T.Swing, 0, 1) * math.clamp((SWING_END - t) / 0.5, 0, 1) else 0
		local breath = 0.5 + 0.5 * math.sin(now * 2.1 + state.phase)
		state.lens.Color = state.lensColor:Lerp(T.Pale, breath * 0.05 + power * 0.55)
		state.light.Brightness = 0.35 + breath * 0.3 + power * 5
		state.light.Range = 9 + power * 9
		state.spark.Rate = 5 + power * 70
		state.trail.Enabled = t ~= nil and t > T.Swing * 0.2 and t < T.Swing + 0.1
		if state.pin and state.pin.Parent then
			state.pin.C0 = state.pinC0 * CFrame.new(0, math.sin(now * 2.6 + state.phase) * 0.035, 0)
		end
	end
end)

-- ---------- 2. the beam ----------
local function fade(from, to, k) -- see-through along a beam: strong at the ground, gone at the top; k = 0 shown .. 1 gone
	local a, b = from + (1 - from) * k, to + (1 - to) * k
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(0.6, (a + b) / 2), NumberSequenceKeypoint.new(1, 1) })
end
local function beam(where, arriving)
	local camera = workspace.CurrentCamera
	if (camera.CFrame.Position - where).Magnitude > DRAW_RANGE then
		return
	end
	local quiet = calm()
	local base = new("Part", { Name = "TeleportBeam", Size = Vector3.new(1, 0.05, 1), Transparency = 1, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, CFrame = CFrame.new(where + Vector3.new(0, 0.12, 0)) }, workspace)
	local columns = {}
	local function column(offset, height, width, from, color)
		local a, b = new("Attachment", { Position = offset }, base), new("Attachment", { Position = offset + Vector3.new(0, height, 0) }, base)
		local one = new("Beam", { Attachment0 = a, Attachment1 = b, FaceCamera = true, Segments = 1, Width0 = width, Width1 = width, Color = ColorSequence.new(color), LightEmission = 0.55, LightInfluence = 0, Brightness = 1.1, Transparency = fade(from, 1, 1) }, base)
		table.insert(columns, { beam = one, top = b, offset = offset, height = height, width = width, from = from })
	end
	column(Vector3.zero, 30, 6.5, 0.72, T.Green)
	column(Vector3.zero, 34, 2.4, 0.4, T.Green:Lerp(T.Pale, 0.55))
	for k = 1, if quiet then 4 else 9 do
		local a = k / 9 * math.pi * 2
		column(Vector3.new(math.cos(a), 0, math.sin(a)) * (2.3 + (k % 3) * 0.6), 9 + (k * 5) % 13, 0.28, 0.25, if k % 3 == 0 then T.Gold else T.Green:Lerp(T.Pale, 0.25))
	end
	-- rings on the ground
	for k = 0, 2 do
		local flat = new("Part", { Name = "Ring", Size = Vector3.new(2, 0.05, 2), Transparency = 1, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, CFrame = CFrame.new(where + Vector3.new(0, 0.14 + k * 0.03, 0)) }, base)
		local face = new("SurfaceGui", { Face = Enum.NormalId.Top, LightInfluence = 0, Brightness = 2.4, CanvasSize = Vector2.new(256, 256) }, flat)
		local picture = new("ImageLabel", { BackgroundTransparency = 1, Image = Look.Images.Ring, ImageColor3 = if k == 1 then T.Pale else T.Green, Size = UDim2.fromScale(1, 1) }, face)
		task.delay(k * 0.13, function()
			local size = 9 + k * 4
			tween(flat, 0.75, { Size = Vector3.new(size, 0.05, size) }, Enum.EasingStyle.Quart)
			tween(picture, 0.95, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
	end
	local dust = new("ParticleEmitter", { Texture = Look.Sparkle, Color = ColorSequence.new(T.Pale, T.Green), LightEmission = 1, LightInfluence = 0, Enabled = false, Lifetime = NumberRange.new(0.7, 1.5), Speed = NumberRange.new(9, 22),
		SpreadAngle = Vector2.new(16, 16), Drag = 1.5, EmissionDirection = Enum.NormalId.Top, Shape = Enum.ParticleEmitterShape.Cylinder, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) }) }, new("Part", { Name = "Dust", Size = Vector3.new(5, 0.4, 5), Transparency = 1, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CFrame = CFrame.new(where + Vector3.new(0, 0.4, 0)) }, base))
	dust:Emit(if quiet then 14 else 46)
	local light = new("PointLight", { Color = T.Green, Range = 26, Brightness = 0, Shadows = false }, new("Attachment", { Position = Vector3.new(0, 4, 0) }, base))
	sound(T.Sounds.Leap, if arriving then 0.5 else 0.75, where)
	local started = os.clock()
	local life = if arriving then 1.0 else 0.85
	local step
	step = RunService.RenderStepped:Connect(function()
		local t = os.clock() - started
		if t >= life then
			step:Disconnect()
			Debris:AddItem(base, 1.2)
			for _, one in columns do
				one.beam.Enabled = false
			end
			light.Brightness = 0
			return
		end
		local rise = 1 - (1 - math.min(t / 0.18, 1)) ^ 3
		local out = math.clamp((t - life * 0.4) / (life * 0.6), 0, 1)
		light.Brightness = 7 * rise * (1 - out)
		for i, one in columns do
			one.beam.Transparency = fade(one.from, 1, math.max(1 - rise, out))
			one.beam.Width0 = one.width * (1 - out * 0.75)
			one.beam.Width1 = one.beam.Width0
			one.top.Position = one.offset + Vector3.new(0, one.height * (if i > 2 then 0.3 + rise * 0.7 + t * 0.5 else rise), 0)
		end
	end)
end

-- the traveller's own screen goes green for the moment of the jump
local veil = new("ScreenGui", { Name = "TeleportVeil", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 60, Enabled = false }, playerGui)
local sheet = new("Frame", { BackgroundColor3 = Color3.fromRGB(196, 255, 214), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, veil)
local grade = nil
local function clearVeil(seconds)
	tween(sheet, seconds, { BackgroundTransparency = 1 })
	if grade then
		tween(grade, seconds, { Brightness = 0, TintColor = Color3.new(1, 1, 1) })
		Debris:AddItem(grade, seconds + 0.1)
		grade = nil
	end
	task.delay(seconds + 0.05, function()
		if sheet.BackgroundTransparency > 0.99 then
			veil.Enabled = false
		end
	end)
end

-- ---------- 3. the list of places ----------
local C = Theme.Colors
local WIDTH, ROW = 430, 62
local gui = new("ScreenGui", { Name = "TeleportMenu", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
local away = new("TextButton", { Name = "Away", Text = "", BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.6, AutoButtonColor = false, Modal = true, Selectable = false, Size = UDim2.fromScale(1, 1) }, gui) -- Modal frees the mouse in first person
local frame = new("Frame", { Name = "Panel", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(WIDTH, 108 + #T.Places * (ROW + 8) + 34), ZIndex = 2 }, gui)
local size = new("UIScale", {}, frame)
Theme.fitPanel(Theme.panel(frame), 0.72)
new("TextButton", { Name = "Catch", Text = "", BackgroundTransparency = 1, Selectable = false, AutoButtonColor = false, Size = UDim2.fromScale(1, 1), ZIndex = 1 }, frame) -- a press on the panel is not a press beside it
Theme.text(frame, { Name = "Title", Text = "Where to?", TextSize = 38, Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 0, 42), ZIndex = 3 })
local under = Theme.text(frame, { Name = "Under", Text = "", TextSize = 19, TextColor3 = C.leaf, Position = UDim2.fromOffset(0, 60), Size = UDim2.new(1, 0, 0, 24), ZIndex = 3 })
local cross = new("TextButton", { Name = "Close", Text = "X", FontFace = Theme.Font, TextSize = 26, TextColor3 = C.white, BackgroundColor3 = Color3.fromRGB(196, 48, 40), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14), Size = UDim2.fromOffset(44, 44), ZIndex = 4 }, frame)
new("UICorner", { CornerRadius = UDim.new(0, 12) }, cross)
new("UIStroke", { Color = C.ink, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, cross)
local rows = {}
for index, place in T.Places do
	local button = new("TextButton", { Name = place.id, Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.fromRGB(14, 62, 38), BorderSizePixel = 0, Position = UDim2.fromOffset(22, 96 + (index - 1) * (ROW + 8)), Size = UDim2.new(1, -44, 0, ROW), ZIndex = 3 }, frame)
	new("UICorner", { CornerRadius = UDim.new(0, 14) }, button)
	local line = new("UIStroke", { Color = Color3.fromRGB(196, 146, 52), Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, button)
	local disc = new("Frame", { BackgroundColor3 = Color3.fromRGB(232, 176, 66), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(38, 38), ZIndex = 4 }, button)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, disc)
	new("UIStroke", { Color = Color3.fromRGB(92, 54, 12), Thickness = 2 }, disc)
	local number = new("TextLabel", { BackgroundTransparency = 1, FontFace = Theme.Font, Text = tostring(index), TextSize = 25, TextColor3 = Color3.fromRGB(74, 42, 8), Size = UDim2.fromScale(1, 1), ZIndex = 5 }, disc)
	new("ImageLabel", { BackgroundTransparency = 1, Image = place.icon, ScaleType = Enum.ScaleType.Fit, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 60, 0.5, 0), Size = UDim2.fromOffset(48, 48), ZIndex = 4 }, button)
	local name = Theme.text(button, { Name = "Place", Text = place.name, TextSize = 25, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(118, 0), Size = UDim2.new(1, -126, 1, 0), ZIndex = 4 })
	local here = Theme.text(button, { Name = "Here", Text = "You are here", TextSize = 15, TextColor3 = C.leaf, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, 118, 1, -22), Size = UDim2.new(1, -126, 0, 16), Visible = false, ZIndex = 4 })
	local push = new("UIScale", {}, button)
	local function lit(on)
		tween(button, 0.12, { BackgroundColor3 = if on then Color3.fromRGB(28, 112, 62) else Color3.fromRGB(14, 62, 38) })
		tween(line, 0.12, { Color = if on then Color3.fromRGB(255, 218, 110) else Color3.fromRGB(196, 146, 52) })
		tween(push, 0.12, { Scale = if on then 1.025 else 1 })
	end
	button.MouseEnter:Connect(function() lit(true) end)
	button.MouseLeave:Connect(function() lit(false) end)
	button.SelectionGained:Connect(function() lit(true) end)
	button.SelectionLost:Connect(function() lit(false) end)
	rows[index] = { button = button, name = name, here = here, number = number, place = place }
end
local footer = Theme.text(frame, { Name = "Footer", Text = "", TextSize = 16, TextColor3 = C.pale, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -12), Size = UDim2.new(1, 0, 0, 20), ZIndex = 3 })

local toolInHand, chosen = nil, false
local KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five }
local function close()
	if not gui.Enabled then
		return
	end
	gui.Enabled = false
	ContextActionService:UnbindAction("TeleportPick")
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then
		GuiService.SelectedObject = nil
	end
end
local function pick(index)
	local row = rows[index]
	if not row or not gui.Enabled or chosen then
		return
	end
	local at = toolInHand and toolInHand:GetAttribute("ReadyAt")
	if at and at > workspace:GetServerTimeNow() then
		return -- the line under the title counts it down
	end
	chosen = true
	close()
	remote:FireServer(row.place.id)
	task.delay(0.6, function()
		chosen = false
	end)
end
local function refresh()
	local at = toolInHand and toolInHand:GetAttribute("ReadyAt")
	local left = if at then at - workspace:GetServerTimeNow() else 0
	under.Text = if left > 0 then `Ready in {math.ceil(left)} s` else "Pick a place and swing!"
	under.TextColor3 = if left > 0 then C.low else C.leaf
	for _, row in rows do
		row.name.TextTransparency = if left > 0 then 0.45 else 0
		local here = row.place.id ~= "Colosseum" and me:GetAttribute("CurrentArea") == row.place.id
		row.here.Visible = here
		row.name.Position = UDim2.fromOffset(118, if here then -8 else 0)
	end
end
local function open()
	local state = toolInHand and held[toolInHand]
	if gui.Enabled or chosen or (state and state.swing) or me:GetAttribute("OnTitle") == true or me:GetAttribute("InIntro") == true then
		return
	end
	local view = workspace.CurrentCamera.ViewportSize
	local fit = math.min(1.15, view.Y * 0.86 / frame.Size.Y.Offset, view.X * 0.92 / WIDTH)
	refresh()
	local pad = UserInputService:GetLastInputType().Name:find("Gamepad", 1, true) ~= nil
	footer.Text = if pad then "A to go, B to close" elseif UserInputService.KeyboardEnabled then "Click a place or press 1 to 5" else "Tap a place"
	gui.Enabled = true
	size.Scale = fit * 0.8
	tween(size, 0.22, { Scale = fit }, Enum.EasingStyle.Back)
	Theme.sound("Lift")
	-- 1 to 5 pick a place while the list is open (they would change the item in hand otherwise); B closes it
	ContextActionService:BindActionAtPriority("TeleportPick", function(_, phase, input)
		if phase == Enum.UserInputState.Begin then
			local index = table.find(KEYS, input.KeyCode)
			if index then
				pick(index)
			else
				close()
			end
		end
		return Enum.ContextActionResult.Sink
	end, false, 4000, Enum.KeyCode.ButtonB, table.unpack(KEYS))
	if pad then
		GuiService.SelectedObject = rows[1].button
	end
end
for index, row in rows do
	row.button.Activated:Connect(function()
		pick(index)
	end)
end
away.Activated:Connect(close)
cross.Activated:Connect(close)
task.spawn(function()
	while true do
		task.wait(0.2)
		if gui.Enabled then
			if not toolInHand or toolInHand.Parent ~= me.Character then
				close()
			else
				refresh()
			end
		end
	end
end)

-- ---------- wiring ----------
local clicking = {}
local function isTeleporter(thing)
	return thing:IsA("Tool") and thing:GetAttribute("Teleporter") == true
end
local function watchPlayer(player)
	local function onCharacter(character)
		local function added(child)
			if not isTeleporter(child) then
				return
			end
			task.spawn(attach, child, player)
			if player == me then
				toolInHand = child
				if not clicking[child] then
					clicking[child] = true
					child.Activated:Connect(open)
					child.Destroying:Connect(function()
						clicking[child] = nil
					end)
				end
			end
		end
		character.ChildAdded:Connect(added)
		character.ChildRemoved:Connect(function(child)
			detach(child)
			if player == me and child == toolInHand then
				toolInHand = nil
				close()
			end
		end)
		for _, child in character:GetChildren() do
			added(child)
		end
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		onCharacter(player.Character)
	end
end
Players.PlayerAdded:Connect(watchPlayer)
for _, player in Players:GetPlayers() do
	watchPlayer(player)
end

remote.OnClientEvent:Connect(function(what, player, where)
	if what == "no" then
		return -- GameUI shows why
	end
	if typeof(player) ~= "Instance" then
		return
	end
	if what == "swing" then
		local state = stateOf(player)
		if state then
			state.swing = os.clock()
			sound(T.Sounds.Swing, 0.6, state.handle)
		end
	elseif what == "stop" then
		local state = stateOf(player)
		if state then
			state.swing = nil
		end
	elseif what == "leave" and typeof(where) == "Vector3" then
		beam(where, false)
		if player == me then
			veil.Enabled = true
			grade = new("ColorCorrectionEffect", { Name = "TeleportGrade" }, Lighting)
			tween(grade, T.Leap, { Brightness = 0.12, TintColor = Color3.fromRGB(180, 255, 205) })
			tween(sheet, T.Leap * 0.95, { BackgroundTransparency = if calm() then 0.35 else 0.04 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(3, function() -- never leave the screen green if no arrival comes
				if sheet.BackgroundTransparency < 0.9 then
					clearVeil(0.3)
				end
			end)
		end
	elseif what == "arrive" and typeof(where) == "Vector3" then
		beam(where, true)
		if player == me then
			local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
			if root then -- the view turns with them, toward the sight of the place
				local camera = workspace.CurrentCamera
				task.defer(function()
					local eye = camera.CFrame.Position
					camera.CFrame = CFrame.lookAlong(eye, root.CFrame.LookVector)
				end)
			end
			clearVeil(0.7)
		end
	end
end)
