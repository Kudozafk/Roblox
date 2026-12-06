-- MapGround (2026-12-06, streaming): with StreamingEnabled a screen only has the ground near its player, so the World
-- Map (GameUI) can't read far ground itself. The server reads it once at start, HI x HI tiles over Restore zone 1 (the
-- same grid and the same reading GameUI used), and puts it on workspace as the string attribute MapGround: one
-- character per tile, i * HI + j + 1, code = char - 48. code 65 = no ground hit; otherwise code // 5 is the index in
-- MATERIALS (12 = any other material) and code % 5 the height step (0-4). Restored green is drawn by GameUI on top.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
if require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this

local Config = require(ReplicatedStorage.Shared.Water.Config)

local HI = 120 -- must match GameUI's HI
local MATERIALS = { "Water", "Grass", "LeafyGrass", "Sand", "Sandstone", "Rock", "Slate", "Basalt", "Ground", "Mud", "Salt", "Limestone" }
local index = {}
for i, name in MATERIALS do
	index[name] = i - 1
end

local zone = Config.Restore.Zones[1]
local X0, X1, Z0, Z1 = zone.min.X, zone.max.X, zone.min.Y, zone.max.Y
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { workspace.Terrain }
params.IgnoreWater = false

local codes = table.create(HI * HI)
for i = 0, HI - 1 do
	for j = 0, HI - 1 do
		local x = X0 + (j + 0.5) / HI * (X1 - X0)
		local z = Z1 - (i + 0.5) / HI * (Z1 - Z0)
		local hit = workspace:Raycast(Vector3.new(x, 400, z), Vector3.new(0, -520, 0), params)
		local code = 65
		if hit then
			code = (index[hit.Material.Name] or 12) * 5 + math.floor(math.clamp(hit.Position.Y / 140, 0, 1) * 4 + 0.5)
		end
		codes[i * HI + j + 1] = string.char(48 + code)
	end
	if i % 10 == 9 then
		task.wait()
	end
end
workspace:SetAttribute("MapGround", table.concat(codes))
