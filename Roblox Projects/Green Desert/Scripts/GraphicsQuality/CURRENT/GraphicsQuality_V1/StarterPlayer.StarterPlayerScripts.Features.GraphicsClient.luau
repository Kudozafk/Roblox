-- GraphicsClient (2027-01-01, owner: "environmental visual quality overhaul & graphics scalability"): puts the chosen graphics
-- quality on this screen and nowhere else. The numbers and which tier has what: Shared.Graphics.GraphicsConfig.
--   ground  the terrain's seven dry materials wear the enhanced textures (cliffs layered at the side, worn smooth on top); the
--           land, its shape and what it counts as stay as they are, and the grass is never touched
--   rocks   the loose rocks and formations (tag GfxRock) wear the same stone, each in its own shade
--   stones  pebbles and chips near the camera, sunk away where the land is restored
--   air     sand carried low over the dry ground, dust in the sun
--   lamps   the nearest lamps throw shadows at night
-- The light itself is WorldClient's. Performance puts back exactly what was there.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local MaterialService = game:GetService("MaterialService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Graphics = require(ReplicatedStorage.Shared:WaitForChild("Graphics"):WaitForChild("Graphics"))
local Config = Graphics.Config
local player = Players.LocalPlayer
local terrain = Workspace.Terrain
local UP = Vector3.yAxis

-- ---------- which tier ----------
local auto = nil -- the tier Auto runs now
local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled and not GuiService:IsTenFootInterface()
local function startTier()
	return Config.Auto[if GuiService:IsTenFootInterface() then "console" elseif phone then "phone" else "computer"]
end
auto = startTier()
player:SetAttribute("GraphicsAdvice", auto)
local function settle()
	local choice = Graphics.choice()
	local tier = if choice == "Auto" then auto else choice
	if player:GetAttribute("GraphicsTier") ~= tier then
		player:SetAttribute("GraphicsTier", tier)
	end
end
local remote = ReplicatedStorage:WaitForChild("GraphicsSave")
player:GetAttributeChangedSignal("Graphics"):Connect(function()
	settle()
	remote:FireServer(Graphics.choice())
end)
settle()

-- How well it runs: an average over a while of real play. A slow device on Auto goes down a tier; a fast one gets a recommendation
-- (shown in Settings), and a phone that is fast enough moves up from Performance to Balanced once. What the player chose by hand
-- is never changed.
task.spawn(function()
	local A = Config.Auto
	local time, frames, gpu = 0, 0, 0
	local bad, raised = 0, false
	local lastTier = Graphics.tier()
	RunService.Heartbeat:Connect(function(dt)
		if player:GetAttribute("Playing") ~= true or player:GetAttribute("InIntro") == true or dt > 0.5 then
			return
		end
		if Graphics.tier() ~= lastTier then -- judge a new tier by itself, once it has loaded
			lastTier, time, frames, gpu, bad = Graphics.tier(), -4, 0, 0, 0
		end
		time += dt
		if time < 0 then
			return
		end
		frames += 1
		local ok, ms = pcall(function()
			return Stats.RenderGPUFrameTime * 1000
		end)
		gpu += if ok then ms else 0
		if time < A.watch then
			return
		end
		local frame, chip = time / frames * 1000, gpu / frames
		time, frames, gpu = 0, 0, 0
		local at = table.find(Config.Tiers, lastTier)
		if frame > A.slow then
			bad += 1
			if at > 1 and bad >= 2 then -- two slow stretches in a row, not one hitch
				player:SetAttribute("GraphicsAdvice", Config.Tiers[at - 1])
				if Graphics.choice() == "Auto" then
					auto, raised = Config.Tiers[at - 1], true
					settle()
				end
			end
			return
		end
		bad = 0
		-- chip == 0: this device does not tell; then only the frame rate speaks, and that is not enough for Ultra
		if frame < A.easy and not raised then
			local advice = if chip > 0 and chip < A.gpu.Ultra and not phone then "Ultra" elseif chip < A.gpu.Balanced then "Balanced" else lastTier
			if table.find(Config.Tiers, advice) >= at then
				player:SetAttribute("GraphicsAdvice", advice)
			end
			if Graphics.choice() == "Auto" and auto == "Performance" and advice ~= "Performance" then
				auto, raised = "Balanced", true
				settle()
			end
		end
	end)
end)

