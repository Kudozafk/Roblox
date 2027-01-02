-- GearServer: puts the bought gear on its owner (2026-12-27: Desert Sand Boots, Scout Goggle Wrap) and answers the
-- goggles' scan. The server alone checks who owns what and keeps the scan's cooldown; the dry ground it reports is read from
-- the game's own restoration (Water.Restore), and only the player who asked is told.
--   remote GearEvents.Scan   screen -> server: "scan please" (from the third ability tier on: "scan mode on / off")
--     server -> that screen: ("show", patches, far, finds) one scan, ("sweep", patches, far, finds) scan mode, ("off", byHand),
--     ("wait", seconds), ("finds", finds) only the artifacts (the DEV panel), ("dug", position) one of them is gone
--     finds: the buried artifacts in reach, nearest first: { { position, rarityName, color }, ... }
--   player attribute ScanReadyAt    server time the next scan is allowed (the button counts it down)
--   character attribute ScanAt      server time of the last scan (every screen plays the tap on the goggles)
--   character attribute ScanMode    true while scan mode runs (every screen shows the scan light)
-- Oasis Lantern (2026-12-27): worn on the right hip. It lights itself at night and in a sandstorm; the player's own choice
-- (remote GearEvents.Lantern, no arguments: "switch it") holds until day, night or storm next changes. The server alone
-- decides: character attribute LanternOn. Its look, swing and sounds are Features.LanternClient; the thinner storm is
-- Features.WorldClient's, on the wearer's screen only.
-- The boots' speed is in ServerScriptService.World.Atmosphere, beside the storm's slowdown.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Gear = require(ReplicatedStorage.Shared.Gear.GearConfig)
local Restore = require(ServerScriptService:WaitForChild("Water").Restore)
local models = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Models")
local ArtifactServer = require(ServerScriptService:WaitForChild("Artifacts"):WaitForChild("ArtifactServer"))
local B, G = Gear.Boots, Gear.Goggles

local GearServer = {}
local WRAP, BOOTS = "ScoutGoggleWrap", "DesertSandBoots"
local lastAsk = setmetatable({}, { __mode = "k" })
local readyAt = {} -- [userId]: kept while the server runs, so rejoining does not skip the cooldown

local function piece(name, scale, parent)
	local part = models[parent][name]:Clone()
	local at = part.CFrame -- where it sits in the model, whose middle is the foot's sole or the head's centre
	part.Size *= scale
	part.Anchored = false
	part.CanCollide, part.CanTouch, part.CanQuery, part.Massless = false, false, false, true
	return part, CFrame.new(at.Position * scale)
end

local function join(part, to, offset)
	part.CFrame = to.CFrame * offset
	local weld = Instance.new("Weld")
	weld.Name = "GearWeld"
	weld.Part0, weld.Part1, weld.C0 = to, part, offset
	weld.Parent = part
end

-- ---------- boots ----------
function GearServer.boots(character, on)
	local old = character:FindFirstChild(BOOTS)
	if old then
		old:Destroy()
	end
	if not on then
		return
	end
	local model = Instance.new("Model")
	model.Name = BOOTS
	for _, side in { "Left", "Right" } do
		local foot = character:FindFirstChild(side .. "Foot") -- R15; R6 has none: the boot goes on the bottom of the leg
		local leg = character:FindFirstChild(side .. "LowerLeg") or character:FindFirstChild(side .. " Leg")
		if leg then
			local base = foot or leg
			local wide = math.clamp(math.max(base.Size.X, leg.Size.X) / B.Fit.X, 0.4, 4)
			local long = math.clamp(math.max(base.Size.Z, leg.Size.Z) / B.Fit.Z, 0.4, 4)
			local room = if foot then foot.Size.Y + leg.Size.Y * 0.8 else leg.Size.Y * 0.6
			local scale = Vector3.new(wide, math.min((wide + long) / 2, room / 1.16), long)
			-- a hair outward, so the thick soles of two legs side by side share less room
			local sole = CFrame.new((if side == "Left" then -0.045 else 0.045) * wide, -base.Size.Y / 2, 0)
			for _, kind in { "Body", "Gem" } do
				local part, offset = piece(`Boot{side:sub(1, 1)}_{kind}`, scale, BOOTS)
				join(part, base, sole * offset)
				part.Parent = model
			end
		end
	end
	model.Parent = character
