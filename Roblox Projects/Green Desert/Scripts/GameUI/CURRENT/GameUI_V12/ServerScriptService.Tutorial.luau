-- Tutorial (server, 2026-12-15, owner brief "Tutorial system build brief"). Owns each new player's tutorial step and
-- decides, from real game events only, when a step is done (a client can never claim one):
--   refill  Sources.onRefill (a refill at water that really filled a tool)
--   grow    Restore.onRestored (cells this player restored inside the marked beginner patch)
--   coins   the player's Coins attribute reaching the first tool's price
--   shop    the Desert Villager's Talk prompt triggered by this player
--   buy     the player's Owns_<tool> attribute (set by the Water shop)
-- The step and its target replicate to the player as attributes (TutStep, TutTotal, TutTarget, TutRadius, TutCount,
-- TutGoal, TutTool, TutPrice, TutIcon); Features.TutorialClient draws everything from them. Steps and look:
-- ReplicatedStorage.Shared.TutorialConfig. Progress is saved (DataStore Tutorial_V1: the step, or TOTAL + 1 = done).
-- A player who already owns the first tool to buy, or has poured a lot, never gets it.
-- Studio test: set the Workspace attribute TutorialTest = true before Play: everyone starts at step 1 and nothing is
-- saved. A server script may also set a player's attribute TutorialDebugStep = n to jump there.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.TutorialConfig)
local WaterConfig = require(ReplicatedStorage.Shared.Water.Config)
local Water = script.Parent:WaitForChild("Water")
local Restore = require(Water:WaitForChild("Restore"))
local Sources = require(Water:WaitForChild("Sources"))

if not Config.Enabled then
	return
end

local TOTAL = #Config.Steps
local DONE = TOTAL + 1
local CELL = 4
local store = DataStoreService:GetDataStore("Tutorial_V1")

local skipRemote = ReplicatedStorage:FindFirstChild("TutorialSkip") or Instance.new("RemoteEvent")
skipRemote.Name = "TutorialSkip"
skipRemote.Parent = ReplicatedStorage

local states = {} -- [player] = { step, patch, count, tool, display, price, testing, saved }

local function testing()
	-- (2026-12-16) a fresh test run (ServerScriptService.TestMode) is a tutorial test too: step 1, nothing saved
	return RunService:IsStudio() and (workspace:GetAttribute("TutorialTest") == true or workspace:GetAttribute("FreshTestRun") == true)
end

-- The first tool a player can buy: the cheapest priced tool (not a pass, not camel-only) they do not own.
local function firstTool(player)
	local bestId, best
	for id, tool in WaterConfig.Tools do
		if type(tool.price) == "number" and tool.price > 0 and not tool.pass and not tool.rideOnly
			and not player:GetAttribute("Owns_" .. id) and (not best or tool.price < best.price) then
			bestId, best = id, tool
		end
	end
	return bestId, best
end

local function cheapestPrice()
	local price, id = math.huge, nil
	for toolId, tool in WaterConfig.Tools do
		if type(tool.price) == "number" and tool.price > 0 and not tool.pass and not tool.rideOnly and tool.price < price then
			price, id = tool.price, toolId
		end
	end
	return id
end

-- ---------- places ----------
local spawnPoint = (function()
	local spawn = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	return if spawn then spawn.Position else Vector3.zero
end)()

-- Terrain water around the oasis, sampled once: the refill steps lead to the nearest of these.
local waterPoints = nil
local function findWater()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	params.IgnoreWater = false
	local points = {}
	local n = 0
	for dx = -180, 180, 6 do
		for dz = -180, 180, 6 do
			local origin = Vector3.new(spawnPoint.X + dx, 300, spawnPoint.Z + dz)
			local hit = workspace:Raycast(origin, Vector3.new(0, -420, 0), params)
			if hit and hit.Material == Enum.Material.Water then
				table.insert(points, hit.Position)
			end
			n += 1
			if n % 400 == 0 then
				task.wait()
			end
		end
	end
	-- parts tagged WaterSource are water too (the oasis pool by the spawn is one); hidden springs stay secret
	for _, source in game:GetService("CollectionService"):GetTagged(WaterConfig.Tags.Source) do
		if not source:GetAttribute("Hidden") and source:IsDescendantOf(workspace) then
			if source:IsA("BasePart") and source.Transparency < 0.95 then -- not the small invisible markers
				table.insert(points, source.Position + Vector3.new(0, source.Size.Y / 2, 0))
			elseif source:IsA("Model") then
				table.insert(points, source:GetPivot().Position)
			end
		end
	end
	waterPoints = points
end
task.spawn(findWater)

local function nearestWater(from)
	while not waterPoints do
		task.wait(0.5)
	end
	local best, bestDist = nil, math.huge
	for _, point in waterPoints do
		local d = (point - from).Magnitude
		if d < bestDist then
			best, bestDist = point, d
		end
	end
	return best or spawnPoint
