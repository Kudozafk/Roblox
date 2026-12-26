-- Turns a fresh import of Camel_Roblox.glb (a model named CamelImport in ServerStorage) into the game's camel template.
-- Paste into Studio's command bar. Needs ReplicatedStorage.Assets.Models without a model called Camel in it.
local m = game.ServerStorage.CamelImport
m.Name = "Camel"
for _, d in m:GetDescendants() do
	if d:IsA("PackageLink") or d:IsA("AnimationController") or d.Name == "InitialPoses" then d:Destroy() end
end
local root = m.RootPart -- on the ground between the feet; the import's head is at its +Z, the game wants -Z
m.PrimaryPart = root
root.PivotOffset = CFrame.Angles(0, math.pi, 0)
root.Size, root.Transparency, root.Anchored = Vector3.one * 0.2, 1, true
root.CanCollide, root.CanQuery, root.CanTouch, root.CastShadow = false, false, false, false
local Neon, Smooth = Enum.Material.Neon, Enum.Material.SmoothPlastic
local glow = Color3.fromRGB(60, 185, 255)
local looks = {
	Camel_Body = { CanCollide = true, CanQuery = true, CastShadow = true }, -- keep the joints (Motor6D): they tie each mesh to the skeleton
	Camel_Saddle = { CastShadow = true }, Camel_Tufts = { DoubleSided = true }, Camel_Face = { Material = Smooth, TextureID = "", Reflectance = 0.04 },
	Camel_Glow = { Material = Neon, Color = glow }, Camel_Water = { Material = Neon, Color = Color3.fromRGB(24, 108, 235), Transparency = 0.08 },
	Camel_Glass = { Material = Smooth, Color = Color3.fromRGB(190, 232, 255), Transparency = 0.72, Reflectance = 0.12 },
}
for i = 1, 5 do looks["Camel_ThroatGlow" .. i] = { Material = Neon, Color = glow, Transparency = 1 } end
for name, look in looks do
	local p = m[name]
	p.Anchored, p.CanTouch, p.CanCollide, p.CanQuery, p.CastShadow = true, false, false, false, false
	for k, v in look do p[k] = v end
end
local eyes = Instance.new("SurfaceAppearance") -- eyes, teeth, tongue
eyes.ColorMap = "rbxassetid://81707839618693"
eyes.Parent = m.Camel_Face
for _, n in { "Camel_Body", "Camel_Tufts" } do -- a touch less orange under the game's warm light
	m[n]:FindFirstChildOfClass("SurfaceAppearance").Color = Color3.fromRGB(236, 240, 255)
end
m:SetAttribute("Rigged", true)
m:PivotTo(CFrame.identity)
m.Parent = game.ReplicatedStorage.Assets.Models
return "installed"
