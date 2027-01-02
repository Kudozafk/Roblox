-- Rebuilds ReplicatedStorage.Assets.Models.OasisLantern (OasisLantern_V1) from its uploaded meshes and textures.
-- Run once in the Studio command bar, in edit mode. It replaces the model if it is already there. Values read from the live model.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AssetService = game:GetService("AssetService")
local PARTS = {
	{ name = "Lantern_Frame", mesh = "108066322623098", texture = "79957131073272", size = Vector3.new(0.749454916, 1.49699998, 0.649047077), at = Vector3.new(0, -0.606499672, 0), material = "SmoothPlastic", color = "ffffff", transparency = 0, shadow = true, doubleSided = false, reflectance = 0 },
	{ name = "Lantern_Glass", mesh = "109968355359376", texture = "", size = Vector3.new(0.472000003, 0.439999998, 0.408764035), at = Vector3.new(0, -0.929999352, 0), material = "Glass", color = "cdf0ff", transparency = 0.7, shadow = false, doubleSided = true, reflectance = 0 },
	{ name = "Lantern_Drop", mesh = "136294591253492", texture = "", size = Vector3.new(0.248062432, 0.360000014, 0.241843), at = Vector3.new(-0.0105648041, -0.901999474, 0), material = "SmoothPlastic", color = "3ccdff", transparency = 0, shadow = false, doubleSided = false, reflectance = 0 },
	{ name = "Lantern_Flame", mesh = "101260115373340", texture = "", size = Vector3.new(0.255993843, 0.188838363, 0.25787586), at = Vector3.new(-0.0121879578, -0.991580009, 0), material = "SmoothPlastic", color = "ffba46", transparency = 0, shadow = false, doubleSided = false, reflectance = 0 },
	{ name = "Lantern_Belt", mesh = "112214590826299", texture = "80747120499785", size = Vector3.new(2.07999992, 0.243999988, 1.11199999), at = Vector3.new(0, 0, -0.0159988403), material = "SmoothPlastic", color = "ffffff", transparency = 0, shadow = true, doubleSided = false, reflectance = 0 },
}
local model = Instance.new("Model")
model.Name = "OasisLantern"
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
