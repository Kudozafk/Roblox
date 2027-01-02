-- WorldMap (2026-12-31): the World Map panel and the mini map of the sky view. It was part of GameUI, which builds it with its
-- own pieces (K), as it does RobuxShop and JournalPanel.
--
-- World map (2026-11-30, owner's zone map): the real map, drawn from the terrain itself on this screen (a grid of
-- TILES x TILES tiles, each the ground's colour where it lies, shaded by height), laid out the way the owner's zone
-- picture is (the oasis in the middle, the Kingdom of Solara along the top). The four zones show as outlines with their
-- names; tapping the map picks the zone there. It is live: every patch of ground restored anywhere on the server
-- (WaterEvents.Cells, the same cells GroundDecor grows) turns its tile greener as it happens, and each zone's name
-- greens with its progress. Markers: water to refill (drops; a hidden spring only once found), the spawn and you (an
-- arrow the way the camera faces). Menu > Map opens it, or a click on the mini map.
-- (2026-12-31, owner: "open up their mini map but then click M again to expand that view") M and the Map button are the sky
-- view's now (Features.SkyView). While it is over the player (attribute SkyStage 1) this same map is the mini map in the
-- bottom right corner: closer, and always centred on the player. Not on phones, whose jump button is there.
return function(K)
	local EDGE = K.EDGE
	local GOLD = K.GOLD
	local GREEN = K.GREEN
	local GREEN_RIM = K.GREEN_RIM
	local ICONS = K.ICONS
	local MIST = K.MIST
	local PAD = K.PAD
	local PANEL_MAX_H = K.PANEL_MAX_H
	local PANEL_MAX_W = K.PANEL_MAX_W
	local RADIUS = K.RADIUS
	local RED = K.RED
	local SOIL_RIM = K.SOIL_RIM
	local Services = K.Services
	local WHITE = K.WHITE
	local WaterConfig = K.WaterConfig
	local areaState = K.areaState
	local bar = K.bar
	local blockButton = K.blockButton
	local closePanel = K.closePanel
	local edge = K.edge
	local fx = K.fx
	local gui = K.gui
	local icon = K.icon
	local new = K.new
	local panel = K.panel
	local player = K.player
	local playerGui = K.playerGui
	local rgb = K.rgb
	local root = K.root
	local round = K.round
	local soilCard = K.soilCard
	local text = K.text
	local whereIs = K.whereIs
	local W = PANEL_MAX_W
	local content, wrap = panel(gui, "World Map", W, PANEL_MAX_H, { icon = ICONS.LocationPin })
	wrap.Name = "MapPanel"
	fx.wraps.Map = wrap
	local MAP = 412
	local TILES = 64
	local T = MAP / TILES
	local AreaMap = require(Services.ReplicatedStorage.Shared.Water.AreaMap)
	local zoneDef = WaterConfig.Restore.Zones[1]
	local X0, X1, Z0, Z1 = zoneDef.min.X, zoneDef.max.X, zoneDef.min.Y, zoneDef.max.Y
	-- the owner's picture: west (-X) at the top, south (+Z) on the left
	local function toMap(x, z)
		return (Z1 - z) / (Z1 - Z0) * MAP, (x - X0) / (X1 - X0) * MAP
	end
	local function toWorld(u, v)
		return X0 + v / MAP * (X1 - X0), Z1 - u / MAP * (Z1 - Z0)
	end
	local SAND = rgb(226, 190, 128)
	local box = new("Frame", { Name = "Map", BackgroundColor3 = rgb(196, 150, 96), BorderSizePixel = 0, Size = UDim2.fromOffset(MAP, MAP), ClipsDescendants = true, ZIndex = 3 }, content)
	round(box, RADIUS)
	edge(box, SOIL_RIM, 4)
	local details = new("Frame", { Name = "Details", BackgroundTransparency = 1, Position = UDim2.fromOffset(MAP + 24, 0), Size = UDim2.new(1, -(MAP + 24), 1, 0), ZIndex = 3 }, content)
	local card = soilCard(details, W - 2 * (EDGE + PAD) - MAP - 24, MAP)
	local dTitle = text(card, "", 40, { Name = "AreaName", TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(20, 12), Size = UDim2.new(1, -40, 0, 52) })
	local track, fill = bar(card, 400, 40, 0)
	track.Position = UDim2.fromOffset(20, 76)
	local dCount = text(track, "", 26, { TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), ZIndex = 3 })
	local dLines = text(card, "", 26, { Name = "Info", TextColor3 = MIST, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(20, 132), Size = UDim2.new(1, -40, 0, 136) })
	local skyButton = blockButton(card, "Sky View", 250, 70, GREEN, GREEN_RIM, ICONS.Sun, 34)
	skyButton.Name = "SkyView"
	skyButton.Position = UDim2.fromOffset(20, 272)
	skyButton.MouseButton1Click:Connect(function()
		closePanel(wrap)
		playerGui.UIEvents.SkyView:Fire("next")
	end)
	text(card, "Drop: water   Pool: hidden spring   Tent: spawn   Arrow: you", 24, { TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, 20, 1, -44), Size = UDim2.new(1, -40, 0, 30) })

	-- ---- the tiles ----
	local tiles = {} -- [i][j] = { frame, base Color3, zone, count }
	local tileLayer = new("Frame", { Name = "Tiles", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 3 }, box)
	local CELLS_PER_TILE = ((X1 - X0) / TILES) * ((Z1 - Z0) / TILES) / 16
	local FULL = CELLS_PER_TILE * 0.35 -- a tile looks fully green at this many grass cells (not every cell grows grass)
	local LIVE_GREEN = rgb(96, 176, 74)
	local GROUND = {
		Water = rgb(64, 150, 186), Grass = rgb(112, 168, 78), LeafyGrass = rgb(126, 168, 84), Sand = SAND,
		Sandstone = rgb(204, 128, 78), Rock = rgb(150, 112, 92), Slate = rgb(140, 118, 104), Basalt = rgb(120, 100, 92),
		Ground = rgb(196, 164, 122), Mud = rgb(150, 118, 86), Salt = rgb(226, 220, 204), Limestone = rgb(214, 196, 162),
	}
	local built = false
	-- (2026-12-06, owner: "make the map that you open more HD") The ground is drawn at HI x HI (was 64 x 64), its colours
	-- stepped a little so runs of one colour along a row merge into one frame (few frames for a sharp map). The live
	-- greening stays on the 64 x 64 grid: a see-through green frame over each tile with restored ground, as green as
	-- before (the same blend).
	local HI = 120 -- ~5,000 frames once merged (64 x 64 was 4,096 unmerged)
	local TH = MAP / HI
	local greenLayer = new("Frame", { Name = "Green", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 4 }, box)
	local function tileColour(t)
		return math.clamp(t.count / FULL, 0, 1) * 0.85
	end
	local function paintTile(t, i, j)
		if t.zone.noRestore or t.count <= 0 then
			return
		end
		if not t.frame then
			t.frame = new("Frame", { BorderSizePixel = 0, BackgroundColor3 = LIVE_GREEN, Position = UDim2.fromOffset(i * T, j * T), Size = UDim2.fromOffset(T + 0.6, T + 0.6), ZIndex = 4 }, greenLayer)
		end
		t.frame.BackgroundTransparency = 1 - tileColour(t)
	end
	local function buildTiles()
		built = true
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { workspace.Terrain }
		params.IgnoreWater = false
		for i = 0, TILES - 1 do
			tiles[i] = {}
			for j = 0, TILES - 1 do
				local x, z = toWorld((i + 0.5) * T, (j + 0.5) * T)
				tiles[i][j] = { zone = AreaMap.at(x, z), count = 0 }
			end
		end
		-- the sharp ground: colour and zone of every HI tile
		local hi = {}
		-- (2026-12-06, streaming) far ground isn't on this screen: use the server's reading (World.MapGround) when it's
		-- there, else read the ground here as before
		local packed = workspace:GetAttribute("MapGround")
		if type(packed) ~= "string" or #packed ~= HI * HI then
			packed = nil
		end
		local PACKED_MATERIALS = { "Water", "Grass", "LeafyGrass", "Sand", "Sandstone", "Rock", "Slate", "Basalt", "Ground", "Mud", "Salt", "Limestone" }
		for i = 0, HI - 1 do
			hi[i] = {}
			for j = 0, HI - 1 do
				local x, z = toWorld((i + 0.5) * TH, (j + 0.5) * TH)
				local base = SAND
				local name, step
				if packed then
					local code = string.byte(packed, i * HI + j + 1) - 48
					if code < 65 then
						name, step = PACKED_MATERIALS[code // 5 + 1] or "", code % 5
					end
				else
					local hit = workspace:Raycast(Vector3.new(x, 400, z), Vector3.new(0, -520, 0), params)
					if hit then
						name, step = hit.Material.Name, math.floor(math.clamp(hit.Position.Y / 140, 0, 1) * 4 + 0.5)
					end
				end
				if name then
					base = GROUND[name] or SAND
					local shade = 0.82 + step / 4 * 0.35
					base = Color3.new(math.min(base.R * shade, 1), math.min(base.G * shade, 1), math.min(base.B * shade, 1))
				end
				hi[i][j] = { base = base, zone = AreaMap.at(x, z) }
			end
			if i % 6 == 5 then
				task.wait()
			end
		end
		-- zone tint and outlines, then each row's runs of one colour as one frame
		-- colours snap to steps of 10, so near-equal neighbours join into one run
		local function key(c)
			return math.floor(c.R * 25.5 + 0.5) * 65536 + math.floor(c.G * 25.5 + 0.5) * 256 + math.floor(c.B * 25.5 + 0.5)
		end
		for j = 0, HI - 1 do
			local runStart, runColour, runKey = 0, nil, nil
			local function flush(endI)
				if runColour then
					new("Frame", { BorderSizePixel = 0, BackgroundColor3 = runColour, Position = UDim2.fromOffset(runStart * TH, j * TH), Size = UDim2.fromOffset((endI - runStart) * TH + 0.6, TH + 0.6), ZIndex = 3 }, tileLayer)
				end
			end
			for i = 0, HI - 1 do
				local t = hi[i][j]
				local border = false
				for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
					local n = hi[i + d[1]] and hi[i + d[1]][j + d[2]]
					if n and n.zone ~= t.zone then
						border = true
					end
				end
				local c = t.base:Lerp(t.zone.color or SAND, 0.12)
				if border then
					c = c:Lerp(rgb(60, 36, 20), 0.6)
				end
				local k = key(c)
				if k ~= runKey then
					flush(i)
					runStart, runColour, runKey = i, c, k
				end
			end
			flush(HI)
			if j % 16 == 15 then
				task.wait()
			end
		end
	end
	local function addCell(zoneIndex, key)
		local zdef = WaterConfig.Restore.Zones[zoneIndex]
		if not zdef then
			return
		end
		local column, row = key // 4096, key % 4096
		local x, z = zdef.min.X + (column + 0.5) * 4, zdef.min.Y + (row + 0.5) * 4
		local u, v = toMap(x, z)
		local i, j = math.floor(u / T), math.floor(v / T)
		local t = tiles[i] and tiles[i][j]
		if t then
			t.count += 1
			paintTile(t, i, j)
		end
	end
	-- cells that arrive before the tiles exist wait here
	local early = {}
	local seen = {}
	local Decor = require(Services.ReplicatedStorage.Shared.Water.Decor)
	local cellsRemote = Services.ReplicatedStorage:WaitForChild("WaterEvents"):WaitForChild("Cells")
	cellsRemote.OnClientEvent:Connect(function(_action, packed)
		if typeof(packed) ~= "buffer" or _action == "remove" then
			return -- (2026-12-16) "remove": the tutorial's starter patch drying out (on the island, green on the map anyway)
		end
		Decor.unpack(packed, function(zoneIndex, key)
			local id = zoneIndex * 16777216 + key
			if seen[id] then
				return
			end
			seen[id] = true
			if built and tiles[0] then
				addCell(zoneIndex, key)
			else
				table.insert(early, { zoneIndex, key })
			end
		end)
	end)

	-- ---- zone names (green with their progress) ----
	local labels = {}
	for _, area in AreaMap.all() do
		local u, v = toMap(area.center.X, area.center.Y)
		if area.alive then
			v += 52 -- below the island's spawn and the arrow, over the water
		end
		local label = text(box, area.name, 22, { Name = area.id, TextWrapped = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(u, v), Size = UDim2.fromOffset(150, 52), ZIndex = 6 })
		labels[area.id] = label
	end

	-- ---- markers ----
	local markers = new("Folder", { Name = "Markers" }, box)
	local spawnPart = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	if spawnPart then
		local u, v = toMap(spawnPart.Position.X, spawnPart.Position.Z)
		icon(box, ICONS.House, 38, { Name = "Spawn", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(u, v), ZIndex = 7 })
	end
	local arrow = text(box, "^", 56, { Name = "You", TextColor3 = RED, TextWrapped = false, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(40, 40), ZIndex = 9 })
	arrow:FindFirstChildOfClass("UIStroke").Color = WHITE
	arrow.BackgroundColor3 = WHITE
	arrow.BackgroundTransparency = 0.15
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, arrow)
	edge(arrow, RED, 3)
	local function partOf(source)
		if source:IsA("BasePart") then
			return source
		end
		return source:IsA("Model") and (source.PrimaryPart or source:FindFirstChildWhichIsA("BasePart", true)) or nil
	end

	-- ---- details of the picked zone ----
	local selected = nil
	local function showDetails()
		local area = selected
		if not area then
			return
		end
		dTitle.Text = area.name
		if area.noRestore then
			fill.Size = UDim2.fromScale(1, 1)
			dCount.Text = "Always alive"
			dLines.Text = `{whereIs(area.center.X, area.center.Y, area.radius)}\nThe living heart of the desert.\nNothing to restore here: refill and rest.`
		else
			local percent, complete, stage = areaState(area)
			local goal = if stage then stage.goal else area.goal
			local tag = if stage and stage.count > 1 then `Stage {stage.index}/{stage.count}: ` else ""
			fill.Size = UDim2.fromScale(if complete then 1 else math.clamp(percent / goal, 0, 1), 1)
			dCount.Text = if complete then `{tag}Complete!` else string.format("%s%.1f%% of %s%% goal", tag, percent, tostring(goal))
			local found = workspace:GetAttribute("Spring_" .. area.id)
			local spring = if found == true then "Hidden spring: found" elseif found == nil then "" else "Hidden spring: somewhere out there..."
			local stageReward = if stage then stage.reward else area.reward
			local reward = if stageReward and stageReward.text then `Reward: {stageReward.text}` else ""
			dLines.Text = `{whereIs(area.center.X, area.center.Y, area.radius)}\n{spring}\n{reward}`
		end
		for id, label in labels do
			label.TextColor3 = if id == area.id then GOLD else WHITE
		end
	end
	-- tapping the map picks the zone under the tap
	local picker = new("TextButton", { Name = "Pick", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 8 }, box)
	local mini = nil -- the mini map's frame, while it is open
	picker.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		if mini and box.Parent ~= content then
			fx.open(wrap) -- a click on the mini map: the whole map, with everything about each area
			return
		end
		local rel = (Vector2.new(input.Position.X, input.Position.Y) - box.AbsolutePosition) / box.AbsoluteSize * MAP
		local x, z = toWorld(rel.X, rel.Y)
		selected = AreaMap.at(x, z)
		showDetails()
	end)

	local function refresh()
		if not built then
			buildTiles()
			for _, c in early do
				addCell(c[1], c[2])
			end
			early = {}
		end
		for _, area in AreaMap.all() do
			local label = labels[area.id]
			if area.noRestore then
				label.TextStrokeColor3 = rgb(30, 70, 30)
			else
				local percent, complete, stage = areaState(area)
				local share = if complete then 1 else math.clamp(percent / (if stage then stage.goal else area.goal), 0, 1)
				label.TextStrokeColor3 = rgb(60, 36, 20):Lerp(rgb(30, 90, 30), share)
			end
		end
		markers:ClearAllChildren()
		for _, source in Services.CollectionService:GetTagged("WaterSource") do
			local part = partOf(source)
			-- a hidden spring stays off the map until it has been found
			if part and part.Position.Y > -1000 and (source:GetAttribute("Hidden") ~= true or source:GetAttribute("Discovered") == true) then
				local u, v = toMap(part.Position.X, part.Position.Z)
				icon(markers, if source:GetAttribute("Hidden") then ICONS.Spring else ICONS.Drop, (if source:GetAttribute("Hidden") then 40 else 32) * (if mini and not wrap.Visible then 0.5 else 1), { Name = "Water", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(u, v), ZIndex = 7 })
			end
		end
		if not selected then
			local rootPart = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			selected = if rootPart then AreaMap.at(rootPart.Position.X, rootPart.Position.Z) else WaterConfig.Areas.Oasis
		end
		showDetails()
	end
	fx.onOpen[wrap] = function()
		box.Parent, box.Position = content, UDim2.new()
		selected = nil -- opens on the zone you are in
		refresh()
	end
	Services.RunService.RenderStepped:Connect(function()
		if not wrap.Visible and not mini then
			return
		end
		local rootPart = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local camera = workspace.CurrentCamera
		arrow.Visible = rootPart ~= nil
		if rootPart then
			local u, v = toMap(rootPart.Position.X, rootPart.Position.Z)
			arrow.Position = UDim2.fromOffset(u, v)
			if mini and box.Parent ~= content then
				box.Position = UDim2.new(0.5, -u * mini.zoom, 0.5, -v * mini.zoom)
			end
			local look = camera.CFrame.LookVector
			-- on this map +Z is to the left and +X is down
			arrow.Rotation = math.deg(math.atan2(-look.Z, -look.X))
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			if wrap.Visible or mini then
				refresh()
			end
		end
	end)

	-- ---- the mini map (the sky view, over the player) ----
	local SIZE, ZOOM = 290, 1.9
	local function place() -- this map goes into the mini map's window, unless the panel shows it
		if mini and not wrap.Visible then
			box.Parent = mini.window
			mini.scale.Scale = ZOOM
			mini.small.Scale = 0.55
		end
	end
	local function setMini(on)
		local touch = Services.UserInputService.TouchEnabled and not Services.UserInputService.KeyboardEnabled
		if (mini ~= nil) == on or (on and touch) then
			return
		end
		if on then
			local frame = new("Frame", { Name = "MiniMap", BackgroundColor3 = SOIL_RIM, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -20, 1, -20), Size = UDim2.fromOffset(SIZE, SIZE) }, root)
			round(frame, 18)
			edge(frame, GOLD, 4)
			-- (a CanvasGroup would keep the corners round but draws the small names soft; the rim hides the corners instead)
			local window = new("Frame", { Name = "Window", BackgroundColor3 = rgb(196, 150, 96), BorderSizePixel = 0, ClipsDescendants = true, Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -16) }, frame)
			mini = { frame = frame, window = window, zoom = ZOOM, scale = new("UIScale", { Name = "MiniScale" }, nil), small = new("UIScale", { Name = "MiniScale" }, nil) }
			mini.scale.Parent, mini.small.Parent = box, arrow
			selected = nil
			task.spawn(refresh)
			place()
			fx.pop(frame, 0.5)
		else
			local was = mini
			mini = nil
			was.scale:Destroy()
			was.small:Destroy()
			box.Parent, box.Position = content, UDim2.new()
			was.frame:Destroy()
		end
	end
	wrap:GetPropertyChangedSignal("Visible"):Connect(function()
		if mini then
			mini.frame.Visible = not wrap.Visible
			if wrap.Visible then
				mini.scale.Scale, mini.small.Scale = 1, 1
			else
				place()
			end
		end
	end)
	player:GetAttributeChangedSignal("SkyStage"):Connect(function()
		setMini(player:GetAttribute("SkyStage") == 1)
	end)
end
