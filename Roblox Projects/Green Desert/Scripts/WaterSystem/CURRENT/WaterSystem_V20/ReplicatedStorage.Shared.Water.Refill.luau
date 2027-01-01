-- Refill: where a player can refill their water tools. Used by the server (Water.Sources, which decides) and the
-- client (Features.RefillPrompt, which shows the prompt), so both agree.
-- (2026-11-30, owner rounds: "only in or near water", "not on the spawn island through the ground", "not through world
-- objects") Only water the player can actually reach counts:
--   * terrain water whose surface is open (each terrain column is read from the top; a column counts only when its
--     first non-empty voxel is water, so the lake under the island never does),
--   * within REACH studs (flat) of the feet and no more than BELOW under them,
--   * and in plain sight: a ray from the player's waist to the water's surface must not hit anything solid on the way
--     (a bridge deck, a floor, a wall, the ground), so standing on the stone bridge over the oasis does not count.
-- Tagged WaterSource parts no longer give reach of their own (the oasis and the spring ponds are terrain water); a
-- source only names the prompt ("Oasis", "Spring Pond") when it is the nearest one within NAME_RANGE.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Water.Config)

local Refill = {}
Refill.REACH = 10
Refill.BELOW = 6
Refill.ABOVE = 4
local NAME_RANGE = 60

local function usable(source)
	return not source:GetAttribute("Hidden") or source:GetAttribute("Discovered") == true
end

local function nameAt(position)
	local best, bestD = "Water", NAME_RANGE
	for _, source in CollectionService:GetTagged(Config.Tags.Source) do
		if usable(source) then
			local name = source:GetAttribute("SourceName")
			if type(name) == "string" then
				for _, a in source:GetDescendants() do
					if a:IsA("Attachment") and a.Name == "RefillPoint" then
						local d = (a.WorldPosition - position).Magnitude
						if d < bestD then
							best, bestD = name, d
						end
					end
				end
			end
		end
	end
	return best
end

-- Returns whether `position` (the feet) is at reachable water, and a name for the prompt. `slack` widens the
-- distances (the server gives a little, for lag). `ignore`: the player's character (and anything else the sight
-- line should pass through).
function Refill.near(position, slack, ignore)
	slack = slack or 0
	-- (2026-12-06, owner: "hidden spring / hidden basin when found can be used as a refill area") a found hidden
	-- spring refills anyone within its RefillDistance (14 by default), whether or not its basin holds terrain water
	-- (2026-12-27) so does a well a player built (Well = true); the third value is the source, for its own refill time
	for _, source in CollectionService:GetTagged(Config.Tags.Source) do
		if source:GetAttribute("Well") == true or (source:GetAttribute("Hidden") == true and source:GetAttribute("Discovered") == true) then
			local at = source:GetPivot().Position
			local distance = tonumber(source:GetAttribute("RefillDistance")) or 14
			local flat = Vector3.new(at.X - position.X, 0, at.Z - position.Z).Magnitude
			if flat <= distance + slack and math.abs(at.Y - position.Y) <= 12 + slack then
				local name = source:GetAttribute("SourceName")
				return true, if type(name) == "string" then name else "Spring", source
			end
		end
	end
	local reach = Refill.REACH + slack
	local region = Region3.new(
		position - Vector3.new(reach, Refill.BELOW + slack, reach),
		position + Vector3.new(reach, Refill.ABOVE + slack, reach)
	):ExpandToGrid(4)
	local materials, occupancy = workspace.Terrain:ReadVoxels(region, 4)
	local size = materials.Size
	local corner = region.CFrame.Position - region.Size / 2
	local sight = RaycastParams.new()
	sight.FilterType = Enum.RaycastFilterType.Exclude
	sight.FilterDescendantsInstances = ignore or {}
	sight.IgnoreWater = true
	sight.RespectCanCollide = true
	local eye = position + Vector3.new(0, 2, 0)
	-- the nearest columns first, so the common case (standing at the shore) finds water at once
	local candidates = {}
	for x = 1, size.X do
		for z = 1, size.Z do
			for y = size.Y, 1, -1 do
				local m, occ = materials[x][y][z], occupancy[x][y][z]
				if m ~= Enum.Material.Air and occ > 0.15 then
					if m == Enum.Material.Water then
						local bottom = corner + Vector3.new(x - 1, y - 1, z - 1) * 4
						local surface = Vector3.new(bottom.X + 2, bottom.Y + 4 * math.clamp(occ, 0.25, 1), bottom.Z + 2)
						local flat = Vector3.new(surface.X - position.X, 0, surface.Z - position.Z).Magnitude
						if flat <= reach + 2 then
							table.insert(candidates, { surface, flat })
						end
					end
					break
				end
			end
		end
	end
	table.sort(candidates, function(a, b)
		return a[2] < b[2]
	end)
	for index, c in candidates do
		if index > 12 then
			break
		end
		local surface = c[1] + Vector3.new(0, 0.2, 0)
		local hit = workspace:Raycast(eye, surface - eye, sight)
		if not hit or (hit.Position - surface).Magnitude < 1.5 then
			return true, nameAt(position)
		end
	end
	return false, nil
end

return Refill
