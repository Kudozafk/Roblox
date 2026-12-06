-- Revival (client, 2026-11-30): the life this screen shows around the player as the world comes back (the server's
-- Workspace attributes Revival and AreaLife_<id>; ServerScriptService.World.Revival).
--   Dead ground: tumbleweeds bounce past on the wind while the area around the player is still barren.
--   Living ground: butterflies in the area's flower colours flutter over green grass near the player.
--   The sky: a flock of birds wheels overhead, more of them as the whole world revives.
--   The oasis: fish leap from the water near the player once the world is half alive.
--   The area's colour: a little more saturation inside an area that is coming alive.
-- All local parts, a handful at a time; fewer with the Settings switch ReducedEffects.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local AreaMap = require(ReplicatedStorage.Shared.Water.AreaMap)
local player = Players.LocalPlayer

local folder = Instance.new("Folder")
folder.Name = "RevivalLife"
folder.Parent = workspace

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { workspace.Terrain }
groundParams.IgnoreWater = false
local function groundAt(x, z, fromY)
	return workspace:Raycast(Vector3.new(x, fromY + 60, z), Vector3.new(0, -200, 0), groundParams)
end
local GREEN = { [Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true }

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in props do
		p[k] = v
	end
	return p
end

local function worldLife()
	return math.clamp(tonumber(workspace:GetAttribute("Revival")) or 0, 0, 1)
end
local function lifeAt(x, z)
	local area = AreaMap.at(x, z)
	if area.noRestore then
		return 1, area -- the Ever Oasis is always alive
	end
	local own = tonumber(workspace:GetAttribute("AreaLife_" .. area.id))
	local world = worldLife()
	return if own then math.max(own, world * 0.5) else world * 0.8, area
end
local function thin()
	return if player:GetAttribute("ReducedEffects") then 0.4 else 1
end

-- ---------- the area's colour ----------
local grade = Lighting:FindFirstChild("AreaLife") or Instance.new("ColorCorrectionEffect")
grade.Name = "AreaLife"
grade.Parent = Lighting

-- ---------- tumbleweeds ----------
local weeds = {}
local function newWeed(root)
	local model = Instance.new("Model")
	model.Name = "Tumbleweed"
	local core = part({ Name = "Core", Shape = Enum.PartType.Ball, Size = Vector3.one * 2.4, Color = Color3.fromRGB(150, 118, 72), Material = Enum.Material.Fabric, Transparency = 0.35 })
	core.Parent = model
	for i = 1, 6 do
		local twig = part({ Size = Vector3.new(0.12, 0.12, 3), Color = Color3.fromRGB(120, 92, 56), Material = Enum.Material.Wood })
		twig.CFrame = CFrame.Angles(math.random() * 6.28, math.random() * 6.28, math.random() * 6.28)
		twig:SetAttribute("Off", twig.CFrame)
		twig.Parent = model
	end
	model.PrimaryPart = core
	-- starts upwind, out of sight, and rolls past the player
	local wind = Vector3.new(1, 0, 0.35).Unit
	local side = Vector3.new(-wind.Z, 0, wind.X)
	local start = root.Position - wind * 70 + side * math.random(-35, 35)
	model.Parent = folder
	return { model = model, pos = start, vel = wind * math.random(10, 16), spin = 0, y = start.Y, vy = 0, age = 0 }
end

-- ---------- butterflies ----------
local flies = {}
local function newFly(root, colors)
	local model = Instance.new("Model")
	model.Name = "Butterfly"
	local color = colors[math.random(#colors)]
	local left = part({ Size = Vector3.new(0.5, 0.04, 0.42), Color = color, Material = Enum.Material.SmoothPlastic })
	local right = left:Clone()
	left.Parent, right.Parent = model, model
	local at = root.Position + Vector3.new(math.random(-25, 25), 0, math.random(-25, 25))
	model.Parent = folder
	return { model = model, left = left, right = right, home = at, phase = math.random() * 6.28, t = math.random() * 10, age = 0 }
end

-- ---------- birds ----------
local birds = {}
local function newBird(i)
	local model = Instance.new("Model")
	model.Name = "Bird"
	local body = part({ Size = Vector3.new(0.5, 0.4, 1.4), Color = Color3.fromRGB(70, 60, 55) })
	local l = part({ Size = Vector3.new(2.2, 0.08, 0.7), Color = Color3.fromRGB(60, 52, 48) })
	local r = l:Clone()
	body.Parent, l.Parent, r.Parent = model, model, model
	model.Parent = folder
	return { model = model, body = body, l = l, r = r, a = i * 0.7 + math.random(), radius = 45 + math.random() * 30, h = 55 + math.random() * 20, flap = math.random() * 6.28 }
end

-- ---------- fish ----------
local nextFish = os.clock() + 6
local function leap(root)
	-- a spot of open water near the player
	for _ = 1, 8 do
		local x, z = root.Position.X + math.random(-45, 45), root.Position.Z + math.random(-45, 45)
		local hit = groundAt(x, z, root.Position.Y)
		if hit and hit.Material == Enum.Material.Water then
			local fish = part({ Size = Vector3.new(0.4, 0.5, 1.4), Color = Color3.fromRGB(230, 140, 70), Material = Enum.Material.SmoothPlastic, Reflectance = 0.2 })
			fish.Parent = folder
			local from = hit.Position
			local dir = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit
			local t0 = os.clock()
			local conn
			conn = RunService.RenderStepped:Connect(function()
				local t = (os.clock() - t0) / 0.9
				if t >= 1 then
					conn:Disconnect()
					fish:Destroy()
					return
				end
				local p = from + dir * 4 * t + Vector3.new(0, 3.2 * 4 * t * (1 - t), 0)
				local v = dir * 4 + Vector3.new(0, 3.2 * 4 * (1 - 2 * t), 0)
				fish.CFrame = CFrame.lookAt(p, p + v)
			end)
			return
		end
	end
end

local acc = 0
RunService.RenderStepped:Connect(function(dt)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local now = os.clock()
	local life, area = lifeAt(root.Position.X, root.Position.Z)
	local world = worldLife()
	local k = thin()

	acc += dt
	if acc > 0.5 then
		acc = 0
		-- the area's colour
		TweenService:Create(grade, TweenInfo.new(2), { Saturation = 0.1 * life, Contrast = 0.03 * life }):Play()
		local hit = groundAt(root.Position.X, root.Position.Z, root.Position.Y)
		local onSand = hit and hit.Material == Enum.Material.Sand
		local onGreen = hit and GREEN[hit.Material]
		-- tumbleweeds while the area is dead
		local wantWeeds = if onSand then math.floor(3 * (1 - life) * k + 0.5) else 0
		if #weeds < wantWeeds then
			table.insert(weeds, newWeed(root))
		end
		-- butterflies over green ground in a living area
		local wantFlies = if onGreen then math.floor(10 * life * k + 0.5) else 0
		if #flies < wantFlies then
			local colors = area.style and area.style.flowers or { Color3.fromRGB(255, 214, 70), Color3.fromRGB(240, 120, 170), Color3.fromRGB(120, 180, 255) }
			table.insert(flies, newFly(root, colors))
		elseif #flies > wantFlies then
			flies[#flies].leave = true
		end
		-- birds as the world revives
		local wantBirds = math.floor(9 * math.clamp((world - 0.15) / 0.85, 0, 1) * k + 0.5)
		while #birds < wantBirds do
			table.insert(birds, newBird(#birds))
		end
		while #birds > wantBirds do
			table.remove(birds).model:Destroy()
		end
		-- fish once the world is half alive
		if world >= 0.5 and now > nextFish then
			nextFish = now + math.random(4, 10) / (world * k)
			leap(root)
		end
	end

	-- move the tumbleweeds: rolling, bouncing over the ground
	for i = #weeds, 1, -1 do
		local w = weeds[i]
		w.age += dt
		w.pos += w.vel * dt
		local hit = groundAt(w.pos.X, w.pos.Z, w.y)
		local floor = if hit then hit.Position.Y + 1.2 else w.y
		w.vy -= 60 * dt
		w.y += w.vy * dt
		if w.y < floor then
			w.y = floor
			w.vy = math.random(4, 10)
		end
		w.spin += w.vel.Magnitude * dt / 1.2
		local cf = CFrame.new(w.pos.X, w.y, w.pos.Z) * CFrame.fromAxisAngle(Vector3.new(-w.vel.Z, 0, w.vel.X).Unit, w.spin)
		for _, p in w.model:GetChildren() do
			p.CFrame = cf * (p:GetAttribute("Off") or CFrame.identity)
		end
		if w.age > 12 or (hit and hit.Material == Enum.Material.Water) then
			w.model:Destroy()
			table.remove(weeds, i)
		end
	end

	-- the butterflies: wandering loops with flapping wings
	for i = #flies, 1, -1 do
		local f = flies[i]
		f.t += dt
		f.age += dt
		local x = f.home.X + math.sin(f.t * 0.7 + f.phase) * 6 + math.sin(f.t * 1.9) * 1.5
		local z = f.home.Z + math.cos(f.t * 0.5 + f.phase) * 6
		local hit = groundAt(x, z, f.home.Y)
		if f.leave and not f.leftAt then
			f.leftAt = f.t -- flies up and away
		end
		local rise = if f.leftAt then (f.t - f.leftAt) * 6 else 0
		local y = (if hit then hit.Position.Y else f.home.Y) + 2.2 + math.sin(f.t * 2.3) * 0.8 + rise
		local flap = math.sin(f.t * 22) * 1.1
		local dir = Vector3.new(math.cos(f.t * 0.7 + f.phase), 0, -math.sin(f.t * 0.5 + f.phase))
		local body = CFrame.lookAt(Vector3.new(x, y, z), Vector3.new(x, y, z) + dir)
		f.left.CFrame = body * CFrame.Angles(0, 0, flap) * CFrame.new(-0.25, 0, 0)
		f.right.CFrame = body * CFrame.Angles(0, 0, -flap) * CFrame.new(0.25, 0, 0)
		if (f.home - root.Position).Magnitude > 60 or (f.leftAt and f.t - f.leftAt > 4) then
			f.model:Destroy()
			table.remove(flies, i)
		end
	end

	-- the birds: a loose flock wheeling high over the player
	for _, b in birds do
		b.a += dt * 0.25
		b.flap += dt * 6
		local c = root.Position + Vector3.new(math.cos(b.a) * b.radius, b.h, math.sin(b.a) * b.radius)
		local ahead = root.Position + Vector3.new(math.cos(b.a + 0.1) * b.radius, b.h, math.sin(b.a + 0.1) * b.radius)
		local body = CFrame.lookAt(c, ahead) * CFrame.Angles(0, 0, math.rad(-18))
		local wing = math.sin(b.flap) * 0.5
		b.body.CFrame = body
		b.l.CFrame = body * CFrame.new(-0.2, 0, 0) * CFrame.Angles(0, 0, wing) * CFrame.new(-1.1, 0, 0)
		b.r.CFrame = body * CFrame.new(0.2, 0, 0) * CFrame.Angles(0, 0, -wing) * CFrame.new(1.1, 0, 0)
	end
end)
