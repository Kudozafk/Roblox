-- Makes Lighting.DesertSky (WorldAtmosphere_V5). Run once in the Studio command bar, in edit mode.
-- Without a Sky in Lighting the Atmosphere does not draw in this game, so the storm, heat and night haze need it.
local Lighting = game:GetService("Lighting")
local sky = Lighting:FindFirstChild("DesertSky") or Instance.new("Sky")
sky.Name = "DesertSky"
sky.MoonTextureId = "rbxassetid://72422186711333"
sky.MoonAngularSize = 34
sky.SunAngularSize = 14
sky.StarCount = 5000
sky.CelestialBodiesShown = true
sky.Parent = Lighting
