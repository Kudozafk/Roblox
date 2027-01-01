-- SkyView (2026-12-31, owner's video): M lifts the camera high over the player, M again pulls it back until the whole desert
-- lies there as one piece of land in the sky, M a third time dives back into the player. It is the real world, live: ground
-- turns green under it as anyone waters, and the player walks, rides and waters as always (the cursor still aims).
-- Every number: Shared.SkyView.SkyConfig. The mini map in the corner is Shared.UI.WorldMap's (it opens with SkyStage 1).
--   PlayerGui.UIEvents.SkyView (BindableEvent, made by GameUI): "next" (M, the Map button), "close"
-- player attributes while it is open, for the other scripts:
--   SkyStage = 1 over the player, 2 the whole desert (nil as soon as it goes back)   SkyBody = true while the body must be seen
--   from outside (FirstPerson)   SkyLift = 0 to 1, how high the eye is (WorldClient thins haze, storm and night)
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared:WaitForChild("SkyView"):WaitForChild("SkyConfig"))
local Look = require(Shared:WaitForChild("UILook"))
local Icons = require(Shared:WaitForChild("UI"):WaitForChild("HudIcons"))
local AreaMap = require(Shared.Water.AreaMap)
local WaterConfig = require(Shared.Water.Config)
local ArtifactLook = require(Shared.Artifacts.ArtifactLook)
local remote = ReplicatedStorage:WaitForChild("SkyViewEvents"):WaitForChild("Look")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local MIDDLE, CENTRE = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local GREEN, SAND = Color3.fromRGB(104, 220, 64), Color3.fromRGB(226, 190, 128)
local INK = Color3.fromRGB(24, 15, 9)
local touchOnly = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local zone = WaterConfig.Restore.Zones[1]
local MID = Vector3.new((zone.min.X + zone.max.X) / 2, 10, (zone.min.Y + zone.max.Y) / 2)
local HALF = Vector2.new((zone.max.X - zone.min.X) / 2, (zone.max.Y - zone.min.Y) / 2)

local function new(className, props, parent)
	local inst = Instance.new(className)
	for key, value in props do
		inst[key] = value
	end
	inst.Parent = parent
	return inst
end
local function text(parent, props)
	local label = new("TextLabel", { BackgroundTransparency = 1, FontFace = Look.font, TextColor3 = WHITE, TextSize = 20 }, nil)
	for key, value in props do
		label[key] = value
	end
	new("UIStroke", { Color = BLACK, Thickness = 2.5 }, label)
	label.Parent = parent
	return label
end
local function calm()
	return player:GetAttribute("ReducedEffects") == true
end
local function rootOf(who)
	local character = who.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

-- ---------- the state ----------
local stage = 0 -- where it is going: 0 the game, 1 over the player, 2 the whole desert
local open = false -- this script holds the camera
local from = nil -- the view a move started from
local began, lasts = 0, 1
local now = { far = 1, pitch = -10, yaw = 0, view = 70, whole = 0 } -- the view this frame (whole: 0 centred on the player, 1 on the map)
local yaw = 0 -- where the player has turned it to
local tilt = { 0, 0 } -- degrees added to each stage's pitch
local zoom = { 1, 1 }
local follow = nil -- the smoothed place the view hangs over
local before = { view = 70, pitch = -10 } -- the game's own view
local controls = nil
local gui -- below

-- how far back the whole desert fits, for this turn, tilt and screen
local fitKey, fitFar = "", 2400
local function wholeFar(turn, pitch)
	local size = workspace.CurrentCamera.ViewportSize
	local key = string.format("%.2f %.2f %d %d", turn, pitch, size.X, size.Y)
	if key == fitKey then
		return fitFar
	end
	fitKey = key
	local up = math.tan(math.rad(Config.World.view) / 2)
	local side = up * size.X / math.max(size.Y, 1)
	local rotation = CFrame.Angles(0, math.rad(turn), 0) * CFrame.Angles(math.rad(-pitch), 0, 0)
	local edge = Config.World.edge
	local low, high = 400, 9000
	for _ = 1, 14 do
		local far = (low + high) / 2
		local eye = CFrame.new(rotation.LookVector * -far) * rotation
		local fits = true
		for x = -1, 1, 2 do
			for z = -1, 1, 2 do
				local at = eye:PointToObjectSpace(Vector3.new(HALF.X * x, 0, HALF.Y * z))
				local depth = -at.Z
				if depth < 10 or math.abs(at.X) / depth > side * edge.side or at.Y / depth > up * edge.top or -at.Y / depth > up * edge.bottom then
					fits = false
				end
			end
		end
		if fits then
			high = far
		else
			low = far
		end
	end
	fitFar = high
	return fitFar
end

local function pitchOf(index)
	return math.clamp((if index == 1 then Config.Area.pitch else Config.World.pitch) + tilt[index], Config.Pitch[1], Config.Pitch[2])
