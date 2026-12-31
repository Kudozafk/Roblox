-- OutroDress: green for ground that is still sand while the outro plays (a DEV replay in an unfinished world; in a finished one
-- there is nothing left to do). On this screen only, and undone afterwards: the terrain's paint, the meadow (GroundDecor's
-- preview), and bushes and trees. The server sends the cells (OutroServer, Restore.bareLand).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = require(ReplicatedStorage.Shared.Water.Config)
local AreaMap = require(ReplicatedStorage.Shared.Water.AreaMap)
local Decor = require(ReplicatedStorage.Shared.Water.Decor)
local Outro = require(script.Parent:WaitForChild("OutroConfig"))
local Dress = {}
Dress.__index = Dress
local terrain = workspace.Terrain
local TILE = 64
local PAINTED = { [Enum.Material.Sand] = true, [Enum.Material.Sandstone] = true, [Enum.Material.Slate] = true, [Enum.Material.Ground] = true, [Enum.Material.Salt] = true, [Enum.Material.Limestone] = true, [Enum.Material.Mud] = true }

-- a bush or tree of the game's kit (as Water.Restore builds them)
function Dress.plant(parent, name, position, scale, seed)
	local rng = Random.new(seed)
	local model = Instance.new("Model")
	model.Name = name
	local base = CFrame.new(position) * CFrame.Angles(0, rng:NextNumber() * math.pi * 2, 0)
	local shade = 0.9 + rng:NextNumber() * 0.2
	for _, piece in ReplicatedStorage.Assets.Models.DesertTrees["Kit_" .. name]:GetChildren() do
		local p = piece:Clone()
		p.CFrame = base * p.CFrame
		if p.Name == "Leaves" then
			local h, s, v = p.Color:ToHSV()
			p.Color = Color3.fromHSV(math.clamp(h + (shade - 1) * 0.12, 0, 1), s, math.clamp(v * shade, 0, 1))
		end
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
		p.Parent = model
	end
	model.WorldPivot = base
	model:ScaleTo(scale)
	model.Parent = parent
	return model
end

local function preview(...)
	local features = Players.LocalPlayer:WaitForChild("PlayerScripts"):FindFirstChild("Features")
	local decor = features and features:FindFirstChild("GroundDecor")
	local hook = decor and decor:FindFirstChild("DecorPreview")
	if hook then
		hook:Fire(...)
	end
end

function Dress.new(bare, parent, light)
	local self = setmetatable({ tiles = {}, plants = {} }, Dress)
	if not bare or (buffer.len(bare.grow) == 0 and buffer.len(bare.paint) == 0) then
		return self
	end
	local tiles, spots = {}, {}
	for kind, buf in bare do
		Decor.unpack(buf, function(zoneIndex, key, y)
			local zone = Config.Restore.Zones[zoneIndex]
			local x, z = Decor.centre(zone, key)
			local id = (x // TILE) * 10000 + z // TILE
			local tile = tiles[id]
			if not tile then
				tile = { x = x // TILE * TILE, z = z // TILE * TILE, low = y, high = y, cells = {} }
				tiles[id] = tile
			end
			tile.low, tile.high = math.min(tile.low, y), math.max(tile.high, y)
			local style = AreaMap.at(x, z).style
			table.insert(tile.cells, { x, z, y, Enum.Material[style.ground or "Grass"] })
			if kind == "grow" then
				local what, name, ox, oz = Decor.plan(zoneIndex, key, style)
				if what == "Tree" or what == "Bush" then
					table.insert(spots, { name, Vector3.new(x + ox, y - 0.35, z + oz), key, (Vector3.new(x, 0, z) - Vector3.new(Outro.Focus.X, 0, Outro.Focus.Z)).Magnitude })
				end
			end
		end)
	end
	local n = 0
	for _, tile in tiles do
		local y0, y1 = tile.low // 4 * 4 - 8, tile.high // 4 * 4 + 8
		local region = Region3.new(Vector3.new(tile.x, y0, tile.z), Vector3.new(tile.x + TILE, y1, tile.z + TILE))
		local solid = terrain:ReadVoxelChannels(region, 4, { "SolidMaterial" }).SolidMaterial
		local changed = {}
		for _, c in tile.cells do
			local ix, iz, top = (c[1] - tile.x) // 4 + 1, (c[2] - tile.z) // 4 + 1, (c[3] - y0) // 4 + 1
			for iy = math.max(top - 2, 1), math.min(top + 2, (y1 - y0) / 4) do
				local was = solid[ix][iy][iz]
				if PAINTED[was] then
					table.insert(changed, { ix, iy, iz, was })
					solid[ix][iy][iz] = c[4]
				end
			end
		end
		terrain:WriteVoxelChannels(region, 4, { SolidMaterial = solid })
		table.insert(self.tiles, { region = region, changed = changed })
		n += 1
		if n % 12 == 0 then
			task.wait()
		end
	end
	preview("add", bare.grow)
	self.previewed = true
	table.sort(spots, function(a, b)
		return a[4] < b[4]
	end)
	for i = 1, math.min(#spots, if light then 90 else 240) do
		local s = spots[i]
		table.insert(self.plants, Dress.plant(parent, s[1], s[2], 0.82 + 0.4 * ((s[3] * 0.618) % 1), s[3]))
	end
	return self
end

function Dress:undo()
	for _, tile in self.tiles do
		local solid = terrain:ReadVoxelChannels(tile.region, 4, { "SolidMaterial" }).SolidMaterial
		for _, c in tile.changed do
			solid[c[1]][c[2]][c[3]] = c[4]
		end
		terrain:WriteVoxelChannels(tile.region, 4, { SolidMaterial = solid })
	end
	if self.previewed then
		preview("clear")
	end
	self.tiles = {}
end
return Dress
