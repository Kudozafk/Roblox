-- ToolModels: the water tools' models, stud-style, built from parts (placeholder art in the map's stud look).
-- At start they are built as templates in ReplicatedStorage.WaterToolModels (one Model per tool id, its PrimaryPart
-- the Handle at the origin; the model faces -Z with +Y up). Tools clones a template into each Tool, the Shop and
-- Upgrades panels show the templates.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ToolModels = {}

-- How a Tool sits in the hand so its model faces forward, upright: measured on the character's hold pose.
ToolModels.GRIP = CFrame.new()

local FACES = { "TopSurface", "BottomSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" }
local CYLINDER = Enum.PartType.Cylinder
local UP = CFrame.Angles(0, 0, math.rad(90)) -- a cylinder's axis is X; this stands it up
local ALONG = CFrame.Angles(0, math.rad(90), 0) -- this lays a cylinder's axis along -Z (forward)
local rgb = Color3.fromRGB

local function part(model, name, size, cframe, color, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = Enum.Material.Plastic
	if shape then
		p.Shape = shape
	end
	for _, face in FACES do
		p[face] = Enum.SurfaceType.Studs
	end
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Parent = model
	return p
end

local V, CF = Vector3.new, CFrame.new
local BUILD = {}

-- (2026-12-07, owner: "replace the watering can in game with this new model") The Watering Can is a galvanized can:
-- drum body with a half lid and water inside, a carry handle arched over the top (where the hand holds it), a loop
-- handle at the back, a long spout with a perforated rose (part Muzzle at the rose) and a riveted leaf plate. MeshParts
-- come from the Blender model ReplicatedStorage.Assets.Models.WateringCan (asset 107861593087803): parts Can_* and
-- markers Can_GripPoint (top of the carry handle), Can_FrontPoint, Can_UpPoint, Can_MuzzlePoint (the rose). The old
-- part-built can below is the stand-in while that model is missing. CAN_GRIP moves it in the hand.
ToolModels.CAN_GRIP = CFrame.new(0, 0, 0)

local function canFromMeshes(m)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local models = assets and assets:FindFirstChild("Models")
	local source = models and models:FindFirstChild("WateringCan")
	if not source then
		return nil
	end
	local function marker(name)
		for _, p in source:GetChildren() do
			if p:IsA("BasePart") and string.match(p.Name, "^" .. name) then
				return p
			end
		end
		return nil
	end
	local grip, front, upMark, rose = marker("Can_GripPoint"), marker("Can_FrontPoint"), marker("Can_UpPoint"), marker("Can_MuzzlePoint")
	if not (grip and front and upMark and rose) then
		return nil
	end
	local up = (upMark.Position - grip.Position).Unit
	local ahead = front.Position - grip.Position
	ahead = (ahead - up * ahead:Dot(up)).Unit
	local frame = CFrame.fromMatrix(grip.Position, up:Cross(-ahead), up, -ahead)
	local base = ToolModels.CAN_GRIP
	local toHand = base * frame:Inverse()
	for _, p in source:GetChildren() do
		if p:IsA("BasePart") and p ~= grip and p ~= front and p ~= upMark and p ~= rose then
			local copy = p:Clone()
			copy.Name = string.gsub(p.Name, "%.%d+$", "")
			copy.CFrame = toHand * p.CFrame
			copy.Anchored = true
			copy.CanCollide = false
			copy.CanTouch = false
			copy.CanQuery = false
			copy.Parent = m
		end
	end
	local tip = part(m, "Muzzle", V(0.2, 0.2, 0.2), base * CF(frame:PointToObjectSpace(rose.Position)), rgb(63, 174, 240))
	tip.Transparency = 1
	return true
end

function BUILD.WateringCan(m)
	if canFromMeshes(m) then
		local handle = part(m, "Handle", V(0.2, 0.2, 0.8), ToolModels.CAN_GRIP, rgb(142, 151, 157))
		handle.Transparency = 1
		return handle
	end
	local green, dark, steel = rgb(70, 175, 95), rgb(40, 120, 60), rgb(170, 185, 200)
	local handle = part(m, "Handle", V(0.3, 0.3, 1), CF(0, 0, 0), dark)
	part(m, "PostFront", V(0.25, 0.55, 0.25), CF(0, -0.4, -0.38), dark)
	part(m, "PostBack", V(0.25, 0.55, 0.25), CF(0, -0.4, 0.38), dark)
	part(m, "Body", V(1.2, 1.1, 1.5), CF(0, -1.2, 0.1), green)
	local spout = CF(0, -1.05, -1.05) * CFrame.Angles(math.rad(35), 0, 0)
	part(m, "Spout", V(0.25, 0.25, 1.3), spout, green)
	local tip = spout * CF(0, 0, -0.65)
	part(m, "Rose", V(0.16, 0.6, 0.6), tip * ALONG, steel, CYLINDER)
	return handle
end

-- (2026-12-07, owner: "replace the water bucket in game with this new model") The Water Bucket is a galvanized metal
-- bucket: tapered body with pressed bands and a rolled rim, clear water inside, a wire bail with a wooden grip (where
-- the hand holds it, the bucket hanging below) and the leaf emblem on the front. It pours from its front lip (part
-- Muzzle). MeshParts come from the Blender model ReplicatedStorage.Assets.Models.WaterBucket: parts Bucket_Metal,
-- Bucket_Band, Bucket_Water, Bucket_Wood, Bucket_Leaf, Bucket_LeafVein and markers Bucket_GripPoint (the wooden grip),
-- Bucket_FrontPoint, Bucket_UpPoint and Bucket_MuzzlePoint (the front lip). A part-built stand-in is used while that
-- model is missing. BUCKET_GRIP moves it in the hand.
ToolModels.BUCKET_GRIP = CFrame.new(0, 0, 0)

function BUILD.WaterBucket(m)
	local handle = part(m, "Handle", V(0.5, 0.2, 0.2), CF(0, 0, 0), rgb(154, 106, 58))
	handle.Transparency = 1
	local base = ToolModels.BUCKET_GRIP
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local models = assets and assets:FindFirstChild("Models")
	local source = models and models:FindFirstChild("WaterBucket")
	local function marker(name)
		for _, p in (source and source:GetChildren() or {}) do
			if p:IsA("BasePart") and string.match(p.Name, "^" .. name) then
				return p
			end
		end
		return nil
	end
	local grip, front, upMark, lip = marker("Bucket_GripPoint"), marker("Bucket_FrontPoint"), marker("Bucket_UpPoint"), marker("Bucket_MuzzlePoint")
	local tip
	if grip and front and upMark and lip then
		local up = (upMark.Position - grip.Position).Unit
		local ahead = front.Position - grip.Position
		ahead = (ahead - up * ahead:Dot(up)).Unit
		local frame = CFrame.fromMatrix(grip.Position, up:Cross(-ahead), up, -ahead)
		local toHand = base * frame:Inverse()
		for _, p in source:GetChildren() do
			if p:IsA("BasePart") and p ~= grip and p ~= front and p ~= upMark and p ~= lip then
				local copy = p:Clone()
				copy.Name = string.gsub(p.Name, "%.%d+$", "")
				copy.CFrame = toHand * p.CFrame
				copy.Anchored = true
				copy.CanCollide = false
				copy.CanTouch = false
				copy.CanQuery = false
				copy.Parent = m
			end
		end
		tip = CF(frame:PointToObjectSpace(lip.Position))
	else
		-- stand-in: the Blender layout in parts (the grip 2.03 studs above the bucket's base)
		local metal, band, water, wood, leaf = rgb(163, 172, 179), rgb(140, 149, 156), rgb(63, 174, 240), rgb(154, 106, 58), rgb(108, 203, 69)
		local function p(name, size, cf, color, shape)
			local piece = part(m, name, size, base * cf, color, shape)
			piece.Material = Enum.Material.SmoothPlastic
			for _, face in FACES do
				piece[face] = Enum.SurfaceType.Smooth
			end
			return piece
		end
		p("Bucket_Body", V(1.3, 1.5, 1.5), CF(0, -1.38, 0) * UP, metal, CYLINDER).Material = Enum.Material.Metal
		p("Bucket_Rim", V(0.1, 1.72, 1.72), CF(0, -0.73, 0) * UP, band, CYLINDER).Material = Enum.Material.Metal
		p("Bucket_BandTop", V(0.06, 1.64, 1.64), CF(0, -1.11, 0) * UP, band, CYLINDER).Material = Enum.Material.Metal
		p("Bucket_BandLow", V(0.06, 1.56, 1.56), CF(0, -1.71, 0) * UP, band, CYLINDER).Material = Enum.Material.Metal
		local w = p("Bucket_Water", V(0.04, 1.5, 1.5), CF(0, -0.9, 0) * UP, water, CYLINDER)
		w.Transparency = 0.2
		w.Material = Enum.Material.Glass
		for _, s in { -1, 1 } do
			p("Bucket_BailSide" .. s, V(0.06, 0.95, 0.06), CF(s * 0.84, -0.42, 0) * CFrame.Angles(0, 0, math.rad(s * -18)), band).Material = Enum.Material.Metal
		end
		p("Bucket_BailTop", V(1.3, 0.06, 0.06), CF(0, 0, 0), band).Material = Enum.Material.Metal
		p("Bucket_Grip", V(0.5, 0.17, 0.17), CF(0, 0, 0), wood, CYLINDER)
		p("Bucket_Leaf", V(0.32, 0.6, 0.03), CF(0, -1.4, -0.77) * CFrame.Angles(math.rad(-8), 0, math.rad(35)), leaf)
		tip = CF(0, -0.68, -0.87)
	end
	-- where the water leaves (ToolEffects finds the part named Muzzle)
	part(m, "Muzzle", V(0.2, 0.2, 0.2), base * tip, rgb(63, 174, 240)).Transparency = 1
	return handle
end

-- (2026-12-07, owner: "replace the water sprayer in game with this new model") The Water Sprayer is a backpack
-- sprayer: a tank worn on the back (Model Backpack, its PackHandle welded to the upper torso by Tools while the tool is
-- in hand), a spray wand in the right hand (the tool's Handle; its nozzle is the part Muzzle) and a black hose between
-- them (a Beam from the tank's outlet to the wand's grip, drooping, so it follows the hand). MeshParts come from the
-- Blender model ReplicatedStorage.Assets.Models.WaterSprayer: parts Pack_* and Wand_*, markers Pack_BackPoint (on the
-- back), Pack_InPoint (towards the body), Pack_UpPoint, Pack_HoseOut, Wand_GripPoint (the hand), Wand_FrontPoint (the
-- spray direction), Wand_UpPoint, Wand_MuzzlePoint, Wand_HoseIn. A part-built stand-in is used while it is missing.
-- WAND_GRIP tips the wand down towards the ground; PACK_OFFSET is where the tank sits in the template (Shop picture).
ToolModels.WAND_GRIP = CFrame.Angles(math.rad(-18), 0, 0)
ToolModels.PACK_OFFSET = CFrame.new(0.9, -0.4, 1.4)

-- A frame from three markers: origin `grip`, -Z towards `front`, +Y towards `upMark`.
local function markerFrame(grip, front, upMark)
	local up = (upMark.Position - grip.Position).Unit
	local ahead = front.Position - grip.Position
	ahead = (ahead - up * ahead:Dot(up)).Unit
	return CFrame.fromMatrix(grip.Position, up:Cross(-ahead), up, -ahead)
end

local function sprayerFromMeshes(m, pack, source, wandBase, packBase)
	local function find(name)
		for _, p in source:GetChildren() do
			if p:IsA("BasePart") and string.match(p.Name, "^" .. name) then
				return p
			end
		end
		return nil
	end
	local names = { "Pack_BackPoint", "Pack_InPoint", "Pack_UpPoint", "Pack_HoseOut", "Wand_GripPoint", "Wand_FrontPoint", "Wand_UpPoint", "Wand_MuzzlePoint", "Wand_HoseIn" }
	local mk, skip = {}, {}
	for _, name in names do
		mk[name] = find(name)
		if not mk[name] then
			return nil
		end
		skip[mk[name]] = true
	end
	local wandFrame = markerFrame(mk.Wand_GripPoint, mk.Wand_FrontPoint, mk.Wand_UpPoint)
	local packFrame = markerFrame(mk.Pack_BackPoint, mk.Pack_InPoint, mk.Pack_UpPoint)
	for _, p in source:GetChildren() do
		if p:IsA("BasePart") and not skip[p] then
			local isPack = string.sub(p.Name, 1, 5) == "Pack_"
			local copy = p:Clone()
			copy.Name = string.gsub(p.Name, "%.%d+$", "")
			copy.CFrame = (if isPack then packBase * packFrame:Inverse() else wandBase * wandFrame:Inverse()) * p.CFrame
			copy.Anchored = true
			copy.CanCollide = false
			copy.CanTouch = false
			copy.CanQuery = false
			copy.Parent = if isPack then pack else m
		end
	end
	return {
		muzzle = CF(wandFrame:PointToObjectSpace(mk.Wand_MuzzlePoint.Position)),
		hoseIn = CF(wandFrame:PointToObjectSpace(mk.Wand_HoseIn.Position)),
		hoseOut = CF(packFrame:PointToObjectSpace(mk.Pack_HoseOut.Position)),
	}
end

-- the stand-in: the Blender layout in parts (pack: -Z towards the back it sits on; wand: -Z the spray direction)
local function sprayerStandIn(m, pack, wandBase, packBase)
	local tankWhite, panel, blue, black, metal, leaf = rgb(220, 232, 243), rgb(191, 211, 230), rgb(28, 98, 201), rgb(34, 38, 43), rgb(184, 191, 198), rgb(108, 203, 69)
	local function p(into, base, name, size, cf, color, shape)
		local piece = part(into, name, size, base * cf, color, shape)
		piece.Material = Enum.Material.SmoothPlastic
		for _, face in FACES do
			piece[face] = Enum.SurfaceType.Smooth
		end
		return piece
	end
	p(pack, packBase, "Pack_Tank", V(1.25, 1.65, 0.8), CF(0, 0, 0.45), tankWhite)
	p(pack, packBase, "Pack_Panel", V(0.9, 0.34, 0.04), CF(0, -0.5, 0.86), panel)
	p(pack, packBase, "Pack_Leaf", V(0.32, 0.6, 0.03), CF(0, 0.18, 0.86) * CFrame.Angles(0, 0, math.rad(35)), leaf)
	p(pack, packBase, "Pack_Cap", V(0.16, 0.44, 0.44), CF(-0.28, 0.9, 0.45) * UP, blue, CYLINDER)
	p(pack, packBase, "Pack_PumpHousing", V(0.32, 0.2, 0.32), CF(0.3, 0.9, 0.45), black)
	p(pack, packBase, "Pack_PumpRod", V(0.42, 0.12, 0.12), CF(0.3, 1.18, 0.45) * UP, metal, CYLINDER)
	p(pack, packBase, "Pack_PumpHandle", V(0.46, 0.1, 0.1), CF(0.3, 1.42, 0.45), black)
	for _, s in { -1, 1 } do
		p(pack, packBase, "Pack_Strap" .. s, V(0.15, 1.55, 0.06), CF(s * 0.36, -0.02, 0.02), black)
		p(pack, packBase, "Pack_StrapTop" .. s, V(0.15, 0.06, 0.55), CF(s * 0.36, 0.8, -0.24), black)
	end
	p(pack, packBase, "Pack_HoseFitting", V(0.2, 0.16, 0.16), CF(0.68, -0.55, 0.3), black, CYLINDER)
	p(m, wandBase, "Wand_Grip", V(0.17, 0.55, 0.2), CF(0, -0.12, 0.04) * CFrame.Angles(math.rad(-14), 0, 0), black)
	p(m, wandBase, "Wand_Trigger", V(0.06, 0.32, 0.08), CF(0, -0.08, -0.1), blue)
	p(m, wandBase, "Wand_Valve", V(0.18, 0.2, 0.32), CF(0, 0.2, -0.04), black)
	p(m, wandBase, "Wand_Rod", V(2.0, 0.08, 0.08), CF(0, 0.2, -1.2) * ALONG, metal, CYLINDER).Material = Enum.Material.Metal
	p(m, wandBase, "Wand_Sleeve", V(0.45, 0.14, 0.14), CF(0, 0.2, -0.45) * ALONG, black, CYLINDER)
	p(m, wandBase, "Wand_Nozzle", V(0.2, 0.17, 0.17), CF(0, 0.2, -2.25) * ALONG, blue, CYLINDER)
	p(m, wandBase, "Wand_NozzleTip", V(0.08, 0.1, 0.1), CF(0, 0.2, -2.38) * ALONG, black, CYLINDER)
	return { muzzle = CF(0, 0.2, -2.44), hoseIn = CF(0, -0.45, 0.17), hoseOut = CF(0.8, -0.55, 0.3) }
end

function BUILD.WaterSprayer(m)
	local handle = part(m, "Handle", V(0.2, 0.5, 0.2), CF(0, 0, 0), rgb(34, 38, 43))
	handle.Transparency = 1
	local pack = Instance.new("Model")
	pack.Name = "Backpack"
	local packBase = ToolModels.PACK_OFFSET
	local packHandle = part(pack, "PackHandle", V(0.3, 0.3, 0.3), packBase, rgb(220, 232, 243))
	packHandle.Transparency = 1
	local wandBase = ToolModels.WAND_GRIP
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local models = assets and assets:FindFirstChild("Models")
	local source = models and models:FindFirstChild("WaterSprayer")
	local points = source and sprayerFromMeshes(m, pack, source, wandBase, packBase)
	if not points then
		points = sprayerStandIn(m, pack, wandBase, packBase)
	end
	part(m, "Muzzle", V(0.15, 0.15, 0.15), wandBase * points.muzzle, rgb(28, 98, 201)).Transparency = 1
	-- the hose: a black beam that droops from the tank's outlet to the wand's grip
	local hoseIn = Instance.new("Attachment")
	hoseIn.Name = "HoseIn"
	hoseIn.CFrame = handle.CFrame:ToObjectSpace(wandBase * points.hoseIn)
	hoseIn.Parent = handle
	local hoseOut = Instance.new("Attachment")
	hoseOut.Name = "HoseOut"
	hoseOut.CFrame = packHandle.CFrame:ToObjectSpace(packBase * points.hoseOut)
	hoseOut.Parent = packHandle
	local hose = Instance.new("Beam")
	hose.Name = "Hose"
	hose.Attachment0 = hoseOut
	hose.Attachment1 = hoseIn
	hose.Color = ColorSequence.new(rgb(34, 38, 43))
	hose.LightInfluence = 1
	hose.Transparency = NumberSequence.new(0)
	hose.Width0, hose.Width1 = 0.13, 0.11
	hose.FaceCamera = true
	hose.Segments = 14
	hose.CurveSize0 = -1.2
	hose.CurveSize1 = 0.9
	hose.Parent = handle
	pack.PrimaryPart = packHandle
	pack.Parent = m
	return handle
end

-- (2026-12-07, owner: "make this model to replace the water tank") The Large Water Tank is a 5-gallon water jug: a
-- ribbed see-through blue jug with a blue screw cap, a molded handle on its right side (the right hand holds it there)
-- and the leaf logo on the front. It is held hugged in front of the body with both arms (Features.DualGunsPose mirrors
-- the right arm's pose onto the left for this tool too) and tips forward to pour from its neck (ToolEffects "jug").
-- MeshParts come from the Blender model ReplicatedStorage.Assets.Models.WaterJug: parts Tank_Body, Tank_Water,
-- Tank_Handle, Tank_Cap, Tank_Leaf, Tank_LeafVein and markers Tank_GripPoint (the handle bar), Tank_FrontPoint (in
-- front of it), Tank_UpPoint (above it) and Tank_MuzzlePoint (the neck), so it sits right whatever way the importer
-- turned it. A part-built stand-in with the same layout is used while that model is missing.
-- JUG_GRIP moves the jug in the hand: down (the cap stays below eye level in first person) and in towards the chest.
ToolModels.JUG_GRIP = CFrame.new(0, -0.85, 0.45)

local function jugStandIn(m, base)
	local plastic, deep, water, cap, leaf = rgb(31, 127, 224), rgb(26, 111, 207), rgb(63, 181, 245), rgb(21, 80, 184), rgb(108, 203, 69)
	-- grip point = the handle bar, 1.04 studs right of the jug's middle and 1.25 above its base
	local function p(name, size, cf, color, shape)
		local piece = part(m, name, size, base * cf, color, shape)
		piece.Material = Enum.Material.SmoothPlastic
		for _, face in FACES do
			piece[face] = Enum.SurfaceType.Smooth
		end
		return piece
	end
	local body = p("Tank_Body", V(1.95, 1.64, 1.64), CF(-1.04, -0.27, 0) * UP, plastic, CYLINDER)
	body.Material = Enum.Material.Glass
	body.Transparency = 0.45
	for k, y in { -0.95, -0.55, -0.15, 0.25 } do
		local rib = p("Tank_Rib" .. k, V(0.12, 1.74, 1.74), CF(-1.04, y, 0) * UP, plastic, CYLINDER)
		rib.Material = Enum.Material.Glass
		rib.Transparency = 0.5
	end
	local shoulder = p("Tank_Shoulder", V(1.3, 1.3, 1.3), CF(-1.04, 0.75, 0), plastic, Enum.PartType.Ball)
	shoulder.Material = Enum.Material.Glass
	shoulder.Transparency = 0.45
	p("Tank_Water", V(1.5, 1.5, 1.5), CF(-1.04, -0.42, 0) * UP, water, CYLINDER).Transparency = 0.35
	p("Tank_Neck", V(0.2, 0.5, 0.5), CF(-1.04, 1.2, 0) * UP, plastic, CYLINDER).Transparency = 0.3
	p("Tank_Cap", V(0.24, 0.6, 0.6), CF(-1.04, 1.45, 0) * UP, cap, CYLINDER)
	p("Tank_HandleBar", V(0.78, 0.17, 0.17), CF(0, 0, 0) * UP, deep, CYLINDER).Transparency = 0.2
	p("Tank_HandleTop", V(0.34, 0.2, 0.28), CF(-0.13, 0.41, 0), deep).Transparency = 0.2
	p("Tank_HandleBottom", V(0.34, 0.2, 0.28), CF(-0.13, -0.41, 0), deep).Transparency = 0.2
	p("Tank_Leaf", V(0.05, 0.95, 0.42), CF(-1.04, -0.15, -0.9) * CFrame.Angles(0, math.rad(90), math.rad(-35)), leaf)
	return CF(-1.04, 1.61, 0)
end

function BUILD.WaterTank(m)
	local handle = part(m, "Handle", V(0.25, 0.8, 0.25), CF(0, 0, 0), rgb(26, 111, 207))
	handle.Transparency = 1
	local base = ToolModels.JUG_GRIP
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local models = assets and assets:FindFirstChild("Models")
	local source = models and models:FindFirstChild("WaterJug")
	local function marker(name)
		for _, p in (source and source:GetChildren() or {}) do
			if p:IsA("BasePart") and string.match(p.Name, "^" .. name) then
				return p
			end
		end
		return nil
	end
	local grip, front, upMark, muzzle = marker("Tank_GripPoint"), marker("Tank_FrontPoint"), marker("Tank_UpPoint"), marker("Tank_MuzzlePoint")
	local tip
	if grip and front and upMark and muzzle then
		local up = (upMark.Position - grip.Position).Unit
		local ahead = front.Position - grip.Position
		ahead = (ahead - up * ahead:Dot(up)).Unit
		local frame = CFrame.fromMatrix(grip.Position, up:Cross(-ahead), up, -ahead)
		local toHand = base * frame:Inverse()
		for _, p in source:GetChildren() do
			if p:IsA("BasePart") and p ~= grip and p ~= front and p ~= upMark and p ~= muzzle then
				local copy = p:Clone()
				copy.Name = string.gsub(p.Name, "%.%d+$", "")
				copy.CFrame = toHand * p.CFrame
				copy.Anchored = true
				copy.CanCollide = false
				copy.CanTouch = false
				copy.CanQuery = false
				copy.Parent = m
			end
		end
		tip = CF(frame:PointToObjectSpace(muzzle.Position))
	else
		tip = jugStandIn(m, base)
	end
	-- where the water leaves (ToolEffects finds the part named Muzzle)
	part(m, "Muzzle", V(0.2, 0.2, 0.2), base * tip, rgb(63, 181, 245)).Transparency = 1
	return handle
end

-- (2026-12-09, owner brief "Magic Water Staff") A Robux item: a tall staff held upright in the right hand, a twisted
-- wooden shaft with gold collars and turquoise gems, a glass orb in a gold frame near the top with a spiral of water
-- inside, and a gold finial. MeshParts come from the Blender model ReplicatedStorage.Assets.Models.MagicWaterStaff (asset
-- 106648840010843): parts Staff_Wood, Staff_Grain, Staff_Gold, Staff_Bronze, Staff_Gem, Staff_Orb, Staff_Water,
-- Staff_Rune and markers Staff_GripPoint (the grip, lower middle of the shaft), Staff_FrontPoint (in front of it),
-- Staff_UpPoint (up the shaft) and Staff_MuzzlePoint (the orb's centre). The cast leaves from the orb (part Muzzle,
-- the brief's CastOriginAttachment and OrbGlowAttachment). The orb's water (Staff_Water) gets the attribute SpinAbout,
-- so Tools joins it with a Motor6D the screens turn (MagicStaffIdle). A part-built stand-in is used while the model is
-- missing. STAFF_GRIP moves the staff in the hand.
ToolModels.STAFF_GRIP = CFrame.new(0, 0, 0)

function BUILD.MagicWaterStaff(m)
	local handle = part(m, "Handle", V(0.25, 0.8, 0.25), CF(0, 0, 0), rgb(89, 53, 31))
	handle.Transparency = 1
	local base = ToolModels.STAFF_GRIP
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local models = assets and assets:FindFirstChild("Models")
	local source = models and models:FindFirstChild("MagicWaterStaff")
	local function marker(name)
		for _, p in (source and source:GetChildren() or {}) do
			if p:IsA("BasePart") and string.match(p.Name, "^" .. name) then
				return p
			end
		end
		return nil
	end
	local grip, front, upMark, orb = marker("Staff_GripPoint"), marker("Staff_FrontPoint"), marker("Staff_UpPoint"), marker("Staff_MuzzlePoint")
	local tip
	if grip and front and upMark and orb then
		local frame = markerFrame(grip, front, upMark)
		local toHand = base * frame:Inverse()
		for _, p in source:GetChildren() do
			if p:IsA("BasePart") and p ~= grip and p ~= front and p ~= upMark and p ~= orb then
				local copy = p:Clone()
				copy.Name = string.gsub(p.Name, "%.%d+$", "")
				copy.CFrame = toHand * p.CFrame
				copy.Anchored = true
				copy.CanCollide = false
				copy.CanTouch = false
				copy.CanQuery = false
				copy.Parent = m
			end
		end
		tip = CF(frame:PointToObjectSpace(orb.Position))
	else
		-- stand-in: the Blender layout in parts (the grip 2.6 studs above the foot, the orb 2.9 above the grip)
		local wood, gold, glass, water, gem = rgb(89, 53, 31), rgb(201, 148, 54), rgb(98, 223, 255), rgb(21, 158, 235), rgb(32, 214, 208)
		local function p(name, size, cf, color, shape, material)
			local piece = part(m, name, size, base * cf, color, shape)
			piece.Material = material or Enum.Material.SmoothPlastic
			for _, face in FACES do
				piece[face] = Enum.SurfaceType.Smooth
			end
			return piece
		end
		p("Staff_Wood", V(4.6, 0.16, 0.16), CF(0, -0.3, 0) * UP, wood, CYLINDER, Enum.Material.Wood)
		p("Staff_Gold", V(0.42, 0.2, 0.2), CF(0, -2.4, 0) * UP, gold, CYLINDER, Enum.Material.Metal)
		p("Staff_GoldTop", V(0.25, 0.3, 0.3), CF(0, 2.35, 0) * UP, gold, CYLINDER, Enum.Material.Metal)
		p("Staff_Frame", V(0.06, 0.95, 0.95), CF(0, 2.9, 0) * ALONG, gold, CYLINDER, Enum.Material.Metal).Transparency = 0.6
		p("Staff_Orb", V(0.8, 0.8, 0.8), CF(0, 2.9, 0), glass, Enum.PartType.Ball, Enum.Material.Glass).Transparency = 0.55
		p("Staff_Water", V(0.3, 0.3, 0.3), CF(0, 2.9, 0), water, Enum.PartType.Ball, Enum.Material.Glass).Transparency = 0.15
		p("Staff_Gem", V(0.12, 0.2, 0.12), CF(0, 3.55, 0), gem, nil, Enum.Material.Neon)
		tip = CF(0, 2.9, 0)
	end
	-- where the cast leaves and the orb glows (ToolEffects and MagicStaffFX find the part named Muzzle)
	part(m, "Muzzle", V(0.2, 0.2, 0.2), base * tip, rgb(98, 223, 255)).Transparency = 1
	local water = m:FindFirstChild("Staff_Water")
	if water then
		water:SetAttribute("SpinAbout", (base * tip).Position)
	end
	return handle
end

-- (2026-12-07) the High-Pressure Blaster's model was removed: the Dual Water Guns replace it (owner)

-- (2026-12-05, owner: "use blender to make this and replace the sprinkler with this") The Terraformer, in the
-- Sprinkler's old Shop slot. Its MeshParts come from the Blender model ReplicatedStorage.Assets.Models.
-- Terraformer, laid out facing -Z with +Y up; its part GripPoint is where the hand holds it and MuzzlePoint the end of
-- the barrel. A plain part-built stand-in is used if that model is missing.
function BUILD.Terraformer(m)
	local handle = part(m, "Handle", V(0.3, 0.6, 0.3), CF(0, 0, 0), rgb(38, 43, 53))
	handle.Transparency = 1
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local models = assets and assets:FindFirstChild("Models")
	local source = models and models:FindFirstChild("Terraformer")
	local grip = source and source:FindFirstChild("GripPoint")
	local muzzle = source and source:FindFirstChild("MuzzlePoint")
	if grip and muzzle then
		local toHand = grip.CFrame:Inverse()
		for _, p in source:GetChildren() do
			if p:IsA("BasePart") and p ~= grip and p ~= muzzle then
				local copy = p:Clone()
				copy.CFrame = toHand * p.CFrame
				copy.Anchored = true
				copy.CanCollide = false
				copy.CanTouch = false
				copy.CanQuery = false
				copy.Parent = m
			end
		end
		local tip = part(m, "Muzzle", V(0.2, 0.2, 0.2), toHand * muzzle.CFrame, rgb(60, 200, 255))
		tip.Transparency = 1
		return handle
	end
	-- stand-in: white body, glowing tank, dark barrel
	local white, dark, gold, glow = rgb(214, 214, 226), rgb(38, 43, 53), rgb(217, 162, 31), rgb(46, 196, 255)
	part(m, "Body", V(0.7, 0.7, 1.4), CF(0, 0.6, -0.2), white)
	part(m, "Tank", V(1.2, 0.8, 0.8), CF(0, 0.6, -1.5) * ALONG, glow, CYLINDER).Material = Enum.Material.Neon
	part(m, "Barrel", V(1.0, 1.0, 1.0), CF(0, 0.6, -2.6) * ALONG, white, CYLINDER)
	part(m, "Ring", V(0.15, 1.1, 1.1), CF(0, 0.6, -2.9) * ALONG, gold, CYLINDER)
	local tip = part(m, "Muzzle", V(0.2, 0.2, 0.2), CF(0, 0.6, -3.2), dark)
	tip.Transparency = 1
	return handle
end

-- (2026-12-06; 2026-12-26 camel rework) The camel's water: the camel carries it in its own canister and sprays it from
-- its mouth, so the rider holds nothing. The tool is only an unseen handle that carries the water amount.
function BUILD.CamelWater(m)
	local handle = part(m, "Handle", V(0.2, 0.2, 0.2), CF(0, 0, 0), rgb(96, 58, 28))
	handle.Transparency = 1
	return handle
end

-- (2026-12-07, owner brief "Dual Water Guns") Two separate toy water guns, one per hand. The right gun is the tool's
-- own (its Handle sits in the right hand). The left gun is the Model LeftGun with its own LeftHandle, which Tools
-- welds to the left hand on equip (weld LeftGunGrip). Each gun has a muzzle part, RightMuzzle / LeftMuzzle, at its
-- nozzle: the server starts each shot there and the screens throw that gun's water from it.
-- MeshParts come from the Blender model ReplicatedStorage.Assets.Models.DualWaterGuns (parts Right_* and Left_*, plus
-- markers <Side>_GripPoint where the hand holds, <Side>_MuzzlePoint at the nozzle and <Side>_UpPoint straight above
-- the grip), so each gun is laid out from its own markers whatever way the importer turned the model. A part-built
-- stand-in with the same layout and colours is used while that model is missing.
-- Grip offsets (R15): each gun's grip point sits on the hand's GripAttachment (RightGripAttachment /
-- LeftGripAttachment) with the gun facing -Z: tune GUN_GRIP (moves both guns in their hands) and LEFT_GRIP (the left
-- gun only) here.
ToolModels.GUN_GRIP = CFrame.new(0, 0, 0)
ToolModels.LEFT_GRIP = CFrame.new(0, 0, 0)
ToolModels.LEFT_OFFSET = CFrame.new(-1.5, 0, 0) -- where the left gun sits in the template (Shop pictures only)

local function smoothPart(model, name, size, cframe, color, shape)
	local p = part(model, name, size, cframe, color, shape)
	p.Material = Enum.Material.SmoothPlastic
	for _, face in FACES do
		p[face] = Enum.SurfaceType.Smooth
	end
	return p
end

-- The stand-in gun (the Blender model's layout, in parts). `base` puts the grip point; `outer` is the side away from
-- the body (+1 right gun, -1 left gun), where the leaf mark goes.
local function standInGun(m, side, base, outer)
	local white, orange, dark, grey = rgb(231, 233, 232), rgb(244, 122, 24), rgb(48, 58, 67), rgb(102, 114, 123)
	local tank, water, cap, leaf = rgb(85, 200, 245), rgb(53, 189, 245), rgb(18, 104, 181), rgb(120, 214, 75)
	local function p(name, size, cf, color, shape)
		return smoothPart(m, side .. "_" .. name, size, base * cf, color, shape)
	end
	p("Body", V(0.46, 0.62, 1.85), CF(0, 0.64, -0.62), white)
	p("Front", V(0.54, 0.74, 0.5), CF(0, 0.63, -1.5), orange)
	p("Rear", V(0.5, 0.52, 0.22), CF(0, 0.68, 0.33), orange)
	p("BandA", V(0.5, 0.16, 0.7), CF(0, 0.72, -0.77), orange)
	p("Under", V(0.42, 0.18, 1.3), CF(0, 0.34, -0.62), grey)
	p("Collar", V(0.22, 0.45, 0.45), CF(0, 0.64, -1.84) * ALONG, orange, CYLINDER)
	p("Opening", V(0.06, 0.28, 0.28), CF(0, 0.64, -1.96) * ALONG, dark, CYLINDER)
	p("Outlet", V(0.07, 0.13, 0.13), CF(0, 0.64, -1.97) * ALONG, water, CYLINDER).Material = Enum.Material.Neon
	p("Grip", V(0.31, 0.98, 0.42), CF(0, -0.1, 0.02) * CFrame.Angles(math.rad(-16), 0, 0), dark)
	p("Trigger", V(0.08, 0.24, 0.09), CF(0, 0.18, -0.42), dark)
	p("Guard", V(0.07, 0.07, 0.42), CF(0, -0.01, -0.46), orange)
	p("GuardPost", V(0.07, 0.3, 0.07), CF(0, 0.13, -0.66), orange)
	local glass = p("Reservoir", V(1.02, 0.5, 0.5), CF(0, 1.24, -0.64) * ALONG, tank, CYLINDER)
	glass.Material = Enum.Material.Glass
	glass.Transparency = 0.45
	p("Water", V(0.8, 0.36, 0.36), CF(0, 1.18, -0.64) * ALONG, water, CYLINDER).Transparency = 0.15
	p("Cap", V(0.16, 0.3, 0.3), CF(0, 1.24, -0.05) * ALONG, cap, CYLINDER)
	p("MountFront", V(0.2, 0.16, 0.14), CF(0, 1.0, -1.0), grey)
	p("MountBack", V(0.2, 0.16, 0.14), CF(0, 1.0, -0.3), grey)
	p("Leaf", V(0.03, 0.14, 0.28), CF(outer * 0.245, 0.49, -0.78) * CFrame.Angles(math.rad(-28), 0, 0), leaf)
	return CF(0, 0.64, -2.0)
end

-- The Blender gun of one side: its parts copied so that its grip point lands on `base`, facing -Z. Returns the muzzle
-- offset (from the grip point), or nil when the model has no markers for that side.
local function meshGun(m, source, side, base)
	local function marker(suffix)
		for _, p in source:GetChildren() do
			if p:IsA("BasePart") and string.match(p.Name, "^" .. side .. "_" .. suffix) then
				return p
			end
		end
		return nil
	end
	local grip, muzzle, upMark = marker("GripPoint"), marker("MuzzlePoint"), marker("UpPoint")
	if not (grip and muzzle and upMark) then
		return nil
	end
	local up = (upMark.Position - grip.Position).Unit
	local ahead = muzzle.Position - grip.Position
	ahead = (ahead - up * ahead:Dot(up)).Unit
	local frame = CFrame.fromMatrix(grip.Position, up:Cross(-ahead), up, -ahead)
	local toHand = base * frame:Inverse()
	for _, p in source:GetChildren() do
		if p:IsA("BasePart") and p ~= grip and p ~= muzzle and p ~= upMark and string.sub(p.Name, 1, #side + 1) == side .. "_" then
			local copy = p:Clone()
			copy.Name = string.gsub(p.Name, "%.%d+$", "")
			copy.CFrame = toHand * p.CFrame
			copy.Anchored = true
			copy.CanCollide = false
			copy.CanTouch = false
			copy.CanQuery = false
			copy.Parent = m
		end
	end
	return CF(frame:PointToObjectSpace(muzzle.Position))
end

function BUILD.DualWaterGuns(m)
	local handle = part(m, "Handle", V(0.3, 0.6, 0.3), CF(0, 0, 0), rgb(48, 58, 67))
	handle.Transparency = 1
	local leftGun = Instance.new("Model")
	leftGun.Name = "LeftGun"
	local leftBase = ToolModels.LEFT_OFFSET
	local leftHandle = part(leftGun, "LeftHandle", V(0.3, 0.6, 0.3), leftBase, rgb(48, 58, 67))
	leftHandle.Transparency = 1
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local models = assets and assets:FindFirstChild("Models")
	local source = models and models:FindFirstChild("DualWaterGuns")
	local rightTip = source and meshGun(m, source, "Right", ToolModels.GUN_GRIP)
	local leftTip = source and meshGun(leftGun, source, "Left", leftBase * ToolModels.GUN_GRIP)
	if not (rightTip and leftTip) then
		-- a model with only one side's markers: throw away what was copied and build both stand-ins
		for _, container in { m, leftGun } do
			for _, child in container:GetChildren() do
				if child ~= handle and child ~= leftHandle and child:IsA("BasePart") then
					child:Destroy()
				end
			end
		end
		rightTip = standInGun(m, "Right", ToolModels.GUN_GRIP, 1)
		leftTip = standInGun(leftGun, "Left", leftBase * ToolModels.GUN_GRIP, -1)
	end
	part(m, "RightMuzzle", V(0.15, 0.15, 0.15), ToolModels.GUN_GRIP * rightTip, rgb(53, 189, 245)).Transparency = 1
	part(leftGun, "LeftMuzzle", V(0.15, 0.15, 0.15), leftBase * ToolModels.GUN_GRIP * leftTip, rgb(53, 189, 245)).Transparency = 1
	leftGun.PrimaryPart = leftHandle
	leftGun.Parent = m
	return handle
end

-- (2026-12-25, owner brief "Water Jetpack") The jetpack is all backpack (nothing in the hand): the model
-- ReplicatedStorage.Assets.Models.WaterJetpack (asset 96981296188628) already carries its welds, thruster joints and jet
-- origins, so it is only copied.
function BUILD.WaterJetpack(m)
	local pack = ReplicatedStorage.Assets.Models.WaterJetpack:Clone()
	pack.Name = "Backpack"
	pack.Parent = m
	return pack.PrimaryPart
end

-- (2027-01-01) the Aqua Exo-Suit has nothing in the hand or on the back: every screen draws the whole suit itself (Features.ExoClient)
function BUILD.AquaExoSuit(m)
	local handle = part(m, "Handle", V(0.2, 0.2, 0.2), CFrame.identity, rgb(53, 189, 245))
	handle.Transparency = 1
	return handle
end

function ToolModels.start()
	local folder = ReplicatedStorage:FindFirstChild("WaterToolModels")
	if folder then
		folder:Destroy()
	end
	folder = Instance.new("Folder")
	folder.Name = "WaterToolModels"
	for id, build in BUILD do
		local model = Instance.new("Model")
		model.Name = id
		-- (2026-12-07) one tool's model failing never stops the others from being built
		local ok, result = pcall(build, model)
		if ok then
			model.PrimaryPart = result
			model.Parent = folder
		else
			warn("ToolModels: could not build " .. id .. ": " .. tostring(result))
			model:Destroy()
		end
	end
	folder.Parent = ReplicatedStorage
end

function ToolModels.template(id)
	local folder = ReplicatedStorage:FindFirstChild("WaterToolModels")
	return folder and folder:FindFirstChild(id)
end

return ToolModels
