-- GraphicsConfig (2027-01-01, owner: "a centralized graphics configuration system"): which visual feature runs at which quality.
-- Performance is the game as it looked before this existed: every feature here is off and everything is put back exactly.
-- To add a visual later: give it a line in Features (a value for each tier) and read it with Graphics.get("Name").
-- Every number is TBD: tune here.
local rgb = Color3.fromRGB

local GraphicsConfig = {}

GraphicsConfig.Tiers = { "Performance", "Balanced", "Ultra" } -- from light to heavy
GraphicsConfig.Choices = { "Auto", "Performance", "Balanced", "Ultra" } -- what Settings offers (player attribute Graphics)
GraphicsConfig.Default = "Auto"

-- { Performance, Balanced, Ultra }
GraphicsConfig.Features = {
	Materials = { false, "Small", "Full" }, -- ground and rock textures: false = the original ones, Small = 1024 px, Full = 2048 px
	Light = { 0, 1, 1 }, -- share of the enhanced light (Light below): sun from the side, cool shadows, haze, colour
	RockTints = { false, true, true }, -- every loose rock its own shade
	Stones = { 0, 90, 180 }, -- how far (studs) loose stones and pebbles lie about on dry ground
	StoneDensity = { 0, 0.55, 1 },
	StoneShadows = { false, false, true },
	Drift = { 0, 0.45, 1 }, -- sand that the wind carries low over the ground
	Dust = { 0, 0.4, 1 }, -- motes of dust in the sun, on top of the original ones
	Rays = { 1, 1.15, 1.5 }, -- strength of the sun's rays against the original
	LampShadows = { 0, 0, 3 }, -- how many of the nearest lamps throw shadows at night
}

-- The terrain's materials (Terrain slots; the land itself and what it counts as never change) and the rocks' (tag GfxRock,
-- attribute GfxLook). Small = the name, Full = the name .. "_HD", all in MaterialService.GDX_EnhancedMaterials.
-- Grass and LeafyGrass are not in this list on purpose: the grass stays as it is.
GraphicsConfig.Terrain = {
	Sand = { variant = "GDX_Sand", tint = rgb(240, 231, 218) },
	Sandstone = { variant = "GDX_Sandstone", tint = rgb(238, 226, 214) },
	Rock = { variant = "GDX_Rock", tint = rgb(255, 246, 236) },
	Slate = { variant = "GDX_Clay", tint = rgb(255, 250, 244) },
	Ground = { variant = "GDX_Earth", tint = rgb(240, 231, 220) },
	Limestone = { variant = "GDX_Limestone", tint = rgb(255, 240, 216) },
	Salt = { variant = "GDX_Salt", tint = rgb(255, 250, 242) },
}
GraphicsConfig.Rocks = { Sandstone = "GDX_Sandstone", Rock = "GDX_Rock", PaleStone = "GDX_PaleStone" }
GraphicsConfig.RockShades = { rgb(255, 250, 244), rgb(255, 236, 218), rgb(244, 216, 198), rgb(255, 244, 224), rgb(232, 206, 192), rgb(250, 228, 206) }
GraphicsConfig.WetShade = rgb(206, 184, 176) -- the rocks at a waterfall

-- The enhanced light through the day: the same keys and hours as WorldConfig.Light (the original), which WorldClient blends into
-- this by Features.Light. Storms and heatwaves go on top of it unchanged. More here than there: diffuse
-- (EnvironmentDiffuseScale: how much the sky lights the shade), contrast, soft (ShadowSoftness).
-- The sun stands lower (latitude), so its light comes from the side and every ripple, ledge and crack shows.
GraphicsConfig.Latitude = 40 -- the original is 20
local NIGHT = { bright = 1.5, ambient = rgb(48, 57, 98), outdoor = rgb(66, 80, 132), shift = rgb(132, 158, 232), exposure = 0.07,
	density = 0.3, haze = 1.1, glare = 0, color = rgb(34, 48, 96), decay = rgb(18, 24, 56), tint = rgb(212, 223, 255), saturation = -0.02, diffuse = 0.4, contrast = 0, soft = 0.3 }
