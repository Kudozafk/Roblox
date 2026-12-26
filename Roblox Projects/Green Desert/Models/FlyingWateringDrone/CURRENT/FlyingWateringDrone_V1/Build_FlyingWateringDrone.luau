-- Rebuilds ReplicatedStorage.Shared.Drone.FlyingWateringDrone and Workspace.Gameplay.DroneWaterSources (FlyingWateringDrone_V1).
-- Run once in the Studio command bar, in edit mode. It replaces the model and the markers if they are already there.
-- `at` is the part's place on the Root (CFrame components); the meshes and textures are the uploaded assets.
local PBR = { "rbxassetid://135561725290368", "rbxassetid://137136868493342", "rbxassetid://137306667618705", "rbxassetid://101126851735408" } -- colour, metalness, normal, roughness
local BLUR, BLUR_TRANSPARENCY = "rbxassetid://89627216418704", 0.25
local PARTS = {
	{ name = "Root", size = {2, 2, 2}, at = {0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", transparency = 1 },
	{ name = "DroneBody", size = {2.672764, 3.418, 2.672764}, at = {0, -1.449001, 0, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", mesh = "rbxassetid://135992767830639", shadow = true, pbr = true },
	{ name = "IndicatorLight_Green_01", size = {0.4159999, 0.04400001, 0.4159999}, at = {3.81842, 0.0379982, -3.81836, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.2431373, 0.8392157, 0.4078431}, material = "Neon", mesh = "rbxassetid://91200648576889" },
	{ name = "IndicatorLight_Green_02", size = {0.4159999, 0.04400001, 0.4159999}, at = {-3.818421, 0.0379982, -3.818359, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.2431373, 0.8392157, 0.4078431}, material = "Neon", mesh = "rbxassetid://133011593602324" },
	{ name = "IndicatorLight_Green_03", size = {0.4159999, 0.04400001, 0.4159999}, at = {-3.81842, 0.0379982, 3.81836, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.2431373, 0.8392157, 0.4078431}, material = "Neon", mesh = "rbxassetid://95811119036207" },
	{ name = "IndicatorLight_Green_04", size = {0.4159999, 0.04400001, 0.4159999}, at = {3.818421, 0.0379982, 3.818603, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.2431373, 0.8392157, 0.4078431}, material = "Neon", mesh = "rbxassetid://117872651864725" },
	{ name = "IndicatorLight_Green_05", size = {1.9, 0.056, 0.04800034}, at = {0, 0.08799744, -1.211914, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.2431373, 0.8392157, 0.4078431}, material = "Neon", mesh = "rbxassetid://118443035845680" },
	{ name = "LandingLeg_Left", size = {1.155803, 3.465019, 3.28}, at = {-1.462219, -1.93549, 0, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", mesh = "rbxassetid://140445486869006", shadow = true, pbr = true },
	{ name = "LandingLeg_Right", size = {1.155803, 3.465019, 3.28}, at = {1.462219, -1.93549, 0, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", mesh = "rbxassetid://121791004863549", shadow = true, pbr = true },
	{ name = "NozzleGlow_01", size = {0.336628, 0.1867638, 0.3312}, at = {-7.012817, -3.442345, 0, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.2431373, 0.8392157, 0.4078431}, material = "Neon", mesh = "rbxassetid://86885788236728" },
	{ name = "NozzleGlow_02", size = {0.337636, 0.1727328, 0.3312}, at = {-5.020752, -3.448677, 0, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.2431373, 0.8392157, 0.4078431}, material = "Neon", mesh = "rbxassetid://140611441215248" },
	{ name = "NozzleGlow_03", size = {0.3376281, 0.1581824, 0.3312}, at = {-3.028381, -3.453686, 0, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.2431373, 0.8392157, 0.4078431}, material = "Neon", mesh = "rbxassetid://88010453739476" },
	{ name = "NozzleGlow_04", size = {0.3366046, 0.1431558, 0.3312}, at = {-1.035767, -3.457352, 0, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.2431373, 0.8392157, 0.4078431}, material = "Neon", mesh = "rbxassetid://80073671177705" },
	{ name = "NozzleGlow_05", size = {0.3366046, 0.1431558, 0.3312}, at = {1.035767, -3.457352, 0, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.2431373, 0.8392157, 0.4078431}, material = "Neon", mesh = "rbxassetid://117152572532186" },
	{ name = "NozzleGlow_06", size = {0.3376281, 0.1581824, 0.3312}, at = {3.028381, -3.453686, 0, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.2431373, 0.8392157, 0.4078431}, material = "Neon", mesh = "rbxassetid://86036963447308" },
	{ name = "NozzleGlow_07", size = {0.337636, 0.1727328, 0.3312}, at = {5.020752, -3.448677, 0, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.2431373, 0.8392157, 0.4078431}, material = "Neon", mesh = "rbxassetid://121841335725935" },
	{ name = "NozzleGlow_08", size = {0.336628, 0.1867638, 0.3312}, at = {7.012817, -3.442345, 0, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.2431373, 0.8392157, 0.4078431}, material = "Neon", mesh = "rbxassetid://116831354247059" },
	{ name = "Nozzle_01", size = {0.4374957, 0.7861583, 0.41952}, at = {-6.932617, -3.227013, -0.03857361, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", mesh = "rbxassetid://107045995862645", pbr = true },
	{ name = "Nozzle_02", size = {0.4152231, 0.7878277, 0.41952}, at = {-4.956848, -3.231197, -0.03857379, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", mesh = "rbxassetid://124099448305922", pbr = true },
	{ name = "Nozzle_03", size = {0.3917015, 0.7871268, 0.41952}, at = {-2.980957, -3.234711, -0.03857396, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", mesh = "rbxassetid://120396170357171", pbr = true },
	{ name = "Nozzle_04", size = {0.3670015, 0.7840581, 0.41952}, at = {-1.005005, -3.237541, -0.03857413, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", mesh = "rbxassetid://111799711033439", pbr = true },
	{ name = "Nozzle_05", size = {0.3670015, 0.7840581, 0.41952}, at = {1.005066, -3.237541, -0.03857431, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", mesh = "rbxassetid://100256537044704", pbr = true },
	{ name = "Nozzle_06", size = {0.3917015, 0.7871268, 0.41952}, at = {2.981018, -3.234711, -0.03857448, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", mesh = "rbxassetid://114280021955478", pbr = true },
	{ name = "Nozzle_07", size = {0.4152231, 0.7878277, 0.41952}, at = {4.956909, -3.231197, -0.03857465, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", mesh = "rbxassetid://96211965777632", pbr = true },
	{ name = "Nozzle_08", size = {0.4374957, 0.7861583, 0.41952}, at = {6.9328, -3.227013, -0.03857483, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", mesh = "rbxassetid://115905560523554", pbr = true },
	{ name = "Propeller_01", size = {4.64, 0.168, 0.3224149}, at = {3.81842, 0.8959999, -3.81836, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", mesh = "rbxassetid://90120474467341", pbr = true },
	{ name = "Propeller_02", size = {4.64, 0.168, 0.3224149}, at = {-3.818421, 0.8959999, -3.818359, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", mesh = "rbxassetid://91613155195038", pbr = true },
	{ name = "Propeller_03", size = {4.64, 0.168, 0.3224149}, at = {-3.81842, 0.8959999, 3.81836, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", mesh = "rbxassetid://79286155735155", pbr = true },
	{ name = "Propeller_04", size = {4.64, 0.168, 0.3224149}, at = {3.818421, 0.8959999, 3.818603, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", mesh = "rbxassetid://133416044446142", pbr = true },
	{ name = "RotorArm_01", size = {3.448832, 0.9718521, 3.448833}, at = {2.463623, 0.3260727, -2.463623, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", mesh = "rbxassetid://90911810122845", shadow = true, pbr = true },
	{ name = "RotorArm_02", size = {3.448834, 0.9718521, 3.448833}, at = {-2.463684, 0.3260727, -2.463379, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", mesh = "rbxassetid://123567488731942", shadow = true, pbr = true },
	{ name = "RotorArm_03", size = {3.448833, 0.9718521, 3.448833}, at = {-2.463623, 0.3260727, 2.463867, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", mesh = "rbxassetid://92172721262863", shadow = true, pbr = true },
	{ name = "RotorArm_04", size = {3.448833, 0.9718521, 3.448833}, at = {2.463684, 0.3260727, 2.463623, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", mesh = "rbxassetid://80281509114286", shadow = true, pbr = true },
	{ name = "RotorBlur_01", size = {4.72, 0.05, 4.72}, at = {3.81842, 0.8959999, -3.81836, 1, 0, 0, 0, 1, 0, 0, 0, 1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", transparency = 1, blur = true },
	{ name = "RotorBlur_02", size = {4.72, 0.05, 4.72}, at = {-3.818421, 0.8959999, -3.818359, 1, 0, 0, 0, 1, 0, 0, 0, 1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", transparency = 1, blur = true },
	{ name = "RotorBlur_03", size = {4.72, 0.05, 4.72}, at = {-3.81842, 0.8959999, 3.81836, 1, 0, 0, 0, 1, 0, 0, 0, 1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", transparency = 1, blur = true },
	{ name = "RotorBlur_04", size = {4.72, 0.05, 4.72}, at = {3.818421, 0.8959999, 3.818603, 1, 0, 0, 0, 1, 0, 0, 0, 1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", transparency = 1, blur = true },
	{ name = "Sensor_Bottom", size = {0.448, 0.1359999, 0.4411939}, at = {0, -3.228001, 0, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", mesh = "rbxassetid://131285150496431", pbr = true },
	{ name = "Sensor_Front", size = {0.52, 0.34, 0.3279999}, at = {0, -0.01600266, -1.383789, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", mesh = "rbxassetid://95929103216824", pbr = true },
	{ name = "SprayBoom_Left", size = {6.92, 0.4374878, 0.3500387}, at = {-3.859985, -2.968777, 0, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", mesh = "rbxassetid://107916753809696", shadow = true, pbr = true },
	{ name = "SprayBoom_Right", size = {6.92, 0.4374878, 0.3500384}, at = {3.859985, -2.968777, 0, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", mesh = "rbxassetid://138148918662822", shadow = true, pbr = true },
	{ name = "TankWaterBase", size = {1.88496, 0.404, 1.88496}, at = {0, -2.222, 0, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.2039216, 0.6980392, 0.8392157}, material = "SmoothPlastic", mesh = "rbxassetid://130618671143625", reflectance = 0.04 },
	{ name = "TankWaterSurface", size = {0.05, 1.872, 1.872}, at = {0, -0.68, 0, 0, -1, 0, 1, 0, 0, 0, 0, 1}, color = {0.5490196, 0.8862745, 0.9490196}, material = "SmoothPlastic", shape = "Cylinder" },
	{ name = "TankWaterVolume", size = {1.34, 1.884, 1.884}, at = {0, -1.35, 0, 0, -1, 0, 1, 0, 0, 0, 0, 1}, color = {0.2039216, 0.6980392, 0.8392157}, material = "SmoothPlastic", shape = "Cylinder", reflectance = 0.04 },
	{ name = "TopFrame", size = {2.16, 1.486062, 2.32}, at = {0, 0.9650307, 0, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.6392157, 0.6352941, 0.6470588}, material = "Plastic", mesh = "rbxassetid://70718533868226", shadow = true, pbr = true },
	{ name = "WaterTank", size = {2, 1.932, 2}, at = {0, -1.506001, 0, -1, 0, 0, 0, 1, 0, 0, 0, -1}, color = {0.7450981, 0.9333333, 0.9647059}, material = "SmoothPlastic", mesh = "rbxassetid://125839067159507", transparency = 0.72, reflectance = 0.08 },
}
local ATTACHMENTS = {
	{ name = "RefillEffectOrigin", at = {0, -3.34, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1} },
	{ name = "SprayOrigin_01", at = {-7.06284, -3.61768, 0, 0.9612486, 0.2756828, 0, -0.2756828, 0.9612486, 0, 0, 0, 1} },
	{ name = "SprayOrigin_02", at = {-5.06112, -3.62632, 0, 0.9749278, 0.2225214, 0, -0.2225214, 0.9749278, 0, 0, 0, 0.9999999} },
	{ name = "SprayOrigin_03", at = {-3.059, -3.63316, 0, 0.9856693, 0.1686895, 0, -0.1686895, 0.9856693, 0, 0, 0, 1} },
	{ name = "SprayOrigin_04", at = {-1.0566, -3.63808, 0, 0.9934292, 0.1144487, 0, -0.1144487, 0.9934292, 0, 0, 0, 1} },
	{ name = "SprayOrigin_05", at = {1.0566, -3.63808, 0, 0.9934292, -0.1144487, 0, 0.1144487, 0.9934292, 0, 0, 0, 1} },
	{ name = "SprayOrigin_06", at = {3.059, -3.63316, 0, 0.9856693, -0.1686895, 0, 0.1686895, 0.9856693, 0, 0, 0, 1} },
	{ name = "SprayOrigin_07", at = {5.06112, -3.62632, 0, 0.9749278, -0.2225214, 0, 0.2225214, 0.9749278, 0, 0, 0, 0.9999999} },
	{ name = "SprayOrigin_08", at = {7.06284, -3.61768, 0, 0.9612486, -0.2756828, 0, 0.2756828, 0.9612486, 0, 0, 0, 1} },
}
local MARKERS = {
	{ name = "Oasis_NorthWest", at = {-280, 2, -130}, tag = "DroneWaterSource", attributes = {Enabled = true} },
	{ name = "Oasis_North", at = {-100, 2, -190}, tag = "DroneWaterSource", attributes = {Enabled = true} },
	{ name = "Oasis_NorthEast", at = {20, 2, -190}, tag = "DroneWaterSource", attributes = {Enabled = true} },
	{ name = "Oasis_East", at = {140, 2, -130}, tag = "DroneWaterSource", attributes = {Enabled = true} },
	{ name = "Oasis_FarEast", at = {260, 2, 10}, tag = "DroneWaterSource", attributes = {Enabled = true} },
	{ name = "Oasis_South", at = {40, 2, 220}, tag = "DroneWaterSource", attributes = {Enabled = true} },
	{ name = "Oasis_SouthWest", at = {-100, 2, 180}, tag = "DroneWaterSource", attributes = {Enabled = true} },
	{ name = "Pond", at = {97, 2, -85}, tag = "DroneWaterSource", attributes = {Enabled = true} },
	{ name = "SunscarSpring", at = {130, 12, 762}, tag = "DroneWaterSource", attributes = {Enabled = true, NeedsSpring = "SunScarBasin"} },
	{ name = "EmberSpring", at = {-858, 16, 666}, tag = "DroneWaterSource", attributes = {Enabled = true, NeedsSpring = "KingdomOfSolara"} },
	{ name = "SunTempleSpring", at = {122, 8, -1022}, tag = "DroneWaterSource", attributes = {Enabled = true, NeedsSpring = "RuinsOfSolara"} },
	{ name = "DroneHome", at = {-20, 11.7, -55}, tag = "DroneHome", attributes = {} },
}

local AssetService = game:GetService("AssetService")
local CollectionService = game:GetService("CollectionService")

local function buildModel(parent)
	local model = Instance.new("Model")
	model.Name = "FlyingWateringDrone"
	local root
	for _, spec in PARTS do
		local part
		if spec.mesh then
			part = AssetService:CreateMeshPartAsync(Content.fromUri(spec.mesh), { CollisionFidelity = Enum.CollisionFidelity.Box })
		else
			part = Instance.new("Part")
			part.Shape = Enum.PartType[spec.shape or "Block"]
		end
		part.Name = spec.name
		part.Size = Vector3.new(table.unpack(spec.size))
		part.CFrame = CFrame.new(table.unpack(spec.at))
		part.Color = Color3.new(table.unpack(spec.color))
		part.Material = Enum.Material[spec.material]
		part.Transparency = spec.transparency or 0
		part.Reflectance = spec.reflectance or 0
		part.CastShadow = spec.shadow == true
		part.CanCollide, part.CanTouch, part.CanQuery, part.Massless = false, false, false, true
		part.Anchored = spec.name == "Root"
		if spec.pbr then
			local look = Instance.new("SurfaceAppearance")
			look.ColorMap, look.MetalnessMap, look.NormalMap, look.RoughnessMap = table.unpack(PBR)
			look.Parent = part
		end
		if spec.blur then
			for _, face in { "Top", "Bottom" } do
				local decal = Instance.new("Decal")
				decal.Name = "Blur" .. face
				decal.Face = Enum.NormalId[face]
				decal.Texture = BLUR
				decal.Transparency = BLUR_TRANSPARENCY
				decal.Parent = part
			end
		end
		if spec.name == "Root" then
			root = part
		else
			local weld = Instance.new("Weld")
			weld.Name = "Mount"
			weld.Part0, weld.Part1 = root, part
			weld.C0 = CFrame.new(table.unpack(spec.at))
			weld.Parent = part
		end
		part.Parent = model
	end
	for _, spec in ATTACHMENTS do
		local attachment = Instance.new("Attachment")
		attachment.Name = spec.name
		attachment.CFrame = CFrame.new(table.unpack(spec.at))
		attachment.Parent = root
	end
	model.PrimaryPart = root
	model:SetAttribute("StudsPerMetre", 4)
	model:SetAttribute("Forward", "-Z")
	model:SetAttribute("SourceAsset", "rbxassetid://102316874540107")
	model.Parent = parent
	return model
end

local function buildMarkers(parent)
	local folder = Instance.new("Folder")
	folder.Name = "DroneWaterSources"
	for _, spec in MARKERS do
		local part = Instance.new("Part")
		part.Name = spec.name
		part.Size = Vector3.new(4, 1, 4)
		part.Position = Vector3.new(table.unpack(spec.at))
		part.Transparency = 1
		part.Anchored = true
		part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
		for key, value in spec.attributes do
			part:SetAttribute(key, value)
		end
		CollectionService:AddTag(part, spec.tag)
		part.Parent = folder
	end
	folder.Parent = parent
	return folder
end

local function replace(parent, name, build)
	local old = parent:FindFirstChild(name)
	build(parent)
	if old then
		old:Destroy()
	end
end

local shared = game:GetService("ReplicatedStorage").Shared
local home = shared:FindFirstChild("Drone")
if not home then
	home = Instance.new("Folder")
	home.Name = "Drone"
	home.Parent = shared
end
replace(home, "FlyingWateringDrone", buildModel)
replace(workspace.Gameplay, "DroneWaterSources", buildMarkers)
print("FlyingWateringDrone_V1 rebuilt")
