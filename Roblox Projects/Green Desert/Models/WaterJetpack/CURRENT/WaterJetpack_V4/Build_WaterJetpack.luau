-- Rebuilds ReplicatedStorage.Assets.Models.WaterJetpack and the remote WaterJetpackRemotes.Flight (WaterJetpack_V1).
-- Run once in the Studio command bar, in edit mode. It replaces the model if it is already there.
-- The meshes and textures are the uploaded assets. joint = { class, name, Part0, C0, C1 } (CFrame components).
local PBR = { "rbxassetid://128846176477828", "rbxassetid://110719996171413", "rbxassetid://120740088025818", "rbxassetid://100633328623833" } -- colour, metalness, normal, roughness
local PARTS = {
	{ name = "PackHandle", size = {0.3, 0.3, 0.3}, color = "a3a2a5", material = "Plastic", transparency = 1, shadow = true },
	{ name = "CarryHandle", size = {0.89, 0.3843241, 0.1657378}, color = "a3a2a5", material = "Plastic", transparency = 0, shadow = true, mesh = "rbxassetid://132149630801450", pbr = true, joint = { "Weld", "Mount", "PackHandle", {-1.521683e-05, 0.9121618, 0.4799805, -1, 0, 0, 0, 1, 0, 0, 0, -1}, {0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1} } },
	{ name = "Frame_Left", size = {0.3341694, 1.601062, 0.3010217}, color = "a3a2a5", material = "Plastic", transparency = 0, shadow = true, mesh = "rbxassetid://121922623874615", pbr = true, joint = { "Weld", "Mount", "PackHandle", {-0.6380004, -0.01905918, 0.5405274, -1, 0, 0, 0, 1, 0, 0, 0, -1}, {0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1} } },
	{ name = "Frame_Right", size = {0.3341694, 1.601062, 0.3010217}, color = "a3a2a5", material = "Plastic", transparency = 0, shadow = true, mesh = "rbxassetid://135269151449648", pbr = true, joint = { "Weld", "Mount", "PackHandle", {0.63797, -0.01905918, 0.5404662, -1, 0, 0, 0, 1, 0, 0, 0, -1}, {0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1} } },
	{ name = "Hose_Left", size = {0.8241996, 1.935872, 0.3769479}, color = "a3a2a5", material = "Plastic", transparency = 0, shadow = true, mesh = "rbxassetid://76105517276504", pbr = true, joint = { "Weld", "Mount", "PackHandle", {-0.6806487, -0.0675106, 0.5993043, -1, 0, 0, 0, 1, 0, 0, 0, -1}, {0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1} } },
	{ name = "Hose_Right", size = {0.8241996, 1.935872, 0.3769478}, color = "a3a2a5", material = "Plastic", transparency = 0, shadow = true, mesh = "rbxassetid://91712698269834", pbr = true, joint = { "Weld", "Mount", "PackHandle", {0.6805878, -0.0675106, 0.5993041, -1, 0, 0, 0, 1, 0, 0, 0, -1}, {0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1} } },
	{ name = "MainBackplate", size = {1.44, 1.87, 0.91}, color = "a3a2a5", material = "Plastic", transparency = 0, shadow = true, mesh = "rbxassetid://90771248302806", pbr = true, joint = { "Weld", "Mount", "PackHandle", {0, -0.165, 0.4299927, -1, 0, 0, 0, 1, 0, 0, 0, -1}, {0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1} } },
	{ name = "ShoulderStrap_Left", size = {0.2798229, 1.486379, 1.1625}, color = "a3a2a5", material = "Plastic", transparency = 0, shadow = true, mesh = "rbxassetid://96315463792198", pbr = true, joint = { "Weld", "Mount", "PackHandle", {-0.5149079, 0.1768103, -0.5238037, -1, 0, 0, 0, 1, 0, 0, 0, -1}, {0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1} } },
	{ name = "ShoulderStrap_Right", size = {0.2798229, 1.486379, 1.1625}, color = "a3a2a5", material = "Plastic", transparency = 0, shadow = true, mesh = "rbxassetid://74639299245284", pbr = true, joint = { "Weld", "Mount", "PackHandle", {0.5148773, 0.1768103, -0.5238038, -1, 0, 0, 0, 1, 0, 0, 0, -1}, {0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1} } },
	{ name = "TankCap", size = {1.04, 0.185, 0.3643789}, color = "a3a2a5", material = "Plastic", transparency = 0, shadow = true, mesh = "rbxassetid://125046343514328", pbr = true, joint = { "Weld", "Mount", "PackHandle", {-1.520984e-05, 0.8424997, 0.5599365, -1, 0, 0, 0, 1, 0, 0, 0, -1}, {0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1} } },
	{ name = "TankGauge", size = {0.21, 1.06, 0.155}, color = "a3a2a5", material = "Plastic", transparency = 0, shadow = true, mesh = "rbxassetid://138633151391150", pbr = true, joint = { "Weld", "Mount", "PackHandle", {0, 0.02000046, 0.7324829, -1, 0, 0, 0, 1, 0, 0, 0, -1}, {0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1} } },
	{ name = "TankGaugeScreen", size = {0.105, 0.56, 0.01600003}, color = "38beff", material = "Neon", transparency = 0, shadow = false, mesh = "rbxassetid://124723340504523", joint = { "Weld", "Mount", "PackHandle", {-3.044738e-05, 0.1000004, 0.8029785, -1, 0, 0, 0, 1, 0, 0, 0, -1}, {0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1} } },
	{ name = "TankWater_Left", size = {0.4, 0.84, 0.4}, color = "187af0", material = "SmoothPlastic", transparency = 0, shadow = false, mesh = "rbxassetid://117446228076085", joint = { "Weld", "Level", "PackHandle", {-0.3350219, -0.02000046, 0.5999756, -1, 0, 0, 0, 1, 0, 0, 0, -1}, {0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1} } },
	{ name = "TankWater_Right", size = {0.4, 0.84, 0.4}, color = "187af0", material = "SmoothPlastic", transparency = 0, shadow = false, mesh = "rbxassetid://77715910010564", joint = { "Weld", "Level", "PackHandle", {0.3349915, -0.02000046, 0.5999756, -1, 0, 0, 0, 1, 0, 0, 0, -1}, {0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1} } },
	{ name = "TankWaterSurface", size = {1.09, 0.02399999, 0.42}, color = "84d6ff", material = "Neon", transparency = 0, shadow = false, mesh = "rbxassetid://133630342852166", joint = { "Weld", "Level", "PackHandle", {0, 0.3999996, 0.5999756, -1, 0, 0, 0, 1, 0, 0, 0, -1}, {0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1} } },
	{ name = "StatusLight_Left", size = {0.24, 0.553, 0.02999997}, color = "40f0b0", material = "Neon", transparency = 0, shadow = false, mesh = "rbxassetid://104841699075680", joint = { "Weld", "Mount", "ThrusterHousing_Left", {-3.051758e-05, -0.05200005, -0.3875122, 1, 0, 0, 0, 1, 0, 0, 0, 1}, {0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1} } },
	{ name = "ThrusterHousing_Left", size = {0.855, 0.8094, 0.8825001}, color = "a3a2a5", material = "Plastic", transparency = 0, shadow = true, mesh = "rbxassetid://104523060221324", pbr = true, joint = { "Motor6D", "ThrusterGimbal_Left", "PackHandle", {-1.52, 0.62, 0.72, 1, 0, 0, 0, 1, 0, 0, 0, 1}, {-1.943111e-05, 0.4274999, 0.0137037, -1, 0, 0, 0, 1, 0, 0, 0, -1} } },
	{ name = "ThrusterInnerRing_Left", size = {0.69312, 0.20634, 0.69312}, color = "0c3a68", material = "Neon", transparency = 0, shadow = false, mesh = "rbxassetid://136666567761652", joint = { "Weld", "Mount", "ThrusterHousing_Left", {0, -0.5762701, 0.01373291, 1, 0, 0, 0, 1, 0, 0, 0, 1}, {0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1} } },
	{ name = "ThrusterNozzle_Left", size = {0.7979999, 0.3192, 0.7979999}, color = "a3a2a5", material = "Plastic", transparency = 0, shadow = true, mesh = "rbxassetid://91517129279561", pbr = true, joint = { "Weld", "Mount", "ThrusterHousing_Left", {0, -0.5529003, 0.01373291, 1, 0, 0, 0, 1, 0, 0, 0, 1}, {0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1} }, attachments = { WaterMistOrigin_Left = {-1.943111e-05, -0.2963998, -2.920628e-05, -1, 0, 0, 0, 1, 0, 0, 0, -1}, WaterJetOrigin_Left = {-1.943111e-05, -0.1367998, -2.920628e-05, -1, 0, 0, 0, 1, 0, 0, 0, -1} } },
	{ name = "StatusLight_Right", size = {0.24, 0.553, 0.02999997}, color = "40f0b0", material = "Neon", transparency = 0, shadow = false, mesh = "rbxassetid://82912111336907", joint = { "Weld", "Mount", "ThrusterHousing_Right", {0, -0.05200005, -0.3874512, 1, 0, 0, 0, 1, 0, 0, 0, 1}, {0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1} } },
	{ name = "ThrusterHousing_Right", size = {0.855, 0.8094, 0.8825001}, color = "a3a2a5", material = "Plastic", transparency = 0, shadow = true, mesh = "rbxassetid://124353524831284", pbr = true, joint = { "Motor6D", "ThrusterGimbal_Right", "PackHandle", {1.52, 0.62, 0.72, 1, 0, 0, 0, 1, 0, 0, 0, 1}, {-1.084805e-05, 0.4274999, 0.0137645, -1, 0, 0, 0, 1, 0, 0, 0, -1} } },
	{ name = "ThrusterInnerRing_Right", size = {0.69312, 0.20634, 0.69312}, color = "0c3a68", material = "Neon", transparency = 0, shadow = false, mesh = "rbxassetid://136444538462015", joint = { "Weld", "Mount", "ThrusterHousing_Right", {1.525879e-05, -0.5762701, 0.01379395, 1, 0, 0, 0, 1, 0, 0, 0, 1}, {0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1} } },
	{ name = "ThrusterNozzle_Right", size = {0.7979999, 0.3192, 0.7979999}, color = "a3a2a5", material = "Plastic", transparency = 0, shadow = true, mesh = "rbxassetid://99386832100482", pbr = true, joint = { "Weld", "Mount", "ThrusterHousing_Right", {1.525879e-05, -0.5529003, 0.01379395, 1, 0, 0, 0, 1, 0, 0, 0, 1}, {0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1} }, attachments = { WaterMistOrigin_Right = {-2.610683e-05, -0.2963998, -2.944469e-05, -1, 0, 0, 0, 1, 0, 0, 0, -1}, WaterJetOrigin_Right = {-2.610683e-05, -0.1367998, -2.944469e-05, -1, 0, 0, 0, 1, 0, 0, 0, -1} } },
	{ name = "ThrusterMount_Left", size = {1.486523, 0.7607452, 0.7732692}, color = "a3a2a5", material = "Plastic", transparency = 0, shadow = true, mesh = "rbxassetid://127699932291075", pbr = true, joint = { "Weld", "Mount", "PackHandle", {-1.046753, 0.8355885, 0.6033326, -1, 0, 0, 0, 1, 0, 0, 0, -1}, {0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1} } },
	{ name = "ThrusterMount_Right", size = {1.486523, 0.7607452, 0.7732691}, color = "a3a2a5", material = "Plastic", transparency = 0, shadow = true, mesh = "rbxassetid://77111099584942", pbr = true, joint = { "Weld", "Mount", "PackHandle", {1.046707, 0.8355885, 0.6033324, -1, 0, 0, 0, 1, 0, 0, 0, -1}, {0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1} } },
	{ name = "Valve_Left", size = {0.2, 0.1902113, 0.235}, color = "a3a2a5", material = "Plastic", transparency = 0, shadow = true, mesh = "rbxassetid://140623314093498", pbr = true, joint = { "Weld", "Mount", "PackHandle", {-0.4400176, -0.8599997, 0.7374879, -1, 0, 0, 0, 1, 0, 0, 0, -1}, {0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1} } },
	{ name = "Valve_Right", size = {0.2, 0.1902113, 0.235}, color = "a3a2a5", material = "Plastic", transparency = 0, shadow = true, mesh = "rbxassetid://108058588523232", pbr = true, joint = { "Weld", "Mount", "PackHandle", {0.4399872, -0.8599997, 0.7374877, -1, 0, 0, 0, 1, 0, 0, 0, -1}, {0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1} } },
	{ name = "WaistStrap", size = {2.12, 0.27, 1.18}, color = "a3a2a5", material = "Plastic", transparency = 0, shadow = true, mesh = "rbxassetid://88583589539415", pbr = true, joint = { "Weld", "Mount", "PackHandle", {-1.530513e-05, -0.6000004, -0.5300293, -1, 0, 0, 0, 1, 0, 0, 0, -1}, {0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1} } },
	{ name = "WaterTank", size = {1.16, 0.92, 0.49}, color = "a8e2ff", material = "SmoothPlastic", transparency = 0.74, shadow = false, mesh = "rbxassetid://110940166739258", joint = { "Weld", "Mount", "PackHandle", {0, 0, 0.5999756, -1, 0, 0, 0, 1, 0, 0, 0, -1}, {0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1} } },
}

