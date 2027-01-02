-- Builds MaterialService.GDX_EnhancedMaterials: the enhanced ground and rock materials, 1024 px (Balanced) and _HD 2048 px (Ultra).
-- Run in Edit mode. Faces (Top, Side, Bottom) are TerrainDetails. Pictures: user 4196286786.
-- { name or name/face, base material, colour, normal, roughness, studs per tile, pattern }
local BLACK = "rbxassetid://73273480123976" -- metalness: none
local LIST = {
	{ "GDX_Sand", "Sand", 108660675101880, 90888852546001, 86169192223323, 36, "Organic" },
	{ "GDX_Sand/Side", "", 104987429482290, 81918730682325, 138992298824235, 56, "Regular" },
	{ "GDX_Sandstone", "Sandstone", 130730857886244, 109789027321186, 90353565580092, 56, "Regular" },
	{ "GDX_Sandstone/Top", "", 98394457794242, 86082790236304, 122361632693750, 44, "Organic" },
	{ "GDX_Sandstone/Bottom", "", 107824384607516, 98931822106624, 75557969468759, 26, "Organic" },
	{ "GDX_Rock", "Rock", 107824384607516, 98931822106624, 75557969468759, 26, "Organic" },
	{ "GDX_Clay", "Slate", 71102365819320, 134854194676371, 115826715189774, 34, "Organic" },
	{ "GDX_Clay/Side", "", 130730857886244, 109789027321186, 90353565580092, 56, "Regular" },
	{ "GDX_Earth", "Ground", 138169923053878, 113301780399864, 80374167296708, 24, "Organic" },
	{ "GDX_Limestone", "Limestone", 104987429482290, 81918730682325, 138992298824235, 56, "Regular" },
	{ "GDX_Limestone/Top", "", 109604154176072, 102349624294992, 78004784366114, 40, "Organic" },
	{ "GDX_Salt", "Salt", 109604154176072, 102349624294992, 78004784366114, 40, "Organic" },
	{ "GDX_Salt/Side", "", 104987429482290, 81918730682325, 138992298824235, 56, "Regular" },
	{ "GDX_PaleStone", "Sandstone", 104987429482290, 81918730682325, 138992298824235, 56, "Regular" },
	{ "GDX_Sand_HD", "Sand", 125299495476423, 128519665108913, 108966951883585, 36, "Organic" },
	{ "GDX_Sand_HD/Side", "", 115880217730265, 104443737221112, 76467592842425, 56, "Regular" },
	{ "GDX_Sandstone_HD", "Sandstone", 74333815436903, 108391268540977, 120172438251108, 56, "Regular" },
	{ "GDX_Sandstone_HD/Top", "", 109844169788467, 78957022394456, 78578274366263, 44, "Organic" },
	{ "GDX_Sandstone_HD/Bottom", "", 110216118888801, 71732037181566, 120448524108731, 26, "Organic" },
	{ "GDX_Rock_HD", "Rock", 110216118888801, 71732037181566, 120448524108731, 26, "Organic" },
	{ "GDX_Clay_HD", "Slate", 127666379924132, 92398476549034, 79404282869286, 34, "Organic" },
	{ "GDX_Clay_HD/Side", "", 74333815436903, 108391268540977, 120172438251108, 56, "Regular" },
	{ "GDX_Earth_HD", "Ground", 82559899525339, 120352507926575, 73945873472485, 24, "Organic" },
	{ "GDX_Limestone_HD", "Limestone", 115880217730265, 104443737221112, 76467592842425, 56, "Regular" },
	{ "GDX_Limestone_HD/Top", "", 108062421176658, 116065272753295, 92137276746356, 40, "Organic" },
	{ "GDX_Salt_HD", "Salt", 108062421176658, 116065272753295, 92137276746356, 40, "Organic" },
	{ "GDX_Salt_HD/Side", "", 115880217730265, 104443737221112, 76467592842425, 56, "Regular" },
	{ "GDX_PaleStone_HD", "Sandstone", 115880217730265, 104443737221112, 76467592842425, 56, "Regular" },
}
local MaterialService = game:GetService("MaterialService")
local old = MaterialService:FindFirstChild("GDX_EnhancedMaterials")
if old then
	old:Destroy()
end
local folder = Instance.new("Folder")
folder.Name = "GDX_EnhancedMaterials"
for _, row in LIST do
	local name, face = row[1]:match("^([%w_]+)/?(%w*)$")
	local item = Instance.new(if face ~= "" then "TerrainDetail" else "MaterialVariant")
	if face ~= "" then
		item.Name, item.Face = face, Enum.TerrainFace[face]
	else
		item.Name, item.BaseMaterial = name, Enum.Material[row[2]]
	end
	item.ColorMap, item.NormalMap, item.RoughnessMap, item.MetalnessMap = "rbxassetid://" .. row[3], "rbxassetid://" .. row[4], "rbxassetid://" .. row[5], BLACK
	item.StudsPerTile, item.MaterialPattern = row[6], Enum.MaterialPattern[row[7]]
	item.Parent = if face ~= "" then folder:FindFirstChild(name) else folder
end
folder.Parent = MaterialService

-- the rocks that follow the setting: tag GfxRock, attribute GfxLook
local CollectionService = game:GetService("CollectionService")
local OLD = { ["rbxassetid://80627225426194"] = "Rock", ["rbxassetid://77838700191701"] = "Sandstone", ["rbxassetid://79649214658055"] = "Sandstone" }
for _, part in workspace.Map:GetDescendants() do
	if part:IsA("MeshPart") then
		local skin = part:FindFirstChildOfClass("SurfaceAppearance")
		local look = if skin then OLD[skin.ColorMapContent.Uri or ""] elseif part.MaterialVariant == "GDT_Rock" then "Rock" else nil
		if look then
			CollectionService:AddTag(part, "GfxRock")
			part:SetAttribute("GfxLook", if part.Name:find("WaveRock") then "PaleStone" else look)
		end
	end
end
