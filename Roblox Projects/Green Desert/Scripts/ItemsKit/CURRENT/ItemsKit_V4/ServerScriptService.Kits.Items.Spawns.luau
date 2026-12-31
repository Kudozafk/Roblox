local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Kits.Items.Config)
local Loot = require(script.Parent.Loot)
local Pickups = require(script.Parent.Pickups)

local GONE_AFTER = 1
local APART = 6
local TRIES = 12

local Spawns = {}
local random = Random.new()

local function lyingIn(folder)
	local count = 0
	for _, pickup in folder:GetChildren() do
		if not pickup:GetAttribute("Taken") then
			count += 1
		end
	end
	return count
end

local function roomAt(folder, spot)
	local room = math.huge
	for _, pickup in folder:GetChildren() do
		if not pickup:GetAttribute("Taken") then
			local away = pickup:GetPivot().Position - spot
			room = math.min(room, Vector3.new(away.X, 0, away.Z).Magnitude)
		end
	end
	return room
end

local function freeSpot(anchor, folder)
	local size = anchor.Size
	local best, bestRoom = nil, -1
	for _ = 1, TRIES do
		local spot = anchor.CFrame * Vector3.new(random:NextNumber(-0.5, 0.5) * size.X, size.Y / 2, random:NextNumber(-0.5, 0.5) * size.Z)
		local room = roomAt(folder, spot)
		if room > bestRoom then
			best, bestRoom = spot, room
		end
		if room >= APART then
			break
		end
	end
	return best
end

local function spawnOne(anchor, folder, tableId)
	for _, line in Loot.roll(tableId) do
		local spot = freeSpot(anchor, folder)
		local pickup = Pickups.lay(line.item, line.amount, spot, folder, nil)
		pickup:GetAttributeChangedSignal("Taken"):Connect(function()
			if pickup:GetAttribute("Taken") then
				task.delay(GONE_AFTER, pickup.Destroy, pickup)
			end
		end)
	end
end

function Spawns.bind(anchor, tableId, every, max)
	assert(Config.Loot[tableId], tableId)
	local folder = Instance.new("Folder")
	folder.Name = "Spawned"
	folder.Parent = anchor
	for _ = 1, max do
		if lyingIn(folder) < max then
			spawnOne(anchor, folder, tableId)
		end
	end
	task.spawn(function()
		while anchor.Parent do
			task.wait(every)
			if lyingIn(folder) < max then
				spawnOne(anchor, folder, tableId)
			end
		end
	end)
end

return Spawns
