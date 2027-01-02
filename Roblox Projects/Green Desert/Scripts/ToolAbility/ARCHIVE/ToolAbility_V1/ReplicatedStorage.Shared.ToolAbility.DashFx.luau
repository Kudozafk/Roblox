-- DashFx (2027-01-01): the Dual Water Guns' Water Dash and the tanks' refill, on this screen.
--   dash(player, data)   a streak of water behind the player, blue after-images, and the semi-pressurised bullets that leave the
--                        guns, spread out all round and burst where they land (data from AbilityServer)
--   refill(player, tool) water winds up out of the ground into the tank(s), then a bright ring: full
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local A = require(script.Parent:WaitForChild("AbilityConfig"))
local Modules = ReplicatedStorage:WaitForChild("WaterVFX"):WaitForChild("Modules")
local Emitter = require(Modules:WaitForChild("WaterEmitterConfig"))
local Impact = require(Modules:WaitForChild("WaterImpactController"))
local D, C, T = A.Dash, A.Colors, A.Textures
local me = Players.LocalPlayer
local UP = Vector3.yAxis

local DashFx = {}
local holder = Instance.new("Folder")
holder.Name = "WaterDash"
holder.Parent = workspace

local function new(class, props, parent)
	local inst = Instance.new(class)
	for key, value in props do
		inst[key] = value
	end
	inst.Parent = parent
	return inst
end
local function neon(name, shape, size, color, transparency)
	return new("Part", { Name = name, Shape = shape, Size = size, Color = color, Material = Enum.Material.Neon, Transparency = transparency, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false }, holder)
end
local function near(at, range)
	return (workspace.CurrentCamera.CFrame.Position - at).Magnitude < (range or A.DRAW_RANGE)