end
local function farOf(index)
	return if index == 1 then Config.Area.far * zoom[1] else wholeFar(yaw, pitchOf(2)) * zoom[2]
end
-- where the view is going
local function goal()
	if stage == 0 then
		local third = player:GetAttribute("ThirdPerson") == true
		return { far = if third then 13 else 0.4, pitch = before.pitch, yaw = yaw, view = before.view, whole = 0 }
	elseif stage == 1 then
		return { far = farOf(1), pitch = pitchOf(1), yaw = yaw, view = Config.Area.view, whole = 0 }
	end
	-- zoomed in, the whole desert slides over to the player
	local near = math.clamp((zoom[2] - 0.45) / 0.5, 0, 1)
	return { far = farOf(2), pitch = pitchOf(2), yaw = yaw, view = Config.World.view, whole = near * near * (3 - 2 * near) }
end

-- ---------- sounds ----------
local sounds, wind = {}, nil
for name, def in Config.Sounds do
	local s = new("Sound", { Name = "Sky" .. name, SoundId = def.id, Volume = def.volume, SoundGroup = SoundService:FindFirstChild("Effects") }, SoundService)
	sounds[name] = s
end
wind = sounds.Wind
wind.Looped, wind.Volume = true, 0
local function sound(name)
	sounds[name].TimePosition = 0
	sounds[name]:Play()
end

-- ---------- clouds ----------
local sky = new("Folder", { Name = "SkyViewClouds" }, nil)
local puffs = {} -- { part, image, drift, born, life, clear }
local function puff(at, size, clear, life, drift)
	local part = new("Part", { Name = "Cloud", Size = Vector3.one * 0.1, Transparency = 1, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Position = at }, nil)
	local board = new("BillboardGui", { Size = UDim2.fromScale(size, size), LightInfluence = 0.6, Brightness = 1.1, MaxDistance = 1e6, ResetOnSpawn = false }, part)
	local image = new("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(if math.random() < 0.5 then 1 else -1, 1), AnchorPoint = MIDDLE, Position = CENTRE, Image = Config.Clouds[math.random(#Config.Clouds)], ImageTransparency = 1 }, board)
	part.Parent = sky
	local item = { part = part, image = image, drift = drift or Vector3.zero, born = os.clock(), life = life, clear = clear }
	table.insert(puffs, item)
	return item
end
local function stepPuffs(dt)
	for index = #puffs, 1, -1 do
		local item = puffs[index]
		local age = os.clock() - item.born
		if item.life and age > item.life then
			item.part:Destroy()
			table.remove(puffs, index)
			continue
		end
		local show = math.clamp(age / 0.45, 0, 1)
		if item.life then
			show = math.min(show, math.clamp((item.life - age) / 0.9, 0, 1))
		end
		item.image.ImageTransparency = 1 - (1 - item.clear) * show * (item.dim or 1)
		if item.drift ~= Vector3.zero then
			item.part.Position += item.drift * dt
		end
	end
end
local function clearPuffs()
	for _, item in puffs do
		item.part:Destroy()
	end
	table.clear(puffs)
end
-- the camera goes up through a layer of cloud between the two views
local function breakThrough()
	if calm() then
		return
	end
	local rotation = CFrame.Angles(0, math.rad(yaw), 0) * CFrame.Angles(math.rad(-pitchOf(2)), 0, 0)
	local back = -rotation.LookVector
	local centre = (follow or MID):Lerp(MID, 0.4)
	for index = 1, 16 do
		local at = centre + back * (620 + index * 55)
		local a, r = index * 2.4, 120 + math.random() * 260
		local out = rotation.RightVector * math.cos(a) * r * 1.5 + rotation.UpVector * math.sin(a) * r
		puff(at + out, 260 + math.random() * 220, 0.12, 2.1 + math.random() * 0.7, out.Unit * 70)
	end
end
-- a few small ones drift over the land while the whole desert is in view
local drifting = {}
local function driftClouds(on)
	if on and #drifting == 0 and not calm() then
		for index = 1, 7 do
			local at = MID + Vector3.new((math.random() * 2 - 1) * HALF.X * 1.25, 330 + math.random() * 160, ((index - 0.5) / 7 * 2 - 1) * HALF.Y * 1.1)
			table.insert(drifting, puff(at, 170 + math.random() * 130, 0.2, nil, Vector3.new(9 + math.random() * 8, 0, 0)))
		end
	elseif not on then
		for _, item in drifting do
			item.life = os.clock() - item.born + 0.9
		end
		table.clear(drifting)
	end
end
-- cloud lies over ground that has not arrived yet
local cover = {} -- { x, z, item }
local probe = RaycastParams.new()
probe.FilterType, probe.FilterDescendantsInstances, probe.IgnoreWater = Enum.RaycastFilterType.Include, { workspace.Terrain }, false
local COLUMNS = 11
local nextProbe = 0
local function coverMissing(on)
	if not on then
		for _, spot in cover do
			if spot.item then
				spot.item.life = os.clock() - spot.item.born + 0.9
			end
		end
		table.clear(cover)
		return
	end
	if #cover == 0 then
		for i = 0, COLUMNS - 1 do
			for j = 0, COLUMNS - 1 do
				table.insert(cover, { x = MID.X + (i / (COLUMNS - 1) * 2 - 1) * HALF.X * 0.97, z = MID.Z + (j / (COLUMNS - 1) * 2 - 1) * HALF.Y * 0.97 })
			end
		end
	end
	if os.clock() < nextProbe then
		return
	end
	nextProbe = os.clock() + 0.3
	for _, spot in cover do
		if spot.here then
			continue
		end
		spot.here = workspace:Raycast(Vector3.new(spot.x, 400, spot.z), Vector3.new(0, -560, 0), probe) ~= nil
		if spot.here and spot.item then
			spot.item.life = os.clock() - spot.item.born + 1.9 -- (the ground needs a moment to be drawn once it is here)
		elseif not spot.here and not spot.item then
			spot.item = puff(Vector3.new(spot.x + math.random(-45, 45), 40 + math.random() * 90, spot.z + math.random(-45, 45)), 560 + math.random() * 160, 0, nil)
		end
	end
end

-- ---------- the screen ----------
gui = new("ScreenGui", { Name = "SkyView", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 0, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
local marks = new("Frame", { Name = "Marks", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)
local unit = 1 -- one design pixel

-- what it is and the keys, under the restoration bar. On a touch screen its two halves are buttons.
local head = new("Frame", { Name = "Head", AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = INK, BackgroundTransparency = 0.25, BorderSizePixel = 0, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 44), ZIndex = 20 }, gui)
local headScale = new("UIScale", {}, head)
new("UICorner", { CornerRadius = UDim.new(0, 12) }, head)
new("UIStroke", { Color = Look.edge, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, head)
new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, head)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 9), SortOrder = Enum.SortOrder.LayoutOrder }, head)
local function words(order, str, color)
	return text(head, { Text = str, TextSize = 21, TextColor3 = color or WHITE, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), LayoutOrder = order, ZIndex = 21 })