end

-- ---------- goggle wrap ----------
local COVERED = { HatAttachment = true, HairAttachment = true, FaceFrontAttachment = true }
local KINDS = { [Enum.AccessoryType.Hat] = true, [Enum.AccessoryType.Hair] = true, [Enum.AccessoryType.Face] = true, [Enum.AccessoryType.Unknown] = true }
local function cover(accessory, on)
	local handle = accessory:IsA("Accessory") and accessory.Name ~= WRAP and accessory:FindFirstChild("Handle")
	if not handle or not handle:IsA("BasePart") then
		return
	end
	if on and G.HideHair and handle:GetAttribute("UnderWrap") == nil and KINDS[accessory.AccessoryType] then
		for _, child in handle:GetChildren() do
			if child:IsA("Attachment") and COVERED[child.Name] then
				handle:SetAttribute("UnderWrap", handle.Transparency)
				handle.Transparency = 1
				break
			end
		end
	elseif not on and handle:GetAttribute("UnderWrap") ~= nil then
		handle.Transparency = handle:GetAttribute("UnderWrap")
		handle:SetAttribute("UnderWrap", nil)
	end
end

-- tiers: { level (ability), storm } of their owner (GearConfig.goggles)
function GearServer.goggles(character, on, tiers)
	local old = character:FindFirstChild(WRAP)
	if old then
		old:Destroy()
	end
	local head, humanoid = character:FindFirstChild("Head"), character:FindFirstChildOfClass("Humanoid")
	on = on and head ~= nil and humanoid ~= nil
	for _, child in character:GetChildren() do
		cover(child, on)
	end
	if not on then
		return
	end
	-- the head's real size: an old block head is a 2 x 1 x 1 part that shows a 1.2 stud head
	local size = head.Size
	local mesh = head:FindFirstChildOfClass("SpecialMesh")
	if mesh and mesh.MeshType == Enum.MeshType.Head then
		size = Vector3.new(size.Y, size.Y, size.Y) * mesh.Scale * 0.97
	end
	local scale = Vector3.new(math.clamp(size.X, 0.4, 5), math.clamp(size.Y, 0.4, 5), math.clamp(size.Z, 0.4, 5)) * G.Fit
	-- An unseen block is the handle: Roblox sizes an accessory's handle again with the avatar's head, and the wrap would shrink
	-- away from the goggles on it (2027-01-01). Everything to be seen hangs on it and keeps the size measured here.
	local handle, place = Instance.new("Part"), CFrame.identity
	handle.Name = "Handle"
	handle.Size, handle.Transparency = Vector3.one * 0.2, 1
	handle.CanCollide, handle.CanTouch, handle.CanQuery, handle.Massless, handle.CastShadow = false, false, false, true, false
	-- the goggles, and what every bought tier adds to them
	local names = { "Wrap", "Frame", "Iris", "Lens" }
	for path, level in { Core = tiers.level, Storm = tiers.storm } do
		for tier = 1, level do
			for _, name in G.Parts[path][tier] do
				table.insert(names, name)
			end
		end
	end
	for _, name in names do
		local part, at = piece(name, scale, "ScoutGoggles")
		part.Name = name
		part.CastShadow = name == "Wrap" or name == "Frame" or name == "Core3" or name == "Core4"
		local glow = G.Shine[name]
		local skin = part:FindFirstChildOfClass("SurfaceAppearance")
		if glow and skin then
			glow = if type(glow) == "table" then glow[tiers.level] else glow
			skin.EmissiveStrength = glow
			part:SetAttribute("Glow", glow) -- the screens let it breathe and flash (GogglesFx)
		end
		if name == "Lens" then
			part.Color = G.Lens[tiers.storm]
		end
		join(part, handle, place:ToObjectSpace(at))
		part.Parent = handle
	end
	-- lined up with the head's own HatAttachment, so AddAccessory puts it exactly where it was measured
	local onHead = head:FindFirstChild("HatAttachment")
	local attachment = Instance.new("Attachment")
	attachment.Name = "HatAttachment"
	attachment.CFrame = place:ToObjectSpace(if onHead then onHead.CFrame else CFrame.new(0, size.Y / 2, 0))
	attachment.Parent = handle
	local accessory = Instance.new("Accessory")
	accessory.Name = WRAP
	accessory.AccessoryType = Enum.AccessoryType.Hat
	accessory.AttachmentPoint = attachment.CFrame
	handle.Parent = accessory
	humanoid:AddAccessory(accessory)
	local weld = handle:FindFirstChild("AccessoryWeld")
	if weld then -- the same place on every head, whatever its attachments say
		weld.C0, weld.C1 = CFrame.identity, place
		if weld.Part0 ~= handle then
			weld.C0, weld.C1 = place, CFrame.identity
		end
	else
		join(handle, head, place)
	end