end
local function fade(thing, seconds, goal)
	TweenService:Create(thing, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
	task.delay(seconds + 0.05, thing.Destroy, thing)
end
local function ring(at, axis, from, to, seconds, color, transparency)
	local disc = neon("Ring", Enum.PartType.Cylinder, Vector3.new(0.05, from, from), color, transparency)
	disc.CFrame = CFrame.lookAt(at, at + axis) * CFrame.Angles(0, math.rad(90), 0)
	fade(disc, seconds, { Size = Vector3.new(0.02, to, to), Transparency = 1 })
end

-- ---------- bullets ----------
local flying = {} -- { part, from, to, began, time, rise }
local function shoot(from, to, seconds, userId, radius)
	local part = neon("Bullet", Enum.PartType.Ball, Vector3.new(0.52, 0.52, 0.52), C.bright, 0)
	part.CFrame = CFrame.new(from)
	local a, b = new("Attachment", { Position = Vector3.new(0, 0.28, 0) }, part), new("Attachment", { Position = Vector3.new(0, -0.28, 0) }, part)
	new("Trail", { Attachment0 = a, Attachment1 = b, Lifetime = 0.2, FaceCamera = true, LightEmission = 0.35, LightInfluence = 0, Color = ColorSequence.new(C.cyan, C.blue), Transparency = NumberSequence.new(0, 0.9), WidthScale = NumberSequence.new(1, 0.2) }, part)
	table.insert(flying, { part = part, from = from, to = to, began = os.clock(), time = seconds, rise = 0.6 + (to - from).Magnitude * 0.07, userId = userId, radius = radius })
end
RunService.PreRender:Connect(function()
	local now = os.clock()
	for i = #flying, 1, -1 do
		local f = flying[i]
		local u = (now - f.began) / f.time
		if u >= 1 then
			table.remove(flying, i)
			f.part.Transparency = 1
			task.delay(0.2, f.part.Destroy, f.part)
			Impact.splash(f.to, { profile = Emitter.profileFor(D.ToolId), scale = 1.1, source = f.userId, sound = false })
			ring(f.to + UP * 0.25, UP, 0.8, f.radius * 2, 0.35, C.cyan, 0.45)
			if math.random() < 0.6 then
				A.sound("Drop", f.to, 0.85 + math.random() * 0.4)
			end
		else
			local at = f.from:Lerp(f.to, u) + UP * math.sin(u * math.pi) * f.rise
			f.part.CFrame = CFrame.new(at)
		end
	end
end)

local function muzzle(player, side)
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	local part = tool and tool:FindFirstChild(if side == "L" then "LeftMuzzle" else "RightMuzzle", true)
	return if part and part:IsA("BasePart") then part.Position else nil
end

-- a still of the body in blue water, left behind
local function afterImage(character, transparency)
	for _, part in character:GetChildren() do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" and part.LocalTransparencyModifier < 1 then
			local ghost = part:Clone()
			for _, child in ghost:GetChildren() do
				if not child:IsA("SpecialMesh") then
					child:Destroy()
				end
			end
			ghost.Anchored, ghost.CanCollide, ghost.CanQuery, ghost.CanTouch, ghost.CastShadow = true, false, false, false, false
			ghost.Material, ghost.Color, ghost.Transparency = Enum.Material.Neon, C.blue, transparency
			if ghost:IsA("MeshPart") then
				ghost.TextureID = ""
			end
			ghost.Parent = holder
			fade(ghost, 0.34, { Transparency = 1, Color = C.deep })
		end
	end
end

function DashFx.dash(player, data)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not near(root.Position) then
		return
	end
	local less = me:GetAttribute("ReducedEffects") == true
	A.sound("Dash", root, 0.96 + math.random() * 0.1)
	local from, look = data.from, data.look
	-- the burst it starts with
	ring(from + UP * 2.6, look, 1.5, 8, 0.3, C.bright, 0.35)
	ring(from + UP * 0.3, UP, 2, 11, 0.45, C.cyan, 0.45)
	Impact.splash(from, { profile = Emitter.profileFor(D.ToolId), scale = 1.8, source = player.UserId, sound = false })
	-- the trail of water behind the body
	local trails = {}
	for i, spot in { { 0.9, 1.5, 1.3 }, { -0.9, 1.5, 1.3 }, { 0, -1.2, 2.6 } } do
		local a, b = new("Attachment", { Position = Vector3.new(spot[1], spot[2], 0) }, root), new("Attachment", { Position = Vector3.new(spot[1], spot[2] - spot[3], 0) }, root)
		local trail = new("Trail", { Attachment0 = a, Attachment1 = b, Lifetime = 0.5, FaceCamera = true, LightEmission = 0.9, LightInfluence = 0, Texture = if i == 3 then T.Foam else T.Streaks, TextureLength = 9, TextureMode = Enum.TextureMode.Static, Color = ColorSequence.new(C.white, C.blue), Transparency = NumberSequence.new(0.1, 1), WidthScale = NumberSequence.new(1, 0.5) }, root)
		table.insert(trails, trail)
		table.insert(trails, a)
		table.insert(trails, b)
	end
	local drops = new("ParticleEmitter", { Texture = T.Spark, Color = ColorSequence.new(C.white, C.cyan), LightEmission = 0.9, LightInfluence = 0, Rate = if less then 40 else 170, Lifetime = NumberRange.new(0.25, 0.55), Speed = NumberRange.new(5, 16), SpreadAngle = Vector2.new(70, 70), EmissionDirection = Enum.NormalId.Back,
		Acceleration = Vector3.new(0, -40, 0), Orientation = Enum.ParticleOrientation.VelocityParallel, Size = NumberSequence.new(0.45, 0), Squash = NumberSequence.new(1.6), Transparency = NumberSequence.new(0, 0.6) }, root)
	local light = new("PointLight", { Color = C.cyan, Range = 16, Brightness = 2.5, Shadows = false }, root)
	table.insert(trails, drops)
	task.delay(D.Time, function()
		drops.Enabled = false
		for _, t in trails do
			if t:IsA("Trail") then
				t.Enabled = false
			end
		end
		TweenService:Create(light, TweenInfo.new(0.25), { Brightness = 0 }):Play()
		task.wait(0.7)
		light:Destroy()
		for _, t in trails do
			t:Destroy()
		end
	end)
	if not less then
		for i = 0, 3 do
			task.delay(D.Time * i / 4, function()
				if player.Character == character then
					afterImage(character, 0.35 + i * 0.1)
				end
			end)
		end
	end
	for _, bullet in data.bullets do
		task.delay(bullet.leave, function()
			if root.Parent then
				local at = muzzle(player, bullet.side) or root.Position
				ring(at, bullet.at - at, 0.3, 1.5, 0.14, C.bright, 0.25)
				shoot(at, bullet.at, bullet.fly, player.UserId, data.radius)
			end
		end)
	end
end

-- ---------- refilling ----------
function DashFx.refill(player, tool)
	local tanks = {}
	for _, d in tool:GetDescendants() do
		if d:IsA("BasePart") and d.Name:match("_Water$") then
			table.insert(tanks, d)
		end
	end
	local root = tool.Parent and tool.Parent:FindFirstChild("HumanoidRootPart")
	if #tanks == 0 or not root or not near(root.Position, 160) then
		return
	end
	A.sound("Refill", tanks[1])
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -12, 0))
	local floor = if hit then hit.Position.Y else root.Position.Y - 3.5
	local began, seconds = os.clock(), 1.12
	local ribbons = {}
	for _, tank in tanks do
		for i = 1, if #tanks > 1 then 2 else 3 do
			local part = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one * 0.1 }, holder)
			local a, b = new("Attachment", { Position = Vector3.new(0, 0.14, 0) }, part), new("Attachment", { Position = Vector3.new(0, -0.14, 0) }, part)
			new("Trail", { Attachment0 = a, Attachment1 = b, Lifetime = 0.34, FaceCamera = true, LightEmission = 1, LightInfluence = 0, Color = ColorSequence.new(C.white, C.cyan), Transparency = NumberSequence.new(0.05, 1), WidthScale = NumberSequence.new(1, 0.1) }, part)
			table.insert(ribbons, { part = part, tank = tank, turn = i * math.pi * 2 / (if #tanks > 1 then 2 else 3) })
		end
	end
	local light = new("PointLight", { Color = C.bright, Range = 12, Brightness = 0, Shadows = false }, tanks[1])
	local lastRing = 0
	local link
	link = RunService.PreRender:Connect(function()
		local now = os.clock()
		local u = (now - began) / seconds
		if u >= 1 or not tool.Parent or not tanks[1].Parent then
			link:Disconnect()
			for _, r in ribbons do
				task.delay(0.4, r.part.Destroy, r.part)
			end
			light:Destroy()
			if u >= 1 and tanks[1].Parent then -- full
				for _, tank in tanks do
					ring(tank.Position, tank.CFrame.LookVector, 0.6, 4, 0.35, C.bright, 0.2)
					ring(tank.Position, UP, 0.6, 4.5, 0.4, C.cyan, 0.35)
				end
			end
			return
		end
		light.Brightness = 2.4 * math.sin(u * math.pi * 0.5)
		for _, r in ribbons do
			local v = (u * 1.5 + r.turn * 0.1) % 1
			local at = r.tank.Position
			local wide = 2.3 * (1 - v) ^ 0.7
			local angle = r.turn + u * 17
			r.part.CFrame = CFrame.new(at.X + math.cos(angle) * wide, floor + (at.Y - floor) * v ^ 0.8 + math.sin(v * math.pi) * 0.8, at.Z + math.sin(angle) * wide)
		end
		if now - lastRing > 0.28 then
			lastRing = now
			ring(Vector3.new(root.Position.X, floor + 0.15, root.Position.Z), UP, 7, 2, 0.4, C.cyan, 0.55)
		end
	end)
end

return DashFx