end

-- (2026-12-16 play test) The nearest terrain water around `from`, searched in rings out to 240 studs (the sampled
-- points above only cover the oasis, but a beginner patch can be far from it). Falls back to nearestWater.
local ringParams = RaycastParams.new()
ringParams.FilterType = Enum.RaycastFilterType.Include
ringParams.FilterDescendantsInstances = { workspace.Terrain }
ringParams.IgnoreWater = false
local function waterNear(from)
	local best = nearestWater(from)
	local bestDist = (best - from).Magnitude
	for r = 8, 240, 8 do
		if r >= bestDist then
			break
		end
		local steps = math.max(8, math.floor(r / 3))
		for i = 0, steps - 1 do
			local a = i / steps * math.pi * 2
			local x, z = from.X + math.cos(a) * r, from.Z + math.sin(a) * r
			local hit = workspace:Raycast(Vector3.new(x, 300, z), Vector3.new(0, -420, 0), ringParams)
			if hit and hit.Material == Enum.Material.Water then
				return hit.Position
			end
		end
		task.wait()
	end
	return best
end

-- The most water any of the player's water tools holds (in hand or backpack); nil when they have none.
local function waterLeft(player)
	local most = nil
	for _, holder in { player.Character, player:FindFirstChildOfClass("Backpack") } do
		if holder then
			for _, tool in holder:GetChildren() do
				if tool:IsA("Tool") and tool:GetAttribute("WaterTool") then
					most = math.max(most or 0, tonumber(tool:GetAttribute("Water")) or 0)
				end
			end
		end
	end
	return most
end

local villager, talkPrompt
do
	local map = workspace:WaitForChild("Map", 30)
	local market = map and map:WaitForChild("Market", 30)
	villager = market and market:WaitForChild("DesertVillager", 30)
	if villager then
		for _, d in villager:GetDescendants() do
			if d:IsA("ProximityPrompt") then
				talkPrompt = d
				break
			end
		end
	end
end
local function villagerPoint()
	if not villager then
		return spawnPoint
	end
	local pivot = villager:GetPivot().Position
	return pivot
end

-- ---------- saving ----------
local function save(player, st)
	if not Config.SaveProgress or st.testing or st.saved == st.step or player:GetAttribute("FreshStart") then
		return
	end
	local value = st.step
	local ok, err = pcall(function()
		store:SetAsync(tostring(player.UserId), value)
	end)
	if ok then
		st.saved = value
	else
		warn("[Tutorial] save failed for " .. player.Name .. ": " .. tostring(err))
	end
end

-- ---------- steps ----------
local setStep

local function rootOf(player)
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

-- (2026-12-16, owner: "do 1 and 2 on the area"; moved 2026-12-17 to the north shore) The starter patch
-- (Config.Restore.Starter) comes first: a player in the tutorial who needs bare ground and finds it green dries it out
-- again. The nearest bare desert is only the fallback.
-- When it dries: a player starting the grow step finds it much used (`fresh`: a new player gets fresh sand), or it has
-- had fewer than LOW bare cells for LOW_GRACE seconds (so the grass of the last pour shows for a moment first).
local LOW, LOW_GRACE = 3, 3
local lowSince = nil
local function starterPatch(fresh)
	local centre, radius = Restore.starter()
	if not centre then
		return nil
	end
	local bare = Restore.bareNear(centre.X, centre.Z, radius)
	if bare < LOW then
		lowSince = lowSince or os.clock()
	else
		lowSince = nil
	end
	if (fresh and bare < Config.PatchMinBare * 2) or (lowSince and os.clock() - lowSince >= LOW_GRACE) then
		lowSince = nil
		Restore.dryStarter()
	end
	return centre, radius -- kept even while it waits to dry (a few seconds): no long walk elsewhere meanwhile
end

local function pickPatch(player, st, fresh)
	local starter, starterRadius = starterPatch(fresh)
	if starter then
		st.patch, st.patchRadius = starter, starterRadius
		return st.patch
	end
	st.patchRadius = nil
	local root = rootOf(player)
	local near = if root then root.Position else spawnPoint
	st.patch = Restore.findBare(near, Config.PatchRadius, Config.PatchMinBare, Config.PatchSearch)
		or Restore.findBare(spawnPoint, Config.PatchRadius, Config.PatchMinBare, Config.PatchSearch * 2)
	if st.patch then
		local ground = workspace:Raycast(Vector3.new(st.patch.X, 300, st.patch.Z), Vector3.new(0, -420, 0))
		st.patch = if ground then ground.Position else st.patch
	end
	return st.patch
end

