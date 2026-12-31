-- GroundSense (2026-12-29): what is under a character's feet, as one of nine grounds: sand, shore (wet sand), grass, dirt,
-- rock, stone (cut blocks), wood, cloth, water. It looks down past invisible floors (the spawn pad, the lobby's colliders)
-- to what the player really sees, knows rugs that have no collision, and wading.
--   GroundSense.under(character, root, humanoid) -> ground, or nil in the air
--   GroundSense.stepped: Signal(character, side 1 left / 2 right, ground), fired by Features.Footsteps for every step
-- A part can name its own ground with the attribute "Ground" (one of the names above); it wins over its material.
local M = Enum.Material
local GroundSense = {}

GroundSense.Grounds = { sand = true, shore = true, grass = true, dirt = true, rock = true, stone = true, wood = true, cloth = true, water = true }

-- the ground itself (terrain)
local TERRAIN = {
	[M.Sand] = "sand", [M.Salt] = "shore", [M.Snow] = "sand", [M.Glacier] = "rock", [M.Ice] = "stone",
	[M.Grass] = "grass", [M.LeafyGrass] = "grass", [M.Ground] = "dirt", [M.Mud] = "shore",
	[M.Rock] = "rock", [M.Slate] = "rock", [M.Sandstone] = "rock", [M.Limestone] = "rock", [M.Basalt] = "rock", [M.CrackedLava] = "rock",
	[M.WoodPlanks] = "wood", [M.Water] = "water",
}
-- things built on it (parts)
local PART = {
	[M.Sand] = "sand", [M.Salt] = "shore", [M.Snow] = "sand", [M.Grass] = "grass", [M.LeafyGrass] = "grass", [M.Ground] = "dirt", [M.Mud] = "dirt",
	[M.Rock] = "rock", [M.Slate] = "rock", [M.Sandstone] = "rock", [M.Basalt] = "rock", [M.Pebble] = "rock", [M.Granite] = "rock", [M.CrackedLava] = "rock",
	[M.Wood] = "wood", [M.WoodPlanks] = "wood", [M.RoofShingles] = "wood", [M.Cardboard] = "wood",
	[M.Fabric] = "cloth", [M.Carpet] = "cloth", [M.Leather] = "cloth", [M.Rubber] = "cloth", [M.Water] = "water",
} -- anything else (limestone blocks, tiles, plaster, metal, plastic) is stone
local VARIANT = { GD_AncientShade = "stone" } -- sandstone blocks of the canyon steps
-- painted models have the material Plastic: their names say what they are
local NAMED = {
	{ "Crate", "wood" }, { "Bunk", "wood" }, { "Shelf", "wood" }, { "Counter", "wood" }, { "Rack", "wood" }, { "Goods", "wood" }, { "Pack", "cloth" },
	{ "DeadTree", "wood" }, { "Trunk", "wood" }, { "Frond", "grass" }, { "Bush", "grass" }, { "Shrub", "grass" }, { "Crown", "grass" }, { "Reeds", "grass" },
}
local byName = setmetatable({}, { __mode = "k" }) -- [part] = its ground, looked up once
local function plastic(part)
	local ground = byName[part]
	if not ground then
		ground = "stone"
		local path = part:GetFullName()
		for _, pair in NAMED do
			if path:find(pair[1], 1, true) then
				ground = pair[2]
				break
			end
		end
		byName[part] = ground
	end
	return ground
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.IgnoreWater = false

-- rugs lie on the ground with no collision and no raycasts: flat fabric parts, asked for by place
local rugs = {}
local function isRug(part)
	return part:IsA("BasePart") and (part.Material == M.Fabric or part.Material == M.Carpet) and part.Size.Y < 0.6 and part.Size.X * part.Size.Z > 12 and part.Transparency < 0.9
end
local function watch(root)
	for _, thing in root:GetDescendants() do
		if isRug(thing) then
			rugs[thing] = true
		end
	end
	root.DescendantAdded:Connect(function(thing)
		if isRug(thing) then
			rugs[thing] = true
		end
	end)
	root.DescendantRemoving:Connect(function(thing)
		rugs[thing] = nil
	end)
end
task.spawn(function()
	local map = workspace:WaitForChild("Map", 30)
	if map then
		watch(map)
	end
end)
local function onRug(at)
	for rug in rugs do
		local p = rug.CFrame:PointToObjectSpace(at)
		if math.abs(p.X) < rug.Size.X / 2 and math.abs(p.Z) < rug.Size.Z / 2 and p.Y > -1.2 and p.Y < 1.2 then
			return true
		end
	end
	return false
end

local function named(part)
	local ground = part:GetAttribute("Ground")
	return if type(ground) == "string" and GroundSense.Grounds[ground] then ground else nil
end

function GroundSense.under(character, root, humanoid)
	if humanoid.FloorMaterial == M.Air then
		return nil
	end
	local reach = humanoid.HipHeight + root.Size.Y / 2 + 2.5
	local ignore = { character }
	local from = root.Position
	for _ = 1, 8 do
		params.FilterDescendantsInstances = ignore
		local hit = workspace:Raycast(from, Vector3.new(0, -reach, 0), params)
		if not hit then
			break
		end
		local thing = hit.Instance
		if thing:IsA("Terrain") then
			if hit.Material == M.Water then
				return "water"
			end
			if onRug(hit.Position) then
				return "cloth"
			end
			return TERRAIN[hit.Material] or "rock"
		end
		local own = named(thing)
		if own then
			return own
		elseif thing.CanCollide and thing.Transparency < 0.95 then
			if onRug(hit.Position) then
				return "cloth"
			end
			return VARIANT[thing.MaterialVariant] or PART[thing.Material] or (if thing.Material == M.Plastic then plastic(thing) else "stone")
		end
		table.insert(ignore, thing) -- grass, leaves, invisible floors: look further down
	end
	-- nothing seen below an invisible floor: what the humanoid feels
	return PART[humanoid.FloorMaterial] or "stone"
end

-- ---------- every step, for whoever wants it ----------
local listeners = {}
GroundSense.stepped = {
	Connect = function(_, listener)
		listeners[listener] = true
		return { Disconnect = function()
			listeners[listener] = nil
		end }
	end,
}
function GroundSense.step(character, side, ground)
	for listener in listeners do
		task.spawn(listener, character, side, ground)
	end
end

return GroundSense