end
local function key(order, str)
	local cap = new("Frame", { BackgroundColor3 = Look.panel, BorderSizePixel = 0, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(30, 30), LayoutOrder = order, ZIndex = 21 }, head)
	new("UICorner", { CornerRadius = UDim.new(0, 7) }, cap)
	new("UIStroke", { Color = Look.edge, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, cap)
	new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, cap)
	return text(cap, { Text = str, TextSize = 19, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 14, 1, 0), ZIndex = 22 })
end
local title = words(1, "", Config.You)
local nextWords
if touchOnly then
	local function button(order, str, color)
		local b = new("TextButton", { Text = "", AutoButtonColor = true, BackgroundColor3 = color, BorderSizePixel = 0, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(90, 36), LayoutOrder = order, ZIndex = 21 }, head)
		new("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
		new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, b)
		return b, text(b, { Text = str, TextSize = 22, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 60, 1, 0), ZIndex = 22 })
	end
	head.Size = UDim2.fromOffset(0, 50)
	local go, label = button(2, "", Color3.fromRGB(46, 146, 44))
	nextWords = label
	local away = button(3, "Close", Color3.fromRGB(150, 60, 44))
	go.Activated:Connect(function()
		local events = playerGui:FindFirstChild("UIEvents")
		events.SkyView:Fire("next")
	end)
	away.Activated:Connect(function()
		playerGui.UIEvents.SkyView:Fire("close")
	end)
else
	key(2, "M")
	nextWords = words(3, "")
	key(4, "Wheel")
	words(5, "Zoom")
	key(6, "Right mouse")
	words(7, "Turn")
end

-- the four lands: name, how green, a bar
local lands = {}
for _, area in AreaMap.all() do
	local holder = new("Frame", { Name = area.id, BackgroundTransparency = 1, AnchorPoint = MIDDLE, Size = UDim2.fromOffset(260, 66), Visible = false, ZIndex = 3 }, marks)
	local scale = new("UIScale", { Scale = 0 }, holder)
	text(holder, { Text = area.name, TextSize = 25, Size = UDim2.new(1, 0, 0, 30), ZIndex = 4 })
	local track = new("Frame", { BackgroundColor3 = Look.track, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 33), Size = UDim2.fromOffset(170, 22), ZIndex = 4 }, holder)
	new("UICorner", { CornerRadius = UDim.new(0, 7) }, track)
	new("UIStroke", { Color = Look.edge, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, track)
	local fill = new("Frame", { BackgroundColor3 = GREEN, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), ZIndex = 5 }, track)
	new("UICorner", { CornerRadius = UDim.new(0, 7) }, fill)
	local count = text(track, { TextSize = 17, Size = UDim2.fromScale(1, 1), ZIndex = 6 })
	table.insert(lands, { area = area, holder = holder, scale = scale, fill = fill, count = count, at = Vector3.new(area.center.X, 12, area.center.Y), low = if area == WaterConfig.Areas.Oasis then 92 else 0 })
