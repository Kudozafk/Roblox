-- DevPanel (server): the private admin panel (2027-01-02). Two accounts only (Admins). Only they receive the panel,
-- and every request is checked again here: the caller, the command (Rules), every value, the target and the rate.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Lighting = game:GetService("Lighting")
local TextService = game:GetService("TextService")

-- who may use it: Admins, and nothing else
local Admins = require(script.Parent.Admins)
local Rules = require(script.Parent.Rules)
local Log = require(script.Parent.Log)
local allowed = Admins.isAdmin

---------------------------------------------------------------------------------------------------
-- Helpers to reach the game's own systems (looked up lazily so the panel still works if one is missing)
---------------------------------------------------------------------------------------------------
local moduleCache = {}
local function mod(root, path)
	local key = root.Name .. ":" .. path
	local cached = moduleCache[key]
	if cached ~= nil then
		return cached or nil
	end
	local inst = root
	for _, name in string.split(path, ".") do
		inst = inst and inst:FindFirstChild(name)
	end
	local ok, result = false, nil
	if inst and inst:IsA("ModuleScript") then
		ok, result = pcall(require, inst)
	end
	moduleCache[key] = if ok then result else false
	return if ok then result else nil
end

local function Bag() return mod(ServerScriptService, "Kits.Items.Bag") end
local function ItemsConfig() return mod(ReplicatedStorage, "Shared.Kits.Items.Config") end
local function WaterConfig() return mod(ReplicatedStorage, "Shared.Water.Config") end
local function WaterTools() return mod(ServerScriptService, "Water.Tools") end
local function Artifacts() return mod(ServerScriptService, "Artifacts.ArtifactData") end
local function Scarabs() return mod(ServerScriptService, "Scarabs.ScarabData") end
local function IntroServer() return mod(ServerScriptService, "Intro.IntroServer") end
local function OutroServer() return mod(ServerScriptService, "Outro.OutroServer") end

local function numberIn(value, low, high)
	if type(value) ~= "number" or value ~= value then
		return nil
	end
	return math.clamp(value, low, high)
end

