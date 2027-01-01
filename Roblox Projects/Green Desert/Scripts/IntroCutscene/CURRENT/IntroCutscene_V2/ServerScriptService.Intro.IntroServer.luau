-- IntroServer: decides who sees the first-time story cutscene, and remembers it (2026-12-29, owner's "Intro cutscene" brief).
-- The flag is the player attribute IntroSeen, kept in the player's own save (Water.PlayerData, data.introSeen). A player whose
-- save says it was not seen gets IntroDue = true once the save has loaded; their screen then answers "ready" when they walk
-- into the world, and the server starts it. IntroSeen is set only by a finish that came late enough to be true. Leaving
-- halfway, an error or a stop leave the flag as it was, so the next join plays it in full again. A save that could not be
-- loaded never plays it (nobody could tell if it was seen).
-- While it plays the player's body is anchored and holds no tool (InIntro = true); every other player goes on as normal.
-- Remote ReplicatedStorage.IntroEvents.Intro: client to server "ready", "finished", "skipped", "failed"; server to client "play", "stop".
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared:WaitForChild("Intro"):WaitForChild("IntroConfig"))
local PlayerData = require(ServerScriptService:WaitForChild("Water"):WaitForChild("PlayerData"))

local Intro = {}
local PACKAGE = "IntroPackage"
local remote
local showing = {} -- [player] = { started, first, links }
local tried = setmetatable({}, { __mode = "k" }) -- first-time plays given this visit
local lastWord = setmetatable({}, { __mode = "k" })

-- ---------- the set: the kit's own models and clean copies of what stands on the map ----------
local kit, kitCount
local DROP = { "LuaSourceContainer", "ProximityPrompt", "ValueBase", "Sound", "WrapTarget", "NoCollisionConstraint", "ClickDetector", "SurfaceGui" }
local function clean(source, name, fixed)
	local copy = source:Clone()
	copy.Name = name
	for _, d in copy:GetDescendants() do
		for _, tag in d:GetTags() do
			d:RemoveTag(tag)
		end
		for _, class in DROP do
			if d:IsA(class) then
				d:Destroy()
				break
			end
		end
		if fixed and (d:IsA("JointInstance") or d:IsA("WeldConstraint")) then
			d:Destroy()
		end
	end
	for _, tag in copy:GetTags() do
		copy:RemoveTag(tag)
	end
	for _, d in copy:GetDescendants() do
		if d:IsA("Folder") and #d:GetChildren() == 0 then
			d:Destroy()
		end
	end
	return copy
end

local function prepare()
	if kit then
		return kit
	end
	local made = ServerStorage:WaitForChild("IntroKit"):Clone()
	made.Name = "Kit"
	local market = workspace.Map.Market
	-- the Desert Villager as he stands on the map; the film gives him cloth that moves, so his stiff shawl and hem stay here
	local villager = clean(market.DesertVillager, "Villager")
	for _, name in { "V_Shawl", "V_Hem" } do
		local stiff = villager:FindFirstChild(name, true)
		if stiff then
			stiff:Destroy()
		end
	end
	villager.Parent = made
	local shrine = clean(market.ScarabShrine, "Shrine", true)
	for _, child in shrine:GetChildren() do
		if child.Name:find("^Scarab_") then
			child:Destroy() -- the pets come with the player, long after
		end
	end
	shrine.Parent = made
	local tent = clean(market.TreasureTent, "TreasureTent", true)
	tent.Keeper:Destroy()
	tent.Parent = made
	clean(ServerStorage.TorchKit.DesertTorch, "Torch", true).Parent = made
	kit, kitCount = made, #made:GetDescendants()
	return kit
end

-- ---------- one player's showing ----------
local function hold(player, on)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if on and humanoid then
		humanoid:UnequipTools()
	end
	if root then
		root.Anchored = on
	end
end

local function release(player)
	local show = showing[player]
	showing[player] = nil
	if not show then
		return
	end
	for _, link in show.links do
		link:Disconnect()
	end
	if player.Parent then
		local holder = player:FindFirstChildOfClass("PlayerGui")
		local package = holder and holder:FindFirstChild(PACKAGE)
		if package then
			package:Destroy()
		end
		player:SetAttribute("InIntro", nil)
		hold(player, false)
	end
end