end

-- places: the market, the Treasure Tent, water (a hidden spring once found), the teleporters
local places = {} -- { holder, scale, at, far }
local placesAt = 0
local function place(name, at, iconId, label, size)
	local holder = new("Frame", { Name = name, BackgroundColor3 = INK, BackgroundTransparency = 0.3, BorderSizePixel = 0, AnchorPoint = MIDDLE, Size = UDim2.fromOffset(size, size), Visible = false, ZIndex = 2 }, marks)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, holder)
	new("UIStroke", { Color = SAND, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, holder)
	new("ImageLabel", { BackgroundTransparency = 1, Image = "rbxassetid://" .. iconId, ScaleType = Enum.ScaleType.Fit, AnchorPoint = MIDDLE, Position = CENTRE, Size = UDim2.fromScale(0.84, 0.84), ZIndex = 3 }, holder)
	local words3 = nil
	if label then
		words3 = text(holder, { Text = label, TextSize = 17, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 1), Size = UDim2.fromOffset(160, 20), ZIndex = 3 })
	end
	table.insert(places, { holder = holder, scale = new("UIScale", { Scale = 0 }, holder), at = at, label = words3 })
end
local function refreshPlaces()
	for _, item in places do
		item.holder:Destroy()
	end
	table.clear(places)
	local map = workspace:FindFirstChild("Map")
	local market = map and map:FindFirstChild("Market")
	local function pivot(object)
		return if object:IsA("PVInstance") then object:GetPivot().Position else nil
	end
	local villager = market and market:FindFirstChild("DesertVillager")
	if villager and pivot(villager) then
		place("Shop", pivot(villager) + Vector3.new(0, 12, 0), Icons.House, "Shop", 40)
	end
	local tent = market and market:FindFirstChild("TreasureTent")
	if tent and pivot(tent) then
		place("TreasureTent", pivot(tent) + Vector3.new(0, 14, 0), Icons.Chest, "Treasure Tent", 40)
	end
	for _, source in CollectionService:GetTagged("WaterSource") do
		local part = if source:IsA("BasePart") then source else source:IsA("Model") and (source.PrimaryPart or source:FindFirstChildWhichIsA("BasePart", true))
		local hidden = source:GetAttribute("Hidden") == true
		if part and part.Position.Y > -1000 and (not hidden or source:GetAttribute("Discovered") == true) then
			place("Water", part.Position + Vector3.new(0, 6, 0), if hidden then Icons.Spring else Icons.Drop, nil, 30)
		end
	end
	if player:GetAttribute("Pass_Teleport") == true then
		for _, spot in map and map:FindFirstChild("TeleportPoints") and map.TeleportPoints:GetChildren() or {} do
			if spot:IsA("BasePart") then
				place("Teleporter", spot.Position + Vector3.new(0, 8, 0), Icons.Teleporter, nil, 34)
			end
		end
	end
end

