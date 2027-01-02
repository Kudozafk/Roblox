-- HelperServer: the bought wells and drones (Shared.Helpers.HelperConfig; 2026-12-27). The server alone sells, builds and
-- saves them; Water.Shop passes the book's requests on, Water.PlayerData keeps the attributes.
--   remote HelperEvents.Build   screen -> server: (x, z, yaw) "build my waiting well here"
--                               server -> that screen: ("built") or ("no", reason)
-- A player's wells and drones are in the world while they are here. Anyone may refill at any well.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Helpers = require(ReplicatedStorage.Shared:WaitForChild("Helpers"):WaitForChild("HelperConfig"))
local Analytics = require(ServerScriptService.Analytics)
local Controller = require(ServerScriptService:WaitForChild("Drone").DroneController)
local Restore = require(ServerScriptService:WaitForChild("Water").Restore)

local HelperServer = {}
local W = Helpers.Well
local folder, remote
local mine = {} -- [player] = { wells = { model... }, drones = { drone... } }
local lastBuild = setmetatable({}, { __mode = "k" })

-- ---------- wells ----------
local function dressWell(player, model)
	local point = model:FindFirstChild("RefillSpot")
	if point then
		point:SetAttribute("RefillDistance", Helpers.value(player, "DesertWell", "Capacity"))
		point:SetAttribute("HoldShare", Helpers.value(player, "DesertWell", "Speed"))
	end
end

-- the ground round it turns green a little at a time, out to the Soak level's radius
local function soak(player, model, at)
	local radius = W.SoakStart
	task.wait(0.1)
	while Restore.isRebuilding() do -- (2026-12-29) on joining, the saved green comes back first: it is not paid again
		task.wait(0.5)
	end
	while model.Parent and player.Parent do
		local goal = Helpers.value(player, "DesertWell", "Power")
		if radius <= goal then
			Restore.water(at, radius, player)
			radius += W.SoakStep
			task.wait(W.SoakSeconds)
		else
			task.wait(3) -- until the next upgrade
		end
	end
end

local function build(player, spot)
	local hit = Helpers.ground(spot.x, spot.z)
	if not hit then
		return
	end
	local low = hit.Position.Y
	for k = 0, 5 do
		local side = Helpers.ground(spot.x + math.cos(k * math.pi / 3) * 4.5, spot.z + math.sin(k * math.pi / 3) * 4.5)
		if side then
			low = math.min(low, side.Position.Y)
		end
	end
	local model = ReplicatedStorage.Assets.Models.DesertWell:Clone()
	model.Name = "Well_" .. player.UserId
	model:PivotTo(CFrame.new(spot.x, low - 0.35, spot.z) * CFrame.Angles(0, spot.yaw, 0))
	local water = model.Water
	local point = Instance.new("Part")
	point.Name = "RefillSpot"
	point.Size = Vector3.new(1, 0.2, 1)
	point.Transparency = 1
	point.Anchored = true
	point.CanCollide, point.CanTouch, point.CanQuery = false, false, false
	point.Position = water.Position
	point:SetAttribute("Well", true)
	point:SetAttribute("SourceName", if player.DisplayName then `{player.DisplayName}'s Well` else "Well")
	point.Parent = model
	model:SetAttribute("OwnerId", player.UserId)
	dressWell(player, model)
	model.Parent = folder
	CollectionService:AddTag(point, "WaterSource") -- players (Shared.Water.Refill), the map and the low-water arrow
	CollectionService:AddTag(point, "DroneWaterSource")
	table.insert(mine[player].wells, model)
	pcall(Restore.keepBare, spot.x, spot.z, 6.2)
	task.spawn(soak, player, model, Vector3.new(spot.x, low, spot.z))
	return model
end

local function syncWells(player)
	local own = mine[player]
	if not own then
		return
	end
	local spots = Helpers.spots(player)
	for i = #own.wells + 1, math.min(#spots, Helpers.count(player, "DesertWell")) do
		build(player, spots[i])
	end
end

