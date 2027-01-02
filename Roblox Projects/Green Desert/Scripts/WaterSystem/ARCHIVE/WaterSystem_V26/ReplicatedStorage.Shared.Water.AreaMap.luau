-- AreaMap: which zone a spot of the map belongs to (Config.Areas). Used by the server and by the screen.
-- (2026-11-30) Zones are outlines (polygons) now: the Ever Oasis is checked first, then the three restoration zones.
-- A spot outside every outline (only off the map's edges) belongs to the nearest zone.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Water.Config)

local AreaMap = {}

local function inside(polygon, x, z)
	local hit = false
	local j = #polygon
	for i = 1, #polygon do
		local a, b = polygon[i], polygon[j]
		if (a.Y > z) ~= (b.Y > z) and x < (b.X - a.X) * (z - a.Y) / (b.Y - a.Y) + a.X then
			hit = not hit
		end
		j = i
	end
	return hit
end
AreaMap.inside = inside

local ordered = { Config.Areas.Oasis }
for _, area in Config.Areas.List do
	table.insert(ordered, area)
end

function AreaMap.at(x, z)
	for _, area in ordered do
		if inside(area.polygon, x, z) then
			return area
		end
	end
	local best, bestD = Config.Areas.Fallback, math.huge
	for _, area in ordered do
		local dx, dz = x - area.center.X, z - area.center.Y
		local d = dx * dx + dz * dz
		if d < bestD then
			best, bestD = area, d
		end
	end
	return best
end

-- Every zone: the Ever Oasis first, then the restoration zones.
function AreaMap.all()
	return table.clone(ordered)
end

return AreaMap
