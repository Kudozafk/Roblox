-- RuinTextures (2026-12-03): puts the colosseum's Blender textures on the other ruins as MaterialVariants.
-- Variants live in MaterialService.GD_RuinMaterials (Travertine, TravertineTrim, TravertineShade, DesertSand).
-- Scope: Map.Landmarks.EastCity, WestCity, Canyon and Map.Areas.LavenderDunes.Landmark. The Colosseum is never touched.
-- Re-run apply() after rebuilding the ruins with DesertRuins/DesertMap (the builders do not set these).
-- revert() puts every tagged part back to its original colour (and material where changed).
local CS = game:GetService("CollectionService")
local TAG = "GD_RuinTextured"
local M = {}

local TRIM = {"column", "colonnade", "architrave", "capital", "drum"}
local function isTrim(p)
	local a = p
	while a and a ~= workspace do
		local n = string.lower(a.Name)
		for _, w in ipairs(TRIM) do
			if string.find(n, w, 1, true) then return true end
		end
		a = a.Parent
	end
	return false
end

local function roots()
	local L = workspace.Map.Landmarks
	local r = {}
	for _, n in ipairs({"EastCity", "WestCity", "Canyon"}) do
		if L:FindFirstChild(n) then table.insert(r, L[n]) end
	end
	local d = workspace.Map.Areas:FindFirstChild("LavenderDunes")
	if d and d:FindFirstChild("Landmark") then table.insert(r, d.Landmark) end
	return r
end

function M.apply()
	local W = Color3.new(1, 1, 1)
	local n = 0
	for _, root in ipairs(roots()) do
		for _, p in ipairs(root:GetDescendants()) do
			if p:IsA("BasePart") and not string.find(p:GetFullName(), "Colosseum", 1, true) then
				local mat = p.Material
				if root.Name == "Landmark" and mat == Enum.Material.Plastic then
					p:SetAttribute("GD_OrigMaterial", mat.Name)
					p.Material = Enum.Material.Limestone
					mat = Enum.Material.Limestone
				end
				local v
				if mat == Enum.Material.Limestone then
					v = isTrim(p) and "GD_TravertineTrim" or "GD_Travertine"
				elseif mat == Enum.Material.Sandstone then
					v = "GD_TravertineShade"
				elseif mat == Enum.Material.Sand then
					v = "GD_DesertSand"
				end
				if v then
					if p:GetAttribute("GD_OrigColor") == nil then p:SetAttribute("GD_OrigColor", p.Color) end
					p.Color = p:GetAttribute("GD_OrigColor"):Lerp(W, 0.8)
					p.MaterialVariant = v
					CS:AddTag(p, TAG)
					n += 1
					if n % 800 == 0 then task.wait() end
				end
			end
		end
	end
	return n
end

function M.revert()
	local n = 0
	for _, p in ipairs(CS:GetTagged(TAG)) do
		p.MaterialVariant = ""
		local c = p:GetAttribute("GD_OrigColor")
		if c then p.Color = c end
		local m = p:GetAttribute("GD_OrigMaterial")
		if m then p.Material = Enum.Material[m] end
		p:SetAttribute("GD_OrigColor", nil)
		p:SetAttribute("GD_OrigMaterial", nil)
		CS:RemoveTag(p, TAG)
		n += 1
		if n % 800 == 0 then task.wait() end
	end
	return n
end

return M