-- players: their picture in a ring of their colour, an arrow the way they face, a column of light where they stand
local pins = {} -- [player]
local beacons = new("Folder", { Name = "SkyViewBeacons" }, nil)
local function colourOf(who)
	if who == player then
		return Config.You
	end
	local order = 0
	for _, other in Players:GetPlayers() do
		if other ~= player then
			order += 1
			if other == who then
				break
			end
		end
	end
	return Config.Friends[(order - 1) % #Config.Friends + 1]
end
local pictures = {} -- [UserId] = image
local function dropPin(who)
	local pin = pins[who]
	if pin then
		pins[who] = nil
		pin.holder:Destroy()
		pin.part:Destroy()
	end
end
local function pinOf(who)
	local pin = pins[who]
	if pin then
		return pin
	end
	local color = colourOf(who)
	local size = if who == player then 58 else 52
	local holder = new("Frame", { Name = who.Name, BackgroundTransparency = 1, AnchorPoint = MIDDLE, Size = UDim2.fromOffset(size, size), Visible = false, ZIndex = if who == player then 9 else 8 }, marks)
	local scale = new("UIScale", { Scale = 0 }, holder)
	local spin = new("Frame", { Name = "Facing", BackgroundTransparency = 1, AnchorPoint = MIDDLE, Position = CENTRE, Size = UDim2.fromScale(1, 1), ZIndex = 8 }, holder)
	local nose = new("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = MIDDLE, Position = UDim2.new(0.5, 0, 0, -5), Size = UDim2.fromOffset(20, 20), Rotation = 45, ZIndex = 8 }, spin)
	new("UIStroke", { Color = BLACK, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, nose)
	local disc = new("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 9 }, holder)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, disc)
	new("UIStroke", { Color = BLACK, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, disc)
	local face = new("ImageLabel", { BackgroundColor3 = Color3.fromRGB(70, 50, 36), BorderSizePixel = 0, AnchorPoint = MIDDLE, Position = CENTRE, Size = UDim2.new(1, -9, 1, -9), Image = pictures[who.UserId] or "", ZIndex = 10 }, disc)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, face)
	local name = text(holder, { Text = if who == player then "You" else who.DisplayName, TextColor3 = color, TextSize = 21, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 3), Size = UDim2.fromOffset(220, 24), ZIndex = 9 })
	if not pictures[who.UserId] then
		task.spawn(function()
			local ok, image = pcall(Players.GetUserThumbnailAsync, Players, math.max(who.UserId, 1), Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
			if ok and image then
				pictures[who.UserId] = image
				face.Image = image
			end
		end)
	end
	local part = new("Part", { Name = "Beacon", Size = Vector3.one * 0.1, Transparency = 1, Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false }, beacons)
	local low = new("Attachment", {}, part)
	local high = new("Attachment", { Position = Vector3.new(0, 340, 0) }, part)
	local beam = new("Beam", { Attachment0 = low, Attachment1 = high, FaceCamera = true, Segments = 1, Width0 = 26, Width1 = 8, Texture = ArtifactLook.Images.Glow, TextureMode = Enum.TextureMode.Stretch, TextureLength = 1, LightEmission = 1, LightInfluence = 0, Brightness = 2, Color = ColorSequence.new(color), Transparency = NumberSequence.new(1) }, part)
	local ground = new("BillboardGui", { Size = UDim2.fromScale(90, 90), LightInfluence = 0, Brightness = 1.6, MaxDistance = 1e6 }, part)
	local ring = new("ImageLabel", { BackgroundTransparency = 1, Image = ArtifactLook.Images.Ring, ImageColor3 = color, ImageTransparency = 1, AnchorPoint = MIDDLE, Position = CENTRE, Size = UDim2.fromScale(0.3, 0.3) }, ground)
	pin = { holder = holder, scale = scale, spin = spin, name = name, part = part, beam = beam, ring = ring, color = color, shown = 0 }
	pins[who] = pin
	return pin
end
Players.PlayerRemoving:Connect(dropPin)

-- puts `holder` over a spot of the world; returns whether it is on the screen
local function pinTo(camera, holder, at)
	local spot, on = camera:WorldToViewportPoint(at)
	holder.Position = UDim2.fromOffset(spot.X, spot.Y)
	return on and spot.Z > 0
end

local function drawPins(camera, lift, whole, dt)
	local size = camera.ViewportSize
	local pulse = os.clock() % 1.8 / 1.8
	for _, who in Players:GetPlayers() do
		local root = rootOf(who)
		if not root then
			if pins[who] then
				pins[who].holder.Visible = false
				pins[who].beam.Transparency = NumberSequence.new(1)
				pins[who].ring.ImageTransparency = 1
			end
			continue
		end
		local pin = pinOf(who)
		local at = root.Position
		-- over the player's own head it waits until they are small
		pin.shown += ((if lift > (if who == player then 0.45 else 0.2) then 1 else 0) - pin.shown) * math.min(1, dt * 9)
		local spot = camera:WorldToViewportPoint(at + Vector3.new(0, 7, 0))
		local x, y = spot.X, spot.Y - 52 * unit * pin.shown
		if spot.Z <= 0 then
			x, y = size.X - x, size.Y * 2
		end
		-- a friend outside the picture waits at its edge, with how far away they are
		local sideGap, topGap, lowGap = 60 * unit, 120 * unit, 150 * unit
		local cx, cy = math.clamp(x, sideGap, size.X - sideGap), math.clamp(y, topGap, size.Y - lowGap)
		local outside = math.abs(cx - x) + math.abs(cy - y) > 4
		pin.holder.Position = UDim2.fromOffset(cx, cy)
		pin.holder.Visible = pin.shown > 0.02 and (who ~= player or not outside or stage == 2)
		pin.scale.Scale = math.max(0.01, pin.shown * unit * (if outside then 0.8 elseif whole > 0.5 then 1 else 0.9))
		local facing
		if outside then
			facing = math.deg(math.atan2(y - cy, x - cx)) + 90
			local mine = rootOf(player)
			pin.name.Text = if mine then `{who.DisplayName}  {math.floor((mine.Position - at).Magnitude / 10 + 0.5) * 10}` else who.DisplayName
		else
			local tip = camera:WorldToViewportPoint(at + root.CFrame.LookVector * Vector3.new(1, 0, 1) * 20)
			local foot = camera:WorldToViewportPoint(at)
			facing = math.deg(math.atan2(tip.Y - foot.Y, tip.X - foot.X)) + 90
			pin.name.Text = if who == player then "You" else who.DisplayName
		end
		pin.spin.Rotation = facing
		pin.part.Position = at - Vector3.new(0, 2, 0)
		local glow = math.clamp((lift - 0.5) * 2, 0, 1) * (0.5 + 0.5 * whole)
		pin.beam.Transparency = NumberSequence.new(1 - 0.75 * glow, 1)
		pin.ring.Size = UDim2.fromScale(0.15 + pulse * 0.85, 0.15 + pulse * 0.85)
		pin.ring.ImageTransparency = 1 - (1 - pulse) * 0.9 * glow
	end
end

local function drawLands(camera, whole)
	for index, land in lands do
		local want = math.clamp(whole * 3 - 1.2 - index * 0.16, 0, 1)
		want = 1 - (1 - want) ^ 3
		land.holder.Visible = want > 0.02 and pinTo(camera, land.holder, land.at)
		land.holder.Position += UDim2.fromOffset(0, land.low * unit)
		land.scale.Scale = math.max(0.01, want * unit)
		local percent = tonumber(workspace:GetAttribute("Area_" .. land.area.id)) or 0
		local full = percent >= 99.95
		land.fill.Size = UDim2.fromScale(math.clamp(percent / 100, 0, 1), 1)
		land.count.Text = if full then "100%" else string.format("%.1f%%", percent)
		land.fill.BackgroundColor3 = if full then Config.You else GREEN
	end
end

local function drawPlaces(camera, lift, whole)
	if os.clock() > placesAt then
		placesAt = os.clock() + 2
		refreshPlaces()
	end
	local want = math.clamp(lift * 3 - 1.4, 0, 1)
	for _, item in places do
		item.holder.Visible = want > 0.02 and pinTo(camera, item.holder, item.at)
		item.scale.Scale = math.max(0.01, want * unit * (1 - 0.3 * whole))
		if item.label then
			item.label.Visible = whole < 0.5
		end
	end
end

-- ---------- turning and zooming ----------
local turning = false
local fingers = {} -- [input] = true: fingers on the world
UserInputService.InputBegan:Connect(function(input, processed)
	if not open or stage == 0 or processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		turning = true
	elseif input.UserInputType == Enum.UserInputType.Touch then
		fingers[input] = true
	elseif input.KeyCode == Enum.KeyCode.ButtonB then
		playerGui.UIEvents.SkyView:Fire("close")
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		turning = false
	end
	fingers[input] = nil
end)
local function turnBy(x, y)
	yaw = (yaw - x + 180) % 360 - 180
	if stage > 0 then
		tilt[stage] = math.clamp(pitchOf(stage) + y, Config.Pitch[1], Config.Pitch[2]) - (if stage == 1 then Config.Area.pitch else Config.World.pitch)
	end
end
local function zoomBy(times)
	if stage > 0 then
		local range = (if stage == 1 then Config.Area else Config.World).zoom
		zoom[stage] = math.clamp(zoom[stage] * times, range[1], range[2])
	end
end
UserInputService.InputChanged:Connect(function(input, processed)
	if not open or stage == 0 then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseMovement and turning then
		turnBy(input.Delta.X * Config.Turn.mouse, input.Delta.Y * Config.Turn.mouse * 0.6)
	elseif input.UserInputType == Enum.UserInputType.MouseWheel and not processed then
		zoomBy(Config.Wheel ^ input.Position.Z)
	elseif input.UserInputType == Enum.UserInputType.Touch and fingers[input] then
		local count = 0
		for _ in fingers do
			count += 1
		end
		if count == 1 then
			turnBy(input.Delta.X * Config.Turn.touch, input.Delta.Y * Config.Turn.touch * 0.6)
		end
	end
end)
local pinched = 1
UserInputService.TouchPinch:Connect(function(_, scale, _, state, processed)
	if state == Enum.UserInputState.Begin then
		pinched = 1
	end
	if open and not processed and scale > 0 then
		zoomBy(pinched / scale)
		pinched = scale
	end
end)

-- ---------- opening and closing ----------
task.spawn(function()
	local ok, module = pcall(function()
		return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 20))
	end)
	controls = if ok then module:GetControls() else nil
	pcall(ContentProvider.PreloadAsync, ContentProvider, { sounds.Rise, sounds.World, sounds.Dive, table.unpack(Config.Clouds) })
end)

local function setStage(index, seconds)
	stage = index
	from, began, lasts = table.clone(now), os.clock(), seconds
	player:SetAttribute("SkyStage", if index > 0 then index else nil)
	title.Text = if index == 2 then "The Whole Desert" else "Sky View"
	nextWords.Text = if index == 2 then "Back" else "See it all"
end

-- everything this script holds is given back. `camera`: false when another script has taken the camera (a dig)
local function finish(camera)
	if not open then
		return
	end
	open, stage, turning = false, 0, false
	table.clear(fingers)
	RunService:UnbindFromRenderStep("SkyView")
	RunService:UnbindFromRenderStep("SkySwim")
	local eye = workspace.CurrentCamera
	eye.FieldOfView = before.view
	for _, name in { "SkyStage", "SkyBody", "SkyLift", "DecorCentre" } do
		player:SetAttribute(name, nil)
	end
	if camera ~= false then
		local character = player.Character
		local spot = character and (character:FindFirstChild("Head") or character:FindFirstChild("HumanoidRootPart"))
		local look = CFrame.Angles(0, math.rad(yaw), 0) * CFrame.Angles(math.rad(-before.pitch), 0, 0)
		if spot then
			eye.CFrame = CFrame.new(spot.Position) * look
		end
		-- whoever died and came back up there has a new body: the camera must not go on following the old one
		local subject = eye.CameraSubject
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and (subject == nil or not subject:IsDescendantOf(workspace)) then
			eye.CameraSubject = humanoid
		end
		eye.CameraType = Enum.CameraType.Custom
		-- the game's camera has been saving up every move of the mouse since it was put aside: for its first frames it is held
		-- to the way the player looked, or it would jump
		local frames = 0
		RunService:BindToRenderStep("SkyLanding", Enum.RenderPriority.Camera.Value + 4, function()
			frames += 1
			if open or frames > 3 or eye.CameraType ~= Enum.CameraType.Custom then
				RunService:UnbindFromRenderStep("SkyLanding")
				return
			end
			local third = player:GetAttribute("ThirdPerson") == true
			local middle = eye.Focus.Position
			eye.CFrame = if third then CFrame.new(middle) * look * CFrame.new(0, 0, (eye.CFrame.Position - middle).Magnitude) else CFrame.new(eye.CFrame.Position) * look
		end)
	end
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	SoundService:SetListener(Enum.ListenerType.Camera)
	wind:Stop()
	gui.Enabled = false
	for who in table.clone(pins) do
		dropPin(who)
	end
	driftClouds(false)
	coverMissing(false)
	clearPuffs()
	sky.Parent, beacons.Parent = nil, nil
	remote:FireServer(false)
end

local lift, heard = 0, nil
local function step(dt)
	local camera = workspace.CurrentCamera
	if player:GetAttribute("InIntro") == true or player:GetAttribute("OnTitle") == true then
		finish(player:GetAttribute("InIntro") ~= true)
		return
	end
	local root = rootOf(player)
	local head3 = player.Character and player.Character:FindFirstChild("Head")
	if root then
		local at = root.Position
		if not follow or (at - follow).Magnitude > 120 then -- a teleport: glide there quickly
			follow = if follow then follow:Lerp(at, math.min(1, dt * 5)) else at
		else
			follow = follow:Lerp(at, 1 - math.exp(-dt * 11))
		end
	end
	if not follow then
		follow = MID
	end
	-- the view
	local to = goal()
	local t = math.clamp((os.clock() - began) / lasts, 0, 1)
	local e = t * t * t * (t * (t * 6 - 15) + 10)
	if stage == 0 then
		e = 1 - (1 - e) ^ 1.25
	end
	if t < 1 then
		now.far = math.exp(math.log(math.max(from.far, 0.4)) + (math.log(math.max(to.far, 0.4)) - math.log(math.max(from.far, 0.4))) * e)
		now.pitch = from.pitch + (to.pitch - from.pitch) * (if stage == 0 then e ^ 2.2 else e)
		now.yaw = from.yaw + ((to.yaw - from.yaw + 180) % 360 - 180) * e
		now.view = from.view + (to.view - from.view) * e
		-- what it looks at moves from the player to the middle of the map as it gets farther, not before
		local w = if math.abs(to.far - from.far) > 1 then math.clamp((now.far - from.far) / (to.far - from.far), 0, 1) else e
		now.whole = from.whole + (to.whole - from.whole) * w
	elseif stage == 0 then
		finish()
		return
	else
		local k = 1 - math.exp(-dt * 10)
		now.far += (to.far - now.far) * k
		now.pitch += (to.pitch - now.pitch) * k
		now.yaw += ((to.yaw - now.yaw + 180) % 360 - 180) * k
		now.view += (to.view - now.view) * k
		now.whole += (to.whole - now.whole) * k
	end
	-- close in it must end exactly in the head
	local near = math.clamp(now.far / 50, 0, 1)
	local hang = if head3 and near < 1 then head3.Position:Lerp(follow, near) else follow
	local focus = hang:Lerp(MID, now.whole)
	local rotation = CFrame.Angles(0, math.rad(now.yaw), 0) * CFrame.Angles(math.rad(-now.pitch), 0, 0)
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Scriptable
	end
	camera.CFrame = CFrame.new(focus) * rotation * CFrame.new(0, 0, now.far)
	camera.Focus = CFrame.new(focus)
	camera.FieldOfView = now.view
	-- the cursor is free (it aims the water); the right button holds it while it turns the view
	UserInputService.MouseBehavior = if turning then Enum.MouseBehavior.LockCurrentPosition else Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = true
	UserSettings():GetService("UserGameSettings").RotationType = Enum.RotationType.MovementRelative
	local _, stick = nil, UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1)
	for _, item in stick do
		if item.KeyCode == Enum.KeyCode.Thumbstick2 and item.Position.Magnitude > 0.2 then
			turnBy(item.Position.X * Config.Turn.stick * dt, -item.Position.Y * Config.Turn.stick * 0.6 * dt)
		end
	end
	-- how high it is: 0 in the head, 1 from about 300 studs up
	lift = math.clamp(math.log(math.max(now.far, 8) / 8) / math.log(40), 0, 1)
	local stepped = math.floor(lift * 20 + 0.5) / 20
	if player:GetAttribute("SkyLift") ~= stepped then
		player:SetAttribute("SkyLift", stepped)
	end
	local body = now.far > 7 or nil
	if player:GetAttribute("SkyBody") ~= body then
		player:SetAttribute("SkyBody", body)
	end
	if root and (not player:GetAttribute("DecorCentre") or (player:GetAttribute("DecorCentre") - root.Position).Magnitude > 12) then
		player:SetAttribute("DecorCentre", root.Position) -- the meadow grows round the player, not under the camera (GroundDecor)
	end
	-- the ears stay with the body
	if root and heard ~= root then
		heard = root
		SoundService:SetListener(Enum.ListenerType.ObjectPosition, root)
	end
	wind.Volume = Config.Sounds.Wind.volume * lift * lift * (0.5 + 0.5 * now.whole)
	-- the screen
	unit = math.clamp(math.min(camera.ViewportSize.X / 1500, camera.ViewportSize.Y / 800), 0.55, 1.5)
	headScale.Scale = unit * math.max(0.01, math.clamp(lift * 2 - 0.8, 0, 1))
	local bar = playerGui:FindFirstChild("DesertGreenBar", true)
	head.Position = UDim2.new(0.5, 0, 0, if bar and bar.AbsoluteSize.Y > 0 then bar.AbsolutePosition.Y + bar.AbsoluteSize.Y + (gui.AbsolutePosition.Y * -1) + 6 * unit else 96 * unit)
	drawPins(camera, lift, now.whole, dt)
	drawLands(camera, now.whole)
	drawPlaces(camera, lift, now.whole)
	if stage == 2 then
		coverMissing(true)
	end
	stepPuffs(dt)
end

local function start()
	local camera = workspace.CurrentCamera
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = rootOf(player)
	if not root or not humanoid or humanoid.Health <= 0 or camera.CameraType == Enum.CameraType.Scriptable or player:GetAttribute("InIntro") == true or player:GetAttribute("OnTitle") == true then
		return false
	end
	open = true
	local x, y = camera.CFrame:ToOrientation()
	before.view, before.pitch = camera.FieldOfView, -math.deg(x)
	yaw = math.deg(y)
	tilt, zoom = { 0, 0 }, { 1, 1 }
	follow = root.Position
	now = { far = math.max((camera.CFrame.Position - root.Position).Magnitude, 0.5), pitch = before.pitch, yaw = yaw, view = before.view, whole = 0 }
	heard, placesAt = nil, 0
	sky.Parent, beacons.Parent = workspace, workspace
	gui.Enabled = true
	wind.Volume = 0
	wind:Play()
	remote:FireServer(true)
	-- after the game's camera, the panels' mouse (GameUI) and the jetpack's wider view
	RunService:BindToRenderStep("SkyView", Enum.RenderPriority.Camera.Value + 4, step)
	-- swimming goes where the camera looks: from up here that is straight down, so keep it level
	RunService:BindToRenderStep("SkySwim", Enum.RenderPriority.Input.Value + 2, function()
		local who = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if who and who:GetState() == Enum.HumanoidStateType.Swimming and controls then
			local move = controls:GetMoveVector()
			if move.Magnitude > 0.05 then
				player:Move(CFrame.Angles(0, math.rad(now.yaw), 0):VectorToWorldSpace(Vector3.new(move.X, 0, move.Z)), false)
			end
		end
	end)
	return true
end

local function forward()
	if stage == 0 then
		if not open and not start() then
			return
		end
		setStage(1, Config.Seconds.rise)
		sound("Rise")
	elseif stage == 1 then
		yaw = math.floor(yaw / 90 + 0.5) * 90 -- the map lies straight in the picture
		setStage(2, Config.Seconds.world)
		sound("World")
		breakThrough()
		driftClouds(true)
	else
		setStage(0, Config.Seconds.dive2)
		sound("Dive")
		driftClouds(false)
		coverMissing(false)
	end
end
local function close()
	if open and stage > 0 then
		setStage(0, if stage == 2 then Config.Seconds.dive2 else Config.Seconds.dive)
		sound("Dive")
		driftClouds(false)
		coverMissing(false)
	end
end

task.spawn(function()
	local event = playerGui:WaitForChild("UIEvents"):WaitForChild("SkyView")
	event.Event:Connect(function(what)
		if what == "close" then
			close()
		elseif what == "next" then
			forward()
		end
	end)
end)
-- a dig has its own camera (Features.ArtifactClient): it takes over at once
ReplicatedStorage:WaitForChild("ArtifactEvents"):WaitForChild("Dig").OnClientEvent:Connect(function(what)
	if what == "start" and open then
		finish(false)
	end
end)
