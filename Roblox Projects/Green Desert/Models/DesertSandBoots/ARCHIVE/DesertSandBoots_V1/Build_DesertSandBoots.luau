-- Rebuilds ReplicatedStorage.Assets.Models.DesertSandBoots (DesertSandBoots_V1) from its uploaded meshes and textures.
-- Run once in the Studio command bar, in edit mode. It replaces the model if it is already there. Values read from the live model.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AssetService = game:GetService("AssetService")
local PARTS = {
	{ name = "BootL_Body", mesh = "74009484630045", texture = "87961309264873", size = Vector3.new(0.950278044, 1.19873691, 1.33823967), at = Vector3.new(-0.0, 0.562368393, -0.0998039246), material = "SmoothPlastic", color = "ffffff", transparency = 0, shadow = true, doubleSided = false, reflectance = 0 },
	{ name = "BootL_Gem", mesh = "106557928893450", texture = "", size = Vector3.new(0.0818792284, 0.170404106, 0.13231796), at = Vector3.new(-0.4293918, 0.498167992, -0.358184814), material = "Glass", color = "2fd3cf", transparency = 0, shadow = true, doubleSided = false, reflectance = 0.15 },
	{ name = "BootR_Body", mesh = "80738656369640", texture = "87961309264873", size = Vector3.new(0.950278044, 1.19873691, 1.33823967), at = Vector3.new(0.0, 0.562368393, -0.0998039246), material = "SmoothPlastic", color = "ffffff", transparency = 0, shadow = true, doubleSided = false, reflectance = 0 },
	{ name = "BootR_Gem", mesh = "103138261458888", texture = "", size = Vector3.new(0.0818792284, 0.170404106, 0.13231796), at = Vector3.new(0.4293918, 0.498167992, -0.358184814), material = "Glass", color = "2fd3cf", transparency = 0, shadow = true, doubleSided = false, reflectance = 0.15 },
}
local model = Instance.new("Model")
model.Name = "DesertSandBoots"
for _, spec in PARTS do
	local part = AssetService:CreateMeshPartAsync(Content.fromUri("rbxassetid://" .. spec.mesh))
	part.Name = spec.name
	part.TextureID = if spec.texture ~= "" then "rbxassetid://" .. spec.texture else ""
	part.Size = spec.size
	part.CFrame = CFrame.new(spec.at)
	part.Material = Enum.Material[spec.material]
	part.Color = Color3.fromHex(spec.color)
	part.Transparency, part.CastShadow, part.DoubleSided, part.Reflectance = spec.transparency, spec.shadow, spec.doubleSided, spec.reflectance
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.Massless = true, false, false, false, true
	part.Parent = model
end
local models = ReplicatedStorage.Assets.Models
if models:FindFirstChild(model.Name) then
	models[model.Name]:Destroy()
end
model.Parent = models
print(model.Name .. " rebuilt:", #PARTS, "parts")
