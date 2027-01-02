-- SecretGround (2026-12-27, owner: "make sure the springs we said are hidden stay hidden until found"): a secret spring
-- (Workspace.Map.Secrets: a Hidden WaterSource part whose Model has a "Dressing") cannot be seen at all until a player
-- finds it. Its rim, boulders, reeds and palms are put away and its basin is filled up with sand that follows the dunes
-- round it. When it is found (Springs) the basin and the dressing come back as they were made.
-- The five area springs need none of this: their parts are invisible until found (RevealTransparency).
local ServerStorage = game:GetService("ServerStorage")

local Restore = require(script.Parent.Restore)

local terrain = workspace.Terrain
local CELL = 4
local INNER, OUTER = 24, 34 -- studs from the spring: all new ground within INNER, the old ground again beyond OUTER
local RING = 24 -- how many points of the ground round the basin the new surface is worked out from

local SecretGround = {}
local away = {} -- [spring] = { dressing, home, region, corner }
local store

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.FilterDescendantsInstances = { terrain }
rayParams.IgnoreWater = true

local function height(x, z, from)
	local hit = workspace:Raycast(Vector3.new(x, from + 80, z), Vector3.new(0, -200, 0), rayParams)
	return if hit then hit.Position.Y else from
end

local function bury(spring, entry)
	local at = spring.Position
	local reach = OUTER + CELL
	local low = Vector3.new(math.floor((at.X - reach) / CELL), math.floor((at.Y - 24) / CELL), math.floor((at.Z - reach) / CELL))
	local high = Vector3.new(math.ceil((at.X + reach) / CELL), math.ceil((at.Y + 32) / CELL), math.ceil((at.Z + reach) / CELL))
	entry.corner = Vector3int16.new(low.X, low.Y, low.Z)
	entry.region = terrain:CopyRegion(Region3int16.new(entry.corner, Vector3int16.new(high.X - 1, high.Y - 1, high.Z - 1)))
	local ring = {}
	for step = 1, RING do
		local angle = step / RING * math.pi * 2
		local x, z = at.X + math.cos(angle) * OUTER, at.Z + math.sin(angle) * OUTER
		ring[step] = { x = x, z = z, y = height(x, z, at.Y) }
	end
	local box = Region3.new(low * CELL, high * CELL)
	local materials, occupancy = terrain:ReadVoxels(box, CELL)
	local size = materials.Size
	for ix = 1, size.X do
		local x = (low.X + ix - 0.5) * CELL
		for iz = 1, size.Z do
			local z = (low.Z + iz - 0.5) * CELL
			local far = math.sqrt((x - at.X) ^ 2 + (z - at.Z) ^ 2)
			if far < OUTER then
				local sum, weights = 0, 0
				for _, point in ring do
					local weight = 1 / ((x - point.x) ^ 2 + (z - point.z) ^ 2 + 1)
					sum += point.y * weight
					weights += weight
				end
				local blend = math.clamp((OUTER - far) / (OUTER - INNER), 0, 1)
				blend = blend * blend * (3 - 2 * blend)
				local old = height(x, z, at.Y)
				local top = old + (sum / weights - old) * blend
				for iy = 1, size.Y do
					local fill = math.clamp((top - (low.Y + iy - 1) * CELL) / CELL, 0, 1)
					materials[ix][iy][iz] = if fill > 0 then Enum.Material.Sand else Enum.Material.Air
					occupancy[ix][iy][iz] = fill
				end
			end
		end
	end
	terrain:WriteVoxels(box, CELL, materials, occupancy)
end

-- Puts a secret spring away. Its parts go at once; its ground once the restoration has counted the land, so the basin
-- never counts as desert to restore.
function SecretGround.hide(spring)
	local model = spring:IsA("BasePart") and spring.Parent
	local dressing = model and model:FindFirstChild("Dressing")
	if not dressing or spring:GetAttribute("Discovered") == true then
		return
	end
	if not store then
		store = Instance.new("Folder")
		store.Name = "HiddenSprings"
		store.Parent = ServerStorage
	end
	local entry = { dressing = dressing, home = model }
	away[spring] = entry
	dressing.Parent = store
	Restore.awaitLand()
	if away[spring] == entry then
		bury(spring, entry)
	end
end

-- Brings a found spring back.
function SecretGround.show(spring)
	local entry = away[spring]
	if not entry then
		return
	end
	away[spring] = nil
	if entry.region then
		terrain:PasteRegion(entry.region, entry.corner, true)
		entry.region:Destroy()
		Restore.repaint(spring.Position.X, spring.Position.Z, OUTER + CELL)
	end
	entry.dressing.Parent = entry.home
end

return SecretGround
