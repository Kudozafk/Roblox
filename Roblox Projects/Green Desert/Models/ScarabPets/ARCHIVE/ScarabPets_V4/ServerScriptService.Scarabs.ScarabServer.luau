-- ScarabServer: which scarabs a player has opened, which one is out, its bonuses, petting and riding (2026-12-28).
-- Numbers: Shared.Scarabs.ScarabConfig. The scarabs themselves are drawn by every screen (Features.ScarabClient); the server
-- only keeps the player attribute Scarab, so they cost the server nothing. Bonuses:
--   Radius: Water.ToolStats.power and JetpackServer   Water: ToolStats.capacity   Coins: ScarabData.coins   Speed: here
-- remotes in ReplicatedStorage.ScarabEvents:
--   Choose  screen -> server: a scarab's id, or nil to send it away
--   Pet     screen -> server: the owner of the scarab patted   server -> every screen: (owner, who patted)
--   Ride    screen -> server: (where the scarab stands, the way it faces)
--   News    server -> screen: a scarab was just opened (not sent for those the save opens again)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Scarabs.ScarabConfig)
local Artifacts = require(ServerScriptService:WaitForChild("Artifacts").ArtifactData)
local Tools = require(ServerScriptService:WaitForChild("Water").Tools)
local Restore = require(ServerScriptService.Water.Restore)

local Monetization = require(ReplicatedStorage.Shared:WaitForChild("Monetization"))

local ScarabServer = {}
local mounts = {} -- [player] = the mount being ridden
local lastChoose, lastPet, lastRide = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
local folder, petRemote, newsRemote

