-- OutroServer: decides who sees the ending, starts it, and remembers it (2026-12-30, owner: "as soon as you reach 100% in the game
-- and you finish it, the outro is going to play").
--   When    every land of this world is 100% green (Areas.allFull). Live: a few seconds later, after the last area's fireworks, for
--           everyone here. In a saved world that is already complete: for everyone who walks in, until they have seen it there
--           (2027-01-02, owner: "on new saves all players must watch the intro, outro"; guests too).
--   Memory  each world remembers it on its own (PlayerData, worlds[slot].outro, a guest's in guestRuns[world].outro; the player
--           attribute OutroSeen while it is played).
--           Only a finish that came late enough counts, so leaving halfway plays it again on the next join.
--   After   the canyon's river and lake (Shared.Outro.OutroLake, OutroFall) stay: Workspace attribute CanyonFlows.
-- While it plays the player's body is anchored and holds no tool; InIntro = true, so every script that is quiet during the intro is
-- quiet now too. Remote ReplicatedStorage.OutroEvents.Outro: client "ready", "finished", "skipped", "failed"; server "play", "stop".
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage.Shared:WaitForChild("Outro")
local Config = require(Shared:WaitForChild("OutroConfig"))
local Lake = require(Shared:WaitForChild("OutroLake"))
local Fall = require(Shared:WaitForChild("OutroFall"))
local Water = ServerScriptService:WaitForChild("Water")
local PlayerData = require(Water:WaitForChild("PlayerData"))
local Areas = require(Water:WaitForChild("Areas"))
local Restore = require(Water:WaitForChild("Restore"))
local IntroServer = require(ServerScriptService:WaitForChild("Intro"):WaitForChild("IntroServer"))

local Outro = {}
local PACKAGE = "OutroPackage"
local remote
local showing = {} -- [player] = { started, first, links }
local owed = {} -- [userId] = true: they were here when the world was finished and have not seen the film to its end
local lastWord = setmetatable({}, { __mode = "k" })
local tried = setmetatable({}, { __mode = "k" })
local attempts = setmetatable({}, { __mode = "k" }) -- real showings started this visit
local readyAt = 0 -- not before this: the last area's own fireworks and banner go first

-- ---------- the river and the lake, for good ----------
local function flow()
	if workspace:GetAttribute("CanyonFlows") == true then
		return
	end
	workspace:SetAttribute("CanyonFlows", true)
	Lake.fill()
	Fall.build(workspace.Map.Landmarks:FindFirstChild("Canyon") or workspace.Map)
	-- what grew in the lake's bed is under water now: bushes and trees go
	local plants = workspace:FindFirstChild("Restored") and workspace.Restored:FindFirstChild("Plants")
	for _, model in if plants then plants:GetChildren() else {} do
		local p = model:GetPivot().Position
		if Lake.drowns(p.X, p.Y, p.Z) then
			for _, tag in model:GetTags() do
				CollectionService:RemoveTag(model, tag)
			end
			model:Destroy()
		end
	end
	task.delay(2, function() -- ones whose place in the queue came later
		for _, model in if plants then plants:GetChildren() else {} do
			local p = model:GetPivot().Position
			if Lake.drowns(p.X, p.Y, p.Z) then
				model:Destroy()
			end
		end
	end)
end

-- ---------- the cast: the intro's own models, and the animals ----------
local kit, kitCount
local DROP = { "LuaSourceContainer", "ProximityPrompt", "ValueBase", "Sound", "WrapTarget", "NoCollisionConstraint", "ClickDetector", "SurfaceGui" }
local function prepare()
	if kit then
		return kit
	end
	local made = Instance.new("Folder")
	made.Name = "Kit"
	local from = ServerStorage:WaitForChild("IntroKit")
	for _, name in { "Soalar", "ArtifactVillager", "VillagerCloth" } do
		from:WaitForChild(name):Clone().Parent = made
	end
	for _, name in { "Animals", "Rock" } do
		ServerStorage:WaitForChild("OutroKit"):WaitForChild(name):Clone().Parent = made
	end
	-- the Desert Villager as he stands on the map, without his stiff shawl and hem: the film's cloth moves
	local villager = workspace.Map.Market.DesertVillager:Clone()
	villager.Name = "Villager"
	for _, d in villager:GetDescendants() do
		for _, tag in d:GetTags() do
			d:RemoveTag(tag)
		end
		for _, class in DROP do
			if d:IsA(class) then
				d:Destroy()
				break
			end
		end
	end
	for _, tag in villager:GetTags() do
		villager:RemoveTag(tag)
	end
	for _, name in { "V_Shawl", "V_Hem" } do
		local stiff = villager:FindFirstChild(name, true)
		if stiff then
			stiff:Destroy()
		end
	end
	villager.Parent = made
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
		player.ReplicationFocus = nil
		player:SetAttribute("InIntro", nil)
		hold(player, false)
	end
end

local focus -- the place every viewer's screen loads
-- Starts the film for one player. first: the real ending (only then does it count). Returns true, or false and why not.
function Outro.play(player, first)
	if showing[player] then
		return false, "The outro is already playing"
	end
	if IntroServer.isPlaying(player) then
		return false, "The intro is playing"
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (humanoid and root) or humanoid.Health <= 0 then
		return false, "No character"
	end
	if humanoid.SeatPart then
		humanoid.Sit = false
		task.wait(0.4)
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
	if not focus then
		focus = Instance.new("Part")
		focus.Name, focus.Size, focus.Position, focus.Transparency = "OutroFocus", Vector3.one, Config.Focus, 1
		focus.Anchored, focus.CanCollide, focus.CanTouch, focus.CanQuery = true, false, false, false
		focus.Parent = workspace
	end
	player.ReplicationFocus = focus
	task.spawn(pcall, player.RequestStreamAroundAsync, player, Config.Focus, 10)
	local old = gui:FindFirstChild(PACKAGE)
	if old then
		old:Destroy()
	end
	local package = Instance.new("ScreenGui")
	package.Name, package.ResetOnSpawn, package.Enabled = PACKAGE, false, false
	set:Clone().Parent = package
	package.Parent = gui -- only this player receives it
	-- ground that is still sand in the picture (none in a finished world): their screen paints it green for the film
	local grow, paint = Restore.bareLand(300, 1012, 260, 932)
	remote:FireClient(player, "play", PACKAGE, kitCount, grow, paint)
	task.delay(Config.GiveUp, function() -- their screen never reported back: they get their controls anyway
		if showing[player] == show then
			release(player)
			remote:FireClient(player, "stop")
			if show.first then
				flow()
			end
		end
	end)
	return true
end

function Outro.isPlaying(player)
	return showing[player] ~= nil
end

-- The world's flag. Clearing it plays the film again on the next join, if the world is complete.
function Outro.setSeen(player, seen)
	if not PlayerData.isLoaded(player) then
		return false, "The save is not loaded"
	end
	player:SetAttribute("OutroSeen", seen == true)
	return PlayerData.save(player, false) or true
end

-- ---------- when ----------
local function due(player)
	if os.clock() < readyAt or not Areas.allFull() or Restore.isRebuilding() or not PlayerData.isLoaded(player) then
		return false
	end
	return owed[player.UserId] == true or player:GetAttribute("OutroSeen") ~= true
end

local function offer(player)
	if tried[player] or showing[player] or player:GetAttribute("InIntro") == true or player:GetAttribute("EnteredHere") ~= true or not due(player) then
		return
	end
	tried[player] = true
	local waited = 0
	while player.Parent and waited < 120 do -- not on a camel, not in the middle of a teleport
		local ok, why = Outro.play(player, true)
		if ok then
			attempts[player] = (attempts[player] or 0) + 1
			return
		end
		if waited > 110 then
			warn(`[Outro] {player.Name}: {why}`)
		end
		waited += task.wait(1)
	end
	tried[player] = nil
end

local function onWord(player, word)
	if type(word) ~= "string" then
		return
	end
	local now = os.clock()
	if word == "ready" then -- their screen has left the title screen
		if now - (lastWord[player] or -math.huge) < 0.5 then
			return
		end
		lastWord[player] = now
		player:SetAttribute("EnteredHere", true)
	elseif word == "finished" or word == "skipped" or word == "failed" then
		local show = showing[player]
		if not show then
			return
		end
		local whole = word == "finished" and now - show.started >= Config.EarliestFinish
			or word == "skipped" and now - show.started >= Config.SkipAt - 1 -- (2027-01-01) the Skip button: it counts as seen
		if show.first and whole then
			flow() -- before their picture opens again
		end
		release(player)
		if show.first and whole then
			owed[player.UserId] = nil
			Outro.setSeen(player, true)
		elseif show.first then
			if (attempts[player] or 0) >= 2 then -- this screen cannot show it: the river comes back all the same, the next join tries again
				flow()
			else
				task.delay(5, function()
					tried[player] = nil
				end)
			end
		end
	end
end

function Outro.start()
	local events = ReplicatedStorage:FindFirstChild("OutroEvents") or Instance.new("Folder")
	events.Name = "OutroEvents"
	remote = events:FindFirstChild("Outro") or Instance.new("RemoteEvent")
	remote.Name = "Outro"
	remote.Parent = events
	events.Parent = ReplicatedStorage
	remote.OnServerEvent:Connect(onWord)
	Players.PlayerRemoving:Connect(release)
	-- the world is finished while people are here
	Areas.onAllFull(function(quiet)
		if quiet then
			return
		end
		readyAt = os.clock() + Config.AfterFireworks
		for _, player in Players:GetPlayers() do
			owed[player.UserId] = true
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			if Areas.allFull() and not Restore.isRebuilding() then
				for _, player in Players:GetPlayers() do
					-- a finished world whose ending was seen: the river runs
					if PlayerData.isLoaded(player) and PlayerData.ownsWorld(player) and player:GetAttribute("OutroSeen") == true then
						flow()
					end
					task.spawn(offer, player)
				end
			end
		end
	end)
end
return Outro