local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local model = Instance.new("Model")
model.Name = "WaterJetpack"
for _, spec in PARTS do
	local part
	if spec.mesh then
		part = AssetService:CreateMeshPartAsync(Content.fromUri(spec.mesh), { CollisionFidelity = Enum.CollisionFidelity.Box })
	else
		part = Instance.new("Part")
	end
	part.Name = spec.name
	part.Size = Vector3.new(table.unpack(spec.size))
	part.Color = Color3.fromHex(spec.color)
	part.Material = Enum.Material[spec.material]
	part.Transparency = spec.transparency
	part.CastShadow = spec.shadow
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.Massless = false, false, false, true
	part:SetAttribute("Rigged", true) -- Water.Tools leaves its joints alone
	if spec.pbr then
		local surface = Instance.new("SurfaceAppearance")
		surface.ColorMap, surface.MetalnessMap, surface.NormalMap, surface.RoughnessMap = table.unpack(PBR)
		surface.Parent = part
	end
	for name, at in spec.attachments or {} do
		local attachment = Instance.new("Attachment")
		attachment.Name = name
		attachment.CFrame = CFrame.new(table.unpack(at))
		attachment.Parent = part
	end
	part.Parent = model
end
-- each part is put where its joint holds it, starting from the handle
local handle = model.PackHandle
handle.CFrame = CFrame.new()
handle:SetAttribute("BackOffset", Vector3.new(0, 0, -0.02))
local placed, waiting = { PackHandle = true }, table.clone(PARTS)
while #waiting > 0 do
	for index = #waiting, 1, -1 do
		local spec = waiting[index]
		if not spec.joint then
			table.remove(waiting, index)
		elseif placed[spec.joint[3]] then
			local part, holder = model[spec.name], model[spec.joint[3]]
			local joint = Instance.new(spec.joint[1])
			joint.Name = spec.joint[2]
			joint.C0, joint.C1 = CFrame.new(table.unpack(spec.joint[4])), CFrame.new(table.unpack(spec.joint[5]))
			part.CFrame = holder.CFrame * joint.C0 * joint.C1:Inverse()
			joint.Part0, joint.Part1 = holder, part
			joint.Parent = part
			placed[spec.name] = true
			table.remove(waiting, index)
		end
	end
end
model.PrimaryPart = handle
model:SetAttribute("SourceAsset", 96981296188628)
local models = ReplicatedStorage.Assets.Models
if models:FindFirstChild("WaterJetpack") then
	models.WaterJetpack:Destroy()
end
model.Parent = models

local remotes = ReplicatedStorage:FindFirstChild("WaterJetpackRemotes") or Instance.new("Folder")
remotes.Name = "WaterJetpackRemotes"
remotes.Parent = ReplicatedStorage
if not remotes:FindFirstChild("Flight") then
	local flight = Instance.new("RemoteEvent")
	flight.Name = "Flight"
	flight.Parent = remotes
end
print("WaterJetpack rebuilt:", #PARTS, "parts")
