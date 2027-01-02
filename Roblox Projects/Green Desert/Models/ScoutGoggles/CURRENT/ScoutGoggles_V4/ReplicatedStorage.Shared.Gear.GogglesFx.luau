-- GogglesFx (screens, 2027-01-01, owner's board "Scout Goggles"): everything the goggles draw.
--   GogglesFx.pulse(centre, radius, calm)            the scan ring: two rings that run out as far as the scan sees
--   GogglesFx.patches.show(list, seconds)            dry ground glows for a moment (one scan)
--   GogglesFx.patches.keep(list)                     scan mode: the same patches stay lit, new ones fade in, done ones out
--   GogglesFx.patches.clear()
--   GogglesFx.far(position, seconds)                 one tall pillar on dry ground far away
--   GogglesFx.ping(place, info) -> stop()            the artifact ping: a narrow beam strikes the mound
--   GogglesFx.wear(character, state)                 the lenses of anybody near: glow, scan light, the little round timer
-- Numbers: Shared.Gear.GearConfig (Goggles). Nothing here decides anything; the server does (Gear.GearServer).
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local Gear = require(script.Parent:WaitForChild("GearConfig"))
local G = Gear.Goggles
local UP = Vector3.yAxis
local player = Players.LocalPlayer

local Fx = {}
local folder = workspace:FindFirstChild("GogglesGlow") or Instance.new("Folder")
folder.Name = "GogglesGlow"
folder.Parent = workspace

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
local function keys(...)
	local t, a = {}, { ... }
	for i = 1, #a, 2 do
		table.insert(t, NumberSequenceKeypoint.new(a[i], a[i + 1]))
	end
	return NumberSequence.new(t)
end
local function calm()
	return player:GetAttribute("ReducedEffects") == true
end

-- ---------- pictures lying on the ground ----------
local function sheet(cf, size, image, color, onTop)
	local part = new("Part", { Name = "Sheet", Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Transparency = 1, Size = Vector3.new(size, 0.1, size), CFrame = cf }, folder)
	local face = new("SurfaceGui", { Face = Enum.NormalId.Top, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(256, 256), LightInfluence = 0, Brightness = 2.2, AlwaysOnTop = onTop, Active = false, MaxDistance = 1000 }, part)
	local picture = new("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = image, ImageColor3 = color, ImageTransparency = 1 }, face)
	return part, picture
end
local FADE = keys(0, 0.1, 0.35, 0.45, 1, 1)
local function pillar(part, height)
	local low = new("Attachment", {}, part)
	local high = new("Attachment", {}, part)
	high.WorldPosition = part.Position + UP * height
	return new("Beam", { Attachment0 = low, Attachment1 = high, FaceCamera = true, Segments = 1, Width0 = 0, Width1 = 0, LightEmission = 1, LightInfluence = 0, Brightness = 2, Color = ColorSequence.new(G.White, G.Color), Transparency = FADE }, part)
end
local function lie(position, normal)
	local up = normal or UP
	local side = up:Cross(Vector3.new(math.cos(position.X), 0.01, math.sin(position.Z))).Unit -- each patch turned its own way
	return CFrame.fromMatrix(position + up * 0.7, side, up)
end

function Fx.pulse(centre, radius, rings, strength)
	local sweep = radius / G.PulseSpeed
	for i = 1, rings do
		task.delay((i - 1) * 0.16, function()
			local part, picture = sheet(CFrame.new(centre), 6, G.Ring, G.Color, true)
			picture.ImageTransparency = 1 - (strength or 0.85) * (1 - (i - 1) * 0.35)
			tween(part, sweep, { Size = Vector3.new(radius * 2, 0.1, radius * 2) }, Enum.EasingStyle.Linear)
			tween(picture, sweep, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Once(function()
				part:Destroy()
			end)
		end)
	end
end

local lit = {} -- [key] = { part, picture, beam }
local Patches = {}
Fx.patches = Patches
local run = 0
local function keyOf(position)
	return math.floor(position.X / 4) * 100000 + math.floor(position.Z / 4)
end
local function out(item, seconds)
	tween(item.picture, seconds, { ImageTransparency = 1 })
	tween(item.beam, seconds, { Width0 = 0, Width1 = 0 })
	task.delay(seconds + 0.05, item.part.Destroy, item.part)
end
local function light(patch, height, width, wait, dim)
	local position, normal, size = patch[1], patch[2], patch[3]
	local part, picture = sheet(lie(position, normal), size, G.Marker, G.Color, false)
	local item = { part = part, picture = picture, beam = pillar(part, height) }
	task.delay(wait, function()
		tween(picture, 0.25, { ImageTransparency = dim })
		tween(item.beam, 0.35, { Width0 = width, Width1 = width * 0.5 }, Enum.EasingStyle.Back)
	end)
	return item
end
function Patches.clear(seconds)
	run += 1
	for key, item in lit do
		lit[key] = nil
		out(item, seconds or 0.3)
	end
end
function Patches.show(list, seconds, centre)
	Patches.clear(0.1)
	local mine = run
	for index, patch in list do
		local wait = math.min((patch[1] - centre).Magnitude / G.PulseSpeed, 1.6)
		lit[keyOf(patch[1])] = light(patch, if patch[3] > 20 then 15 else 11, if calm() and index % 2 == 0 then 0 else 0.7, wait, 0)
	end
	task.delay(seconds - 0.45, function()
		if run == mine then
			Patches.clear(0.4)
		end
	end)
end
function Patches.keep(list, centre)
	local there = {}
	for index, patch in list do
		local key = keyOf(patch[1])
		there[key] = true
		if not lit[key] then
			lit[key] = light(patch, 7, if calm() or index % 2 == 0 then 0 else 0.45, math.min((patch[1] - centre).Magnitude / G.PulseSpeed, 1.6), 0.45)
		end
	end
	for key, item in lit do
		if not there[key] then
			lit[key] = nil
			out(item, 0.5)
		end
	end
end
function Fx.far(position, seconds)
	local item = light({ position, nil, 20 }, 170, 6, 0.6, 0)
	task.delay(seconds, out, item, 0.4)
end

-- ---------- the artifact ping ----------
-- A beam's picture is soft at all four sides; of it only the middle is used along the beam, so it is as bright all the way up.
local function shaft(a, b, width, color, clear, bright)
	local beam = new("Beam", { Attachment0 = a, Attachment1 = b, FaceCamera = true, Segments = 10, Width0 = width, Width1 = width * 0.8, Texture = G.Glow, TextureMode = Enum.TextureMode.Wrap, TextureLength = 2000, TextureSpeed = 0, LightEmission = 1, LightInfluence = 0, Brightness = bright, Color = ColorSequence.new(color), Transparency = clear }, a.Parent)
	beam:SetTextureOffset(0.44)
	return beam
end
function Fx.ping(place, info)
	local P = G.Ping
	local reduced = calm()
	-- (2027-01-01) the beam has its rarity's colour, and a pale one amber, so it is never taken for the blue light over dry ground
	local tint = info.color or G.Color
	if select(2, tint:ToHSV()) < 0.25 then
		tint = G.Amber
	end
	local deep = tint:Lerp(Color3.new(tint.R * 0.5, tint.G * 0.5, tint.B * 0.5), 0.6)
	local root = new("Part", { Name = "ArtifactPing", Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Transparency = 1, Size = Vector3.one, CFrame = CFrame.new(place) }, folder)
	local foot, top = new("Attachment", { Position = UP * P.Height }, root), new("Attachment", { Position = UP * P.Height }, root)
	-- layers, from the white core to the faint wide glow
	local layers = {}
	for _, l in { { 0.55, G.White, keys(0, 0, 0.8, 0.1, 1, 1), 4 }, { 1.7, tint, keys(0, 0.1, 0.8, 0.25, 1, 1), 2.6 }, { 4.2, deep, keys(0, 0.45, 0.7, 0.6, 1, 1), 1.6 }, { 9.5, deep, keys(0, 0.8, 0.5, 0.86, 1, 1), 1 } } do
		local beam = shaft(foot, top, l[1], l[2], l[3], l[4])
		beam.LightEmission = if l[1] < 1 then 1 else 0.55 -- coloured by day too: light alone is white on a bright sky
		table.insert(layers, { beam = beam, width = l[1] })
	end
	-- two threads of light that wind down round it
	local threads = {}
	if not reduced then
		for i = 1, 2 do
			local a, b = new("Attachment", {}, root), new("Attachment", { Position = UP * 46 }, root)
			threads[i] = { a, b, new("Beam", { Attachment0 = a, Attachment1 = b, CurveSize0 = 8, CurveSize1 = -8, Segments = 24, Width0 = 0.28, Width1 = 0.05, FaceCamera = true, LightEmission = 1, LightInfluence = 0, Brightness = 3, Color = ColorSequence.new(G.White, tint), Transparency = keys(0, 0.1, 1, 1), Enabled = false }, root) }
		end
	end
	local mark, face = sheet(CFrame.new(place + UP * 0.35), 9, G.Target, tint, false)
	local halo, haloFace = sheet(CFrame.new(place + UP * 0.3), 15, G.Glow, tint, false)
	local lamp = new("PointLight", { Color = tint, Range = 26, Brightness = 0, Shadows = false }, root)
	local function emitter(props)
		props.Enabled, props.LightEmission, props.LightInfluence = false, 1, 0
		return new("ParticleEmitter", props, root)
	end
	local rise = emitter({ Texture = G.Spark, Color = ColorSequence.new(G.White, tint), Rate = if reduced then 4 else 14, Lifetime = NumberRange.new(1.2, 2.4), Speed = NumberRange.new(3, 7), SpreadAngle = Vector2.new(10, 10), EmissionDirection = Enum.NormalId.Top, Size = keys(0, 0, 0.2, 0.34, 1, 0), Shape = Enum.ParticleEmitterShape.Disc })
	local burst = emitter({ Texture = G.Spark, Color = ColorSequence.new(G.White, tint), Rate = 0, Lifetime = NumberRange.new(0.5, 1.1), Speed = NumberRange.new(10, 26), SpreadAngle = Vector2.new(75, 75), EmissionDirection = Enum.NormalId.Top, Drag = 3, Size = keys(0, 0.7, 1, 0) })
	local board = new("BillboardGui", { Name = "PingTag", Adornee = root, AlwaysOnTop = true, LightInfluence = 0, Size = UDim2.fromOffset(230, 62), StudsOffsetWorldSpace = UP * 7, MaxDistance = P.Reach * 2, Enabled = false }, folder)
	local function words(y, size, color)
		local label = new("TextLabel", { BackgroundTransparency = 1, FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json"), TextColor3 = color, TextSize = size, Text = "", Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, size + 4) }, board)
		new("UIStroke", { Color = Color3.fromRGB(4, 20, 30), Thickness = 2 }, label)
		return label
	end
	local name, away = words(0, 24, info.color or G.White), words(28, 22, G.White)
	name.Text = `{info.rarityName} artifact`

	local alive, t, struck = true, 0, false
	local link
	local function stop()
		if not alive then
			return
		end
		alive = false
		rise.Enabled = false
		board:Destroy()
		for _, l in layers do
			tween(l.beam, 0.7, { Width0 = 0, Width1 = 0 })
		end
		for _, th in threads do
			th[3].Enabled = false
		end
		tween(face, 0.6, { ImageTransparency = 1 })
		tween(haloFace, 0.6, { ImageTransparency = 1 })
		tween(lamp, 0.6, { Brightness = 0 })
		task.delay(2.4, function()
			link:Disconnect()
			root:Destroy()
			mark:Destroy()
			halo:Destroy()
		end)
	end
	link = RunService.RenderStepped:Connect(function(dt)
		t += dt
		local fall = math.min(t / P.Strike, 1)
		foot.Position = UP * P.Height * (1 - fall * fall)
		if fall >= 1 and not struck then
			struck = true
			burst:Emit(if reduced then 12 else 60)
			rise.Enabled = alive
			lamp.Brightness = 9
			tween(lamp, 0.9, { Brightness = 2.4 })
			board.Enabled = alive
			for _, th in threads do
				th[3].Enabled = true
			end
			for i = 1, if reduced then 1 else 3 do
				task.delay((i - 1) * 0.18, Fx.pulse, place + UP * 0.4, 10 + i * 7, 1, 0.9)
			end
			mark.Size = Vector3.new(22, 0.1, 22)
			tween(mark, 0.45, { Size = Vector3.new(9, 0.1, 9) }, Enum.EasingStyle.Back)
			tween(face, 0.25, { ImageTransparency = 0 })
			tween(haloFace, 0.3, { ImageTransparency = 0.25 })
		end
		if not alive then
			return
		end
		local flare = if struck then 1 + 1.6 * math.exp(-(t - P.Strike) * 5) else 1
		local far = math.clamp((workspace.CurrentCamera.CFrame.Position - place).Magnitude / 110, 1, 4.5) -- wider from afar, or it is a hair
		for i, l in layers do
			local w = l.width * far * flare * (1 + 0.06 * math.sin(t * (7 + i * 3)))
			l.beam.Width0, l.beam.Width1 = w, w * 0.8
		end
		mark.CFrame = CFrame.new(place + UP * 0.35) * CFrame.Angles(0, t * 0.7, 0)
		for i, th in threads do
			local a = t * 2.4 + i * math.pi
			th[1].Position = Vector3.new(math.cos(a), 0.05, math.sin(a)) * 2.2
			th[1].CFrame = CFrame.new(th[1].Position) * CFrame.Angles(0, -a, math.pi / 2)
			th[2].CFrame = CFrame.new(-math.cos(a) * 1.4, 46, -math.sin(a) * 1.4) * CFrame.Angles(0, -a, math.pi / 2)
		end
		local character = player.Character
		local body = character and character:FindFirstChild("HumanoidRootPart")
		if body then
			away.Text = `{math.floor((body.Position - place).Magnitude + 0.5)} studs`
		end
	end)
	local seconds = info.seconds or P.Seconds
	if seconds < math.huge then
		task.delay(seconds, stop)
	end
	return stop
end

-- ---------- the goggles on a head ----------
local worn = {} -- [character] = state
local function partsOf(character)
	local wrap = character:FindFirstChild("ScoutGoggleWrap")
	local handle = wrap and wrap:FindFirstChild("Handle")
	if not handle then
		return nil
	end
	local glow = {}
	for _, part in handle:GetChildren() do
		if part:IsA("MeshPart") then
			local skin = part:FindFirstChildOfClass("SurfaceAppearance")
			if skin and part:GetAttribute("Glow") then
				table.insert(glow, { skin, part:GetAttribute("Glow"), part.Name })
			end
		end
	end
	return handle, glow
end
-- flash: 0 to 1 and dies away; on: scan mode
local function hold(character)
	local w = worn[character]
	if w then
		return w
	end
	w = { flash = 0, t = math.random() * 5 }
	worn[character] = w
	return w
end
function Fx.flash(character, strength)
	hold(character).flash = strength or 1
end
-- the little round timer beside the lenses (from the first upgrade on)
function Fx.timer(character, seconds)
	local handle = partsOf(character)
	if not handle then
		return
	end
	local board = new("BillboardGui", { Name = "GogglesTimer", Adornee = handle, LightInfluence = 0, Brightness = 2, Size = UDim2.fromScale(0.9, 0.9), StudsOffset = Vector3.new(1.35, 0.55, 0), MaxDistance = 60 }, folder)
	local ring = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(0.86, 0.86), Position = UDim2.fromScale(0.07, 0.07) }, board)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, ring)
	local edge = new("UIStroke", { Color = G.Color, Thickness = 3 }, ring)
	local cut = new("UIGradient", { Rotation = -90, Transparency = keys(0, 0, 0.499, 0, 0.5, 0.75, 1, 0.75) }, edge)
	local label = new("TextLabel", { BackgroundTransparency = 1, FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json"), TextColor3 = G.White, TextScaled = true, Text = `{math.floor(seconds + 0.5)}s`, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.62, 0.42) }, ring)
	tween(cut, 1.5, { Rotation = 270 }, Enum.EasingStyle.Linear)
	task.delay(1.2, function()
		tween(edge, 0.35, { Transparency = 1 })
		tween(label, 0.35, { TextTransparency = 1 })
		task.delay(0.4, board.Destroy, board)
	end)
end

local function dropScan(w)
	if w.scan then
		for _, thing in w.scan do
			if typeof(thing) == "Instance" then
				thing:Destroy()
			end
		end
		w.scan = nil
	end
end
local function scanLight(w, handle)
	if w.scan and w.scan.from.Parent == handle then
		return
	end
	dropScan(w)
	local from = new("Attachment", { Name = "ScanFrom", Position = Vector3.new(0, 0.1, -0.75) * (if handle:FindFirstChild("Frame") then handle.Frame.Size.Y / 0.453 else 1) }, handle)
	local to = new("Attachment", { Name = "ScanTo" }, handle)
	w.scan = {
		from = from, to = to,
		cone = new("Beam", { Name = "ScanCone", Attachment0 = from, Attachment1 = to, FaceCamera = true, Segments = 1, Width0 = 0.5, Width1 = 7, Texture = G.Glow, TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 0, LightEmission = 1, LightInfluence = 0, Brightness = 1, Color = ColorSequence.new(G.White, G.Color), Transparency = keys(0, 0.55, 0.3, 0.72, 1, 1) }, handle),
		lamp = new("SpotLight", { Name = "ScanLamp", Color = G.Color, Face = Enum.NormalId.Front, Angle = 62, Range = 30, Brightness = 1.4, Shadows = false }, handle),
	}
end

RunService.RenderStepped:Connect(function(dt)
	local eye = workspace.CurrentCamera.CFrame.Position
	for character, w in worn do
		if not character.Parent then
			dropScan(w)
			worn[character] = nil
			continue
		end
		w.look = (w.look or 0) - dt
		if w.look <= 0 then
			w.look = 0.5
			w.handle, w.glow = partsOf(character)
			w.near = w.handle ~= nil and (w.handle.Position - eye).Magnitude < 110
			w.on = character:GetAttribute("ScanMode") == true
			if w.handle and w.near and w.on then
				scanLight(w, w.handle)
			else
				dropScan(w)
			end
		end
		if w.near and w.handle and w.handle.Parent then
			w.t += dt
			w.flash = math.max(0, w.flash - dt / 1.6)
			local breathe = if calm() then 0 else math.sin(w.t * 2.2)
			for _, g in w.glow do
				local k = if g[3] == "Iris" or g[3] == "Core2" then 1 + 0.10 * breathe + (if w.on then 0.35 + 0.25 * math.sin(w.t * 5) else 0) elseif g[3] == "Core4" then 1 + 0.25 * math.sin(w.t * 3.1) else 1
				g[1].EmissiveStrength = g[2] * (k + w.flash * 2.5)
			end
			if w.scan then
				local a = if calm() then 0 else math.sin(w.t * 1.3) * 0.42
				w.scan.to.Position = w.scan.from.Position + Vector3.new(math.sin(a), -0.16, -math.cos(a)) * 17
				local seen = w.handle.LocalTransparencyModifier < 0.5
				w.scan.cone.Enabled = seen
				w.scan.lamp.Brightness = 1.2 + 0.3 * breathe
			end
		end
	end
end)
function Fx.watch(character)
	hold(character)
end

return Fx
