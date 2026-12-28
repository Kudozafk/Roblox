-- TerrainLook (2026-12-05, owner: "edit texture of the map and its terrain to the reference photos"): Blender-made
-- terrain textures (Green Desert/Terrain/scripts/terrain_textures.py) put on the terrain as MaterialService base
-- material overrides. Looks: layered salmon sandstone, pale peach sand with ripples, orange cracked granite, red
-- Bayanzag clay with runnels (replaces the purple Slate), dry ground with pebbles. Variants live in
-- MaterialService.GD_TerrainMaterials. apply() keeps the old terrain colours and overrides in that folder's attributes;
-- revert() puts them back and removes the folder. Parts with these materials and no MaterialVariant get the look too.
local MS = game:GetService("MaterialService")
local L = {}

L.SETS = {
	{ name = "GDT_Sand", base = "Sand", studs = 22, color = Color3.fromRGB(255, 250, 244),
		ids = { 110052414921486, 139872987305773, 118747993782886 } },
	{ name = "GDT_Sandstone", base = "Sandstone", studs = 48, color = Color3.fromRGB(255, 248, 240),
		ids = { 79649214658055, 129276751863612, 83503428746112 } },
	{ name = "GDT_Rock", base = "Rock", studs = 26, color = Color3.fromRGB(255, 248, 240),
		ids = { 80627225426194, 130800305637761, 87578105486658 } },
	{ name = "GDT_Badlands", base = "Slate", studs = 30, color = Color3.fromRGB(255, 248, 240),
		ids = { 77838700191701, 139585788069087, 99948234967859 } },
	{ name = "GDT_Ground", base = "Ground", studs = 20, color = Color3.fromRGB(255, 250, 244),
		ids = { 136173047019638, 126802781813950, 117555719182869 } },
}

-- terrain colour only (no texture override, because ruin parts are Limestone too): cream instead of yellow
L.COLORS = { Limestone = Color3.fromRGB(222, 192, 156) }

function L.apply()
	local T = workspace.Terrain
	local folder = MS:FindFirstChild("GD_TerrainMaterials")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "GD_TerrainMaterials"
		folder.Parent = MS
	end
	for _, s in L.SETS do
		local mat = Enum.Material[s.base]
		if folder:GetAttribute("Orig_" .. s.base .. "_Color") == nil then
			folder:SetAttribute("Orig_" .. s.base .. "_Color", T:GetMaterialColor(mat))
			folder:SetAttribute("Orig_" .. s.base .. "_Override", MS:GetBaseMaterialOverride(mat))
		end
		local v = folder:FindFirstChild(s.name) or Instance.new("MaterialVariant")
		v.Name = s.name
		v.BaseMaterial = mat
		v.ColorMap = "rbxassetid://" .. s.ids[1]
		v.NormalMap = "rbxassetid://" .. s.ids[2]
		v.RoughnessMap = "rbxassetid://" .. s.ids[3]
		v.StudsPerTile = s.studs
		v.Parent = folder
		MS:SetBaseMaterialOverride(mat, s.name)
		T:SetMaterialColor(mat, s.color)
	end
	for name, c in L.COLORS do
		local mat = Enum.Material[name]
		if folder:GetAttribute("Orig_" .. name .. "_Color") == nil then
			folder:SetAttribute("Orig_" .. name .. "_Color", T:GetMaterialColor(mat))
		end
		T:SetMaterialColor(mat, c)
	end
	return #L.SETS
end

function L.revert()
	local T = workspace.Terrain
	local folder = MS:FindFirstChild("GD_TerrainMaterials")
	if not folder then return 0 end
	for _, s in L.SETS do
		local mat = Enum.Material[s.base]
		local c = folder:GetAttribute("Orig_" .. s.base .. "_Color")
		if c then T:SetMaterialColor(mat, c) end
		local o = folder:GetAttribute("Orig_" .. s.base .. "_Override")
		MS:SetBaseMaterialOverride(mat, o or "")
	end
	for name in L.COLORS do
		local c = folder:GetAttribute("Orig_" .. name .. "_Color")
		if c then T:SetMaterialColor(Enum.Material[name], c) end
	end
	folder:Destroy()
	return #L.SETS
end

return L