local function bodyOf(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return humanoid, root, character
end

local function groundAt(x, z)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local skip = {}
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(skip, p.Character)
		end
	end
	params.FilterDescendantsInstances = skip
	local hit = workspace:Raycast(Vector3.new(x, 1000, z), Vector3.new(0, -2000, 0), params)
	return hit and hit.Position.Y or nil
end

local function moveTo(player, position)
	local humanoid, root, character = bodyOf(player)
	if not (humanoid and root and character) or humanoid.Health <= 0 then
		return false
	end
	character:PivotTo(CFrame.new(position))
	root.AssemblyLinearVelocity = Vector3.zero
	return true
end

---------------------------------------------------------------------------------------------------
-- God mode
---------------------------------------------------------------------------------------------------
local godOn = setmetatable({}, { __mode = "k" })
local godHooked = setmetatable({}, { __mode = "k" })

local function setShield(character, on)
	local existing = character:FindFirstChild("DevPanelShield")
	if on and not existing then
		local ff = Instance.new("ForceField")
		ff.Name = "DevPanelShield"
		ff.Visible = false
		ff.Parent = character
	elseif not on and existing then
		existing:Destroy()
	end
end

local function hookGod(player)
	if godHooked[player] then
		return
	end
	godHooked[player] = true
	local function onCharacter(character)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if not humanoid then
			return
		end
		humanoid.HealthChanged:Connect(function(health)
			if godOn[player] and health > 0 and health < humanoid.MaxHealth then
				humanoid.Health = humanoid.MaxHealth
			end
		end)
		setShield(character, godOn[player] == true)
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
end

---------------------------------------------------------------------------------------------------
-- ACTIONS: each is function(admin, target, args) -> success, message
---------------------------------------------------------------------------------------------------
local actions = {}

-- Player ---------------------------------------------------------------------------------------
actions.heal = function(_, target)
	local humanoid = bodyOf(target)
	if not humanoid then return false, "No character" end
	humanoid.Health = humanoid.MaxHealth
	return true, `Healed {target.Name}`
end

actions.kill = function(_, target)
	local humanoid = bodyOf(target)
	if not humanoid then return false, "No character" end
	setShield(target.Character, false)
	local wasGod = godOn[target]
	godOn[target] = false
	humanoid.Health = 0
	godOn[target] = wasGod
	return true, `Killed {target.Name}`
end

actions.respawn = function(_, target)
	target:LoadCharacter()
	return true, `Respawned {target.Name}`
end

actions.god = function(_, target, args)
	hookGod(target)
	-- (2027-01-01) the panel has an ON and an OFF button: both used to toggle
	local on = if type(args.on) == "boolean" then args.on else not godOn[target]
	godOn[target] = on
	if target.Character then
		setShield(target.Character, on)
		local humanoid = bodyOf(target)
		if on and humanoid then humanoid.Health = humanoid.MaxHealth end
	end
	return true, `God mode {if on then "ON" else "OFF"} for {target.Name}`
end

actions.speed = function(_, target, args)
	local value = numberIn(args.value, 0, 500)
	local humanoid = bodyOf(target)
	if not value then return false, "Enter a number" end
	if not humanoid then return false, "No character" end
	humanoid.WalkSpeed = value
	return true, `{target.Name} walk speed = {value}`
end

actions.jump = function(_, target, args)
	local value = numberIn(args.value, 0, 500)
	local humanoid = bodyOf(target)
	if not value then return false, "Enter a number" end
	if not humanoid then return false, "No character" end
	humanoid.UseJumpPower = true
	humanoid.JumpPower = value
	return true, `{target.Name} jump power = {value}`
end

-- Teleport -------------------------------------------------------------------------------------
actions.tp_pos = function(_, target, args)
	local x, y, z = numberIn(args.x, -1e5, 1e5), numberIn(args.y, -1e5, 1e5), numberIn(args.z, -1e5, 1e5)
	if not (x and y and z) then return false, "Enter X, Y and Z" end
	if not moveTo(target, Vector3.new(x, y, z)) then return false, "No character" end
	return true, `Teleported {target.Name}`
end

actions.tp_area = function(_, target, args)
	local config = WaterConfig()
	if not (config and config.Areas and type(args.id) == "string") then return false, "Areas not available" end
	local area
	for _, entry in config.Areas.List do
		if entry.id == args.id then area = entry end
	end
	if not area then return false, "Unknown area" end
	local ground = groundAt(area.center.X, area.center.Y)
	local y = (ground or 100) + 4
	if not moveTo(target, Vector3.new(area.center.X, y, area.center.Y)) then return false, "No character" end
	return true, `Teleported {target.Name} to {area.name}`
end

actions.tp_to = function(admin, target)
	if target == admin then return false, "Pick another player as the target" end
	local _, root = bodyOf(target)
	if not root then return false, "Target has no character" end
	if not moveTo(admin, (root.CFrame * CFrame.new(0, 0, 4)).Position) then return false, "No character" end
	return true, `Went to {target.Name}`
end

actions.bring = function(admin, target)
	if target == admin then return false, "Pick another player as the target" end
	local _, root = bodyOf(admin)
	if not root then return false, "You have no character" end
	if not moveTo(target, (root.CFrame * CFrame.new(0, 0, -4)).Position) then return false, "Target has no character" end
	return true, `Brought {target.Name}`
end

-- (2026-12-27 owner) The pre-game lobby floating in the sky. Desert servers keep it in ServerStorage (Lobby.Run) until
-- this button asks for it. It is for looking around: its party springs only work on a real lobby server.
local wentFrom = setmetatable({}, { __mode = "k" }) -- [player] = where they stood in the desert

local function skyLobby()
	local lobby = workspace:FindFirstChild("Lobby")
	if lobby then return lobby end
	lobby = game:GetService("ServerStorage"):FindFirstChild("Lobby")
	if not lobby then return nil end
	lobby.Parent = workspace
	require(game:GetService("ServerScriptService").Lobby.Ground).pour(lobby) -- its dunes and water, as on a lobby server
	return lobby
end

-- Far moves: load the place on their screen first and hold them still, so they do not fall through it.
local function farMove(player, position)
	local _, root = bodyOf(player)
	if not root then return false end
	pcall(player.RequestStreamAroundAsync, player, position, 5)
	if not moveTo(player, position) then return false end
	root.Anchored = true
	task.delay(1.5, function()
		if root.Parent then root.Anchored = false end
	end)
	return true
end

actions.tp_lobby = function(_, target)
	local humanoid, root = bodyOf(target)
	if not root then return false, "No character" end
	if humanoid.SeatPart then return false, "Get off the camel first" end
	local lobby = skyLobby()
	local spawn = lobby and lobby:FindFirstChildWhichIsA("SpawnLocation", true)
	if not spawn then return false, "Lobby not found" end
	local from = root.Position
	if (from - spawn.Position).Magnitude > 1000 then wentFrom[target] = from end
	if not farMove(target, spawn.Position + Vector3.new(0, 4, 0)) then return false, "No character" end
	return true, `{target.Name} is in the sky lobby`
end

actions.tp_desert = function(_, target)
	local back = wentFrom[target]
	if not back then
		local ground = groundAt(0, 0)
		back = Vector3.new(0, (ground or 100) + 4, 0)
	end
	if not farMove(target, back + Vector3.new(0, 1, 0)) then return false, "No character" end
	return true, `{target.Name} is back in the desert`
end

-- World ----------------------------------------------------------------------------------------
actions.time = function(_, _, args)
	local hour = numberIn(args.hour, 0, 24)
	if not hour then return false, "Enter an hour from 0 to 24" end
	Lighting.ClockTime = hour
	return true, `Time of day set to {hour}`
end

-- (2026-12-27 owner) stop / start the day-night clock (Atmosphere reads the Workspace attribute ClockFrozen)
actions.freeze_time = function()
	local frozen = not workspace:GetAttribute("ClockFrozen")
	workspace:SetAttribute("ClockFrozen", frozen)
	return true, `Clock {if frozen then "FROZEN" else "running"} at {string.format("%.1f", Lighting.ClockTime)}`
end

-- (2026-12-27 owner) set the weather by hand: Clear, Sandstorm or Heatwave. It stays until changed.
local WEATHERS = { Clear = true, Sandstorm = true, Heatwave = true }
actions.weather = function(_, _, args)
	if type(args.kind) ~= "string" or not WEATHERS[args.kind] then return false, "Unknown weather" end
	workspace:SetAttribute("Weather", args.kind)
	return true, `Weather set to {args.kind}`
end

-- Scout Goggles (2027-01-01 owner) -------------------------------------------------------------
-- args: path ("Core" or "Storm"). One tier up; after the last one back to none. Gives the goggles too.
actions.goggles_tier = function(_, target, args)
	local gear = mod(ReplicatedStorage, "Shared.Gear.GearConfig")
	local def = gear and type(args.path) == "string" and args.path ~= "Order" and gear.Upgrades.ScoutGoggles[args.path]
	if not def then return false, "Unknown upgrade" end
	target:SetAttribute("Owns_ScoutGoggles", true)
	local level = (gear.level(target, "ScoutGoggles", args.path) + 1) % (#def.costs + 1)
	target:SetAttribute("Up_ScoutGoggles_" .. args.path, level)
	return true, `{def.label}: tier {level} ({def.now[level]})`
end
actions.goggles_ping = function(_, target)
	local gear = mod(ServerScriptService, "Gear.GearServer")
	if not gear then return false, "Gear not found" end
	local ok = gear.ping(target)
	return ok, if ok then "Artifacts shown" else "No artifact mound within reach of the goggles"
end

-- Coins ----------------------------------------------------------------------------------------
actions.coins_add = function(_, target, args)
	local amount = numberIn(args.amount, -1e9, 1e9)
	if not amount then return false, "Enter a number" end
	local now = math.max(0, (target:GetAttribute("Coins") or 0) + math.floor(amount))
	target:SetAttribute("Coins", now)
	return true, `{target.Name} now has {now} coins`
end

actions.coins_set = function(_, target, args)
	local amount = numberIn(args.amount, 0, 1e12)
	if not amount then return false, "Enter a number" end
	target:SetAttribute("Coins", math.floor(amount))
	return true, `{target.Name} now has {math.floor(amount)} coins`
end

-- Items kit ------------------------------------------------------------------------------------
local function itemArgs(args)
	local config, bag = ItemsConfig(), Bag()
	if not (config and bag) then return nil, "Items kit not found" end
	if type(args.id) ~= "string" or not config.Items[args.id] then return nil, "Pick an item first" end
	return { config = config, bag = bag, id = args.id }
end

actions.item_give = function(_, target, args)
	local info, problem = itemArgs(args)
	if not info then return false, problem end
	local amount = numberIn(args.amount, 1, 999)
	if not amount then return false, "Enter an amount" end
	amount = math.floor(amount)
	local fit = info.bag.give(target, info.id, amount, "dev", nil)
	if fit == 0 then return false, `No room for {info.id}` end
	return true, `Gave {target.Name} {fit} x {info.id}`
end

actions.item_take = function(_, target, args)
	local info, problem = itemArgs(args)
	if not info then return false, problem end
	local amount = numberIn(args.amount, 1, 999)
	if not amount then return false, "Enter an amount" end
	local count = math.min(info.bag.count(target, info.id), math.floor(amount))
	if count <= 0 then return false, `{target.Name} has no {info.id}` end
	info.bag.take(target, info.id, count)
	return true, `Took {count} x {info.id} from {target.Name}`
end

actions.item_clear = function(_, target)
	local config, bag = ItemsConfig(), Bag()
	if not (config and bag) then return false, "Items kit not found" end
	local cleared = 0
	for id in config.Items do
		local held = bag.count(target, id)
		if held > 0 then
			bag.take(target, id, held)
			cleared += 1
		end
	end
	return true, `Cleared {cleared} item types from {target.Name}`
end

-- Water system ---------------------------------------------------------------------------------
-- every tool, also the ones not in hand (the game's own refill fills only the held one)
local function fillAll(tools, target)
	local list = tools.list(target)
	for _, tool in list do
		tool:SetAttribute("Water", tool:GetAttribute("Capacity") or 0)
	end
	return #list
end

actions.water_refill = function(_, target)
	local tools = WaterTools()
	if not tools then return false, "Water system not found" end
	if fillAll(tools, target) == 0 then return false, `{target.Name} has no water tool` end
	return true, `Refilled all of {target.Name}'s water`
end

local function giveWaterTool(target, id, def)
	if def.rideOnly then return end -- the camel's water only exists on the camel
	target:SetAttribute("Owns_" .. id, true)
	if def.item then
		local bag = Bag()
		if bag then
			if bag.count(target, def.item) == 0 then
				bag.give(target, def.item, 1, "dev", nil)
			end
		end
	else
		local tools = WaterTools()
		if tools then tools.give(target, id) end
	end
end

actions.water_give = function(_, target, args)
	local config = WaterConfig()
	if not config or type(args.id) ~= "string" or not config.Tools[args.id] then return false, "Unknown tool" end
	giveWaterTool(target, args.id, config.Tools[args.id])
	return true, `Gave {target.Name} the {config.Tools[args.id].display}`
end

actions.water_give_all = function(_, target)
	local config = WaterConfig()
	if not config then return false, "Water system not found" end
	for id, def in config.Tools do
		giveWaterTool(target, id, def)
	end
	return true, `Gave {target.Name} every water tool`
end

local function setUpgrades(target, level)
	local config, tools = WaterConfig(), WaterTools()
	if not (config and tools) then return false end
	for id in config.Tools do
		for stat in config.Upgrades.Stats do
			target:SetAttribute(`Up_{id}_{stat}`, level)
		end
	end
	tools.refreshCapacity(target)
	return true
end

actions.upgrades_max = function(_, target)
	local config = WaterConfig()
	if not (config and setUpgrades(target, config.Upgrades.MaxLevel)) then return false, "Water system not found" end
	local tools = WaterTools()
	if tools then tools.refill(target, true) end
	return true, `Maxed every tool upgrade for {target.Name}`
end

actions.upgrades_reset = function(_, target)
	if not setUpgrades(target, 0) then return false, "Water system not found" end
	return true, `Reset tool upgrades for {target.Name}`
end

-- Artifacts (2026-12-28 owner) ----------------------------------------------------------------
-- The game reads artifacts from the player's attributes (ArtifactData), so the scarabs, the shrine and the tent's shelf
-- follow by themselves.
local function artifactsOf(target)
	local data = Artifacts()
	if not data then return nil, "Artifacts not found" end
	-- before the save is in, what it holds would be added on top
	if target:GetAttribute("DataLoaded") ~= true then return nil, `{target.Name}'s save is still loading` end
	return data
end

local function addArtifact(data, target, artifact)
	local most = if data.rarity[artifact.rarity].once then 1 else 99 -- one of a kind: never two
	local held = data.held(target, artifact.id)
	if held >= most then return false end
	target:SetAttribute("Art_" .. artifact.id, held + 1)
	return true
end

-- what the panel lists (the second value is a table here, not a message)
actions.artifact_list = function()
	local data = Artifacts()
	if not data then return false, "Artifacts not found" end
	local list = {}
	for _, artifact in data.Artifacts do
		table.insert(list, { id = artifact.id, name = artifact.name, rarity = artifact.rarity })
	end
	return true, list
end

actions.artifact_add = function(_, target, args)
	local data, problem = artifactsOf(target)
	if not data then return false, problem end
	local artifact = type(args.id) == "string" and data.byId[args.id]
	if not artifact then return false, "Unknown artifact" end
	if not addArtifact(data, target, artifact) then return false, `{target.Name} cannot carry another {artifact.name}` end
	return true, `{target.Name} now carries {data.held(target, artifact.id)} x {artifact.name}`
end

-- one off what they carry; with none carried, one that was sold comes off the tent's shelf
actions.artifact_remove = function(_, target, args)
	local data, problem = artifactsOf(target)
	if not data then return false, problem end
	local artifact = type(args.id) == "string" and data.byId[args.id]
	if not artifact then return false, "Unknown artifact" end
	local held = data.held(target, artifact.id)
	if held > 0 then
		target:SetAttribute("Art_" .. artifact.id, held - 1)
		return true, `{target.Name} now carries {held - 1} x {artifact.name}`
	elseif data.onShelf(target, artifact.id) then
		target:SetAttribute("Shelf_" .. artifact.id, nil)
		return true, `{artifact.name} is off {target.Name}'s shelf`
	end
	return false, `{target.Name} has no {artifact.name}`
end

actions.artifact_add_all = function(_, target)
	local data, problem = artifactsOf(target)
	if not data then return false, problem end
	for _, artifact in data.Artifacts do
		addArtifact(data, target, artifact)
	end
	return true, `Gave {target.Name} one of every artifact`
end

actions.artifact_remove_all = function(_, target)
	local data, problem = artifactsOf(target)
	if not data then return false, problem end
	for _, artifact in data.Artifacts do
		target:SetAttribute("Art_" .. artifact.id, 0)
	end
	return true, `{target.Name} carries no artifacts now (the shelf and the scarabs stay)`
end

-- like a new player: nothing carried, an empty shelf, every scarab locked again
actions.artifact_reset = function(_, target)
	local data, problem = artifactsOf(target)
	if not data then return false, problem end
	for _, artifact in data.Artifacts do
		target:SetAttribute("Art_" .. artifact.id, 0)
		target:SetAttribute("Shelf_" .. artifact.id, nil)
	end
	local scarabs = Scarabs()
	if scarabs then scarabs.wipe(target) end
	return true, `{target.Name}'s artifacts, shelf and scarabs are reset`
end

-- Discovery scenes (2027-01-01 owner): shows what plays when somebody digs up an artifact, without digging. Only the scene:
-- nothing goes into the bag, nothing is saved, no scarab opens, and nobody else sees it. The nameplate says it is a preview.
local function Finds() return mod(ReplicatedStorage, "Shared.Artifacts.FindConfig") end
local FIND_ORDER = { "Common", "Uncommon", "Rare", "Legendary", "OneOfAKind" }
local findNext = {} -- [rarity] = which of its artifacts comes next, so every press shows another one
local findRun = setmetatable({}, { __mode = "k" }) -- [player] = the "play all" that runs; a new press ends it
local sand = RaycastParams.new()
sand.FilterType = Enum.RaycastFilterType.Include
sand.FilterDescendantsInstances = { workspace.Terrain }

local function showFind(target, artifact)
	local data = Artifacts()
	local humanoid, root = bodyOf(target)
	if not root or humanoid.Health <= 0 then return false, "No character" end
	if target:GetAttribute("InIntro") == true or target:GetAttribute("OnTitle") == true then return false, "Press PLAY on the title first" end
	if humanoid.Sit or humanoid.SeatPart then return false, "Get off your ride first" end
	local spots = workspace:FindFirstChild("DigSpots")
	for _, spot in if spots then spots:GetChildren() else {} do
		if spot:GetAttribute("Digger") == target.UserId then return false, `{target.Name} is digging right now` end
	end
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = if look.Magnitude > 0.1 then look.Unit else Vector3.zAxis
	local hit = workspace:Raycast(root.Position + look * 4.3 + Vector3.new(0, 4, 0), Vector3.new(0, -13, 0), sand) -- as far away as a dug mound
	if not hit then return false, "Stand on open sand first" end
	local rarity = data.rarity[artifact.rarity]
	ReplicatedStorage.ArtifactEvents.Found:FireClient(target, "mine", { id = artifact.id, name = artifact.name, model = artifact.model, rarity = rarity.id, rarityName = rarity.name, price = rarity.price, position = hit.Position, preview = true })
	return true, `Showing {artifact.name} ({rarity.name}) to {target.Name}`
end
local function nextOf(rarity)
	local list = {}
	for _, artifact in Artifacts().Artifacts do
		if artifact.rarity == rarity then table.insert(list, artifact) end
	end
	local i = (findNext[rarity] or 0) % math.max(#list, 1) + 1
	findNext[rarity] = i
	return list[i]
end

-- args: rarity (the next artifact of it) or id (this one)
actions.find_show = function(_, target, args)
	local data = Artifacts()
	if not (data and Finds()) then return false, "Artifacts not found" end
	local artifact
	if type(args.id) == "string" then
		artifact = data.byId[args.id]
	elseif table.find(FIND_ORDER, args.rarity) then
		artifact = nextOf(args.rarity)
	end
	if not artifact then return false, "Unknown artifact" end
	findRun[target] = nil
	return showFind(target, artifact)
end

-- all five, one after another
actions.find_show_all = function(_, target)
	local config = Finds()
	if not (Artifacts() and config) then return false, "Artifacts not found" end
	local run = {}
	findRun[target] = run
	local ok, why = showFind(target, nextOf(FIND_ORDER[1]))
	if not ok then return false, why end
	task.spawn(function()
		for i = 2, #FIND_ORDER do
			task.wait(config.Rarity[FIND_ORDER[i - 1]].seconds + 3)
			if findRun[target] ~= run or not target.Parent or not showFind(target, nextOf(FIND_ORDER[i])) then return end
		end
	end)
	return true, `Showing all five rarities to {target.Name}`
end

-- Area celebration (2026-12-30 owner): plays the 100% show for everyone. Nothing is restored, paid or saved.
actions.area_show = function(_, _, args)
	local config = WaterConfig()
	if not (config and type(args.id) == "string") then return false, "Areas not available" end
	local area = if config.Areas.Oasis.id == args.id then config.Areas.Oasis else nil
	for _, entry in config.Areas.List do
		if entry.id == args.id then area = entry end
	end
	if not area then return false, "Unknown area" end
	ReplicatedStorage.WaterEvents.Feedback:FireAllClients("areaFull", area.id, true)
	return true, `Playing the 100% show for {area.name}`
end

-- Milestone rewards (2027-01-01 owner): the target sees and gets everything of one milestone. Nothing is marked as reached; the cloak
-- is a loan until they leave.
local function Milestones() return mod(ServerScriptService, "Milestones") end
actions.mile_try = function(_, target, args)
	local miles = Milestones()
	if not (miles and type(args.at) == "number" and miles.try(target, args.at)) then return false, "Unknown milestone" end
	return true, `{target.Name} got the {args.at}% rewards (test only)`
end
actions.mile_stop = function(_, target)
	local miles = Milestones()
	if not miles then return false, "Milestones not found" end
	miles.stop(target)
	return true, `Reward timers of {target.Name} are off`
end
actions.cloak_toggle = function(_, target)
	local on = target:GetAttribute("Test_WaterCloak") ~= true
	target:SetAttribute("Test_WaterCloak", if on then true else nil)
	return true, `Test cloak {if on then "ON" else "OFF"} for {target.Name}{if not on and target:GetAttribute("Owns_WaterCloak") then " (they own it, so it stays)" else ""}`
end

-- Passes and boosts (2026-12-30 owner): lends or takes a game pass, and starts or stops a boost, on this server only.
-- Nothing is bought; a pass really owned comes back on the next join.
local function Monetization() return mod(ReplicatedStorage, "Shared.Monetization") end
local function Boosts() return mod(ServerScriptService, "Boosts") end
actions.pass_toggle = function(_, target, args)
	local money = Monetization()
	local pass = money and type(args.id) == "string" and money.Passes[args.id]
	if not pass then return false, "Unknown pass" end
	local on = not money.owns(target, args.id)
	target:SetAttribute("Pass_" .. args.id, on)
	return true, `{target.Name} {if on then "HAS" else "does NOT have"} the {pass.name} pass (test only)`
end
actions.boost_toggle = function(_, target, args)
	local money, boosts = Monetization(), Boosts()
	local def = money and boosts and type(args.id) == "string" and money.Boosts[args.id]
	if not def then return false, "Unknown boost" end
	if money.boostLeft(target, args.id) > 0 then
		boosts.stop(target, args.id)
		return true, `{def.name} is OFF for {target.Name}`
	end
	boosts.give(target, args.id)
	return true, `{def.name} is ON for {target.Name} ({def.seconds // 60} minutes)`
end

-- Thunder Cloud (2026-12-30 owner): one more bottle, or the 15 minute wait skipped
local function Storm() return mod(ReplicatedStorage, "Shared.ThunderBottle") end
actions.storm_give = function(_, target)
	local storm = Storm()
	if not storm then return false, "Thunder Cloud not available" end
	local list = storm.decode(target:GetAttribute("ThunderBottles"))
	if #list >= storm.MAX then return false, `{target.Name} already has {storm.MAX}` end
	table.insert(list, storm.take(target))
	target:SetAttribute("ThunderBottles", storm.encode(list))
	return true, `{target.Name} has {#list} Thunder Cloud(s)`
end
actions.storm_ready = function(_, target)
	target:SetAttribute("StormReadyAt", nil)
	return true, `{target.Name} can use a Thunder Cloud now`
end

-- Intro cutscene (2026-12-29 owner) -----------------------------------------------------------
-- Both work on the person who pressed the button only, never on a target. Neither shows anything during the film.
local introPressed = setmetatable({}, { __mode = "k" })
local function introTurn(admin) -- on top of the panel's own limit
	local now = os.clock()
	if now - (introPressed[admin] or -math.huge) < 1 then return false end
	introPressed[admin] = now
	return true
end

-- plays it in full, just like a first-time player sees it; the first-time flag stays as it is
actions.intro_play = function(admin)
	if not introTurn(admin) then return false, "Too fast" end
	local intro = IntroServer()
	if not intro then return false, "Intro not found" end
	local ok, why = intro.play(admin, false)
	return ok, if ok then "Playing the intro" else why
end

actions.intro_reset = function(admin)
	if not introTurn(admin) then return false, "Too fast" end
	local intro = IntroServer()
	if not intro then return false, "Intro not found" end
	local ok, why = intro.setSeen(admin, false)
	return ok, if ok then "First-time flag cleared: the intro plays on your next join" else why
end

-- Outro cutscene (2026-12-30 owner): the ending, for the person who pressed the button only. In an unfinished world their screen
-- paints the land green for the film; nothing in the world changes.
actions.outro_play = function(admin)
	if not introTurn(admin) then return false, "Too fast" end
	local outro = OutroServer()
	if not outro then return false, "Outro not found" end
	local ok, why = outro.play(admin, false)
	return ok, if ok then "Playing the outro" else why
end

actions.outro_reset = function(admin)
	if not introTurn(admin) then return false, "Too fast" end
	local outro = OutroServer()
	if not outro then return false, "Outro not found" end
	local ok, why = outro.setSeen(admin, false)
	return ok, if ok then "Ending cleared: it plays again when you join this world at 100%" else why
end

-- FreshStartRun (2027-01-01 owner) ----------------------------------------------------------
-- A real reset of the presser's own save (coins, tools, worlds, artifacts, tutorial, intro). Never a target's.
-- Game passes and the HUD layout stay. The panel asks for a second press.
actions.freshstartrun = function(admin)
	local data = mod(ServerScriptService, "Water.PlayerData")
	if not data then return false, "PlayerData not found" end
	local done, why = data.freshStart(admin)
	if not done then return false, why end
	admin:SetAttribute("FreshStart", true) -- Tutorial writes nothing more for them
	local note = ""
	if not require(ServerScriptService.TestMode).fresh() then
		local ok = pcall(function()
			game:GetService("DataStoreService"):GetDataStore("Tutorial_V1"):RemoveAsync(tostring(admin.UserId))
		end)
		if not ok then note = " (the tutorial step could not be cleared)" end
	end
	task.delay(2, function()
		if admin.Parent then admin:Kick("Fresh start done. Join again to play as a new player.") end
	end)
	return true, "Fresh start done, rejoin to begin" .. note
end

-- Admin extras (2027-01-02) --------------------------------------------------------------------
actions.speed_reset = function(_, target)
	local humanoid = bodyOf(target)
	if not humanoid then return false, "No character" end
	local starter = game:GetService("StarterPlayer")
	humanoid.WalkSpeed = starter.CharacterWalkSpeed
	humanoid.JumpPower = starter.CharacterJumpPower
	humanoid.JumpHeight = starter.CharacterJumpHeight
	humanoid.UseJumpPower = starter.CharacterUseJumpPower
	return true, `{target.Name} walks and jumps normally`
end

-- the admin's own flight: the panel on their screen moves them while this attribute is on
actions.fly = function(admin, _, args)
	local humanoid = bodyOf(admin)
	if args.on and (not humanoid or humanoid.SeatPart) then return false, "Get off your ride first" end
	admin:SetAttribute("AdminFly", if args.on then true else nil)
	return true, `Flight {if args.on then "ON" else "OFF"}`
end

-- the game's own endless water (the Auto Refill pass), lent to the admin on this server only
local lentWater = setmetatable({}, { __mode = "k" })
actions.infinite_water = function(admin, _, args)
	if args.on then
		if not lentWater[admin] then
			lentWater[admin] = { was = admin:GetAttribute("Pass_AutoRefill") }
		end
		admin:SetAttribute("Pass_AutoRefill", true)
		local tools = WaterTools()
		if tools then fillAll(tools, admin) end
	elseif lentWater[admin] then
		admin:SetAttribute("Pass_AutoRefill", lentWater[admin].was)
		lentWater[admin] = nil
	end
	return true, `Endless water {if args.on then "ON" else "OFF"} (this visit only)`
end

actions.water_set = function(_, target, args)
	local tools = WaterTools()
	if not tools then return false, "Water system not found" end
	local list = tools.list(target)
	if #list == 0 then return false, `{target.Name} has no water tool` end
	for _, tool in list do
		tool:SetAttribute("Water", (tool:GetAttribute("Capacity") or 0) * args.percent / 100)
	end
	return true, `{target.Name}'s water is at {math.floor(args.percent)}%`
end

actions.coins_take = function(_, target, args)
	local now = math.max(0, (target:GetAttribute("Coins") or 0) - args.amount)
	target:SetAttribute("Coins", now)
	return true, `{target.Name} now has {now} coins`
end

actions.boost_give = function(_, target, args)
	local money, boosts = Monetization(), Boosts()
	local def = money and boosts and money.Boosts[args.id]
	if not def then return false, "Unknown boost" end
	if not boosts.give(target, args.id, args.minutes * 60) then return false, "That player left" end
	return true, `{def.name}: +{args.minutes} min for {target.Name}`
end

-- restores real ground with the game's own water (plants grow as usual). It pays no coins and leaves the
-- restored-cells number as it was, so the all-time board is not filled by tests. The ground stays in the world.
local function wet(target, position, radius)
	local restore = mod(ServerScriptService, "Water.Restore")
	local cells = target:GetAttribute("StatCells") or 0
	local added = restore.water(position, radius, target, true)
	target:SetAttribute("StatCells", cells)
	return added
end

actions.restore_here = function(_, target, args)
	local _, root = bodyOf(target)
	if not root then return false, "No character" end
	if not mod(ServerScriptService, "Water.Restore") then return false, "Restore system not found" end
	local added = wet(target, root.Position, args.radius)
	if added == 0 then return false, "No bare ground there" end
	return true, `Restored {added} patches of ground around {target.Name}`
end

local restoring = false -- one whole-land restore at a time, for both admins
actions.restore_area = function(_, target, args)
	local config = WaterConfig()
	local restore = mod(ServerScriptService, "Water.Restore")
	if not (config and restore) then return false, "Restore system not found" end
	if restoring then return false, "A land restore is already running" end
	local area
	for _, entry in config.Areas.List do
		if entry.id == args.id then area = entry end
	end
	if not (area and area.polygon) then return false, "Unknown area" end
	local low, high = Vector2.new(math.huge, math.huge), Vector2.new(-math.huge, -math.huge)
	for _, point in area.polygon do
		low, high = low:Min(point), high:Max(point)
	end
	local AreaMap = require(ReplicatedStorage.Shared.Water.AreaMap)
	restoring = true
	local ok, result = pcall(function()
		local added, spots, looked = 0, 0, 0
		for x = low.X, high.X, 16 do
			for z = low.Y, high.Y, 16 do
				if not target.Parent then return added end
				looked += 1
				if AreaMap.at(x, z) == area and restore.bareNear(x, z, 12) > 0 then
					added += wet(target, Vector3.new(x, 0, z), 12)
					spots += 1
					if spots % 2 == 0 then task.wait(0.1) end
				elseif looked % 200 == 0 then
					task.wait()
				end
				if spots >= 2000 then return added end
			end
		end
		return added
	end)
	restoring = false
	if not ok then error(result) end
	return true, `Restored {result} patches in {area.name}`
end

local notice = ReplicatedStorage:FindFirstChild("AdminNotice")
if not notice then
	notice = Instance.new("RemoteEvent")
	notice.Name = "AdminNotice"
	notice.Parent = ReplicatedStorage
end
-- a message on every screen in THIS server; Roblox's text filter runs first, as it must for typed words
actions.announce = function(admin, _, args)
	if not args.text:match("%S") then return false, "Type a message" end
	local ok, clean = pcall(function()
		return TextService:FilterStringAsync(args.text, admin.UserId, Enum.TextFilterContext.PublicChat):GetNonChatStringForBroadcastAsync()
	end)
	if not ok then return false, "The text filter did not answer, nothing was sent" end
	notice:FireAllClients(clean)
	return true, "Sent to everyone in this server"
end

actions.log = function()
	return true, Log.recent(60)
end

---------------------------------------------------------------------------------------------------
-- Remote
---------------------------------------------------------------------------------------------------
local remote = ReplicatedStorage:FindFirstChild("DevPanelRemote")
if not remote then
	remote = Instance.new("RemoteFunction")
	remote.Name = "DevPanelRemote"
	remote.Parent = ReplicatedStorage
end

local BURST, REFILL = 20, 5 -- each admin: 20 requests at once, then 5 a second
local buckets = setmetatable({}, { __mode = "k" })
local cooling = setmetatable({}, { __mode = "k" }) -- [player] = { [action] = when it may run again }
local seen = setmetatable({}, { __mode = "k" }) -- [player] = request ids already handled
local refusedAt = setmetatable({}, { __mode = "k" })

local function withinRate(player)
	local now = os.clock()
	local bucket = buckets[player] or { left = BURST, at = now }
	buckets[player] = bucket
	bucket.left = math.min(BURST, bucket.left + (now - bucket.at) * REFILL)
	bucket.at = now
	if bucket.left < 1 then return false end
	bucket.left -= 1
	return true
end

-- only the values the rule names, each of the right type and inside its range; anything else refuses the request
local function checked(rule, args)
	if args == nil then args = {} end
	if type(args) ~= "table" then return nil, "Bad values" end
	local shape, clean = rule.args or {}, {}
	for key in args do
		if key ~= "confirm" and not shape[key] then return nil, "Unexpected value" end
	end
	for key, want in shape do
		local value = args[key]
		if value == nil then
			if not want.optional then return nil, `Enter {key}` end
		elseif type(value) ~= want.type then
			return nil, `Bad {key}`
		elseif want.type == "number" then
			if value ~= value or value < want.min or value > want.max or (want.int and value % 1 ~= 0) then
				return nil, `{key} must be {if want.int then "a whole number " else ""}from {want.min} to {want.max}`
			end
		elseif want.type == "string" then
			if #value > want.len or not utf8.len(value) or (want.oneOf and not table.find(want.oneOf, value)) then return nil, `Bad {key}` end
		end
		clean[key] = value
	end
	return clean
end

local function describe(args)
	local parts = {}
	for key, value in args do
		table.insert(parts, `{key}={tostring(value)}`)
	end
	table.sort(parts)
	return table.concat(parts, " ")
end

-- writes the target's save now and says what really happened
local function persist(target)
	local data = mod(ServerScriptService, "Water.PlayerData")
	if not data then return false end
	for _ = 1, 6 do
		if not target.Parent then return false end
		local ok, wrote = pcall(data.save, target, false)
		if ok and wrote then return true, data.inMemory() end
		task.wait(1.5) -- an autosave may be running
	end
	return false
end

local function handle(player, action, targetId, args, requestId)
	if not allowed(player) then
		local now = os.clock()
		if now - (refusedAt[player] or -math.huge) > 5 then -- a flood cannot push the real entries out
			refusedAt[player] = now
			Log.add(player, action, nil, "", "rejected", "not an admin")
		end
		return false, "Not authorized"
	end
	local function refuse(reason, target)
		Log.add(player, action, target, "", "rejected", reason)
		return false, reason
	end
	if not withinRate(player) then return false, "Too fast, wait a moment" end
	if type(action) ~= "string" then return refuse("Bad request") end
	local rule, fn = Rules[action], actions[action]
	if not (rule and fn) then return refuse("Unknown command") end
	local clean, problem = checked(rule, args)
	if not clean then return refuse(problem) end

	local targets = { player }
	if rule.selfOnly or targetId == nil then
		targets = { player }
	elseif targetId == "all" then
		if not rule.everyone then return refuse("This one cannot be used on everyone") end
		targets = Players:GetPlayers()
	elseif type(targetId) == "number" then
		local target = Players:GetPlayerByUserId(targetId)
		if not target then return refuse("That player left", targetId) end
		targets = { target }
	else
		return refuse("Bad target")
	end

	local now = os.clock()
	local waits = cooling[player] or {}
	cooling[player] = waits
	if rule.cooldown and now < (waits[action] or 0) then return refuse("Wait a few seconds for this one") end
	local wide = targetId == "all" and rule.everyone
	if (rule.saves or rule.confirm or wide) and not (type(args) == "table" and args.confirm == true) then
		local who = if wide then "EVERYONE in this server" else targets[1].Name
		local what = if rule.saves then `SAVED for good: {action} for {who}. Do it?` else `{action} for {who}. Do it?`
		if action == "restore_here" or action == "restore_area" then
			what = `This land stays restored in the world's save ({who}). Do it?`
		end
		return false, what, "confirm"
	end

	if type(requestId) == "string" and #requestId <= 40 then
		local ids = seen[player] or {}
		seen[player] = ids
		if table.find(ids, requestId) then return refuse("Already done") end
		table.insert(ids, requestId)
		if #ids > 60 then table.remove(ids, 1) end
	end
	waits[action] = now + (rule.cooldown or 0)

	local data = mod(ServerScriptService, "Water.PlayerData")
	local done, last, answer = 0, "", nil
	for _, target in targets do
		local success, message
		if rule.saves and not (data and data.isLoaded(target)) then
			success, message = false, `{target.Name}'s save is not loaded, nothing changed`
		else
			local ok, a, b = pcall(fn, player, target, clean)
			if ok then
				success, message = a, b
			else
				warn(`[Admin] {action} errored: {a}`)
				success, message = false, "Server error (see Output)"
			end
		end
		answer = message
		local state = if success then "ok" else "failed"
		local reason = if success then nil else tostring(message)
		if success and rule.saves then
			-- restored ground is written into the world owner's save, not the target's
			local keeper = target
			if action == "restore_here" or action == "restore_area" then
				keeper = nil
				for _, other in Players:GetPlayers() do
					if data.ownsWorld(other) then keeper = other end
				end
			end
			local saved, memory = false, false
			if keeper then saved, memory = persist(keeper) end
			if saved then
				message ..= if memory then " (saved in test memory only)" else " (saved)"
			else
				message ..= " (NOT CONFIRMED SAVED: it is on now, the next autosave will try again)"
				reason = "save not confirmed"
			end
			answer = message
		end
		if not rule.quiet then
			Log.add(player, action, target.UserId, describe(clean), state, reason)
		end
		if success then done += 1 end
		last = message
	end
	if #targets > 1 then
		return done == #targets, `{done} of {#targets} players. {tostring(last)}`
	end
	return done == 1, answer
end
remote.OnServerInvoke = handle

---------------------------------------------------------------------------------------------------
-- Give the panel UI only to allowed players
---------------------------------------------------------------------------------------------------
local template = script.Parent:WaitForChild("Client")

local function grant(player)
	if not allowed(player) then return end
	local gui = player:WaitForChild("PlayerGui", 30)
	if gui and not gui:FindFirstChild("DevPanelClient") then
		local copy = template:Clone()
		copy.Name = "DevPanelClient"
		copy.Parent = gui
	end
end

-- (2026-12-27) a respawn clears the panel's script out of PlayerGui (its buttons went dead): give it again
local function watch(player)
	player.CharacterAdded:Connect(function()
		task.wait(0.5)
		grant(player)
	end)
end
Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do
	watch(player)
end
Players.PlayerAdded:Connect(grant)
for _, player in Players:GetPlayers() do
	task.spawn(grant, player)
end