local function onBuild(player, x, z, yaw)
	local now = os.clock()
	if now - (lastBuild[player] or 0) < 0.5 then
		return
	end
	lastBuild[player] = now
	if type(x) ~= "number" or type(z) ~= "number" or type(yaw) ~= "number" or x ~= x or z ~= z or yaw ~= yaw or math.abs(x) > 5000 or math.abs(z) > 5000 or math.abs(yaw) > 100 then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not mine[player] or player:GetAttribute("DataLoaded") ~= true or not root or not humanoid or humanoid.Health <= 0 or Helpers.waiting(player) < 1 then
		return
	end
	if (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(x, 0, z)).Magnitude > W.Reach + 6 then
		remote:FireClient(player, "no", "Too far away")
		return
	end
	local ignore = {}
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	local spot, reason = Helpers.canBuild(x, z, root.Position.Y, ignore)
	if not spot then
		remote:FireClient(player, "no", reason)
		return
	end
	local rock, all = Restore.rockShare(x, z, 10) -- (2026-12-29) a well can never be moved: not where nothing grows
	if rock > all * 0.5 then
		remote:FireClient(player, "no", "Nothing grows on rock. Choose a sandy place.")
		return
	end
	local list = Helpers.spots(player)
	table.insert(list, { x = x, z = z, yaw = yaw % (2 * math.pi) })
	player:SetAttribute("WellSpots", Helpers.pack(list))
	remote:FireClient(player, "built", spot)
end

-- ---------- drones ----------
local function syncDrones(player)
	local own = mine[player]
	if not own then
		return
	end
	while #own.drones < Helpers.count(player, "WateringDrone") do
		local drone = Controller.spawn({ owner = player })
		if not drone then
			break -- the server is full of drones: theirs waits until there is room
		end
		table.insert(own.drones, drone)
	end
end

-- ---------- the shop (Water.Shop has checked the distance, the pace and the ids) ----------
function HelperServer.buy(player, id, feedback)
	local price = Helpers.price(player, id)
	if not price or player:GetAttribute("DataLoaded") ~= true then
		return
	end
	local coins = player:GetAttribute("Coins") or 0
	if coins < price then
		feedback:FireClient(player, "nocoins", price - coins)
		return
	end
	player:SetAttribute("Coins", coins - price)
	player:SetAttribute("Count_" .. id, Helpers.count(player, id) + 1)
	Analytics.spend(player, price, "gear", id)
	feedback:FireClient(player, "bought", Helpers.Items[id].display)
end

function HelperServer.upgrade(player, id, stat, feedback)
	if type(stat) ~= "string" or not Helpers.Items[id].lines[stat] or Helpers.count(player, id) == 0 then
		return
	end
	local cost = Helpers.upgradeCost(player, id, stat)
	if not cost then
		feedback:FireClient(player, "maxed")
		return
	end
	local coins = player:GetAttribute("Coins") or 0
	if coins < cost then
		feedback:FireClient(player, "nocoins", cost - coins)
		return
	end
	local level = Helpers.level(player, id, stat) + 1
	player:SetAttribute("Coins", coins - cost)
	player:SetAttribute(`Up_{id}_{stat}`, level)
	Analytics.spend(player, cost, "upgrade", `{id}_{stat}_{level}`)
	feedback:FireClient(player, "upgraded", `{Helpers.Items[id].display}: {Helpers.Items[id].lines[stat].label} level {level}`)
end

-- ---------- starting ----------
local function onPlayer(player)
	if mine[player] then
		return
	end
	mine[player] = { wells = {}, drones = {} }
	player.AttributeChanged:Connect(function(name)
		if name == "Count_WateringDrone" then
			syncDrones(player)
		elseif name == "WellSpots" or name == "Count_DesertWell" then
			syncWells(player)
		elseif name:sub(1, 14) == "Up_DesertWell_" and mine[player] then
			for _, model in mine[player].wells do
				dressWell(player, model)
			end
		end
	end)
	syncWells(player)
	syncDrones(player)
end

local function onLeave(player)
	local own = mine[player]
	mine[player] = nil
	for _, model in if own then own.wells else {} do
		model:Destroy()
	end
	-- (DroneController takes the drones away itself); room for anyone whose drone was waiting
	task.delay(1, function()
		for _, other in Players:GetPlayers() do
			syncDrones(other)
		end
	end)
end

function HelperServer.start()
	folder = Instance.new("Folder")
	folder.Name = "Wells"
	folder.Parent = workspace
	local events = Instance.new("Folder")
	events.Name = "HelperEvents"
	remote = Instance.new("RemoteEvent")
	remote.Name = "Build"
	remote.Parent = events
	events.Parent = ReplicatedStorage
	remote.OnServerEvent:Connect(onBuild)
	Players.PlayerAdded:Connect(onPlayer)
	Players.PlayerRemoving:Connect(onLeave)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayer, player)
	end
end

return HelperServer
