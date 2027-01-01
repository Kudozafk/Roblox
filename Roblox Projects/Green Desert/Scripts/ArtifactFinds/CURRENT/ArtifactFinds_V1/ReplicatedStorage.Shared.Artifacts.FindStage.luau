-- FindStage (2027-01-01): plays the scene of a find on this screen, as FindConfig describes it.
--   FindStage.play(info, options)   the finder's own scene; returns when it is over. options: side (where the dig camera stands),
--                                   alive() false ends it at once. The artifact shown is only a picture of the one the server gave.
--   FindStage.skip()                a press: from the reveal on it goes straight to the end
--   FindStage.witness(place, rarity, model)   what everybody else near by sees: the real artifact over its hole, one small burst
-- The celebration moves the finder's own body on this screen only (joint turns, FindClips); nobody else sees it hop, and where the
-- character stands never changes. Camera, colours and sounds are put back however the scene ends (the caller runs FindStage.stop).
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(script.Parent:WaitForChild("FindConfig"))
local FindFx = require(script.Parent:WaitForChild("FindFx"))
local FindCard = require(script.Parent:WaitForChild("FindCard"))
local Look = require(script.Parent:WaitForChild("ArtifactLook"))
local ClipReader = require(ReplicatedStorage.Shared:WaitForChild("ClipReader"))
local clips = ClipReader.new(require(script.Parent:WaitForChild("FindClips")))
local WaterQuality = require(ReplicatedStorage:WaitForChild("WaterVFX"):WaitForChild("Modules"):WaitForChild("WaterEmitterConfig"))
local models = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Models"):WaitForChild("Artifacts")
local player = Players.LocalPlayer
local UP, FLAT = Vector3.yAxis, Vector3.new(1, 0, 1)
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local smooth = FindFx.smooth
local TAU = math.pi * 2
local STUDIO = RunService:IsStudio()

local FindStage = {}
local now = nil -- the scene that plays

local function new(class, set, parent)
	local inst = Instance.new(class)
	for key, value in set do
		inst[key] = value
	end
	inst.Parent = parent
	return inst
end
local function intensity()
	return math.clamp(tonumber(player:GetAttribute("FindEffects")) or 1, 0.25, 1), (WaterQuality.quality())
end

