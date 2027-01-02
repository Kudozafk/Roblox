-- Builds ReplicatedStorage.Assets.Models.AquaExoSuit and ExoFx from the uploaded models (run in Edit mode). Assets: user 4196286786.
local Models = game.ReplicatedStorage.Assets.Models
local function uri(n)
	return Content.fromUri("rbxassetid://" .. n)
end
local function load(n)
	local all = game:GetService("InsertService"):LoadAsset(n)
	return all:FindFirstChildWhichIsA("Model") or all
end
local function still(part)
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.Massless = true, false, false, false, true
end
local function fresh(name)
	if Models:FindFirstChild(name) then
		Models[name]:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = name
	return model
end

-- the suit: every plate where it is at rest, feet at 0, facing -Z; its cyan lights are emissive masks
local GLOW = { head = 80602152449286, torso = 86322520173624, arm = 104330162842079, leg = 71286426122505 }
local GROUP = { Helmet = "head", Visor = "head", Fin = "head", Chest = "torso", Core = "torso", BackUnit = "torso", Wing = "torso", Hips = "torso", Shoulder = "arm", Hatch = "arm", UpperArm = "arm", Forearm = "arm",
	Vent = "arm", Fist = "arm", Palm = "arm", Thigh = "leg", Knee = "leg", Shin = "leg", Boot = "leg" }
local suit, source = fresh("AquaExoSuit"), load(121112859360114)
local pivot = source:GetPivot()
for _, d in source:GetDescendants() do
	if d:IsA("MeshPart") then
		local p = d:Clone()
		p.CFrame = pivot:ToObjectSpace(d.CFrame)
		still(p)
		local skin = p:FindFirstChildOfClass("SurfaceAppearance")
		skin.EmissiveMaskContent = uri(GLOW[GROUP[p.Name] or GROUP[p.Name:gsub("[LR]$", "")]])
		skin.EmissiveStrength = if p.Name == "Core" or p.Name == "Visor" then 2.2 else 1.3
		skin.EmissiveTint = Color3.fromRGB(210, 245, 255)
		p.Parent = suit
	end
end
local root = Instance.new("Part")
root.Name, root.Size, root.Transparency, root.CFrame = "Root", Vector3.one * 0.2, 1, CFrame.identity
still(root)
root.Parent = suit
suit.PrimaryPart = root
suit.Parent = Models

-- the water: Flow on ribbons, Surge on the blast, Orb and Storm on the bomb. Attribute Off: the mesh's middle from its own origin
local SKIN = { Flow = { 111130911952789, 78227488821172, 1.1 }, Surge = { 89372943055743, 81131508964892, 1.1 }, Orb = { 130907492206701, 102103580698525, 1.1 }, Storm = { 117913797324541, 74224510670917, 1.9 } }
local WEARS = { Orb = "Orb", Dome = "Surge", Tower = "Surge", Petals = "Surge", Breaker = "Surge", Beads = "Surge" }
local function dress(p, name)
	for _, child in p:GetChildren() do
		child:Destroy()
	end
	local look, skin = SKIN[name], Instance.new("SurfaceAppearance")
	p.TextureID, p.DoubleSided, p.CastShadow = "", true, false
	skin.AlphaMode = Enum.AlphaMode.Transparency
	skin.ColorMapContent, skin.EmissiveMaskContent, skin.EmissiveStrength = uri(look[1]), uri(look[2]), look[3]
	skin.Parent = p
end
local fx = fresh("ExoFx")
for _, n in { 82973296177401, 88910109430143 } do
	source = load(n)
	pivot = source:GetPivot()
	for _, d in source:GetDescendants() do
		if d:IsA("MeshPart") then
			local p = d:Clone()
			p.CFrame = pivot:ToObjectSpace(d.CFrame)
			still(p)
			p:SetAttribute("Off", p.Position)
			if p.Name:find("Slab") then
				p.TextureID, p.Material, p.Color, p.CastShadow = "", Enum.Material.Sandstone, Color3.fromRGB(214, 160, 104), true
			else
				dress(p, WEARS[p.Name] or "Flow")
			end
			p.Parent = fx
		end
	end
end
local storm = fx.Orb:Clone()
storm.Name = "OrbStorm"
dress(storm, "Storm")
storm.Parent = fx
fx.Parent = Models