local starterWater = nil -- the water nearest to the starter patch, found once
local function publish(player, st)
	local def = Config.Steps[st.step]
	player:SetAttribute("TutTotal", TOTAL)
	player:SetAttribute("TutTool", st.display)
	player:SetAttribute("TutPrice", st.price)
	player:SetAttribute("TutIcon", def and def.icon or nil)
	local target, radius = nil, 0
	if def then
		if def.target == "water" then
			local root = rootOf(player)
			-- (2026-12-17) while the starter patch exists, the first refill is at the water nearest to the patch, so the
			-- walk to the water and the walk on to the patch are one short route
			local centre = if st.step == 1 then Restore.starter() else nil
			if centre then
				starterWater = starterWater or waterNear(centre)
				target = starterWater
			else
				target = nearestWater(if root then root.Position else spawnPoint)
			end
		elseif def.target == "patch" then
			target = st.patch or pickPatch(player, st)
			radius = if target then (st.patchRadius or Config.PatchRadius) else 0
		elseif def.target == "villager" then
			target = villagerPoint()
		end
	end
	st.dry = nil
	player:SetAttribute("TutNote", nil)
	player:SetAttribute("TutTarget", target)
	player:SetAttribute("TutRadius", radius)
	if def and def.id == "grow" then
		player:SetAttribute("TutCount", st.count)
		player:SetAttribute("TutGoal", def.goal)
	elseif def and (def.id == "coins" or def.id == "buy") then
		player:SetAttribute("TutCount", math.floor(tonumber(player:GetAttribute("Coins")) or 0))
		player:SetAttribute("TutGoal", st.price)
	else
		player:SetAttribute("TutCount", nil)
		player:SetAttribute("TutGoal", nil)
	end
	player:SetAttribute("TutStep", st.step) -- last: the client redraws when this changes
end

-- Checks the current step against the player's state now (a step already satisfied completes at once).
local function check(player, st)
	local def = Config.Steps[st.step]
	if not def then
		return
	end
	if def.id == "coins" then
		local coins = tonumber(player:GetAttribute("Coins")) or 0
		player:SetAttribute("TutCount", math.floor(coins))
		if coins >= st.price then
			setStep(player, st.step + 1)
		end
	elseif def.id == "shop" then
		-- (2026-12-25) a player who already bought the tool another way (e.g. a remote) must not stay stuck on "shop"
		if st.tool and player:GetAttribute("Owns_" .. st.tool) then
			setStep(player, st.step + 1)
		end
	elseif def.id == "buy" then
		player:SetAttribute("TutCount", math.floor(tonumber(player:GetAttribute("Coins")) or 0))
		if st.tool and player:GetAttribute("Owns_" .. st.tool) then
			setStep(player, st.step + 1)
		end
	end
end

function setStep(player, step)
	local st = states[player]
	if not st or player.Parent ~= Players then
		return
	end
	st.step = math.clamp(step, 1, DONE)
	st.count = 0
	if st.step >= DONE then
		for _, name in { "TutTarget", "TutRadius", "TutCount", "TutGoal", "TutIcon", "TutNote" } do
			player:SetAttribute(name, nil)
		end
		player:SetAttribute("TutStep", DONE)
		task.spawn(save, player, st)
		return
	end
	local def = Config.Steps[st.step]
	if def.id == "grow" then
		st.patch = nil
		pickPatch(player, st, true)
	end
	publish(player, st)
	task.spawn(save, player, st)
	check(player, st)
end

-- ---------- events ----------
Sources.onRefill(function(player)
	local st = states[player]
	local def = st and Config.Steps[st.step]
	if def and def.id == "refill" then
		setStep(player, st.step + 1)
	end
end)

Restore.onRestored(function(player, _, _, _, _, x, z)
	local st = states[player]
	local def = st and Config.Steps[st.step]
	if not def or def.id ~= "grow" or not st.patch or not x then
		return
	end
	local reach = (st.patchRadius or Config.PatchRadius) + CELL
	if (x - st.patch.X) ^ 2 + (z - st.patch.Z) ^ 2 <= reach * reach then
		st.count += 1
		player:SetAttribute("TutCount", st.count)
		if st.count >= def.goal then
			setStep(player, st.step + 1)
		end
	end
end)

if talkPrompt then
	talkPrompt.Triggered:Connect(function(player)
		local st = states[player]
		local def = st and Config.Steps[st.step]
		if def and def.id == "shop" then
			setStep(player, st.step + 1)
		end
	end)
end

skipRemote.OnServerEvent:Connect(function(player)
	local st = states[player]
	if Config.CanSkip and st and st.step < DONE then
		setStep(player, DONE)
	end
end)