GraphicsConfig.Light = {
	{ t = 0, look = NIGHT },
	{ t = 5, look = NIGHT },
	{ t = 6, look = { bright = 2.3, ambient = rgb(104, 88, 108), outdoor = rgb(146, 124, 150), shift = rgb(255, 178, 120), exposure = 0.12,
		density = 0.27, haze = 1.6, glare = 0.55, color = rgb(250, 194, 164), decay = rgb(255, 142, 94), tint = rgb(255, 232, 216), saturation = 0.04, diffuse = 0.45, contrast = 0.06, soft = 0.35 } },
	{ t = 7.5, look = { bright = 3, ambient = rgb(88, 80, 88), outdoor = rgb(144, 134, 142), shift = rgb(255, 222, 178), exposure = 0,
		density = 0.25, haze = 1.4, glare = 0.35, color = rgb(222, 212, 210), decay = rgb(240, 190, 140), tint = rgb(255, 251, 244), saturation = 0, diffuse = 0.42, contrast = 0.08, soft = 0.26 } },
	{ t = 13, look = { bright = 3.05, ambient = rgb(86, 79, 86), outdoor = rgb(144, 133, 138), shift = rgb(255, 234, 202), exposure = -0.03,
		density = 0.23, haze = 1.15, glare = 0.3, color = rgb(218, 212, 210), decay = rgb(232, 190, 144), tint = rgb(255, 252, 246), saturation = -0.03, diffuse = 0.42, contrast = 0.09, soft = 0.2 } },
	{ t = 16, look = { bright = 3.15, ambient = rgb(90, 80, 90), outdoor = rgb(148, 134, 142), shift = rgb(255, 216, 168), exposure = 0,
		density = 0.25, haze = 1.5, glare = 0.45, color = rgb(226, 208, 200), decay = rgb(246, 186, 130), tint = rgb(255, 249, 240), saturation = 0, diffuse = 0.42, contrast = 0.09, soft = 0.26 } },
	{ t = 17.6, look = { bright = 2.7, ambient = rgb(96, 78, 106), outdoor = rgb(138, 112, 146), shift = rgb(255, 156, 92), exposure = 0.12,
		density = 0.27, haze = 1.6, glare = 0.8, color = rgb(250, 176, 134), decay = rgb(255, 112, 66), tint = rgb(255, 224, 202), saturation = 0.08, diffuse = 0.45, contrast = 0.08, soft = 0.35 } },
	{ t = 18.3, look = { bright = 1.7, ambient = rgb(98, 88, 134), outdoor = rgb(130, 118, 178), shift = rgb(186, 140, 206), exposure = 0.25,
		density = 0.3, haze = 1.6, glare = 0.1, color = rgb(154, 124, 184), decay = rgb(146, 94, 154), tint = rgb(228, 216, 250), saturation = 0, diffuse = 0.45, contrast = 0.06, soft = 0.35 } },
	{ t = 19, look = NIGHT },
	{ t = 24, look = NIGHT },
}

-- Loose stones and pebbles (ReplicatedStorage.Assets.Models.DesertDebris): only on this screen, nothing touches or hits them,
-- and where the land turns green they sink away. cell: studs; near: more of them close to rocks; each: tries in a cell.
GraphicsConfig.Debris = { cell = 26, each = 8, near = 9, most = 620, size = { 0.35, 1.6 } }
GraphicsConfig.Wind = { rate = 16, motes = 14, color = rgb(246, 214, 164) } -- full strength, per second

-- Auto: what a device starts with, and when the game steps down by itself. Times in milliseconds a frame.
GraphicsConfig.Auto = {
	phone = "Performance", console = "Balanced", computer = "Balanced",
	watch = 12, -- seconds measured before anything is judged
	slow = 30, -- slower than this on average: one tier down (about 33 frames a second)
	easy = 19, -- faster than this ...
	gpu = { Balanced = 9, Ultra = 5.5 }, -- ... and the graphics chip needs less than this: the tier is recommended
}

return GraphicsConfig
