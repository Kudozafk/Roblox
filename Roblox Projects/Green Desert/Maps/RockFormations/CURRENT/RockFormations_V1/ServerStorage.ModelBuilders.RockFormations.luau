-- RockFormations (2026-12-05, owner: "edit the shapes of the map to the reference photos"): places the Blender rock
-- formations (ServerStorage.RockKit: layered Outcrops, a Mesa, mushroom Hoodoos, Boulder piles, a WaveRock; made by
-- Green Desert/Terrain/scripts/rock_formations.py) on flat open sand. Kept clear: spawn, bridge landing, colosseum,
-- dried canyon, every part under Map and Gameplay. Same seed, same result.
-- Use: R = require(clone); R.build() (removes Map.Formations and rebuilds it); R.clear().
local R = {}
local SEED = 20261205
local COUNT = 22
local SPACING = 120
local CLEAR = {
	{ Vector2.new(18, 23), 120 }, -- spawn / hub
	{ Vector2.new(294, 217), 60 }, -- bridge landing / camel
	{ Vector2.new(-700, -790), 300 }, -- colosseum
	{ Vector2.new(740, 650), 360 }, -- dried canyon
}
-- weighted mix, so piles and outcrops are common and the mesa is rare
local MIX = { "GD_Outcrop1", "GD_Outcrop2", "GD_Outcrop1", "GD_Outcrop2", "GD_Boulders1", "GD_Boulders2", "GD_Boulders1",
	"GD_Boulders2", "GD_Hoodoo1", "GD_Hoodoo2", "GD_WaveRock1", "GD_WaveRock1", "GD_Mesa1" }

local function spots()
	local T = workspace.Terrain
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Include
	p.FilterDescendantsInstances = { T }
	local occ = {}
	local function mark(pos, r)
		for dx = -r, r do
			for dz = -r, r do
				occ[(math.floor(pos.X / 24) + dx) .. "," .. (math.floor(pos.Z / 24) + dz)] = true
			end
		end
	end
	for _, d in workspace.Map:GetDescendants() do
		if d:IsA("BasePart") and not d:IsDescendantOf(workspace.Map:FindFirstChild("Formations") or game) then
			mark(d.Position, d.Size.Magnitude > 60 and 2 or 1)
		end
	end
	local gp = workspace:FindFirstChild("Gameplay")
	if gp then
		for _, d in gp:GetDescendants() do
			if d:IsA("BasePart") then mark(d.Position, 2) end
		end
	end
	local list = {}
	for x = -1040, 1020, 48 do
		for z = -1130, 930, 48 do
			local c2 = Vector2.new(x, z)
			local bad = occ[math.floor(x / 24) .. "," .. math.floor(z / 24)]
			for _, c in CLEAR do
				if (c2 - c[1]).Magnitude < c[2] then bad = true end
			end
			if not bad then
				local h = workspace:Raycast(Vector3.new(x, 500, z), Vector3.new(0, -900, 0), p)
				if h and h.Material ~= Enum.Material.Water and h.Normal.Y > 0.9 and h.Position.Y < 60 then
					local ok = true
					for _, o in { Vector3.new(20, 0, 0), Vector3.new(-20, 0, 0), Vector3.new(0, 0, 20), Vector3.new(0, 0, -20) } do
						local h2 = workspace:Raycast(Vector3.new(x, 500, z) + o, Vector3.new(0, -900, 0), p)
						if not h2 or h2.Material == Enum.Material.Water or math.abs(h2.Position.Y - h.Position.Y) > 6 then ok = false end
					end
					if ok then table.insert(list, Vector2.new(x, z)) end
				end
			end
		end
	end
	return list, p
end

function R.clear()
	local f = workspace.Map:FindFirstChild("Formations")
	if f then f:Destroy() end
end

function R.build()
	R.clear()
	local kit = game.ServerStorage.RockKit
	local rng = Random.new(SEED)
	local list, p = spots()
	-- shuffle, then keep spots at least SPACING apart
	for i = #list, 2, -1 do
		local j = rng:NextInteger(1, i)
		list[i], list[j] = list[j], list[i]
	end
	local chosen = {}
	for _, s in list do
		local ok = true
		for _, c in chosen do
			if (s - c).Magnitude < SPACING then ok = false break end
		end
		if ok then table.insert(chosen, s) end
		if #chosen >= COUNT then break end
	end
	local folder = Instance.new("Folder")
	folder.Name = "Formations"
	local n = 0
	for i, s in chosen do
		local name = MIX[(i - 1) % #MIX + 1]
		local t = kit[name]:Clone()
		local scale = if name == "GD_Mesa1" then rng:NextNumber(0.9, 1.1) else rng:NextNumber(0.85, 1.3)
		t.Size = t.Size * scale
		local yaw = CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
		-- lowest ground under the footprint, so no edge floats
		local low = math.huge
		for _, o in { Vector3.zero, Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1) } do
			local w = (yaw * CFrame.new(o.X * t.Size.X * 0.45, 0, o.Z * t.Size.Z * 0.45)).Position
			local h = workspace:Raycast(Vector3.new(s.X + w.X, 500, s.Y + w.Z), Vector3.new(0, -900, 0), p)
			if h then low = math.min(low, h.Position.Y) end
		end
		local sink = t.Size.Y * (if name:find("Boulders") or name:find("WaveRock") then 0.12 else 0.06) + 1
		t.CFrame = CFrame.new(s.X, low + t.Size.Y / 2 - sink, s.Y) * yaw
		t.Name = name:gsub("^GD_", "") .. "_" .. i
		t.Parent = folder
		n += 1
	end
	folder.Parent = workspace.Map
	return n
end

return R