-- Starts the cutscene for one player. first: it is their real first time (only then can it set the flag).
-- Returns true, or false and why not.
function Intro.play(player, first)
	if showing[player] then
		return false, "The intro is already playing"
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (humanoid and root) or humanoid.Health <= 0 then
		return false, "No character"
	end
	if humanoid.SeatPart or root.Anchored then
		return false, "Get off first"
	end
	local gui = player:FindFirstChildOfClass("PlayerGui")
	if not gui then
		return false, "Not ready"
	end
	local set = prepare()
	local show = { started = os.clock(), first = first == true, links = {} }
	showing[player] = show
	player:SetAttribute("InIntro", true)
	hold(player, true)
	table.insert(show.links, character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			task.defer(humanoid.UnequipTools, humanoid)
		end
	end))
	table.insert(show.links, player.CharacterAdded:Connect(function(new)
		new:WaitForChild("HumanoidRootPart", 10)
		if showing[player] == show then
			hold(player, true)
		end
	end))
	local old = gui:FindFirstChild(PACKAGE)
	if old then
		old:Destroy()
	end
	local package = Instance.new("ScreenGui")
	package.Name, package.ResetOnSpawn, package.Enabled = PACKAGE, false, false
	set:Clone().Parent = package
	package.Parent = gui -- only this player receives it
	remote:FireClient(player, "play", PACKAGE, kitCount)
	task.delay(Config.GiveUp, function() -- their screen never reported back: they get their controls anyway
		if showing[player] == show then
			release(player)
			remote:FireClient(player, "stop")
		end
	end)
	return true
end

function Intro.isPlaying(player)
	return showing[player] ~= nil
end

-- The first-time flag. Clearing it changes nothing now: IntroDue is worked out when a save loads, so the next join plays it.
function Intro.setSeen(player, seen)
	if not PlayerData.isLoaded(player) then
		return false, "The save is not loaded"
	end
	player:SetAttribute("IntroSeen", seen == true)
	return PlayerData.save(player, false) or true
end

local function firstTime(player)
	if tried[player] or player:GetAttribute("IntroDue") ~= true or not PlayerData.isLoaded(player) then
		return
	end
	tried[player] = true
	-- a body to hold: it may still be on its way
	local waited = 0
	while player.Parent and waited < 10 do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and not root.Anchored and player.Presence == Enum.PlayerPresence.Connected then
			break
		end
		waited += task.wait(0.2)
	end
	if not player.Parent then
		return
	end
	local ok, why = Intro.play(player, true)
	if not ok then
		tried[player] = nil
		warn(`[Intro] {player.Name}: {why}`)
		remote:FireClient(player, "stop")
	end
end

local function onWord(player, word)
	if type(word) ~= "string" then
		return
	end
	local now = os.clock()
	if word == "ready" then
		if now - (lastWord[player] or -math.huge) < Config.ReadyWait then
			return
		end
		lastWord[player] = now
		firstTime(player)
	elseif word == "finished" or word == "skipped" or word == "failed" then
		local show = showing[player] -- one showing takes one ending, so these need no limit (and must never be dropped)
		if not show then
			return
		end
		local whole = word == "finished" and now - show.started >= Config.EarliestFinish
			or word == "skipped" and now - show.started >= Config.SkipAt - 1 -- (2027-01-01) the Skip button: it counts as seen
		release(player)
		if show.first and whole then
			player:SetAttribute("IntroDue", false)
			Intro.setSeen(player, true)
		end
	end
end

local function watch(player)
	local function loaded()
		if player:GetAttribute("DataLoaded") == true then
			player:SetAttribute("IntroDue", player:GetAttribute("IntroSeen") ~= true)
		else
			tried[player] = nil
			player:SetAttribute("IntroDue", nil)
		end
	end
	player:GetAttributeChangedSignal("DataLoaded"):Connect(loaded)
	loaded()
end

function Intro.start()
	local events = ReplicatedStorage:FindFirstChild("IntroEvents") or Instance.new("Folder")
	events.Name = "IntroEvents"
	remote = events:FindFirstChild("Intro") or Instance.new("RemoteEvent")
	remote.Name = "Intro"
	remote.Parent = events
	events.Parent = ReplicatedStorage
	remote.OnServerEvent:Connect(onWord)
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		release(player)
	end)
end
return Intro