local function body(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and humanoid and humanoid.Health > 0 then
		return root, humanoid
	end
	return nil
end

-- ---------- speed ----------
-- The bonus is multiplied into WalkSpeed and remembered on the humanoid (ScarabSpeed), so taking it away divides by the same.
-- World.Atmosphere reads ScarabSpeed too, so it and the storm's slowdown never undo each other.
-- (2026-12-30) The Sprint Boost pass is in the same number: 1.15 for its owners, times the scarab's share.
local function setSpeed(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		local want, have = Config.times(player, "Speed") * (if Monetization.owns(player, "Sprint") then Monetization.SPRINT else 1), humanoid:GetAttribute("ScarabSpeed") or 1
		if want ~= have then
			humanoid:SetAttribute("ScarabSpeed", want)
			humanoid.WalkSpeed *= want / have
		end
	end
end

-- ---------- opening them ----------
local function dismount(player)
	local mount = mounts[player]
	mounts[player] = nil
	if mount then
		mount:Destroy()
	end
end

function ScarabServer.choose(player, id)
	if id ~= nil and (type(id) ~= "string" or not Config.List[id] or player:GetAttribute("ScarabOpen_" .. id) ~= true) then
		return false
	end
	player:SetAttribute("ScarabRest", if id == nil then true else nil)
	player:SetAttribute("Scarab", id)
	return true
end

-- Counts what was found (carried now, or sold before) and opens the scarabs that earns. What is open stays open.
function ScarabServer.check(player)
	if player:GetAttribute("DataLoaded") ~= true then
		return
	end
	for _, id in Config.Order do
		local count = 0
		for _, artifact in Artifacts.rarity[id].list do
			if Artifacts.held(player, artifact.id) > 0 or Artifacts.onShelf(player, artifact.id) then
				count += 1
			end
		end
		if player:GetAttribute("ScarabFound_" .. id) ~= count then
			player:SetAttribute("ScarabFound_" .. id, count)
		end
		if count >= Config.Need and player:GetAttribute("ScarabOpen_" .. id) ~= true then
			player:SetAttribute("ScarabOpen_" .. id, true)
			if player:GetAttribute("Scarab") == nil and player:GetAttribute("ScarabRest") ~= true then
				ScarabServer.choose(player, id) -- the first one comes along by itself
			end
			if newsRemote then
				newsRemote:FireClient(player, id)
			end
		end
	end
end

-- ---------- riding ----------
local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Exclude
ground.RespectCanCollide = true
ground.IgnoreWater = false

local function part(props, parent)
	local p = Instance.new("Part")
	p.Transparency, p.CanTouch, p.CanQuery, p.CastShadow = 1, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for key, value in props do
		p[key] = value
	end
	p.Parent = parent
	return p
end

-- The mount: an unseen body with a real Seat on the saddle. The rider's own screen moves it (Features.ScarabRider), as it moves
-- the rider's character; every screen draws the scarab on it.
local function buildMount(player, at)
	local def = Config.List.OneOfAKind
	local S = def.scale
	local model = Instance.new("Model")
	model.Name = tostring(player.UserId)
	model:SetAttribute("Owner", player.UserId)
	model:SetAttribute("At", at)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	-- Root sits at the model's zero: the ground is Rise * scale under it
	local root = part({ Name = "Root", Size = Vector3.new(2, 1, 2), CFrame = at, CanCollide = false }, model)
	local hull = part({ Name = "Hull", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.6, 5.8, 5.8), CFrame = at * CFrame.new(0, Config.Ride.Step + 1.3 - Config.Rise * S, 0) * CFrame.Angles(0, 0, math.rad(90)), CanCollide = true, Massless = true, CustomPhysicalProperties = PhysicalProperties.new(0.5, 0, 0, 100, 1) }, model)
	local seat = Instance.new("Seat")
	seat.Name = "ScarabSeat"
	seat.Size, seat.Transparency, seat.CanCollide, seat.CanTouch, seat.CanQuery, seat.Massless = Vector3.new(1, 0.2, 1), 1, false, false, false, true
	seat.CFrame = at * CFrame.new(0, 0.8166 * S + 0.1, 0.235 * S)
	seat.Parent = model
	for _, other in { hull, seat } do
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = root, other
		weld.Parent = other
	end
	local spot = Instance.new("Attachment")
	spot.Name = "MountAttachment"
	spot.Parent = root
	local move = Instance.new("LinearVelocity")
	move.Name, move.Attachment0, move.RelativeTo, move.VectorVelocity, move.MaxForce = "Move", spot, Enum.ActuatorRelativeTo.World, Vector3.zero, 60000
	move.Parent = root
	local turn = Instance.new("AlignOrientation")
	turn.Name, turn.Mode, turn.Attachment0, turn.CFrame = "Turn", Enum.OrientationAlignmentMode.OneAttachment, spot, at.Rotation
	turn.MaxTorque, turn.MaxAngularVelocity, turn.Responsiveness = 4000000, 1000, 60
	turn.Parent = root
	model.PrimaryPart = root
	model.Parent = folder
	return model, seat, root
end

local function ride(player, where, facing)
	local root, humanoid = body(player)
	if not root or player:GetAttribute("Scarab") ~= "OneOfAKind" or humanoid.SeatPart or humanoid.Sit or mounts[player] or os.clock() - (lastRide[player] or 0) < 1 then
		return
	end
	lastRide[player] = os.clock()
	local S = Config.List.OneOfAKind.scale
	-- where the screen says it stands, when that is beside the player; else where the player stands
	local spot = root.Position
	if typeof(where) == "Vector3" and where == where and (where - root.Position).Magnitude < 24 then
		spot = where
	end
	local look = root.CFrame.LookVector
	if typeof(facing) == "Vector3" and facing == facing and facing.Magnitude < 10 and Vector3.new(facing.X, 0, facing.Z).Magnitude > 0.1 then
		look = facing
	end
	look = Vector3.new(look.X, 0, look.Z).Unit
	local ignore = { folder }
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(ignore, other.Character)
		end
	end
	ground.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(Vector3.new(spot.X, root.Position.Y + 4, spot.Z), Vector3.new(0, -40, 0), ground)
	if not hit then
		return
	end
	local floor = Config.water(spot.X, root.Position.Y + 4, spot.Z) or hit.Position.Y
	local at = CFrame.lookAlong(Vector3.new(spot.X, floor + Config.Rise * S, spot.Z), look)
	local model, seat, base = buildMount(player, at)
	mounts[player] = model
	local seated = false
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		if seat.Occupant == humanoid then
			seated = true
		elseif seated or seat.Occupant ~= nil then
			task.defer(function()
				if mounts[player] == model then
					dismount(player)
				end
			end)
		end
	end)
	base.Anchored = true -- (sitting must bring the rider to the saddle, not the scarab to the rider)
	seat:Sit(humanoid)
	task.wait()
	if mounts[player] ~= model then
		return
	end
	base.CFrame = at
	base.Anchored = false
	base:SetNetworkOwner(player)
	task.delay(1.5, function()
		if mounts[player] == model and seat.Occupant ~= humanoid then
			dismount(player)
		end
	end)
