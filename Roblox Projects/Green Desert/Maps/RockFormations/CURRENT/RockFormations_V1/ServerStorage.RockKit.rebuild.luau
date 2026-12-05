-- Rebuild ServerStorage.RockKit (RockFormations_V1). The kit is instances, not a script, so this records how it was made.
-- 1) Insert the 8 Model assets (owner 1376127518) into ServerStorage.RockKit with Studio's Insert / the insert_asset tool
--    (InsertService:LoadAsset is refused for these from a command-bar script). Remove any PackageLink.
-- 2) Run this script in the command bar: it flattens each model to one MeshPart and sets its look.
local ASSETS = {
	GD_Outcrop1 = 120597001106558, GD_Outcrop2 = 91118767353264, GD_Mesa1 = 139694886174714,
	GD_Hoodoo1 = 84283773958102, GD_Hoodoo2 = 122324804246318, GD_Boulders1 = 98169535026558,
	GD_Boulders2 = 121448674064418, GD_WaveRock1 = 76727055849995,
}
-- SurfaceAppearance maps = the TerrainLook_V1 textures (colour, normal, roughness)
local LOOK = {
	Sandstone = { Enum.Material.Sandstone, "rbxassetid://79649214658055", "rbxassetid://129276751863612", "rbxassetid://83503428746112" },
	Badlands = { Enum.Material.Sandstone, "rbxassetid://77838700191701", "rbxassetid://139585788069087", "rbxassetid://99948234967859" },
	Rock = { Enum.Material.Rock, "rbxassetid://80627225426194", "rbxassetid://130800305637761", "rbxassetid://87578105486658" },
}
local PICK = { Outcrop = "Sandstone", Mesa = "Sandstone", WaveRock = "Sandstone", Hoodoo = "Badlands", Boulders = "Rock" }

local kit = game.ServerStorage.RockKit
for _, m in kit:GetChildren() do
	for _, d in m:GetDescendants() do
		if d:IsA("PackageLink") then d:Destroy() end
	end
	local mp = if m:IsA("MeshPart") then m else m:FindFirstChildWhichIsA("MeshPart", true)
	local name = m.Name
	if mp ~= m then
		mp.Parent = kit
		m:Destroy()
		mp.Name = name
	end
	local look
	for k, v in PICK do
		if name:find(k) then
			look = LOOK[v]
			mp:SetAttribute("Look", v)
		end
	end
	mp:SetAttribute("AssetId", ASSETS[name])
	mp.Material = look[1]
	mp.Color = Color3.new(1, 1, 1)
	mp.Anchored = true
	local sa = mp:FindFirstChildOfClass("SurfaceAppearance") or Instance.new("SurfaceAppearance")
	sa.ColorMap, sa.NormalMap, sa.RoughnessMap = look[2], look[3], look[4]
	sa.Parent = mp
	mp.CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition
	mp.RenderFidelity = Enum.RenderFidelity.Automatic
end
