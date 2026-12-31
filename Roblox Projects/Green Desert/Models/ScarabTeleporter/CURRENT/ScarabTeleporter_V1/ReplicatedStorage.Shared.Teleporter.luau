-- Teleporter (2026-12-30, owner's "Handheld Teleporter" sheet): settings of the Scarab Teleporter, the Teleport Pass's item
-- (Shared.Monetization.Passes.Teleport). The five arrival spots are unseen parts in workspace.Map.TeleportPoints, one for
-- each id below; a part's front is the way the player faces on arrival. Move a part to move its spot.
-- Server: ServerScriptService.Teleporter. Screens: Features.TeleporterClient.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Areas = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Water"):WaitForChild("Config")).Areas
local HudIcons = require(ReplicatedStorage.Shared:WaitForChild("UI"):WaitForChild("HudIcons"))

local T = {}
T.ToolName = "ScarabTeleporter" -- its picture: Shared.ItemIcons
T.Display = "Scarab Teleporter"
T.Cooldown = 8 -- seconds between two jumps
T.Swing = 1.05 -- the swing; the leap comes at its end
T.Leap = 0.3 -- from the beam's start until the player is gone
T.Sounds = { Swing = "rbxassetid://118494795851227", Leap = "rbxassetid://131628635498586" }
T.Green, T.Pale, T.Gold = Color3.fromRGB(60, 255, 130), Color3.fromRGB(214, 255, 226), Color3.fromRGB(255, 206, 88)

-- the names are the game's own (Water.Config.Areas)
local names, icons = { [Areas.Oasis.id] = Areas.Oasis.name }, { EverOasis = "Spring", KingdomOfSolara = "Crown", RuinsOfSolara = "Ruins", SunScarBasin = "Sun", Colosseum = "Colosseum" }
for _, area in Areas.List do
	names[area.id] = area.name
end
names.Colosseum = "The Colosseum"
T.Places = {}
for _, id in { "EverOasis", "KingdomOfSolara", "RuinsOfSolara", "SunScarBasin", "Colosseum" } do
	table.insert(T.Places, { id = id, name = names[id] or id, icon = "rbxassetid://" .. HudIcons[icons[id]] })
end
function T.place(id)
	for _, place in T.Places do
		if place.id == id then
			return place
		end
	end
	return nil
end

return T
