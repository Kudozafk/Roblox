-- MilestoneShow (2027-01-01, owner): what this screen shows when the desert reaches 15, 25, 35, 50, 75 and 100% (Shared.Milestones
-- has the numbers and words, ServerScriptService.Milestones gives the rewards):
--   a banner with the percentage, the road to 100% and what everyone gets; a burst of green around every player; fireworks at
--   50% and a whole minute of them at 100%; and the green aura of everyone with 3x watering power.
-- A banner waits for the title screen, a film, an artifact scene or an area's own banner. With ReducedEffects: small bursts, a few
-- soft shells, a calm aura.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers run none of this
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Mile = require(Shared:WaitForChild("Milestones"))
local WaterConfig = require(Shared.Water.Config)
local Fireworks = require(Shared.World:WaitForChild("Fireworks"))
local HudIcons = require(Shared.UI.HudIcons)
local Gear = require(Shared:WaitForChild("Gear"):WaitForChild("GearConfig"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local rgb = Color3.fromRGB
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")
local INK, PANEL, PALE, MIST = rgb(6, 30, 16), rgb(12, 52, 30), rgb(255, 255, 255), rgb(196, 236, 196)
local GREEN, GREENLIGHT = rgb(72, 220, 96), rgb(206, 255, 170)
local STAR, RING, GLOW = "rbxasset://textures/particles/sparkles_main.dds", "rbxassetid://86633944426057", "rbxassetid://85572975361478"
local LEAF = "rbxassetid://79374476539571"
-- light alone vanishes against bright sand, so by day the sparks are solid colour
local function glow()
	local hour = game:GetService("Lighting").ClockTime
	return if hour > 6.2 and hour < 17.8 then 0.12 else 0.75
end

local function make(class, props, parent)
	local thing = Instance.new(class)
	for key, value in props do
		thing[key] = value
	end
	thing.Parent = parent
	return thing
end
local function tween(thing, seconds, goal, style, direction)
	local t = TweenService:Create(thing, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end
local function curve(...)
	local points = {}
	for _, p in { ... } do
		table.insert(points, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0))
	end
	return NumberSequence.new(points)
end
local function calm()
	return player:GetAttribute("ReducedEffects") == true
end
local function sound(name, speed)
	local sfx = SoundService:FindFirstChild("Sfx")
	local found = sfx and sfx:FindFirstChild(name)
	if found then
		local copy = found:Clone()
		copy.PlaybackSpeed *= speed or 1
		copy.Parent = SoundService
		copy:Play()
		Debris:AddItem(copy, 8)
	end
end

-- ---------- the banner ----------
local screen = make("ScreenGui", { Name = "MilestoneShow", ResetOnSpawn = false, DisplayOrder = 26, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
local W, H = 980, 372

local function banner(entry, rewards, seconds)
	screen:ClearAllChildren()
	local view = workspace.CurrentCamera.ViewportSize
	local full = math.min(math.clamp(view.Y / 1100, 0.5, 1.15), (view.X - 20) / W)
	local top = 150 * math.clamp(view.Y / 1080, 0.5, 1.2)
	local card = make("CanvasGroup", { Name = "Banner", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, top - 60), Size = UDim2.fromOffset(W, H), GroupTransparency = 1 }, screen)
	local scale = make("UIScale", { Scale = full * 0.86 }, card)
	local panel = make("Frame", { Name = "Panel", BackgroundColor3 = PALE, BorderSizePixel = 0, Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -16), ClipsDescendants = true }, card)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(20, 86, 46), rgb(7, 34, 20)) }, panel)
	make("UICorner", { CornerRadius = UDim.new(0, 26) }, panel)
	local edge = make("UIStroke", { Color = PALE, Thickness = 5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, panel)
	local shine = make("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, entry.color), ColorSequenceKeypoint.new(0.5, rgb(255, 255, 240)), ColorSequenceKeypoint.new(1, entry.color) }) }, edge)
	tween(shine, seconds, { Rotation = 720 }, Enum.EasingStyle.Linear)
	-- light behind the number
	local glow = make("ImageLabel", { BackgroundTransparency = 1, Image = GLOW, ImageColor3 = entry.color, ImageTransparency = 0.45, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 74), Size = UDim2.fromOffset(880, 300) }, panel)
	tween(glow, 1.4, { ImageTransparency = 0.68 }, Enum.EasingStyle.Sine)

	local function words(parent, str, size, at, box, colour, thick, props)
		local label = make("TextLabel", { BackgroundTransparency = 1, FontFace = FONT, Text = str, TextSize = size, TextColor3 = colour, Position = at, Size = box, ZIndex = 3 }, parent)
		make("UIStroke", { Color = INK, Thickness = thick }, label)
		for key, value in props or {} do
			label[key] = value
		end
		return label
	end
	local title = words(panel, entry.title, 66, UDim2.fromOffset(0, 16), UDim2.new(1, 0, 0, 74), PALE, 5)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(255, 255, 240), entry.color) }, title)
	local beat = make("UIScale", { Scale = 0.5 }, title)
	tween(beat, 0.55, { Scale = 1 }, Enum.EasingStyle.Back)
	words(panel, entry.line, 29, UDim2.fromOffset(0, 90), UDim2.new(1, 0, 0, 34), MIST, 3)

	-- the road: a mark for every milestone, filled up to this one
	local road = make("Frame", { Name = "Road", BackgroundColor3 = INK, BorderSizePixel = 0, Position = UDim2.fromOffset(60, 150), Size = UDim2.new(1, -120, 0, 16), ZIndex = 2 }, panel)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, road)
	local before = 0
	for _, other in Mile.List do
		if other.at < entry.at then
			before = other.at
		end
	end
	local fill = make("Frame", { BackgroundColor3 = PALE, BorderSizePixel = 0, Size = UDim2.fromScale(before / 100, 1), ZIndex = 2 }, road)
	make("UIGradient", { Color = ColorSequence.new(GREEN, entry.color) }, fill)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
	tween(fill, 1.2, { Size = UDim2.fromScale(entry.at / 100, 1) }, Enum.EasingStyle.Quint)
	for _, other in Mile.List do
		local lit, now = other.at < entry.at, other.at == entry.at
		local dot = make("Frame", { BackgroundColor3 = if lit then GREEN else rgb(44, 78, 56), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(other.at / 100, 0.5), Size = UDim2.fromOffset(28, 28), ZIndex = 3 }, road)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
		make("UIStroke", { Color = INK, Thickness = 3 }, dot)
		words(road, tostring(other.at), 19, UDim2.new(other.at / 100, -30, 0, 20), UDim2.fromOffset(60, 22), if lit or now then PALE else rgb(132, 164, 140), 2)
		if now then
			task.delay(0.9, function()
				if dot.Parent then
					dot.BackgroundColor3 = entry.color
					dot.Size = UDim2.fromOffset(60, 60)
					tween(dot, 0.6, { Size = UDim2.fromOffset(38, 38) }, Enum.EasingStyle.Bounce)
				end
			end)
		end
	end

	-- what everyone gets
	local wide = if #rewards == 1 then 500 else 424
	for index, item in rewards do
		local x = (index - (#rewards + 1) / 2) * (wide + 24)
		local plate = make("Frame", { Name = "Reward", BackgroundColor3 = PANEL, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, x, 0, 274), Size = UDim2.fromOffset(wide, 124), ZIndex = 2 }, panel)
		make("UICorner", { CornerRadius = UDim.new(0, 20) }, plate)
		make("UIStroke", { Color = entry.color, Thickness = 3 }, plate)
		local image = if item[1] == "Cloak" then Gear.Cloak.Icon else "rbxassetid://" .. HudIcons[item[1]]
		make("ImageLabel", { BackgroundTransparency = 1, Image = image, ScaleType = Enum.ScaleType.Fit, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(104, 104), ZIndex = 3 }, plate)
		words(plate, item[2], 31, UDim2.fromOffset(126, 14), UDim2.new(1, -138, 0, 58), PALE, 3, { TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, TextScaled = true })
		make("UITextSizeConstraint", { MaxTextSize = 31, MinTextSize = 14 }, plate:FindFirstChildOfClass("TextLabel"))
		words(plate, item[3], 27, UDim2.fromOffset(126, 78), UDim2.new(1, -138, 0, 30), entry.color, 3, { TextXAlignment = Enum.TextXAlignment.Left })
		local pop = make("UIScale", { Scale = 0 }, plate)
		task.delay(0.75 + index * 0.25, tween, pop, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	end

	-- leaves that fall through the panel
	if not calm() then
		for _ = 1, 16 do
			local size = math.random(20, 42)
			local leaf = make("ImageLabel", { BackgroundTransparency = 1, Image = LEAF, ImageTransparency = 0.35, Position = UDim2.new(math.random(), 0, 0, -50), Rotation = math.random(0, 360), Size = UDim2.fromOffset(size, size), ZIndex = 1 }, panel)
			task.delay(math.random() * seconds * 0.6, function()
				if leaf.Parent then
					tween(leaf, 2.6 + math.random() * 2, { Position = leaf.Position + UDim2.new(math.random() * 0.2 - 0.1, 0, 0, H + 80), Rotation = leaf.Rotation + math.random(-260, 260) }, Enum.EasingStyle.Linear)
				end
			end)
		end
	end
	tween(card, 0.3, { GroupTransparency = 0 })
	tween(card, 0.6, { Position = UDim2.new(0.5, 0, 0, top) }, Enum.EasingStyle.Back)
	tween(scale, 0.6, { Scale = full }, Enum.EasingStyle.Back)
	task.wait(seconds)
	if card.Parent then
		tween(scale, 0.4, { Scale = full * 0.9 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tween(card, 0.4, { GroupTransparency = 1 }).Completed:Wait()
		card:Destroy()
	end
end

local function away() -- the title screen or a film
	return player:GetAttribute("OnTitle") == true or player:GetAttribute("InIntro") == true
end
local function busy()
	local area = playerGui:FindFirstChild("AreaCelebration")
	local plate = playerGui:FindFirstChild("ArtifactCard")
	return away() or playerGui:GetAttribute("ArtifactReveal") == true or (area ~= nil and area:FindFirstChild("Banner") ~= nil) or (plate ~= nil and plate:IsA("ScreenGui") and plate.Enabled)
end
local waiting, running = {}, false
local function announce(entry, rewards, seconds)
	table.insert(waiting, { entry, rewards, seconds })
	if running then
		return
	end
	running = true
	task.spawn(function()
		while #waiting > 0 do
			while busy() do
				task.wait(0.25)
			end
			local item = table.remove(waiting, 1)
			sound("RestorationMilestone")
			banner(item[1], item[2], item[3])
			task.wait(0.3)
		end
		running = false
	end)
end

-- ---------- the green burst ----------
local function burst(character, colour, strength)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or (root.Position - workspace.CurrentCamera.CFrame.Position).Magnitude > 260 then
		return
	end
	if calm() then
		strength *= 0.4
	end
	local part = make("Part", { Name = "MilestoneBurst", Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Transparency = 1, Size = Vector3.one, CFrame = CFrame.new(root.Position - Vector3.new(0, 1.5, 0)) }, workspace)
	Debris:AddItem(part, 5)
	local circle = make("Part", { Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Transparency = 1, Size = Vector3.new(11, 1, 11), CFrame = part.CFrame }, part) -- leaves rise around the player, not into the eyes
	local function emit(count, props, from)
		local e = make("ParticleEmitter", { Texture = STAR, Rate = 0, LightInfluence = 0, LightEmission = glow(), Brightness = 1.6, Rotation = NumberRange.new(0, 360), SpreadAngle = Vector2.new(180, 180) }, nil)
		for key, value in props do
			e[key] = value
		end
		e.Parent = from or part
		e:Emit(math.ceil(count * strength))
	end
	local both = ColorSequence.new({ ColorSequenceKeypoint.new(0, GREENLIGHT), ColorSequenceKeypoint.new(0.2, colour), ColorSequenceKeypoint.new(1, rgb(20, 130, 60)) })
	-- two rings that run out over the ground
	emit(1, { Texture = RING, Color = ColorSequence.new(colour), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.zero, Speed = NumberRange.new(0.05), Lifetime = NumberRange.new(0.9), Size = curve({ 0, 2 }, { 1, 62 }), Transparency = curve({ 0, 0.1 }, { 1, 1 }) })
	task.delay(0.18, emit, 1, { Texture = RING, Color = ColorSequence.new(GREENLIGHT), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.zero, Speed = NumberRange.new(0.05), Lifetime = NumberRange.new(1), Size = curve({ 0, 2 }, { 1, 40 }), Transparency = curve({ 0, 0.3 }, { 1, 1 }) })
	-- sparks flung outward, and a fountain of leaves
	emit(170, { Color = both, Speed = NumberRange.new(26, 62), Drag = 3, Lifetime = NumberRange.new(1, 2.2), Acceleration = Vector3.new(0, 4, 0), Size = curve({ 0, 2.2 }, { 0.6, 1.5 }, { 1, 0 }) })
	emit(90, { Color = both, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(38, 38), Speed = NumberRange.new(24, 46), Drag = 1.6, Lifetime = NumberRange.new(1.2, 2.2), Acceleration = Vector3.new(0, -14, 0), Size = curve({ 0, 1.9 }, { 1, 0 }) })
	emit(60, { Texture = LEAF, LightEmission = 0, LightInfluence = 0.3, Brightness = 1, Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(16, 16), Speed = NumberRange.new(12, 30), Drag = 2.2, Lifetime = NumberRange.new(2, 3.6), Acceleration = Vector3.new(0, -9, 0), RotSpeed = NumberRange.new(-200, 200), Size = curve({ 0, 0.3 }, { 0.15, 0.9 }, { 0.8, 0.8 }, { 1, 0 }) }, circle)
	local lamp = make("PointLight", { Color = colour, Range = 34, Brightness = 5 * strength }, part)
	tween(lamp, 1.2, { Brightness = 0 })
end
local function burstAll(colour, strength)
	for _, other in Players:GetPlayers() do
		task.spawn(burst, other.Character, colour, strength)
	end
end

-- ---------- the aura of 3x watering power ----------
local auras = {} -- [player] = { root, things, light, ends }
local function dropAura(who)
	local aura = auras[who]
	auras[who] = nil
	if aura then
		for _, thing in aura.things do
			if thing:IsA("ParticleEmitter") or thing:IsA("Highlight") or thing:IsA("PointLight") then
				thing.Enabled = false
			end
			Debris:AddItem(thing, 2.5)
		end
	end
end
local function wearAura(who, root)
	local own = who == player
	local thin = (if calm() then 0.35 else 1) * (if own and player:GetAttribute("ThirdPerson") ~= true then 0.55 else 1)
	local feet = make("Attachment", { Name = "AuraFeet", Position = Vector3.new(0, -2.6, 0) }, root)
	local things = { feet }
	local function emitter(parent, props)
		local e = make("ParticleEmitter", { LightInfluence = 0, LightEmission = glow(), Brightness = 1.5, Texture = STAR, Rotation = NumberRange.new(0, 360) }, nil)
		for key, value in props do
			e[key] = value
		end
		e.Rate *= thin
		e.Parent = parent
		table.insert(things, e)
		return e
	end
	local green = ColorSequence.new({ ColorSequenceKeypoint.new(0, GREENLIGHT), ColorSequenceKeypoint.new(0.25, rgb(56, 206, 82)), ColorSequenceKeypoint.new(1, rgb(16, 120, 52)) })
	-- rings that breathe out on the ground, sparks that climb around the body, leaves that turn with them
	emitter(feet, { Texture = RING, Color = ColorSequence.new(rgb(40, 200, 70)), Rate = 1.5, Lifetime = NumberRange.new(1.7), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.zero, Speed = NumberRange.new(0.05), LockedToPart = true, Size = curve({ 0, 1.5 }, { 1, 11 }), Transparency = curve({ 0, 1 }, { 0.15, 0 }, { 1, 1 }) })
	local shell = make("Part", { Name = "AuraShell", Anchored = false, CanCollide = false, CanTouch = false, CanQuery = false, Massless = true, CastShadow = false, Transparency = 1, Size = Vector3.new(6.4, 1, 6.4), CFrame = root.CFrame * CFrame.new(0, -2.4, 0) }, root)
	make("WeldConstraint", { Part0 = root, Part1 = shell }, shell)
	table.insert(things, shell)
	emitter(shell, { Color = green, Rate = 46, Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(5, 5), Speed = NumberRange.new(3, 7), Lifetime = NumberRange.new(0.9, 1.6), Size = curve({ 0, 0 }, { 0.2, 0.8 }, { 1, 0 }) })
	emitter(shell, { Texture = LEAF, LightEmission = 0.1, Brightness = 1.1, Rate = 5, Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(14, 14), Speed = NumberRange.new(2.5, 5), Lifetime = NumberRange.new(1.2, 2), RotSpeed = NumberRange.new(-160, 160), Size = curve({ 0, 0 }, { 0.2, 0.55 }, { 0.8, 0.5 }, { 1, 0 }) })
	emitter(shell, { Texture = GLOW, Color = ColorSequence.new(GREEN), Rate = 7, EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(8, 8), Speed = NumberRange.new(1.5, 3), Lifetime = NumberRange.new(1, 1.6), LockedToPart = true, Size = curve({ 0, 2.4 }, { 1, 5 }), Transparency = curve({ 0, 1 }, { 0.3, 0.86 }, { 1, 1 }) })
	-- a green rim around the body itself
	local rim = make("Highlight", { Name = "AuraRim", Adornee = root.Parent, FillColor = GREEN, FillTransparency = 0.9, OutlineColor = rgb(96, 255, 110), OutlineTransparency = 0.25, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop }, root)
	table.insert(things, rim)
	local light = make("PointLight", { Name = "AuraLight", Color = GREEN, Range = 13, Brightness = 0.9 }, root)
	table.insert(things, light)
	auras[who] = { root = root, things = things, light = light, rim = rim }
end
task.spawn(function()
	while true do
		local eye = workspace.CurrentCamera.CFrame.Position
		for _, who in Players:GetPlayers() do
			local root = who.Character and who.Character:FindFirstChild("HumanoidRootPart")
			local aura = auras[who]
			local wanted = root ~= nil and Mile.on(who, "Power") and who:GetAttribute("InIntro") ~= true and (root.Position - eye).Magnitude < 180
			if aura and (not wanted or aura.root ~= root) then
				dropAura(who)
				aura = nil
			end
			if wanted and not aura then
				wearAura(who, root)
			elseif aura then -- it flickers in its last seconds
				local low = Mile.left(who, "Power") < 6 and os.clock() % 0.6 < 0.3
				aura.light.Brightness = if low then 0.25 else 0.9
				aura.rim.OutlineTransparency = if low then 0.8 else 0.25
				local away = (workspace.CurrentCamera.CFrame.Position - root.Position).Magnitude
				aura.rim.Enabled = away < 70 and not (who == player and away < 3) -- not across the map, nor inside one's own view
			end
		end
		task.wait(0.3)
	end
end)
Players.PlayerRemoving:Connect(dropAura)

-- ---------- the fireworks ----------
local zone = WaterConfig.Restore.Zones[1]
local onTerrain = RaycastParams.new()
onTerrain.FilterType = Enum.RaycastFilterType.Include
onTerrain.FilterDescendantsInstances = { workspace.Terrain }
local function groundAt(x, z)
	local hit = workspace:Raycast(Vector3.new(x, 320, z), Vector3.new(0, -420, 0), onTerrain)
	return Vector3.new(x, if hit then hit.Position.Y else 12, z)
end
-- a place in the sky this player sees: mostly ahead of them, never right overhead, and never behind a cliff or a tent (then another
-- one is tried, and in the end it bursts higher). side: -1 to 1 across the view
local sight = RaycastParams.new()
sight.FilterType = Enum.RaycastFilterType.Exclude
local function hidden(eye, at)
	sight.FilterDescendantsInstances = { player.Character }
	local hit = workspace:Raycast(eye, at - eye, sight)
	return hit ~= nil and hit.Instance.Transparency < 0.5
end
local function pickSpot(side)
	local camera = workspace.CurrentCamera
	local eye, look = camera.CFrame.Position, camera.CFrame.LookVector
	local ahead = math.atan2(look.Z, look.X)
	local ground, height, far
	for try = 1, 12 do
		local a = ahead + (if side then side * 0.85 + (math.random() - 0.5) * 0.2 elseif try > 6 or math.random() < 0.85 then (math.random() - 0.5) * 1.9 else (math.random() - 0.5) * 6.2)
		local r = 230 + math.random() * 210 -- far enough to be seen whole without looking up
		if try > 8 then
			r *= 0.6
		end
		local x = math.clamp(eye.X + math.cos(a) * r, zone.min.X, zone.max.X)
		local z = math.clamp(eye.Z + math.sin(a) * r, zone.min.Y, zone.max.Y)
		far = math.clamp((Vector3.new(x, eye.Y, z) - eye).Magnitude / 300, 0.7, 1.4)
		ground = groundAt(x, z)
		height = math.max((72 + math.random() * 62) * far, eye.Y + 50 - ground.Y)
		if not hidden(eye, ground + Vector3.new(0, height, 0)) then
			break
		end
	end
	for _ = 1, 5 do
		if not hidden(eye, ground + Vector3.new(0, height, 0)) then
			break
		end
		height += 45
	end
	return ground, height, (0.9 + math.random() * 0.45) * far
end
local function one(style, colour, side, bigger)
	local ground, height, size = pickSpot(side)
	Fireworks.launch(ground, height * (bigger or 1), style, colour, size * (bigger or 1))
end
-- one after another across the sky, from the middle out or from side to side
local function fan(style, colours, count, gap, bigger)
	for k = 1, count do
		task.delay((k - 1) * gap, one, style, colours[(k - 1) % #colours + 1], (k - (count + 1) / 2) / math.max(1, (count - 1) / 2), bigger)
	end
end
local STYLES = { "Peony", "Peony", "Crackle", "Ring", "Comet", "Willow" }
local COLOURS = { "Leaf", "Sun", "Oasis", "Leaf", "Bloom", "Ember", "Dusk" }
-- what the grand show is about, part after part
local ACTS = {
	{ "Peony", { "Leaf", "Oasis" } }, { "Ring", { "Sun", "Bloom" } }, { "Willow", { "Sun" } }, { "Comet", { "Ember", "Dusk", "Oasis" } }, { "Crackle", { "Leaf", "Sun" } },
}
local showing = 0
local function fireworks(seconds)
	showing += 1
	local mine, start = showing, os.clock()
	local function over()
		return showing ~= mine or os.clock() - start >= seconds or away()
	end
	if calm() then
		while not over() do
			local ground, height, size = pickSpot()
			Fireworks.launch(ground, height, "Peony", COLOURS[math.random(#COLOURS)], size * 0.7)
			task.wait(1.7)
		end
		return
	end
	local grand = seconds >= 40
	fan("Comet", { "Leaf", "Sun" }, if grand then 9 else 5, 0.14)
	task.wait(2.2)
	local nextFan = os.clock() + 6
	while not over() and os.clock() - start < seconds - 5 do
		local t = (os.clock() - start) / seconds
		local act = if grand then ACTS[math.floor(t * 9) % #ACTS + 1] else nil
		if os.clock() >= nextFan then
			nextFan = os.clock() + (if grand then 6.5 else 8)
			fan(if act then act[1] else "Ring", if act then act[2] else { "Leaf", "Sun" }, if grand then 7 else 5, 0.12, 1.1)
			task.wait(1.7)
		end
		for _ = 1, math.random(2, if grand then 3 + math.floor(t * 2) else 3) do
			local theme = act and math.random() < 0.6
			local style = if theme then act[1] else STYLES[math.random(#STYLES)]
			one(style, if style == "Willow" then "Sun" elseif theme then act[2][math.random(#act[2])] else COLOURS[math.random(#COLOURS)])
			task.wait(0.1 + math.random() * 0.17)
		end
		task.wait(0.75 - 0.3 * t)
	end
	if over() then
		return
	end
	-- the finale: a wall of comets, then gold rain over everything
	fan("Comet", { "Leaf", "Sun", "Oasis" }, if grand then 11 else 7, 0.07, 1.15)
	task.wait(1.9)
	if not over() then
		fan("Willow", { "Sun" }, if grand then 5 else 3, 0.16, 1.5)
		task.wait(0.5)
		fan("Crackle", { "Leaf", "Sun" }, if grand then 4 else 2, 0.25, 1.35)
	end
end

-- ---------- what the server says ----------
local CLOAK_NEWS = { at = 100, title = "A Gift For You!", line = "You turned a whole desert green. This is yours.", color = rgb(84, 214, 255) }
ReplicatedStorage:WaitForChild("WaterEvents"):WaitForChild("Feedback").OnClientEvent:Connect(function(kind, percent, cloak)
	if kind == "cloak" then
		announce(CLOAK_NEWS, { { "Cloak", "Legendary Water Cloak", "yours forever" } }, 9)
		return
	end
	local entry = if kind == "mile" then Mile.at(percent) else nil
	if not entry then
		return
	end
	local rewards = {}
	for _, item in entry.rewards do
		if item[1] ~= "Cloak" or cloak == true then
			table.insert(rewards, item)
		end
	end
	announce(entry, rewards, if entry.at == 100 then 12 else 8)
	if away() then
		return
	end
	burstAll(if entry.at == 15 then GREEN else entry.color:Lerp(GREEN, 0.45), if entry.at == 15 or entry.at == 100 then 1.5 else 0.8)
	if entry.fireworks then
		fireworks(entry.fireworks)
	end
end)