end

-- ---------- petting ----------
local function pet(player, owner)
	if typeof(owner) ~= "Instance" or not owner:IsA("Player") or owner:GetAttribute("Scarab") == nil then
		return
	end
	local mine, theirs = body(player), body(owner)
	if not mine or not theirs or (mine.Position - theirs.Position).Magnitude > 60 or os.clock() - (lastPet[player] or 0) < Config.PetWait * 0.8 then
		return
	end
	lastPet[player] = os.clock()
	for _, other in Players:GetPlayers() do
		local there = body(other)
		if there and (there.Position - theirs.Position).Magnitude < 200 then
			petRemote:FireClient(other, owner, player)
		end
	end
end

-- ---------- starting ----------
local function onPlayer(player)
	local waiting = false
	player.AttributeChanged:Connect(function(name)
		if name == "Scarab" then
			setSpeed(player)
			Tools.refreshCapacity(player)
			if player:GetAttribute("Scarab") ~= "OneOfAKind" then
				dismount(player)
			end
		elseif name == "Pass_Sprint" then
			setSpeed(player)
		elseif (name == "DataLoaded" or name:sub(1, 4) == "Art_" or name:sub(1, 6) == "Shelf_") and not waiting then
			waiting = true
			task.defer(function()
				waiting = false
				ScarabServer.check(player)
			end)
		end
	end)
	player.CharacterAdded:Connect(function(character)
		dismount(player)
		character:WaitForChild("Humanoid", 10)
		setSpeed(player)
	end)
	setSpeed(player)
	ScarabServer.check(player)
end

-- (2026-12-31) how many share the desert: every bonus is a little smaller the more they are (ScarabConfig.Share)
local function countPlayers()
	local count = math.max(1, #Players:GetPlayers())
	if workspace:GetAttribute("ScarabPlayers") == count then
		return
	end
	workspace:SetAttribute("ScarabPlayers", count)
	for _, player in Players:GetPlayers() do
		setSpeed(player)
		Tools.refreshCapacity(player)
	end
end

function ScarabServer.start()
	countPlayers()
	Players.PlayerAdded:Connect(countPlayers)
	Players.PlayerRemoving:Connect(function()
		task.defer(countPlayers) -- the one who leaves is still in the list now
	end)
	folder = Instance.new("Folder")
	folder.Name = "ScarabMounts"
	folder.Parent = workspace
	local events = Instance.new("Folder")
	events.Name = "ScarabEvents"
	local function remote(name)
		local r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = events
		return r
	end
	local chooseRemote, rideRemote = remote("Choose"), remote("Ride")
	petRemote, newsRemote = remote("Pet"), remote("News")
	events.Parent = ReplicatedStorage
	chooseRemote.OnServerEvent:Connect(function(player, id)
		if os.clock() - (lastChoose[player] or 0) < 0.25 or player:GetAttribute("DataLoaded") ~= true then
			return
		end
		lastChoose[player] = os.clock()
		ScarabServer.choose(player, id)
	end)
	petRemote.OnServerEvent:Connect(pet)
	rideRemote.OnServerEvent:Connect(ride)
	Players.PlayerRemoving:Connect(dismount)
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayer, player)
	end
	-- no grass through the shrine and the ground just before it
	task.spawn(function()
		pcall(Restore.awaitLand)
		local shrine = workspace:WaitForChild("Map"):WaitForChild("Market"):WaitForChild("ScarabShrine", 30)
		if shrine then
			local p = shrine:GetPivot().Position
			pcall(Restore.keepBare, p.X, p.Z, 5)
		end
	end)
end

return ScarabServer
