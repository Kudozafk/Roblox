-- Rebuilds ReplicatedStorage.Assets.Models.ScoutGoggles (ScoutGoggles_V1) from its uploaded meshes and textures.
-- Run once in the Studio command bar, in edit mode. It replaces the model if it is already there. Values read from the live model.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AssetService = game:GetService("AssetService")
local PARTS = {
	{ name = "Wrap_Body", mesh = "103358381331618", texture = "120031918019775", size = Vector3.new(1.3835243, 1.68436599, 1.48840821), at = Vector3.new(0.0449905396, -0.0778341293, -0.0214385986), material = "SmoothPlastic", color = "ffffff", transparency = 0, shadow = true, doubleSided = false, reflectance = 0 },
	{ name = "Wrap_Lens", mesh = "86121934005049", texture = "", size = Vector3.new(0.847828805, 0.339934587, 0.08138299), at = Vector3.new(0, 0.0869207382, -0.668430328), material = "Glass", color = "3ccdf5", transparency = 0, shadow = true, doubleSided = false, reflectance = 0.2 },
}
local model = Instance.new("Model")
model.Name = "ScoutGoggles"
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
