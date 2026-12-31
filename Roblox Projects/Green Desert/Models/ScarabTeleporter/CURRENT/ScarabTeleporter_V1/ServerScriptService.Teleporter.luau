-- Teleporter (server, 2026-12-30): gives the Scarab Teleporter to owners of the Teleport Pass and moves them.
--   remote GameEvents.Teleport   screen -> server: a place's id
--     server -> every screen: ("swing", player)  ("leave", player, where)  ("arrive", player, where, place id)  ("stop", player)
--     server -> the player: ("no", why)
-- A screen only names one of the five places; who may jump, when and to where exactly is decided here.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers run none of this
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local T = require(ReplicatedStorage.Shared:WaitForChild("Teleporter"))
local Monetization = require(ReplicatedStorage.Shared:WaitForChild("Monetization"))
local model = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Models"):WaitForChild(T.ToolName)
local points = workspace:WaitForChild("Map"):WaitForChild("TeleportPoints")

local events = ReplicatedStorage:FindFirstChild("GameEvents") or Instance.new("Folder")
events.Name = "GameEvents"
events.Parent = ReplicatedStorage
local remote = Instance.new("RemoteEvent")
remote.Name = "Teleport"
remote.Parent = events

local ready = setmetatable({}, { __mode = "k" }) -- [player] = when they may jump again (server time)
local busy = setmetatable({}, { __mode = "k" })
local lastAsk = setmetatable({}, { __mode = "k" })

-- ---------- the item ----------
local function build(player)
	local tool = Instance.new("Tool")
	tool.Name = T.ToolName
	tool.ToolTip = T.Display
	tool.CanBeDropped = false
	tool:SetAttribute("Teleporter", true)
	tool.Grip = model:GetAttribute("Grip") or CFrame.new()
	local copy = model:Clone()
	local handle = copy.PrimaryPart
	for _, part in copy:GetChildren() do
		if part:IsA("BasePart") then
			part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.Massless = false, false, false, false, true
			if part ~= handle then
				local weld = Instance.new("Weld") -- (a Weld, so the screens can move the pin in the glass)
				weld.Name = "Joint"
				weld.Part0, weld.Part1 = handle, part
				weld.C0 = handle.CFrame:ToObjectSpace(part.CFrame)
				weld.Parent = part
			end
		end
	end
	for _, part in copy:GetChildren() do
		part.Parent = tool
	end
	copy:Destroy()
	handle.Name = "Handle"
	if (ready[player] or 0) > workspace:GetServerTimeNow() then
		tool:SetAttribute("ReadyFor", T.Cooldown)
		tool:SetAttribute("ReadyAt", ready[player]) -- the hotbar counts it down
	end
	return tool
end

local function sync(player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		return
	end
	local have = nil
	for _, holder in { player.Character, backpack } do
		for _, thing in if holder then holder:GetChildren() else {} do
			if thing:IsA("Tool") and thing:GetAttribute("Teleporter") then
				if have or not Monetization.owns(player, "Teleport") then
					thing:Destroy()
				else
					have = thing
				end
			end
		end
	end
	if not have and Monetization.owns(player, "Teleport") then
		build(player).Parent = backpack
	end
end
local function watch(player)
	player:GetAttributeChangedSignal("Pass_Teleport"):Connect(function()
		sync(player)
	end)
	player.CharacterAdded:Connect(function()
		task.wait(0.3)
		sync(player)
	end)
	sync(player)
end
Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do
	task.spawn(watch, player)
end

-- ---------- where to put them ----------
local rays, room = RaycastParams.new(), OverlapParams.new()
rays.FilterType, room.FilterType = Enum.RaycastFilterType.Exclude, Enum.RaycastFilterType.Exclude
rays.RespectCanCollide, room.RespectCanCollide = true, true
rays.IgnoreWater = false
-- the spot itself, or the nearest free place round it (a tree may have grown there, or somebody stands on it)
local function landing(point)
	local people, taken = { points }, {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(people, player.Character)
			local root = player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				table.insert(taken, root.Position)
			end
		end
	end
	rays.FilterDescendantsInstances, room.FilterDescendantsInstances = people, people
	for ring = 0, 4 do
		for k = 0, if ring == 0 then 0 else 7 do
			local a = k * math.pi / 4 + ring * 0.4
			local at = point.Position + Vector3.new(math.cos(a), 0, math.sin(a)) * ring * 4
			local hit = workspace:Raycast(at + Vector3.new(0, 9, 0), Vector3.new(0, -24, 0), rays)
			if hit and hit.Material ~= Enum.Material.Water and hit.Normal.Y > 0.8 then
				local free = #workspace:GetPartBoundsInBox(CFrame.new(hit.Position + Vector3.new(0, 3.6, 0)), Vector3.new(4, 5.4, 4), room) == 0
				for _, other in taken do
					free = free and (other - hit.Position).Magnitude > 4
				end
				if free then
					return hit.Position
				end
			end
		end
	end
	return point.Position
end

-- ---------- a jump ----------
local function holding(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local tool = character and character:FindFirstChild(T.ToolName)
	if not root or not humanoid or humanoid.Health <= 0 or not tool or not tool:GetAttribute("Teleporter") then
		return nil
	end
	return tool, humanoid, root, character
end

local function jump(player, id)
	local place = type(id) == "string" and T.place(id)
	local point = place and points:FindFirstChild(id)
	local tool, humanoid, root, character = holding(player)
	if not point or not tool or busy[player] or not Monetization.owns(player, "Teleport") or player:GetAttribute("DataLoaded") ~= true then
		return
	end
	local now = workspace:GetServerTimeNow()
	if now < (ready[player] or 0) then
		remote:FireClient(player, "no", `Your teleporter is ready again in {math.ceil(ready[player] - now)} s.`)
		return
	end
	if humanoid.SeatPart or humanoid.Sit then
		remote:FireClient(player, "no", "Get off first, then teleport.")
		return
	end
	busy[player] = true
	remote:FireAllClients("swing", player)
	task.spawn(function() -- the far side loads while they swing
		pcall(player.RequestStreamAroundAsync, player, point.Position, 5)
	end)
	task.wait(T.Swing)
	local still, body, base, who = holding(player)
	if still ~= tool or body.SeatPart then -- put away, died or sat down
		remote:FireAllClients("stop", player)
		busy[player] = nil
		return
	end
	local height = humanoid.HipHeight + root.Size.Y / 2
	remote:FireAllClients("leave", player, base.Position - Vector3.new(0, height, 0))
	task.wait(T.Leap)
	still, body, base, who = holding(player)
	if still then
		local ground = landing(point)
		local look = point.CFrame.LookVector * Vector3.new(1, 0, 1)
		local at = ground + Vector3.new(0, height + 0.1, 0)
		base.AssemblyLinearVelocity, base.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
		who:PivotTo(CFrame.lookAlong(at, if look.Magnitude > 0.1 then look.Unit else Vector3.zAxis))
		base.Anchored = true -- held a moment, so nobody falls through ground that is still loading
		task.delay(0.6, function()
			if base.Parent then
				base.Anchored = false
			end
		end)
		ready[player] = workspace:GetServerTimeNow() + T.Cooldown
		tool:SetAttribute("ReadyFor", T.Cooldown)
		tool:SetAttribute("ReadyAt", ready[player])
		remote:FireAllClients("arrive", player, ground, place.id)
	end
	task.wait(0.3)
	busy[player] = nil
end

remote.OnServerEvent:Connect(function(player, id)
	if os.clock() - (lastAsk[player] or 0) < 0.3 then
		return
	end
	lastAsk[player] = os.clock()
	jump(player, id)
end)
