-- ExoBombs (2027-01-01): where a water bomb flies. The server and every screen work it out from the same start, so the splash everyone sees
-- and the ground that turns green are in the same place at the same time.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local B = require(ReplicatedStorage.Shared.Exo.ExoConfig).Bomb

local Bombs = {}
local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Exclude
rays.IgnoreWater = false
rays.RespectCanCollide = true

function Bombs.at(origin, velocity, t)
	return origin + velocity * t - Vector3.new(0, 0.5 * B.Gravity * t * t, 0)
end

-- returns the seconds it flies, where it bursts, and which way the surface there faces (no place: it bursts in the air at the end)
function Bombs.path(origin, velocity, character)
	rays.FilterDescendantsInstances = { character, workspace:FindFirstChild("ExoFx") }
	local STEP = 0.05
	local from, t = origin, 0
	while t < B.Life do
		local to = Bombs.at(origin, velocity, t + STEP)
		local hit = workspace:Raycast(from, to - from, rays)
		if hit then
			local whole = (to - from).Magnitude
			return t + STEP * (if whole > 0 then hit.Distance / whole else 0), hit.Position, hit.Normal, hit.Material
		end
		from, t = to, t + STEP
	end
	return B.Life, from, Vector3.yAxis, nil
end

return Bombs