end

-- ---------- oasis lantern ----------
local L = Gear.Lantern
local LANTERN = "OasisLantern"
local choice = setmetatable({}, { __mode = "k" }) -- [player] = on / off by hand, until the next change of day, night or storm
local lastSwitch = setmetatable({}, { __mode = "k" })
local wanted = false -- lit by itself now

function GearServer.lantern(character, on, hidden)
	local old = character:FindFirstChild(LANTERN)
	if old then
		old:Destroy()
	end
	local hip = character:FindFirstChild("LowerTorso") or character:FindFirstChild("Torso")
	if not on or not hip then
		return
	end
	local r6 = hip.Name == "Torso"
	local half = hip.Size / 2
	local leg = 0
	for _, name in if r6 then { "Right Leg" } else { "RightUpperLeg", "RightLowerLeg", "RightFoot" } do
		local part = character:FindFirstChild(name)
		leg += if part then part.Size.Y else 0
	end
	-- sized by the hip, and never long enough to reach the ground
	local size = math.clamp((half.X + half.Z * 2) / 1.7, 0.65, 1.6)
	if leg > 0 then
		size = math.min(size, leg * 0.46)
	end
	local model = Instance.new("Model")
	model.Name = LANTERN
	local belt = CFrame.new(0, if r6 then -half.Y + 0.14 else math.min(half.Y * 0.3, 0.15), 0)
	local band, bandPlace = piece("Lantern_Belt", Vector3.new(half.X, math.clamp(size, 0.7, 1.2), half.Z * 2), LANTERN)
	join(band, hip, belt * bandPlace)
	band.Parent = model
	local turn = math.rad(L.Side)
	-- the spot on the belt, then turned so the strap runs over it and the lantern leans outward
	local spot = belt * CFrame.new(math.cos(turn) * half.X / math.max(math.cos(turn), math.sin(turn)), 0, math.sin(turn) * half.Z / math.max(math.cos(turn), math.sin(turn)))
	local hang = spot * CFrame.Angles(0, -turn, 0) * CFrame.new(0.05 * size, 0, 0) * CFrame.Angles(0, 0, math.rad(L.Lean))
	local scale = Vector3.one * size
	local frame, framePlace = piece("Lantern_Frame", scale, LANTERN)
	frame.Name = "Frame"
	frame.CFrame = hip.CFrame * hang * framePlace
	local joint = Instance.new("Motor6D") -- the screens swing it (Transform)
	joint.Name = "LanternJoint"
	joint.Part0, joint.Part1, joint.C0, joint.C1 = hip, frame, hang, framePlace:Inverse()
	joint.Parent = frame
	frame.Parent = model
	for _, name in { "Glass", "Drop", "Flame" } do
		local part, place = piece("Lantern_" .. name, scale, LANTERN)
		part.Name = name
		join(part, frame, framePlace:ToObjectSpace(place))
		part.Parent = model
	end
	local light = Instance.new("PointLight")
	light.Name = "LanternLight"
	light.Color, light.Range, light.Brightness, light.Shadows, light.Enabled = L.Color, L.Range, L.Brightness, false, false
	-- just outside the glass, so it also lights the brass and the wearer
	local lamp = Instance.new("Attachment")
	lamp.Name = "Lamp"
	lamp.Position = Vector3.new(0.75, 0.1, 0) * size
	lamp.Parent = model.Flame
	light.Parent = lamp
	if hidden then -- "Hide" in the book takes the look away, not the light
		for _, part in model:GetChildren() do
			part.Transparency = 1
		end
		model:SetAttribute("Hidden", true)
	end
	model.PrimaryPart = frame
	model.Parent = character