-- ---------- the screen: a flash, the cinema bars, "skip" ----------
local gui = new("ScreenGui", { Name = "FindScene", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 41, Enabled = false, ScreenInsets = Enum.ScreenInsets.None, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
local flash = new("Frame", { Name = "Flash", BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 2 }, gui)
local topBar = new("Frame", { Name = "TopBar", BackgroundColor3 = BLACK, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Size = UDim2.fromScale(1, 0.09), ZIndex = 3 }, gui)
local bottomBar = new("Frame", { Name = "BottomBar", BackgroundColor3 = BLACK, BorderSizePixel = 0, Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.09), ZIndex = 3 }, gui)
local hint = new("TextLabel", { Name = "Skip", BackgroundTransparency = 1, FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json"), TextColor3 = WHITE, TextTransparency = 1, TextSize = 20, Text = "Press to skip", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -28, 1, -22), Size = UDim2.fromOffset(220, 28), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 4 }, gui)
local hintEdge = new("UIStroke", { Color = BLACK, Thickness = 1.5, Transparency = 1 }, hint)
local function bars(on)
	TweenService:Create(topBar, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { Position = UDim2.fromScale(0, if on then 0.09 else 0) }):Play()
	TweenService:Create(bottomBar, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { Position = UDim2.fromScale(0, if on then 0.91 else 1) }):Play()
end

-- ---------- the finder's body ----------
local R15 = { "Root", "Waist", "Neck", "RightShoulder", "RightElbow", "RightWrist", "LeftShoulder", "LeftElbow", "LeftWrist", "RightHip", "RightKnee", "RightAnkle", "LeftHip", "LeftKnee", "LeftAnkle" }
-- the old six-part body: which turns each of its joints takes together
local R6 = { RootJoint = { "Root", "Waist" }, Neck = { "Neck" }, ["Right Shoulder"] = { "RightShoulder", "RightElbow" }, ["Left Shoulder"] = { "LeftShoulder", "LeftElbow" }, ["Right Hip"] = { "RightHip" }, ["Left Hip"] = { "LeftHip" } }
local function jointsOf(character)
	local list = {}
	for _, d in character:GetDescendants() do
		if d:IsA("Motor6D") and d.Part0 and d.Part1 then
			list[d.Name] = list[d.Name] or { joint = d, c0 = d.C0.Rotation, c1 = d.C1.Rotation }
		elseif d:IsA("AnimationConstraint") and d.Attachment0 and d.Attachment1 then
			list[d.Name] = list[d.Name] or { joint = d, c0 = d.Attachment0.CFrame.Rotation, c1 = d.Attachment1.CFrame.Rotation }
		end
	end
	return list
end
local body = nil -- { character, root, joints, clip, clock(), weight, goal, gaze, target }
local function blend(a, b, k)
	for name, value in b do
		a[name] = if a[name] then a[name]:Lerp(value, k) else value
	end
end
RunService.PreSimulation:Connect(function(dt)
	local b = body
	if not b then
		return
	end
	if not b.character.Parent or not b.root.Parent then
		body = nil
		return
	end
	b.weight += math.clamp(b.goal - b.weight, -dt / 0.3, dt / 0.14)
	if b.weight <= 0 and b.goal == 0 then
		body = nil
		return
	end
	local t = b.clock()
	local clip = clips.clips[b.clip]
	if t <= clip.seconds then
		blend(b.pose, clips.sample(b.clip, t, b.want), 1)
	else -- the scene goes on: the proud stand
		blend(b.pose, clips.sample("FindProud", t, b.want), 1 - math.exp(-dt * 7))
	end
	local pose, w = b.pose, smooth(b.weight)
	local size = math.clamp(b.humanoid.HipHeight / 2, 0.6, 1.6)
	-- the head (and a little of the chest) follows the artifact
	local yaw, pitch = 0, 0
	if b.target and b.gaze > 0.01 then
		local to = b.root.CFrame:PointToObjectSpace(b.target) - Vector3.new(0, 1.6, 0)
		yaw = math.clamp(math.atan2(-to.X, -to.Z), -1.5, 1.5) * b.gaze
		pitch = math.clamp(math.atan2(to.Y, (to * FLAT).Magnitude), -0.7, 0.9) * b.gaze
	end
	b.yaw += (yaw - b.yaw) * (1 - math.exp(-dt * 12))
	b.pitch += (pitch - b.pitch) * (1 - math.exp(-dt * 12))
	local function turnOf(name)
		local turn = pose[name]
		if name == "Neck" then
			turn = CFrame.Angles(0, b.yaw * 0.6, 0) * CFrame.Angles(b.pitch * 0.65, 0, 0) * turn:Lerp(CFrame.identity, b.gaze * 0.6)
		elseif name == "Waist" then
			turn = CFrame.Angles(0, b.yaw * 0.32, 0) * turn
		end
		return turn
	end
	local function set(j, turn, move)
		if j and j.joint.Parent then
			local goal = CFrame.new(move or Vector3.zero) * turn
			j.joint.Transform = j.joint.Transform:Lerp(j.c0:Inverse() * goal * j.c1, w)
		end
	end
	local J = b.joints
	if J.Waist then
		for _, name in R15 do
			set(J[name], turnOf(name), if name == "Root" then pose.move * size else nil)
		end
	else
		for name, list in R6 do
			local turn = CFrame.identity
			for _, part in list do
				turn *= turnOf(part)
			end
			set(J[name], turn, if name == "RootJoint" then pose.move * size else nil)
		end
	end
end)

-- ---------- the artifact ----------
local function artifact(name, size)
	local source = models:FindFirstChild(name)
	local model = source and source:Clone()
	if not model then
		return nil
	end
	if model:FindFirstChild("Pedestal") then
		model.Pedestal:Destroy()
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		end
	end
	model:ScaleTo(size)
	local box, extents = model:GetBoundingBox()
	local middle = model:GetPivot():ToObjectSpace(CFrame.new(box.Position)).Position
	return { model = model, height = extents.Y, put = function(at)
		model:PivotTo(at * CFrame.new(-middle))
	end }
end

-- ---------- where things are at a moment ----------
local EASE = {
	out = function(u)
		return 1 - (1 - u) ^ 3
	end,
	back = function(u, k)
		local v = u - 1
		return 1 + (k + 1) * v ^ 3 + k * v ^ 2
	end,
}
local HOLE = 4.3
local KIND = {
	rise = function(p, u, from)
		local k = if p.back then EASE.back(u, p.back) else EASE.out(u)
		return Vector3.new(HOLE, 0, -1.4 + (p.up + 1.4) * k)
	end,
	hover = function(p, u, from, t)
		local edge = smooth(math.min(u, 1 - u) * (p[2] - p[1]) / 0.5)
		return from + Vector3.new(0, 0, math.sin(t * 2.6) * p.bob * edge)
	end,
	move = function(p, u, from)
		return from:Lerp(Vector3.new(p.to[1], p.to[2], p.to[3]), smooth(u)) + Vector3.new(0, 0, math.sin(math.pi * u) * (p.arc or 0))
	end,
	orbit = function(p, u, from)
		local a0, r0 = math.atan2(from.Y, from.X), math.sqrt(from.X ^ 2 + from.Y ^ 2)
		local k = u + math.sin(u * TAU) * -0.035 -- starts and ends a little slower
		local a = a0 + TAU * p.loops * k
		local r = r0 + (p.radius - r0) * smooth(u / 0.15)
		return Vector3.new(math.cos(a) * r, math.sin(a) * r, from.Z + (p.up - from.Z) * smooth(u) + (p.wave or 0) * math.sin(u * TAU * p.loops) * smooth(math.min(u, 1 - u) / 0.15))
	end,
	spiral = function(p, u, from)
		local a0, r0 = math.atan2(from.Y, from.X), math.sqrt(from.X ^ 2 + from.Y ^ 2)
		local a = a0 + TAU * p.loops * (1 - (1 - u) ^ 1.5)
		local r = r0 * (1 - smooth(u)) ^ 0.9
		return Vector3.new(math.cos(a) * r, math.sin(a) * r, from.Z + (p.up - from.Z) * smooth(u ^ 0.9))
	end,
}
-- { front, side, up } and how far it has turned about itself at time t
local function pathOf(list)
	local starts = { Vector3.new(HOLE, 0, -1.6) }
	for i, p in list do
		starts[i + 1] = KIND[p[3]](p, 1, starts[i], p[2])
	end
	return function(t)
		local turned = list[1].from or 0
		for i, p in list do
			if t < p[2] or i == #list then
				local u = math.clamp((t - p[1]) / (p[2] - p[1]), 0, 1)
				return if t < p[1] then starts[i] else KIND[p[3]](p, u, starts[i], t), turned + (p.turns or 0) * smooth(u)
			end
			turned += p.turns or 0
		end
		return starts[1], 0
	end
end
-- a smooth line through keys { t, a, b, ... }; level at both ends
local function curve(list)
	return function(t, n)
		local i = 1
		while list[i + 1] and list[i + 1][1] <= t do
			i += 1
		end
		local a, b = list[i], list[i + 1]
		if not b or t <= a[1] then
			return a[n]
		end
		local d = b[1] - a[1]
		local u = (t - a[1]) / d
		local before, after = list[i - 1], list[i + 2]
		local function slope(p, m, q)
			if not p or not q or (m[n] - p[n]) * (q[n] - m[n]) <= 0 then
				return 0
			end
			return (q[n] - p[n]) / (q[1] - p[1])
		end
		local ma, mb = slope(before, a, b) * d, slope(a, b, after) * d
		local u2, u3 = u * u, u * u * u
		return (2 * u3 - 3 * u2 + 1) * a[n] + (u3 - 2 * u2 + u) * ma + (-2 * u3 + 3 * u2) * b[n] + (u3 - u2) * mb
	end
end

local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Include
ground.FilterDescendantsInstances = { workspace.Terrain }
local function onGround(at)
	local hit = workspace:Raycast(at + UP * 6, UP * -16, ground)
	return if hit then hit.Position else at
end
local sight = RaycastParams.new()
sight.FilterType = Enum.RaycastFilterType.Exclude

-- violet, cyan and gold running into each other (One of a Kind)
local function shimmer(c, t)
	local k = (t * 0.45) % 1 * 3
	local list = { c.main, c.second, c.third or c.main, c.main }
	local i = math.floor(k) + 1
	return list[i]:Lerp(list[i + 1], smooth(k % 1))
end

-- ---------- the cues of FindConfig ----------
-- s: the scene. Effects that are only motion or flashes do nothing with Reduced effects on (s.calm).
local CUES = {
	hole = function(s)
		s.fx.hole(s.hole, s.c.hole, 5, if s.c.bars then s.c.deep[1] else nil)
	end,
	dust = function(s, n)
		s.fx.dust(n)
	end,
	clods = function(s, n, speed)
		s.fx.throw(s.place, n, speed, { "Clod1", "Clod2", "Clod3", "Clod4" })
	end,
	burst = function(s, n, speed) -- clods and glowing shards together
		s.fx.throw(s.place, n * 0.6, speed, { "Clod1", "Clod2", "Clod3", "Clod4", "Plate2" })
		s.fx.throw(s.place, n * 0.6, speed * 1.1, { "Shard1", "Shard2", "Shard3" }, s.c.deep)
	end,
	suspend = function(s, seconds) -- what is in the air hangs there
		if not s.calm then
			s.fx.over(seconds, function(u)
				s.fx.slow = 1 - 0.965 * smooth(u / 0.18) * (1 - smooth((u - 0.86) / 0.14))
			end)
		end
	end,
	cracks = function(s, n, seconds)
		s.fx.cracks(s.place, n, seconds, s.c.deep[1], s.c.seconds - 1.6, onGround)
	end,
	plates = function(s, n, seconds)
		s.fx.plates(s.place, n, seconds, onGround)
	end,
	glint = function(s, size)
		s.fx.glint(s.where, s.c.main, size)
	end,
	sparks = function(s, n, speed)
		s.fx.air(s.at)
		s.fx.sparks(n, speed, s.c.main, s.c.second)
	end,
	ring = function(s, size, seconds)
		s.fx.ring(s.low(), s.c.main, size, seconds)
	end,
	wave = function(s, size)
		if s.calm then
			s.fx.ring(s.low(), s.c.main, size * 0.6, 1)
		else
			s.fx.wave(s.low(), s.c.main, size, 0.7)
		end
	end,
	pillar = function(s, width, seconds, height)
		s.fx.pillar(s.place, s.c.glow, s.c.second, width, seconds, height)
	end,
	spotlight = function(s, width, seconds)
		s.fx.pillar(function()
			return Vector3.new(s.at.X, s.place.Y, s.at.Z)
		end, s.c.main, s.c.second, width, seconds, 34, true)
	end,
	sky = function(s, width) -- the beam that comes down on the finder
		s.fx.pillar(function() -- always behind the finder, never over them
			return s.feet - ((s.camera.CFrame.Position - s.feet) * FLAT).Unit * 1.7
		end, s.c.main, s.c.second, width, s.c.seconds - 5.55 - 0.4, 46, true)
	end,
	swirl = function(s, seconds)
		s.fx.swirl(CFrame.new(s.place), s.c.deep[1], s.c.deep[2], seconds)
	end,
	halo = function(s, seconds)
		s.fx.halo(s.where, s.c.deep[1], s.c.deep[2], seconds)
	end,
	glyphs = function(s)
		-- as high as the highest sand under them
		local top = s.feet.Y
		for k = 0, 7 do
			top = math.max(top, math.min(onGround(s.feet + Vector3.new(math.cos(k * 0.785), 0, math.sin(k * 0.785)) * 4.6).Y, s.feet.Y + 0.7))
		end
		s.fx.glyphs(Vector3.new(s.feet.X, top, s.feet.Z), { s.c.deep[3] or s.c.deep[1], s.c.deep[1], s.c.deep[2] }, { 0.3, 1.5, 2.8 })
		s.fx.motes(s.c.seconds - s.t, s.c.second)
	end,
	gather = function(s, seconds)
		s.fx.gather(s.where, seconds, s.c.second)
	end,
	confetti = function(s, n, speed)
		local wide = s.right * 5.5
		local aim = UP * 1.0
		s.fx.confetti({ CFrame.lookAt(s.feet + wide - s.front * 1.5, s.feet + wide - s.front * 1.5 + (aim - wide.Unit * 0.34)) * CFrame.Angles(-math.pi / 2, 0, 0), CFrame.lookAt(s.feet - wide - s.front * 1.5, s.feet - wide - s.front * 1.5 + (aim + wide.Unit * 0.34)) * CFrame.Angles(-math.pi / 2, 0, 0) }, if s.calm then n * 0.3 else n, speed, s.c.confetti or Config.Party)
	end,
	trail = function(s, on)
		if on and not s.calm then
			s.fx.trail(s.where, { s.c.deep[1], s.c.deep[2], s.c.deep[3] or s.c.second })
		else
			s.fx.trailOff()
		end
	end,
	lamp = function(s, range, brightness)
		s.fx.lamp(s.where, s.c.glow, range, brightness)
		s.fx.lamp(function() -- and one that lights its front, whatever the sun does
			return s.at + (workspace.CurrentCamera.CFrame.Position - s.at).Unit * 4 + UP
		end, Color3.fromRGB(255, 240, 220), 9, 0.75)
	end,
	aura = function(s)
		if s.thing then
			Look.dress(s.thing.model, s.info.rarity, 1.4 * math.max(s.fx.power, 0.4))
		end
	end,
	blink = function(s)
		local mark = s.thing and new("Highlight", { FillColor = s.c.second, FillTransparency = 0.25, OutlineColor = WHITE, OutlineTransparency = 0.2, DepthMode = Enum.HighlightDepthMode.Occluded }, s.thing.model)
		if mark then
			s.fx.over(0.2, function(u)
				mark.FillTransparency, mark.OutlineTransparency = 0.25 + 0.75 * u, 0.2 + 0.8 * u
			end, function()
				mark:Destroy()
			end)
		end
	end,
	flash = function(s, strength)
		if not s.calm then
			flash.BackgroundColor3 = WHITE:Lerp(s.c.main, 0.25)
			flash.BackgroundTransparency = 1 - strength * 0.8
			TweenService:Create(flash, TweenInfo.new(0.35 + strength * 0.4, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
		end
	end,
	shake = function(s, power, seconds)
		if not s.calm then
			table.insert(s.shakes, { power = power, seconds = seconds, from = s.t })
		end
	end,
	grade = function(s, seconds, brightness, tint)
		if s.calm then
			brightness *= 0.25 -- it stays day then
		end
		TweenService:Create(s.grade, TweenInfo.new(seconds), { Brightness = brightness * 0.45, Contrast = math.abs(brightness) * 0.6, TintColor = tint:Lerp(WHITE, 1 - math.clamp(math.abs(brightness) * 4.2, 0.35, 1)):Lerp(tint, 0.3) }):Play()
	end,
	bloom = function(s)
		if not s.calm and s.fx.quality.trails > 1 then
			local bloom = new("BloomEffect", { Name = "FindBloom", Intensity = 1.6, Size = 40, Threshold = 1.1 }, Lighting)
			table.insert(s.own, bloom)
			s.fx.over(1.6, function(u)
				bloom.Intensity = 1.6 * (1 - u) ^ 1.5
			end)
		end
	end,
}

-- ---------- day into night, on this screen only ----------
-- The server keeps the clock and every screen makes its light from it (Features.WorldClient), so for the scene this screen simply
-- shows a later hour. What the server says meanwhile is remembered, and is what the screen goes back to.
local evening = nil -- { real, set, hour, seconds, k, goal }
local function sky(hour, seconds)
	local real = Lighting.ClockTime
	if evening then
		evening.hour, evening.seconds, evening.goal = hour, seconds, 1
		return
	end
	if real >= hour or real < 5 then
		return -- it is dark already
	end
	local e = { real = real, set = real, hour = hour, seconds = seconds, k = 0, goal = 1 }
	evening = e
	e.link = RunService.RenderStepped:Connect(function(dt)
		if math.abs(Lighting.ClockTime - e.set) > 1e-4 then
			e.real = Lighting.ClockTime -- the server moved it
		end
		local pace = if STUDIO then tonumber(player:GetAttribute("FindSpeed")) or 1 else 1
		e.k = math.clamp(e.k + (if e.goal == 1 then dt * pace / e.seconds else -dt / 1.1), 0, 1)
		Lighting.ClockTime = e.real + (e.hour - e.real) * smooth(e.k)
		e.set = Lighting.ClockTime
		if e.k <= 0 and e.goal == 0 then
			Lighting.ClockTime = e.real
			e.link:Disconnect()
			evening = nil
		end
	end)
end

-- ---------- whoever walks with the players ----------
-- Scarabs, drones and the like would stand in the picture, or the camera in them: near the scene they are not drawn while it runs.
local COMPANY = { "Scarabs", "ScarabMounts", "DroneVisuals", "Drones", "JetpackVisuals" }
local hidden = {}
local function veil(on, near)
	if not on then
		for thing in hidden do
			thing.LocalTransparencyModifier = 0
		end
		table.clear(hidden)
		return
	end
	for _, name in COMPANY do
		local folder = workspace:FindFirstChild(name)
		for _, thing in if folder then folder:GetDescendants() else {} do
			if (thing:IsA("BasePart") and (thing.Position - near).Magnitude < 32) or ((thing:IsA("ParticleEmitter") or thing:IsA("Beam") or thing:IsA("Trail")) and hidden[thing.Parent:IsA("Attachment") and thing.Parent.Parent or thing.Parent]) then
				thing.LocalTransparencyModifier = 1
				hidden[thing] = true
			end
		end
	end
end

-- ---------- a find ----------
local function play(info, options)
	local c = Config.Rarity[info.rarity] or Config.Rarity.Common
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then
		FindCard.show(info, c, c.hold)
		return
	end
	local calm = player:GetAttribute("ReducedEffects") == true
	local share, quality = intensity()
	local camera = workspace.CurrentCamera
	local place = info.position
	local front = (place - root.Position) * FLAT
	front = if front.Magnitude > 0.3 then front.Unit else (root.CFrame.LookVector * FLAT).Unit
	local right = front:Cross(UP)
	local feet = onGround(root.Position)
	local seconds, reveal, cardAt = c.seconds, c.reveal, c.card
	local skipTo = 0 -- with Reduced effects the sound starts nearer its high point
	if calm then
		seconds = Config.Calm[info.rarity]
		local shorter = math.min(reveal, 0.9)
		skipTo, reveal, cardAt = reveal - shorter, shorter, math.min(cardAt, shorter + 0.4)
	end
	local s = { info = info, c = c, calm = calm, t = 0, place = place, feet = feet, front = front, right = right, shakes = {}, own = {}, camera = camera, fov = camera.FieldOfView, skipping = false, reveal = reveal }
	now = s
	local scale = CFrame.fromMatrix(place, right, UP, -front)
	s.hole = scale * CFrame.Angles(0, math.random() * 6, 0)
	s.fx = FindFx.scene(c, share, quality)
	s.fx.ground(place)
	s.grade = new("ColorCorrectionEffect", { Name = "ArtifactGrade" }, Lighting)
	table.insert(s.own, s.grade)
	s.thing = artifact(info.model, c.size)
	local where = if calm then pathOf({ { 0.06, 0.8, "rise", up = math.min(c.path[1].up, 3.4), turns = 0 }, { 0.8, seconds, "hover", bob = 0.06, turns = 0 } }) else pathOf(c.path)
	local function world(v)
		return feet + front * v.X + right * v.Y * s.hand + UP * (v.Z + (if v.X > 3.2 then place.Y - feet.Y else 0))
	end
	-- the camera comes round on the side where nothing stands in its way, the dig camera's own side first
	s.hand = if options.side and options.side:Dot(right) < 0 then -1 else 1
	local pass = { character, workspace:FindFirstChild("ArtifactFinds"), workspace.CurrentCamera }
	for _, name in COMPANY do
		table.insert(pass, workspace:FindFirstChild(name))
	end
	sight.FilterDescendantsInstances = pass
	local angle = curve(c.camera)
	local function seen(hand, t)
		local way = CFrame.Angles(0, -math.rad(angle(t, 2)) * hand, 0) * front
		local from = feet:Lerp(place, 1 - angle(t, 6)) + UP * 3
		return not workspace:Raycast(from, way * angle(t, 3) + UP * (angle(t, 4) - 2), sight)
	end
	local last = c.camera[#c.camera][1] * 0.6
	if not (seen(s.hand, last) and seen(s.hand, last * 0.5)) and seen(-s.hand, last) and seen(-s.hand, last * 0.5) then
		s.hand = -s.hand
	end
	s.at = world((where(0)))
	s.where = function()
		return s.at
	end
	s.low = function() -- where rings run out: under the finder once the artifact is over them
		return if (s.at - feet).Magnitude > 1 and ((s.at - feet) * FLAT).Magnitude < 1.6 then feet else place
	end
	if s.thing then
		s.thing.model.Name = "FoundArtifact"
		s.thing.model.Parent = workspace
		table.insert(s.own, s.thing.model)
	end
	-- the dark shape of a One of a Kind: no picture on it, a rim of light; it clears between silhouette[1] and [2]
	local dark = nil
	if c.silhouette and s.thing and not calm then
		dark = { parts = {}, rim = new("Highlight", { FillColor = Color3.fromRGB(14, 4, 30), FillTransparency = 0, OutlineColor = c.main, OutlineTransparency = 0, DepthMode = Enum.HighlightDepthMode.Occluded }, s.thing.model) }
		for _, part in s.thing.model:GetDescendants() do
			if part:IsA("MeshPart") then
				dark.parts[part] = { part.TextureID, part.Color }
				part.TextureID, part.Color = "", Color3.fromRGB(20, 8, 40)
			end
		end
	end
	-- sound: the scene's own, and quiet music behind the big ones
	local found = new("Sound", { Name = "ArtifactFind", SoundId = c.sound[1], Volume = c.sound[2], SoundGroup = SoundService:FindFirstChild("Effects") }, SoundService)
	found:Play()
	found.TimePosition = skipTo
	s.sound = found
	task.delay(0.35, function()
		if found.Parent and found.TimeLength == 0 then -- still in review: the old chime
			found.SoundId = Config.Spares.Find
			found:Play()
		end
	end)
	local music = SoundService:FindFirstChild("Music")
	if c.duck and music and music:IsA("SoundGroup") then
		s.music, s.loud = music, music.Volume
		TweenService:Create(music, TweenInfo.new(0.5), { Volume = music.Volume * c.duck }):Play()
	end
	gui.Enabled = true
	if c.bars then
		bars(true)
	end
	if c.sky and not calm then
		sky(c.sky[1], c.sky[2])
	end
	-- the body
	local clip = if calm then c.calm else c.clip
	clips.load(clip)
	clips.load("FindProud")
	local turnTo = CFrame.lookAt(root.Position, root.Position + front)
	root.CFrame = turnTo
	body = { character = character, root = root, humanoid = humanoid, joints = jointsOf(character), clip = clip, clock = function()
		return s.t
	end, weight = 0, goal = 1, gaze = 0, yaw = 0, pitch = 0, pose = {}, want = {} }
	s.body = body
	local gaze = curve(c.gaze)
	if c.sky and not calm then -- at night a light goes with the camera, so the finder is always seen
		s.fx.fill(function()
			local eye = camera.CFrame
			return feet + UP * 4.5 + ((eye.Position - feet) * FLAT).Unit * 7 + eye.RightVector * 4
		end, c.fill[1], 17, c.fill[2])
	end

	local first = camera.CFrame
	local cue, shown = 1, false
	local light, look = 0, 0
	while s.t < seconds do
		local dt = math.min(RunService.RenderStepped:Wait(), 0.1)
		if STUDIO then -- for looking at it: the player attribute FindSpeed (0.1: ten times slower), Studio only
			dt *= tonumber(player:GetAttribute("FindSpeed")) or 1
			local hold = tonumber(player:GetAttribute("FindHold")) -- and FindHold: it stands still at this second
			if hold then
				dt = math.clamp(hold - s.t, 0, dt)
			end
		end
		s.t += dt
		local t = s.t
		if os.clock() > look then
			look = os.clock() + 0.25
			veil(true, feet)
		end
		if s.stopped or not options.alive() or not root.Parent or ((root.Position - feet) * FLAT).Magnitude > 9 then
			return
		end
		-- cues (with Reduced effects the same ones, sooner: what comes before the reveal is drawn together)
		local moment = if calm then t + skipTo * math.min(t / reveal, 1) else t
		while c.cues[cue] and c.cues[cue][1] <= moment do
			local one = c.cues[cue]
			cue += 1
			if CUES[one[2]] then
				CUES[one[2]](s, table.unpack(one, 3))
			end
		end
		-- the artifact
		local v, turned = where(t)
		s.at = world(v)
		if s.thing then
			local way = (camera.CFrame.Position - s.at) * FLAT
			local lean = if calm then 0 else math.sin(t * 1.7) * 0.06
			s.thing.put(CFrame.lookAt(s.at, s.at + (if way.Magnitude > 0.1 then way else front)) * CFrame.Angles(lean, turned * TAU + math.sin(t * 1.1) * 0.16, lean * 0.6))
		end
		if dark then
			local a, b = c.silhouette[1], c.silhouette[2]
			local k = smooth((t - a) / (b - a))
			dark.rim.Enabled = t >= c.path[1][1] -- nothing to see of it while it is in the ground
			dark.rim.OutlineColor = shimmer(c, t)
			dark.rim.FillColor = Color3.fromRGB(14, 4, 30):Lerp(c.main, 0.5 * k)
			if k > 0 and dark.parts then
				for part, was in dark.parts do
					part.TextureID, part.Color = was[1], was[2]
				end
				dark.parts = nil
			end
			dark.rim.FillTransparency = 0.94 * k ^ 1.6
			if t >= c.reveal then
				dark.rim.FillTransparency, dark.rim.OutlineTransparency = 1, smooth((t - c.reveal) / 1.2) * 0.65
			end
		end
		-- the finder looks after it
		s.body.target, s.body.gaze = s.at, if calm then 0.5 else gaze(t, 2)
		-- the camera
		local key = if calm then c.camera[#c.camera][1] else t
		local hand = s.hand
		local focus = place:Lerp(feet, angle(key, 6))
		-- with Reduced effects it stands still, far enough round that the artifact does not hide the finder
		local way = CFrame.Angles(0, -math.rad(if calm then 38 else angle(key, 2)) * hand, 0) * front
		local target = focus + UP * angle(key, 5)
		local eye = focus + way * angle(key, 3) + UP * angle(key, 4)
		local hit = workspace:Raycast(target, eye - target, sight)
		if hit then
			eye = hit.Position + (target - eye).Unit * 0.6
		end
		local low = onGround(eye)
		eye = Vector3.new(eye.X, math.max(eye.Y, low.Y + 1), eye.Z)
		local view = CFrame.lookAt(eye, target)
		local join = smooth(t / (if calm then 0.6 else 0.45))
		if join < 1 then
			view = first:Lerp(view, join)
		end
		for i = #s.shakes, 1, -1 do
			local one = s.shakes[i]
			local u = (t - one.from) / one.seconds
			if u >= 1 then
				table.remove(s.shakes, i)
			else
				local p, n = one.power * (if t < 1.03 and c.silhouette then u else 1 - u), os.clock() * 24
				view *= CFrame.new(math.noise(n, 1) * p * 0.5, math.noise(n, 5) * p * 0.5, 0) * CFrame.Angles(math.noise(n, 9) * p * 0.03, math.noise(n, 13) * p * 0.03, math.noise(n, 17) * p * 0.03)
			end
		end
		camera.CFrame = view
		camera.FieldOfView = s.fov + (angle(key, 7) - s.fov) * join
		s.fx.step(dt)
		-- the nameplate
		if not shown and t >= cardAt then
			shown = true
			FindCard.show(info, c, seconds - t + c.hold)
		end
		-- "press to skip", once it may be
		local goal = if t >= reveal + 0.4 and seconds - t > 1 then 1 else 0
		light += (goal - light) * math.min(dt * 5, 1)
		hint.TextTransparency, hintEdge.Transparency = 1 - 0.75 * light, 1 - 0.5 * light
		if s.skipping then
			break
		end
	end
	if not shown then
		FindCard.show(info, c, c.hold)
	end
	s.done = true
end

-- puts everything back; safe at any moment, and more than once
function FindStage.stop()
	local s = now
	now = nil
	if not s then
		return
	end
	s.stopped = true
	veil(false)
	bars(false)
	hint.TextTransparency, hintEdge.Transparency = 1, 1
	flash.BackgroundTransparency = 1
	s.camera.FieldOfView = s.fov
	if s.body then
		s.body.goal = 0
	end
	if s.music then
		TweenService:Create(s.music, TweenInfo.new(1.2), { Volume = math.clamp(tonumber(player:GetAttribute("MusicVolume")) or s.loud, 0, 1) }):Play()
	end
	if evening then
		evening.goal = 0
	end
	if s.sound then
		TweenService:Create(s.sound, TweenInfo.new(if s.skipping then 0.9 else 1.8), { Volume = 0 }):Play()
		task.delay(2, s.sound.Destroy, s.sound)
	end
	if s.fx.filling then
		s.fx.filling()
	end
	local thing = s.done and s.thing
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if s.grade then
		TweenService:Create(s.grade, TweenInfo.new(0.45), { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = WHITE }):Play()
	end
	if thing and root then -- it goes into the finder's bag: small, over the shoulder, a last spark
		local from, t = s.at, 0
		task.spawn(function()
			while t < 0.5 and root.Parent do
				t += RunService.RenderStepped:Wait()
				local u = math.min(t / 0.5, 1)
				local to = (root.CFrame * CFrame.new(0, 0.6, 0.7)).Position
				thing.model:ScaleTo(math.max(s.c.size * (1 - smooth(u)) ^ 0.8, 0.05))
				thing.model:PivotTo(CFrame.new(from:Lerp(to, smooth(u)) + UP * math.sin(math.pi * u) * 1.6) * CFrame.Angles(0, u * 9, 0))
			end
			if root.Parent then
				s.fx.air(root.Position + UP * 0.6)
				s.fx.sparks(10, 7, s.c.main, s.c.second)
			end
			thing.model:Destroy()
		end)
	end
	s.fx.fade(1)
	for _, one in s.own do
		if thing and one == thing.model then
			continue
		end
		if one == s.grade then
			task.delay(0.5, one.Destroy, one)
		else
			one:Destroy()
		end
	end
	task.delay(0.6, function()
		if not now then
			gui.Enabled = false
		end
	end)
end

function FindStage.play(info, options)
	FindStage.stop()
	play(info, options)
end
function FindStage.skip()
	if now and now.t >= now.reveal + 0.15 then
		now.skipping = true
	end
end

-- ---------- what the others see ----------
function FindStage.witness(place, rarity, model)
	local c = Config.Rarity[rarity]
	if not c or (workspace.CurrentCamera.CFrame.Position - place).Magnitude > Config.DRAW_RANGE then
		return
	end
	local W = Config.Witness
	local share, quality = intensity()
	local fx = FindFx.scene(c, share * 0.5, quality)
	local thing = model and artifact(model, c.size)
	local at = place
	fx.ground(place)
	fx.hole(CFrame.new(place), c.hole, 4)
	fx.dust(14)
	fx.ring(place, c.main, 10, 0.8)
	fx.lamp(function()
		return at
	end, c.glow, 12, 1.5)
	if rarity ~= "Common" then
		fx.pillar(place, c.glow, c.second, if c.bars then 3.4 else 2, W.seconds * 0.8, 24)
	end
	if thing then
		thing.model.Name = "FoundArtifact"
		thing.model.Parent = workspace
	end
	task.spawn(function()
		local t, burst = 0, false
		while t < W.seconds do
			local dt = RunService.RenderStepped:Wait()
			t += dt
			local up, out = smooth(t / 0.8), smooth((t - W.seconds + 0.4) / 0.4)
			at = place + UP * (-1.2 + (W.up + 1.2) * up + math.sin(t * 2) * 0.1)
			if thing then
				if out > 0 then
					thing.model:ScaleTo(math.max(c.size * (1 - out), 0.05))
				end
				thing.put(CFrame.new(at) * CFrame.Angles(0, t * 1.8, 0))
			end
			if not burst and t > 0.8 then
				burst = true
				fx.air(at)
				fx.sparks(if c.bars then 34 else 16, 12, c.main, c.second)
				fx.ring(place, c.main, if c.bars then 18 else 12, 0.9)
			end
			fx.step(dt)
		end
		if thing then
			thing.model:Destroy()
		end
		fx.filling()
		fx.fade(0.6)
	end)
end

-- the long ones are unpacked and the sounds fetched before they are needed
task.spawn(function()
	task.wait(8)
	for name in clips.clips do
		clips.load(name)
		task.wait(0.2)
	end
	local list = {}
	for _, c in Config.Rarity do
		table.insert(list, new("Sound", { SoundId = c.sound[1] }))
		table.insert(list, new("ImageLabel", { Image = c.frame }))
	end
	pcall(function()
		game:GetService("ContentProvider"):PreloadAsync(list)
	end)
end)

return FindStage