-- ---------- the ground ----------
local slots = {} -- [slot] = { name = material's name, base, variant, colour: as they were }
for slot = 2, 22 do
	local ok, base, variant, colour = pcall(terrain.GetMaterialSlot, terrain, slot)
	if ok and base and Config.Terrain[base.Name] then
		slots[slot] = { name = base.Name, base = base, variant = variant or "", colour = colour }
	end
end
local pack = MaterialService:WaitForChild("GDX_EnhancedMaterials", 30)
local function named(name, size)
	return if size == "Full" then name .. "_HD" else name
end
-- The textures have to be on the graphics chip before the land wears them, or it flashes white for a moment; once nothing wears
-- them they are dropped again. So specks that wear them (too small to see) hang before the camera while they load.
local function load(size)
	local specks, list = {}, {}
	for _, item in Config.Terrain do
		local variant = pack and pack:FindFirstChild(named(item.variant, size))
		if variant then
			local speck = Instance.new("Part")
			speck.Name, speck.Size, speck.Anchored = "Speck", Vector3.one * 0.03, true
			speck.CanCollide, speck.CanTouch, speck.CanQuery, speck.CastShadow = false, false, false, false
			speck.Material, speck.MaterialVariant = variant.BaseMaterial, variant.Name
			speck.Parent = Workspace.CurrentCamera
			table.insert(specks, speck)
			table.insert(list, variant)
		end
	end
	local follow = RunService.RenderStepped:Connect(function()
		local at = Workspace.CurrentCamera.CFrame
		for index, speck in specks do
			speck.CFrame = at * CFrame.new((index - 4) * 0.5, -3, -14)
		end
	end)
	local done = false
	task.spawn(function()
		pcall(ContentProvider.PreloadAsync, ContentProvider, list)
		done = true
	end)
	local began = os.clock()
	task.wait(2.2)
	while not done and os.clock() - began < 12 do
		task.wait(0.1)
	end
	task.delay(2, function()
		follow:Disconnect()
		for _, speck in specks do
			speck:Destroy()
		end
	end)
end

local function paintGround(size)
	for slot, was in slots do
		local new = size and Config.Terrain[was.name]
		if new and pack and pack:FindFirstChild(named(new.variant, size)) then
			terrain:SetMaterialSlot(slot, was.base, named(new.variant, size), new.tint)
		else
			terrain:SetMaterialSlot(slot, was.base, was.variant, was.colour)
		end
	end
end

-- ---------- the rocks ----------
local rocks = {} -- [part] = { variant, colour, skin (its SurfaceAppearance): as they were }
local wearing = false -- false, "Small" or "Full"
local function shade(part)
	if part:FindFirstAncestor("Lake") then
		return Config.WetShade
	end
	local at = part.Position
	local list = Config.RockShades
	return list[math.floor(at.X * 7.3 + at.Z * 3.1) % #list + 1]
end
local function dress(part)
	if not part:IsA("BasePart") then
		return
	end
	local was = rocks[part]
	local look = wearing and Config.Rocks[part:GetAttribute("GfxLook") or ""]
	if look then
		if not was then
			was = { variant = part.MaterialVariant, colour = part.Color, skin = part:FindFirstChildOfClass("SurfaceAppearance") }
			rocks[part] = was
			-- (streaming: a rock can come in before its own skin does)
			was.late = part.ChildAdded:Connect(function(child)
				if child:IsA("SurfaceAppearance") and rocks[part] == was and child ~= was.skin then
					was.skin = child
					task.defer(function()
						if rocks[part] == was then
							child.Parent = nil
						end
					end)
				end
			end)
		end
		if was.skin then
			was.skin.Parent = nil
		end
		part.MaterialVariant = named(look, wearing)
		part.Color = if Graphics.get("RockTints") then shade(part) else was.colour
	elseif was then
		rocks[part] = nil
		was.late:Disconnect()
		part.MaterialVariant, part.Color = was.variant, was.colour
		if was.skin then
			was.skin.Parent = part
		end
	end
end
CollectionService:GetInstanceAddedSignal("GfxRock"):Connect(dress) -- (streaming)
CollectionService:GetInstanceRemovedSignal("GfxRock"):Connect(function(part)
	if rocks[part] then
		rocks[part].late:Disconnect()
		rocks[part] = nil
	end
end)

-- ---------- loose stones ----------
local D = Config.Debris
local stones = Instance.new("Folder")
stones.Name = "GraphicsStones"
stones.Parent = Workspace
local kit = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Models"):WaitForChild("DesertDebris", 30)
local cells, count = {}, 0 -- [key] = { x, z, parts = { { part, sink } } }
local land = RaycastParams.new()
land.FilterType = Enum.RaycastFilterType.Include
land.FilterDescendantsInstances = { terrain }
local built = OverlapParams.new()
built.FilterType = Enum.RaycastFilterType.Exclude
built.FilterDescendantsInstances = { stones }
local DRY = { Sand = true, Ground = true, Slate = true, Sandstone = true, Salt = true }
local STONY = { Sandstone = true, Rock = true }
local function ground(x, z)
	return Workspace:Raycast(Vector3.new(x, 420, z), -UP * 600, land)
end
local function byRock(x, z) -- at the foot of a formation or a big boulder
	for _, rock in CollectionService:GetTagged("GfxRock") do
		local size = rock.Size
		if size.X > 14 then
			local dx, dz = rock.Position.X - x, rock.Position.Z - z
			local near = math.max(size.X, size.Z) * 0.5 + D.near
			if dx * dx + dz * dz < near * near then
				return true
			end
		end
	end
	return false
end
local function place(cell, rng)
	local x, z = cell.x + rng:NextNumber() * D.cell, cell.z + rng:NextNumber() * D.cell
	local roll, kind, turn, size = rng:NextNumber(), rng:NextNumber(), rng:NextNumber() * 6.28, rng:NextNumber()
	local hit = ground(x, z)
	if not hit or not DRY[hit.Material.Name] or hit.Normal.Y < 0.86 then
		return
	end
	local stony = STONY[hit.Material.Name] or cell.rocky
	if not stony then
		for _, way in { Vector3.new(D.near, 0, 0), Vector3.new(-D.near, 0, 0), Vector3.new(0, 0, D.near), Vector3.new(0, 0, -D.near) } do
			local side = ground(x + way.X, z + way.Z)
			if side and STONY[side.Material.Name] then
				stony = true
				break
			end
		end
	end
	-- out on the open sand only now and then; at the foot of a rock its own rubble
	if roll > (if stony then 0.9 else 0.11) * Graphics.get("StoneDensity") then
		return
	end
	local name, big
	if kind < 0.42 then
		name, big = "Pebbles" .. rng:NextInteger(1, 2), 0.5 + size * 0.7
	else
		name, big = "Stone" .. rng:NextInteger(1, 4), D.size[1] + (D.size[2] - D.size[1]) * size * size * (if stony then 1 else 0.6)
	end
	local model = kit and kit:FindFirstChild(name)
	if not model or #Workspace:GetPartBoundsInRadius(hit.Position + UP * 1.5, 2.5, built) > 0 then
		return -- something stands there
	end
	local part = model:Clone()
	part.Size = model.Size * big
	part.MaterialVariant = named(Config.Rocks.Rock, wearing)
	part.Color = Config.RockShades[rng:NextInteger(1, #Config.RockShades)]
	part.CastShadow = Graphics.get("StoneShadows") and big > 0.5
	local right = hit.Normal:Cross(Vector3.new(math.cos(turn), 0, math.sin(turn))).Unit
	local sunk = part.Size.Y * 0.2
	part.CFrame = CFrame.fromMatrix(hit.Position + hit.Normal * sunk, right, hit.Normal)
	part.Parent = stones
	count += 1
	table.insert(cell.parts, { part = part, kind = hit.Material })
end
local function clearCell(key)
	for _, item in cells[key].parts do
		if item.part.Parent then
			item.part:Destroy()
		end
		count -= 1
	end
	cells[key] = nil
end
local function clearStones()
	for key in cells do
		clearCell(key)
	end
end
task.spawn(function()
	local checked = nil -- the cell whose ground is looked at again next
	while true do
		task.wait(0.15)
		local reach = Graphics.get("Stones")
		if not wearing or reach <= 0 or player:GetAttribute("InIntro") == true then
			continue
		end
		local eye = Workspace.CurrentCamera.CFrame.Position
		for key, cell in cells do
			if math.abs(cell.x - eye.X) > reach + D.cell * 2 or math.abs(cell.z - eye.Z) > reach + D.cell * 2 then
				clearCell(key)
			end
		end
		-- the nearest empty cells first, a few at a time
		local todo = {}
		local span = math.ceil(reach / D.cell)
		local cx, cz = math.floor(eye.X / D.cell), math.floor(eye.Z / D.cell)
		for ix = -span, span do
			for iz = -span, span do
				local away = ix * ix + iz * iz
				if away <= span * span then
					local key = (cx + ix) * 100000 + cz + iz
					if not cells[key] then
						table.insert(todo, { away, key, (cx + ix) * D.cell, (cz + iz) * D.cell })
					end
				end
			end
		end
		table.sort(todo, function(a, b)
			return a[1] < b[1]
		end)
		for index = 1, math.min(#todo, 6) do
			if count >= D.most * Graphics.get("StoneDensity") then
				break
			end
			local item = todo[index]
			if not ground(item[3] + D.cell / 2, item[4] + D.cell / 2) then
				continue -- not streamed in yet (or off the map): tried again later
			end
			local cell = { x = item[3], z = item[4], parts = {} }
			cell.rocky = byRock(cell.x + D.cell / 2, cell.z + D.cell / 2)
			cells[item[2]] = cell
			local rng = Random.new(item[2] % 2147483647)
			for _ = 1, D.each do
				place(cell, rng)
			end
		end
		-- restored ground: the stones on it sink into the grass
		for _ = 1, 14 do
			if checked ~= nil and not cells[checked] then
				checked = nil
			end
			local key, cell = next(cells, checked)
			checked = key
			if not cell then
				break
			end
			for index = #cell.parts, 1, -1 do
				local item = cell.parts[index]
				local at = item.part.Position
				local hit = Workspace:Raycast(at + UP * 6, -UP * 14, land)
				if hit and hit.Material ~= item.kind then
					table.remove(cell.parts, index)
					count -= 1
					task.spawn(function()
						local part = item.part
						for _ = 1, 30 do
							part.CFrame -= UP * part.Size.Y / 28
							task.wait(1 / 30)
						end
						part:Destroy()
					end)
				end
			end
		end
	end
end)

-- ---------- the air ----------
local function volume(name, size)
	local part = Instance.new("Part")
	part.Name, part.Size, part.Transparency, part.Anchored = name, size, 1, true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Parent = stones
	return part
end
local function keys(...)
	local t, a = {}, { ... }
	for i = 1, #a, 2 do
		table.insert(t, NumberSequenceKeypoint.new(a[i], a[i + 1]))
	end
	return NumberSequence.new(t)
end
local low, high = volume("Drift", Vector3.new(70, 0.6, 70)), volume("Dust", Vector3.new(80, 26, 80))
local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Shape, e.ShapeStyle, e.Rate = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume, 0
	for key, value in props do
		e[key] = value
	end
	e.Parent = parent
	return e
end
local drift = emitter(low, { Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(Config.Wind.color), LightEmission = 0.05, LightInfluence = 1,
	Lifetime = NumberRange.new(2.2, 3.6), Size = keys(0, 1.5, 0.4, 4, 1, 7), Squash = NumberSequence.new(-1.1), Transparency = keys(0, 1, 0.3, 0.86, 0.7, 0.9, 1, 1), Speed = NumberRange.new(9, 15),
	EmissionDirection = Enum.NormalId.Right, SpreadAngle = Vector2.new(5, 2), Rotation = NumberRange.new(-12, 12), RotSpeed = NumberRange.new(-8, 8) })
local motes = emitter(high, { Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(Color3.fromRGB(255, 232, 190)), LightEmission = 0.5, LightInfluence = 0.6,
	Lifetime = NumberRange.new(6, 10), Size = keys(0, 0, 0.2, 0.11, 0.8, 0.11, 1, 0), Transparency = NumberSequence.new(0.45), Speed = NumberRange.new(0.4, 1.4), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0.5, 0.05, 0.25) })

-- ---------- the lamps ----------
local lamps, lit = {}, {} -- [light] = true; [light] = what its Shadows was
local map = Workspace:WaitForChild("Map")
local function lamp(light)
	if (light:IsA("PointLight") or light:IsA("SpotLight")) and light.Range >= 16 and light.Name ~= "NightLight" then
		lamps[light] = true
	end
end
map.DescendantAdded:Connect(lamp)
map.DescendantRemoving:Connect(function(light)
	lamps[light], lit[light] = nil, nil
end)
task.spawn(function()
	for index, light in map:GetDescendants() do
		lamp(light)
		if index % 5000 == 0 then
			task.wait()
		end
	end
end)
local function shadows(most)
	local near = {}
	if most > 0 then
		local eye = Workspace.CurrentCamera.CFrame.Position
		for light in lamps do
			local at = light.Parent
			at = at and (if at:IsA("Attachment") then at.WorldPosition elseif at:IsA("BasePart") then at.Position else nil)
			if at and light.Enabled and (at - eye).Magnitude < 90 then
				table.insert(near, { light, (at - eye).Magnitude })
			end
		end
		table.sort(near, function(a, b)
			return a[2] < b[2]
		end)
	end
	local now = {}
	for index = 1, math.min(most, #near) do
		now[near[index][1]] = true
	end
	for light, was in lit do
		if not now[light] then
			light.Shadows, lit[light] = was, nil
		end
	end
	for light in now do
		if lit[light] == nil then
			lit[light] = light.Shadows
			light.Shadows = true
		end
	end
end

task.spawn(function()
	while true do
		task.wait(0.5)
		local quiet = player:GetAttribute("InIntro") == true
		local calm = player:GetAttribute("ReducedEffects") == true
		local storm = tonumber(player:GetAttribute("StormStrength")) or 0
		local hour = Lighting.ClockTime
		local day = math.clamp(math.min(hour - 5.5, 18.5 - hour), 0, 1)
		local wind, dust = Graphics.get("Drift"), Graphics.get("Dust")
		if quiet or calm then
			wind, dust = 0, 0
		end
		if wind > 0 or dust > 0 then
			local eye = Workspace.CurrentCamera.CFrame
			local flat = eye.Position + Vector3.new(eye.LookVector.X, 0, eye.LookVector.Z) * 30
			local hit = Workspace:Raycast(flat + UP * 30, -UP * 120, land)
			local over = hit and hit.Material.Name
			low.CFrame = CFrame.new(if hit then hit.Position + UP * 0.5 else flat) * CFrame.Angles(0, -0.43, 0)
			high.CFrame = CFrame.new(eye.Position + eye.LookVector * 24)
			if not (over == "Sand" or over == "Salt" or over == "Ground") then
				wind = 0
			end
			if over == "Water" or over == "Grass" or over == "LeafyGrass" then
				dust *= 0.4
			end
		end
		drift.Rate = Config.Wind.rate * wind * (1 - storm) * (0.35 + 0.65 * math.clamp(math.noise(os.clock() * 0.08, 3.1) + 0.6, 0, 1))
		motes.Rate = Config.Wind.motes * dust * day * (1 - storm)
		shadows(if quiet or day > 0.2 then 0 else Graphics.get("LampShadows"))
	end
end)

-- ---------- a change of tier ----------
local turn = 0
Graphics.changed(function()
	turn += 1
	local mine = turn
	local size = Graphics.get("Materials")
	if size then
		load(size)
		if mine ~= turn then
			return -- changed again meanwhile
		end
	end
	wearing = size
	paintGround(size)
	clearStones()
	for index, part in CollectionService:GetTagged("GfxRock") do
		dress(part)
		if index % 40 == 0 then
			task.wait()
		end
	end
end)