end

-- on or off, for everyone to see
function GearServer.shine(character, on)
	local model = character:FindFirstChild(LANTERN)
	on = on and model ~= nil
	if model then
		model.Flame.Lamp.LanternLight.Enabled = on
		local material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
		model.Drop.Material, model.Flame.Material = material, material
		model.Drop.Color, model.Flame.Color = if on then L.Drop else L.DropOff, if on then L.Flame else L.FlameOff
	end
	character:SetAttribute("LanternOn", if model then on else nil)
end

local function shineFor(player)
	local character = player.Character
	if character then
		local on = choice[player]
		if on == nil then
			on = wanted
		end
		GearServer.shine(character, on and Gear.owns(player, LANTERN))
	end
end

local function switch(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not Gear.owns(player, LANTERN) or not humanoid or humanoid.Health <= 0 or os.clock() - (lastSwitch[player] or 0) < 0.25 then
		return
	end
	lastSwitch[player] = os.clock()
	choice[player] = character:GetAttribute("LanternOn") ~= true
	shineFor(player)
end

local function watchSky()
	local before
	while true do
		local night, storm = Gear.isNight(game:GetService("Lighting").ClockTime), workspace:GetAttribute("Weather") == "Sandstorm"
		local now = `{night}{storm}`
		if now ~= before then
			before, wanted = now, night or storm
			table.clear(choice)
			for _, player in Players:GetPlayers() do
				shineFor(player)
			end
		end
		task.wait(0.5)
	end
end

local function shows(player, gearId)
	return Gear.owns(player, gearId) and player:GetAttribute("GearHidden_" .. gearId) ~= true
end

local function dress(player, gearId)
	local character = player.Character
	if not character or not character:FindFirstChildOfClass("Humanoid") then
		return
	end
	if gearId == nil or gearId == "SandBoots" then
		GearServer.boots(character, shows(player, "SandBoots"))
	end
	if gearId == nil or gearId == "ScoutGoggles" then
		GearServer.goggles(character, shows(player, "ScoutGoggles"), Gear.goggles(player))
	end
	if gearId == nil or gearId == LANTERN then
		GearServer.lantern(character, Gear.owns(player, LANTERN), not shows(player, LANTERN))
		shineFor(player)
	end
end

-- ---------- the scan ----------
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances = { workspace.Terrain }
ray.IgnoreWater = false
local function land(x, z)
	local hit = workspace:Raycast(Vector3.new(x, 300, z), Vector3.new(0, -400, 0), ray)
	if hit and hit.Material ~= Enum.Material.Water then
		return hit.Position, hit.Normal
	end
	return nil
end

-- The dry ground around a point as a few round patches, nearest first: { { position, normal, size }, ... }
function GearServer.dryPatches(centre, tier)
	tier = tier or G.Core[0]
	local BLOCK, HALF = tier.block, tier.block / 2
	local blocks = {}
	Restore.eachBare(centre.X, centre.Z, tier.radius, function(x, z)
		local bx, bz = math.floor(x / BLOCK), math.floor(z / BLOCK)
		local key = bx * 10000 + bz
		local block = blocks[key]
		if not block then
			block = { n = 0, x = (bx + 0.5) * BLOCK, z = (bz + 0.5) * BLOCK, parts = {} }
			blocks[key] = block
		end
		block.n += 1
		local quarter = (if x % BLOCK >= HALF then 2 else 0) + (if z % BLOCK >= HALF then 1 else 0)
		local p = block.parts[quarter] or { 0, 0, 0 }
		block.parts[quarter] = p
		p[1] += 1
		p[2] += x
		p[3] += z
	end)
	local whole = (BLOCK / 4) ^ 2 -- 4 stud cells in a block
	local list = {}
	for _, block in blocks do
		if block.n >= whole * 0.6 then
			table.insert(list, { block.x, block.z, BLOCK * 1.16 })
		else
			for _, p in block.parts do
				table.insert(list, { p[2] / p[1], p[3] / p[1], math.clamp(5.5 + math.sqrt(p[1]) * 3, 8.5, 14.5) })
			end
		end
	end
	local function away(m)
		return (m[1] - centre.X) ^ 2 + (m[2] - centre.Z) ^ 2
	end
	table.sort(list, function(a, b)
		return away(a) < away(b)
	end)
	local patches = {}
	for _, m in list do
		local position, normal = land(m[1], m[2])
		if position then
			table.insert(patches, { position, normal, m[3] })
			if #patches >= tier.markers then
				break
			end
		end
	end
	return patches
end

-- Nothing dry near: the nearest dry ground farther out, ring by ring (nil: none within FarSearch).
local function farDry(centre, from)
	local step = 60
	for reach = from, G.FarSearch, step do
		local spots = math.ceil(2 * math.pi * reach / step)
		for i = 1, spots do
			local a = i / spots * 2 * math.pi
			local x, z = centre.X + math.cos(a) * reach, centre.Z + math.sin(a) * reach
			local n, sx, sz = 0, 0, 0
			Restore.eachBare(x, z, step * 0.72, function(cx, cz)
				if n == 0 then
					sx, sz = cx, cz
				end
				n += 1
			end)
			if n > 0 then
				local position = land(sx, sz)
				if position then
					return position
				end
			end
		end
	end
	return nil
end

-- ---------- scan mode and the buried artifacts (2027-01-01) ----------
local modes = {} -- [player] = { next = os.clock() of the next look }
local shown = setmetatable({}, { __mode = "k" }) -- [player] = { [mound] = { position, till = os.clock() its beam ends } }

local function bodyOf(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if humanoid and root and humanoid.Health > 0 then root else nil, character
end

local function modeOff(remote, player, byHand)
	if modes[player] then
		modes[player] = nil
		if player.Character then
			player.Character:SetAttribute("ScanMode", nil)
		end
		if player.Parent then
			remote:FireClient(player, "off", byHand == true)
		end
	end
end

-- the buried artifacts this player's goggles see now. They are remembered while their beams stand: one that is dug up loses its beam
local function findsFor(player, position, reach, most, seconds)
	local list, mine = {}, {}
	for _, mound in ArtifactServer.near(position, reach, most) do
		table.insert(list, { mound.position, mound.rarityName, mound.color })
		mine[mound.model] = { position = mound.position, till = os.clock() + seconds }
	end
	shown[player] = mine
	return list
end
-- the DEV panel's button: the artifacts in the farthest reach, whatever the player has
function GearServer.ping(player)
	local root = bodyOf(player)
	local best = G.Core[#G.Core]
	local list = if root then findsFor(player, root.Position, best.finds, best.most, G.Ping.Seconds) else {}
	if #list > 0 then
		ReplicatedStorage.GearEvents.Scan:FireClient(player, "finds", list)
	end
	return #list > 0
end

local function look(remote, player, mode)
	local root = bodyOf(player)
	local tier = Gear.goggles(player)
	if not root or not tier.toggle or not Gear.owns(player, "ScoutGoggles") then
		modeOff(remote, player)
		return
	end
	mode.next = os.clock() + G.Sweep
	local patches = GearServer.dryPatches(root.Position, tier)
	mode.looks = (mode.looks or 0) + 1
	-- with everything green around: the far pillar, now and then
	local far = if #patches == 0 and mode.looks % 3 == 1 then farDry(root.Position, tier.radius) else nil
	remote:FireClient(player, "sweep", patches, far, findsFor(player, root.Position, tier.finds, tier.most, G.Sweep + 1))
end

local function watchModes(remote)
	while true do
		task.wait(0.5)
		for player, mode in modes do
			if not player.Parent or mode.character ~= player.Character then
				modes[player] = nil -- gone, or a new body: it starts switched off
				if player.Parent then
					remote:FireClient(player, "off", false)
				end
			elseif os.clock() >= mode.next then
				look(remote, player, mode)
				task.wait() -- two players never in one frame
			end
		end
		for player, mounds in shown do
			for model, mound in mounds do
				if not model.Parent or os.clock() > mound.till then
					mounds[model] = nil
					if not model.Parent and player.Parent then
						remote:FireClient(player, "dug", mound.position)
					end
				end
			end
		end
	end
end

local function scan(remote, player)
	local clock = os.clock()
	if clock - (lastAsk[player] or 0) < 0.25 then
		return
	end
	lastAsk[player] = clock
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not Gear.owns(player, "ScoutGoggles") or not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	local now = workspace:GetServerTimeNow()
	local tier = Gear.goggles(player)
	if tier.toggle then -- the same key turns scan mode on and off
		if modes[player] then
			modeOff(remote, player, true)
		else
			modes[player] = { next = 0, character = character }
			character:SetAttribute("ScanMode", true)
			character:SetAttribute("ScanAt", now)
			look(remote, player, modes[player])
		end
		return
	end
	local ready = readyAt[player.UserId] or 0
	if now < ready then
		remote:FireClient(player, "wait", ready - now)
		return
	end
	readyAt[player.UserId] = now + tier.cooldown
	player:SetAttribute("ScanReadyAt", now + tier.cooldown)
	character:SetAttribute("ScanAt", now)
	local patches = GearServer.dryPatches(root.Position, tier)
	remote:FireClient(player, "show", patches, if #patches == 0 then farDry(root.Position, tier.radius) else nil, findsFor(player, root.Position, tier.finds, tier.most, G.Ping.Seconds))
end

-- ---------- starting ----------
local function onCharacter(player, character)
	character:WaitForChild("HumanoidRootPart", 10)
	local started = os.clock()
	while not player:HasAppearanceLoaded() and os.clock() - started < 10 do
		task.wait(0.2) -- the avatar's own body, hair and sizes first
	end
	task.wait(0.2)
	if player.Character ~= character or not character.Parent then
		return
	end
	dress(player)
	character.ChildAdded:Connect(function(child)
		if child:IsA("Accessory") and child.Name ~= WRAP then
			task.defer(cover, child, character:FindFirstChild(WRAP) ~= nil)
		end
	end)
end

local function onPlayer(player)
	if readyAt[player.UserId] then
		player:SetAttribute("ScanReadyAt", readyAt[player.UserId])
	end
	player.AttributeChanged:Connect(function(name)
		local gearId = name:match("^Owns_(.+)$") or name:match("^GearHidden_(.+)$") or name:match("^Up_(%a+)_%a+$")
		if gearId and Gear.Items[gearId] then
			dress(player, gearId)
		end
	end)
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end
end

function GearServer.start()
	local folder = ReplicatedStorage:FindFirstChild("GearEvents") or Instance.new("Folder")
	folder.Name = "GearEvents"
	local remote = folder:FindFirstChild("Scan") or Instance.new("RemoteEvent")
	remote.Name = "Scan"
	remote.Parent = folder
	local lantern = folder:FindFirstChild("Lantern") or Instance.new("RemoteEvent")
	lantern.Name = "Lantern"
	lantern.Parent = folder
	lantern.OnServerEvent:Connect(switch)
	task.spawn(watchSky)
	task.spawn(watchModes, remote)
	folder.Parent = ReplicatedStorage
	remote.OnServerEvent:Connect(function(player)
		scan(remote, player)
	end)
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayer, player)
	end
end

return GearServer