-- ---------- players ----------
local function onJoin(player)
	local waited = 0
	while player.Parent and player:GetAttribute("DataLoaded") ~= true and waited < 20 do
		waited += task.wait(0.5)
	end
	if not player.Parent then
		return
	end
	-- (2026-12-17) the map scan (Restore) finds the starter patch; wait for it (at most 45 s) so step 1 can lead there
	while player.Parent and (workspace:GetAttribute("LandCells") or 0) == 0 and waited < 45 do
		waited += task.wait(0.5)
	end
	if not player.Parent then
		return
	end
	local st = { step = DONE, count = 0, testing = testing() }
	local saved = nil
	if not st.testing and Config.SaveProgress then
		local ok, value = pcall(function()
			return store:GetAsync(tostring(player.UserId))
		end)
		if ok then
			saved = tonumber(value)
		else
			warn("[Tutorial] load failed for " .. player.Name .. ": " .. tostring(value))
			return -- no tutorial this visit rather than a wrong restart
		end
	end
	local tool, def = firstTool(player)
	if not tool and st.testing then
		tool = cheapestPrice() -- a Studio test on an account that owns every tool still walks the steps
		def = tool and WaterConfig.Tools[tool]
	end
	st.tool = tool
	st.display = def and def.display or tool
	st.price = def and def.price or 0
	if st.testing then
		st.step = 1
	elseif saved then
		st.step = saved
		st.saved = saved
	else
		-- a new save: players who already know the loop skip it
		local starter = cheapestPrice()
		local veteran = (tonumber(player:GetAttribute("StatPours")) or 0) >= Config.SkipPours
			or (starter and player:GetAttribute("Owns_" .. starter))
		st.step = if veteran then DONE else 1
	end
	if not tool and st.step < DONE then
		st.step = DONE -- nothing left to buy: the shop steps cannot happen
	end
	states[player] = st
	if st.step >= DONE then
		player:SetAttribute("TutStep", DONE)
		if not saved then
			task.spawn(save, player, st)
		end
		return
	end
	setStep(player, st.step)
	for _, name in { "Coins", "Owns_" .. tool } do
		player:GetAttributeChangedSignal(name):Connect(function()
			local now = states[player]
			if now then
				check(player, now)
			end
		end)
	end
	player:GetAttributeChangedSignal("TutorialDebugStep"):Connect(function()
		local n = tonumber(player:GetAttribute("TutorialDebugStep"))
		if n and RunService:IsStudio() then
			setStep(player, n)
		end
	end)
end

Players.PlayerAdded:Connect(onJoin)
for _, player in Players:GetPlayers() do
	task.spawn(onJoin, player)
end
Players.PlayerRemoving:Connect(function(player)
	local st = states[player]
	states[player] = nil
	if st then
		save(player, st)
	end
end)
game:BindToClose(function()
	for player, st in states do
		save(player, st)
	end
end)

-- The marked patch can be greened by other players (the world is shared): pick a new one when too little bare
-- ground is left in it. The water target follows the player to the nearest water.
-- (2026-12-16 play test) Also: a patch step whose player has run every water tool dry points the line at the nearest
-- water (TutNote) until a tool holds water again; a step with `arrive` is done on reaching water (the tool just
-- bought comes full, so its refill would only answer "full").
local function feetAtWater(player)
	local character = player.Character
	local root = rootOf(player)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then
		return false
	end
	local feet = root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
	local ok, near = pcall(Sources.near, feet, 4, { character })
	return ok and near and true or false
end

local function checkWater(player, st, def)
	if def.arrive and feetAtWater(player) then
		setStep(player, st.step + 1)
		return true
	end
	if def.target ~= "patch" then
		return false
	end
	local left = waterLeft(player)
	local dry = left ~= nil and left <= 0
	if dry and not st.dry then
		st.dry = true
		local root = rootOf(player)
		local water = waterNear(if root then root.Position else spawnPoint)
		if states[player] ~= st or not st.dry then
			return true -- the step moved on while the search ran
		end
		player:SetAttribute("TutNote", "dry")
		player:SetAttribute("TutRadius", 0)
		player:SetAttribute("TutTarget", water)
	elseif not dry and st.dry then
		publish(player, st) -- back to the patch (publish clears the note)
	end
	return st.dry == true
end

task.spawn(function()
	while true do
		task.wait(1)
		for player, st in states do
			local def = Config.Steps[st.step]
			if def and checkWater(player, st, def) then
				continue
			end
			def = Config.Steps[st.step]
			if def and def.target == "patch" and st.patch then
				local need = if def.id == "grow" then math.max(def.goal - st.count, 1) else 3
				if Restore.bareNear(st.patch.X, st.patch.Z, st.patchRadius or Config.PatchRadius) < need then
					if pickPatch(player, st) then
						publish(player, st)
					end
				end
			elseif def and def.target == "patch" and not st.patch then
				if pickPatch(player, st) then
					publish(player, st)
				end
			end
		end
	end
end)
