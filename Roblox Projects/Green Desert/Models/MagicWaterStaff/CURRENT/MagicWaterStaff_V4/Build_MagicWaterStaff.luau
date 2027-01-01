-- Rebuilds the Magic Water Staff V2 in Studio from its uploaded meshes and textures: the staff model
-- (ReplicatedStorage.Assets.Models.MagicWaterStaff) and the spell's effect meshes (ReplicatedStorage.WaterVFX.VerdantSealAssets).
-- Paste into the command bar. Move any existing ones out of the way first: it stops if it finds them.
local AssetService = game:GetService("AssetService")
local RS = game:GetService("ReplicatedStorage")
assert(not RS.Assets.Models:FindFirstChild("MagicWaterStaff"), "there is already a MagicWaterStaff")
assert(not RS.WaterVFX:FindFirstChild("VerdantSealAssets"), "there is already a VerdantSealAssets")
local V, Neon, Glass, rgb = Vector3.new, Enum.Material.Neon, Enum.Material.Glass, Color3.fromRGB
local function id(n)
	return "rbxassetid://" .. n
end
local function part(mesh, name, size, look, parent)
	local p = AssetService:CreateMeshPartAsync(Content.fromUri(id(mesh)), { CollisionFidelity = Enum.CollisionFidelity.Box })
	p.Name, p.Size, p.Anchored = name, size, true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	for k, v in look do
		p[k] = v
	end
	p.Parent = parent
	return p
end

-- ---------- the staff ----------
local grey = Color3.fromHex("a3a2a5")
local solid, shine, hidden = { Color = grey, CastShadow = true }, { Color = grey }, { Color = grey, Transparency = 1, CastShadow = true }
local model = Instance.new("Model")
model.Name = "MagicWaterStaff"
for _, r in { -- mesh, name, size, place (the grip is the origin), look
	{ 104042325434789, "Staff_Wood", V(0.3730, 3.9766, 0.3846), V(0, -0.2183, 0), solid },
	{ 93794736217557, "Staff_Gold", V(1.4144, 7.8265, 0.9736), V(0, 0.9042, 0), solid },
	{ 78081982077220, "Staff_Gem", V(0.5617, 7.4108, 0.8950), V(0, 0.9438, 0), shine },
	{ 116229855594525, "Staff_Orb", V(0.9388, 0.9440, 0.9320), V(0, 3.1801, 0), { Material = Glass, Color = rgb(92, 222, 255), Transparency = 0.55, Reflectance = 0.08 } },
	{ 111581311667479, "Staff_Water", V(0.6586, 0.5026, 0.6538), V(0.0085, 3.1800, 0.0076), { Material = Neon, Color = rgb(24, 165, 205) } },
	{ 79416039995162, "Staff_Veins", V(0.8896, 0.8922, 0.9082), V(-0.0111, 3.1744, 0.0010), { Material = Neon, Color = rgb(190, 248, 255) } },
	{ 138973526748318, "Staff_GripPoint", V(0.04, 0.04, 0.04), V(0, 0, 0), hidden },
	{ 115625165745054, "Staff_FrontPoint", V(0.04, 0.04, 0.04), V(0, 0, -0.6), hidden },
	{ 95162578126165, "Staff_UpPoint", V(0.04, 0.04, 0.04), V(0, 0.8, 0), hidden },
	{ 95162578126165, "Staff_MuzzlePoint", V(0.04, 0.04, 0.04), V(0, 3.1801, 0), hidden },
} do
	part(r[1], r[2], r[3], r[5], model).CFrame = CFrame.new(r[4]) * CFrame.Angles(0, math.pi, 0)
end
for _, name in { "Staff_Wood", "Staff_Gold", "Staff_Gem" } do
	local s = Instance.new("SurfaceAppearance")
	s.ColorMap, s.NormalMap = id(127445872862149), id(112900369941992)
	s.RoughnessMap, s.MetalnessMap = id(119218477192512), id(78134471286739)
	if name == "Staff_Gem" then
		s.EmissiveMaskContent = Content.fromUri(id(87341193570805))
		s.EmissiveStrength, s.EmissiveTint = 1.2, rgb(150, 240, 255)
	end
	s.Parent = model[name]
end
for name, y in { CastOrigin = 3.3984, StaffTip = 4.9973, EnergyPathHigh = 2.5193, EnergyPathLow = -1.8467 } do
	local a = Instance.new("Attachment")
	a.Name, a.Position = name, V(0, y, 0)
	a.Parent = model.Staff_Wood
end
model.PrimaryPart = model.Staff_GripPoint
model.Parent = RS.Assets.Models

-- ---------- the spell's effect meshes (attribute Native = the mesh's own size) ----------
local folder = Instance.new("Folder")
folder.Name = "VerdantSealAssets"
for name, r in {
	SealOuter = { 126684679265508, V(2, 0.001, 2) }, SealMid = { 108903363578009, V(1.404677, 0.001, 1.423922) },
	SealInner = { 104154699888792, V(0.804, 0.001, 0.804) }, OrbitRing = { 124114039698879, V(2.086730, 0.111497, 2.116137) },
	Helix = { 96369989875152, V(1.100000, 1.002700, 1.055881) }, BurstSpikes = { 89581066997092, V(1.214841, 1.155590, 1.311823) },
	LeafA = { 108868019690442, V(0.549473, 0.346994, 1.202100) }, LeafB = { 88606361347975, V(0.333168, 0.299836, 1.202100) },
	SproutGrass = { 112563588685328, V(1.117016, 0.838496, 1.078898) }, SproutLeaves = { 108444291399615, V(1.160835, 0.355066, 1.073622) },
	SproutBud = { 138952293160055, V(0.626272, 0.816635, 0.695308) },
} do
	part(r[1], name, r[2], { Material = Neon, Color = rgb(120, 255, 120) }, folder):SetAttribute("Native", r[2])
end
folder.Parent = RS.WaterVFX
return "built"
