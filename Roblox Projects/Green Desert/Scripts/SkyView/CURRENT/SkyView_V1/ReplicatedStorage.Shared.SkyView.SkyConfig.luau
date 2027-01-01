-- SkyConfig (2026-12-31, owner: "open up their mini map but then click M again to expand that view, they can move while in
-- that view, when they click M again it goes back to normal"): every number of the sky view (Features.SkyView).
--   M once: the camera lifts high over the player (Area) and the mini map opens. M again: it pulls back until the whole
--   desert is in the picture (World). M a third time: it dives back. The player walks, waters and uses everything all along.
local Config = {}
local function id(n)
	return "rbxassetid://" .. n
end

-- far: studs from the player. pitch: degrees down. view: field of view. zoom: how near and far the wheel may take it (times far)
Config.Area = { far = 330, pitch = 51, view = 60, zoom = { 0.32, 1.9 } }
-- (the whole desert: how far back follows from the screen's shape, so all four corners are always in the picture)
Config.World = { pitch = 57, view = 52, zoom = { 0.3, 1.06 }, edge = { side = 0.95, top = 0.6, bottom = 0.88 } }
Config.Pitch = { 32, 84 } -- how flat and how steep the player may tilt it
Config.Seconds = { rise = 1.5, world = 2.3, dive = 1.35, dive2 = 1.9 } -- lifting, pulling back, back from each of the two
Config.Turn = { mouse = 0.32, touch = 0.35, stick = 130 } -- degrees a pixel; degrees a second
Config.Wheel = 0.87 -- each click of the wheel

-- what the server streams to a player in the sky (ServerScriptService.SkyView): a grid of places over the whole map, so all of it
-- is there. 720 studs apart, with the 512 studs the game streams round each.
Config.Grid = { x = { -734, -14, 706 }, z = { -826, -106, 614 }, y = 30 }
Config.Linger = 25 -- seconds the far ground stays after coming down, for the next look

Config.Clouds = { id("128258571129959"), id("140111056993065"), id("139736552439618") }
Config.Sounds = {
	Rise = { id = id("92103129776068"), volume = 0.55 },
	World = { id = id("103921972780953"), volume = 0.6 },
	Dive = { id = id("119900558963451"), volume = 0.55 },
	Wind = { id = id("71695317686729"), volume = 0.16 },
}
-- each player's colour, by the order they joined in; you are always gold
Config.You = Color3.fromRGB(255, 208, 64)
Config.Friends = { Color3.fromRGB(80, 200, 255), Color3.fromRGB(255, 120, 170), Color3.fromRGB(150, 235, 110), Color3.fromRGB(200, 140, 255) }

return Config
