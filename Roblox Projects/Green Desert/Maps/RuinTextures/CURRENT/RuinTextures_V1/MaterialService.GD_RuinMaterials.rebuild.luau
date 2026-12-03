-- Rebuilds MaterialService.GD_RuinMaterials (the 4 MaterialVariants used by RuinTextures), exactly as made in Studio
-- on 2026-12-03. Run in the Studio command bar, then ServerStorage.ModelBuilders.RuinTextures apply().
local MS = game:GetService("MaterialService")
local folder = MS:FindFirstChild("GD_RuinMaterials") or Instance.new("Folder")
folder.Name = "GD_RuinMaterials"
folder:SetAttribute("Note", "Colosseum textures (Blender, uploaded 2026-12-03) applied to the other ruins as MaterialVariants. Parts use them by name; tag GD_RuinTextured. Revert: clear MaterialVariant on tagged parts and restore attribute GD_OrigMaterial where set.")
folder.Parent = MS
local defs = {
	-- name, base material, ColorMap, NormalMap, RoughnessMap, StudsPerTile
	{"GD_Travertine", Enum.Material.Limestone, "90631162282935", "99804098080615", "86257910779441", 16},
	{"GD_TravertineTrim", Enum.Material.Limestone, "74190708803393", "79296523079160", "119743811010251", 12},
	{"GD_TravertineShade", Enum.Material.Sandstone, "92509812948248", "99804098080615", "86257910779441", 16},
	{"GD_DesertSand", Enum.Material.Sand, "91708425041716", "94614169416177", "123677381869203", 24},
}
for _, d in ipairs(defs) do
	local mv = folder:FindFirstChild(d[1]) or Instance.new("MaterialVariant")
	mv.Name = d[1]
	mv.BaseMaterial = d[2]
	mv.ColorMap = "rbxassetid://" .. d[3]
	mv.NormalMap = "rbxassetid://" .. d[4]
	mv.RoughnessMap = "rbxassetid://" .. d[5]
	mv.StudsPerTile = d[6]
	mv.Parent = folder
end
