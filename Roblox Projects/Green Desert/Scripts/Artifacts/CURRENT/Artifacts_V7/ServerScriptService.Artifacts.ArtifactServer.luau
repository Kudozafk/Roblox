-- ArtifactServer: dig spots, digging, selling and the shelf (2026-12-28; numbers in ArtifactData).
-- The server picks the artifact when digging starts, keeps the clock, and alone gives, sells and pays. A screen can only say
-- "done" or "stop"; it never names an artifact, a time or a price.
--   remote ArtifactEvents.Dig      server -> digger: ("start", spot model, how hard) / ("stop", why)   digger -> server: "done" / "stop"
-- (2026-12-31, owner: "each player has their own individual money ... artifacts are shared") Whoever digs one up, every player here
-- gets one of their own: it counts for their scarabs and their shelf, and they sell it for their own coins.
--   remote ArtifactEvents.Found    server -> digger: ("mine", info)   the others: ("shared", info)   others near: ("burst", place, rarity, model)   everyone: ("news", text)
--   remote ArtifactEvents.Sold     server -> seller: (coins, how many, new on the shelf, shelf count)
-- Spots lie all over the desert. Each gets its rarity when it appears, and the mound of that rarity: the rarer, the harder to
-- see. What a spot holds stays the same when somebody gives up, so stopping never re-rolls it.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Data = require(script.Parent.ArtifactData)
local Restore = require(ServerScriptService:WaitForChild("Water").Restore)
local AreaMap = require(ReplicatedStorage.Shared.Water.AreaMap)
local Analytics = require(ServerScriptService.Analytics)
local Monetization = require(ReplicatedStorage.Shared:WaitForChild("Monetization"))
local ScarabData = require(ServerScriptService:WaitForChild("Scarabs"):WaitForChild("ScarabData"))
local S = Data.Spots

local ArtifactServer = {}
local random = Random.new()
local folder, digRemote, foundRemote, soldRemote
local spots = {} -- [model] = { position, rarity, holds, user, born }
local digging = {} -- [player] = { model, id, started, need }
local pending = 0 -- spots waiting to appear again
local lastSell = setmetatable({}, { __mode = "k" })

local function body(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and humanoid and humanoid.Health > 0 then root else nil
end

-- ---------- where spots go ----------
local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Exclude
rays.IgnoreWater = false
local around = OverlapParams.new()
around.FilterType = Enum.RaycastFilterType.Exclude
around.MaxParts = 1
local SOFT = { [Enum.Material.Sand] = true, [Enum.Material.Ground] = true, [Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true, [Enum.Material.Salt] = true }

local function ignore()
	local list = { folder }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	return list
end

-- soft, dry, flat, open desert ground at (x, z), or nil. sand: only plain sand. even: how far from flat it may be under the mound
local function groundAt(x, z, sand, even)
	local hit = workspace:Raycast(Vector3.new(x, 420, z), Vector3.new(0, -520, 0), rays)
	if not hit or hit.Instance ~= workspace.Terrain or not SOFT[hit.Material] or hit.Normal.Y < 0.95 or hit.Position.Y > S.MaxHeight then
		return nil
	end
	if sand and hit.Material ~= Enum.Material.Sand then
		return nil
	end
	for k = 0, 7 do
		local a, r = k * math.pi / 4, if k % 2 == 0 then 1.2 else 2.2
		local out = Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local under = workspace:Raycast(hit.Position + out + Vector3.new(0, 6, 0), Vector3.new(0, -12, 0), rays)
		local flat = hit.Position.Y - (hit.Normal.X * out.X + hit.Normal.Z * out.Z) / hit.Normal.Y
		if not under or math.abs(under.Position.Y - flat) > even then
			return nil
		end
	end
	for k = 0, 5 do -- room for a digger, all the way round
		local a = k * math.pi / 3
		local side = workspace:Raycast(hit.Position + Vector3.new(math.cos(a) * 6, 12, math.sin(a) * 6), Vector3.new(0, -24, 0), rays)
		if not side or side.Instance ~= workspace.Terrain or side.Material == Enum.Material.Water or math.abs(side.Position.Y - hit.Position.Y) > 2.2 then
			return nil
		end
	end
	if #workspace:GetPartBoundsInBox(CFrame.new(hit.Position + Vector3.new(0, 5.2, 0)), Vector3.new(9, 9, 9), around) > 0 then
		return nil
	end
	return hit.Position, hit.Normal
end

-- the box round the three desert zones
local low, high = Vector2.new(math.huge, math.huge), Vector2.new(-math.huge, -math.huge)
for _, area in AreaMap.all() do
	for _, corner in area.polygon do
		low, high = low:Min(corner), high:Max(corner)
	end
end
local function inDesert(x, z)
	for _, area in AreaMap.all() do -- the Ever Oasis comes first
		if AreaMap.inside(area.polygon, x, z) then
			return area.id ~= "EverOasis"
		end
	end
	return false
end

-- Anywhere in the desert: of a few good places, the one farthest from the other spots, so they lie evenly over the map.
local function place(rarityId)
	local list = ignore()
	rays.FilterDescendantsInstances, around.FilterDescendantsInstances = list, list
	local people = {}
	for _, player in Players:GetPlayers() do
		local root = body(player)
		if root then
			table.insert(people, root.Position)
		end
	end
	local best, bestNormal, bestGap, found = nil, nil, -1, 0
	for try = 1, 400 do
		if try % 40 == 0 then
			task.wait()
		end
		local x, z = random:NextNumber(low.X, high.X), random:NextNumber(low.Y, high.Y)
		if not inDesert(x, z) then
			continue
		end
		local gap = math.huge
		for _, spot in spots do
			gap = math.min(gap, math.sqrt((spot.position.X - x) ^ 2 + (spot.position.Z - z) ^ 2))
		end
		if gap < S.Apart or gap <= bestGap then
			continue
		end
		local seen = false
		for _, at in people do
			seen = seen or (at.X - x) ^ 2 + (at.Z - z) ^ 2 < S.Near ^ 2
		end
		local dry = try <= 300 -- dry, plain sand first; green ground only when the desert is nearly gone
		if not seen and (not dry or Restore.bareNear(x, z, 6) > 2) then
			local position, normal = groundAt(x, z, dry, S.Even[rarityId] * (if dry then 1 else 2))
			if position then
				best, bestNormal, bestGap = position, normal, gap
				found += 1
				if found >= 4 or gap == math.huge then
					break
				end
			end
		end
		if best and try >= 300 then
			break
		end
	end
	return best, bestNormal
end

-- ---------- a spot ----------
local startDig
local function addSpot(rarityId)
	rarityId = rarityId or Data.roll(random)
	local position, normal = place(rarityId)
	if not position then
		return nil
	end
	local model = ReplicatedStorage.Assets.Models.Artifacts.DigMounds[rarityId]:Clone()
	model.Name = "DigSpot"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- comes to a screen whole, so the glint finds its part
	model:SetAttribute("Look", rarityId) -- how much it glints
	model:PivotTo(CFrame.fromMatrix(position, normal:Cross(Vector3.zAxis).Unit, normal) * CFrame.Angles(0, random:NextNumber() * 6.28, 0))
	local point = Instance.new("Part")
	point.Name = "DigPoint"
	point.Size = Vector3.one
	point.Transparency = 1
	point.Anchored, point.CanCollide, point.CanTouch, point.CanQuery = true, false, false, false
	point.CFrame = CFrame.new(position + Vector3.new(0, 1, 0))
	point.Parent = model
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "DigPrompt"
	prompt.ObjectText, prompt.ActionText = "Something is buried here", "Dig"
	prompt.HoldDuration, prompt.MaxActivationDistance, prompt.RequiresLineOfSight = 0.2, 10, false
	prompt.Parent = point
	spots[model] = { position = position, rarity = rarityId, born = os.clock() }
	prompt.Triggered:Connect(function(player)
		startDig(player, model)
	end)
	CollectionService:AddTag(model, "DigSpot") -- the screens add the glint
	model.Parent = folder
	return model
end

local function removeSpot(model)
	spots[model] = nil
	model:Destroy()
end

-- ---------- digging ----------
local function stopDig(player, why)
	local dig = digging[player]
	if not dig then
		return
	end
	digging[player] = nil
	local spot = spots[dig.model]
	if spot and spot.user == player then
		spot.user = nil
		dig.model:SetAttribute("Digger", nil)
		dig.model.DigPoint.DigPrompt.Enabled = true
	end
	if why and player.Parent then
		digRemote:FireClient(player, "stop", why)
	end
end

function startDig(player, model)
	local spot, root = spots[model], body(player)
	if digging[player] or not spot or spot.user or not root or (root.Position - spot.position).Magnitude > S.Reach then
		return
	end
	if player:GetAttribute("DataLoaded") ~= true then
		return -- the save says what they have found already
	end
	local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.SeatPart then
		return -- not from a saddle: the dig would drag the animal along
	end
	if not spot.holds or not Data.canFind(player, spot.holds) then
		spot.holds = Data.inside(player, spot.rarity, random)
	end
	-- (2026-12-30) the Luck Boost: rolled once for this player and this mound, only while the boost runs
	local holds = spot.holds
	spot.luck = spot.luck or {}
	if spot.luck[player.UserId] == nil and Monetization.boostLeft(player, "Luck") > 0 then
		local better = Data.lucky(spot.rarity, Monetization.times(player, "Luck"), random)
		spot.luck[player.UserId] = if better then Data.inside(player, better, random) else false
	end
	local lucky = spot.luck[player.UserId]
	if lucky and Data.canFind(player, lucky) then
		holds = lucky
	end
	local rarity = Data.rarity[Data.byId[holds].rarity]
	spot.user = player
	model.DigPoint.DigPrompt.Enabled = false
	model:SetAttribute("Digger", player.UserId)
	digging[player] = { model = model, id = holds, lucky = holds == lucky, started = os.clock(), need = rarity.dig, bar = rarity.bar, speed = rarity.speed, drain = rarity.drain }
	digRemote:FireClient(player, "start", model, { seconds = rarity.dig, bar = rarity.bar, speed = rarity.speed, drain = rarity.drain, top = rarity.once == true, rarity = rarity.id, lucky = holds == lucky })
end

-- (2026-12-29, full game test: a script won a dig without playing) The screen sends when the player pressed and let go
-- (seconds of the dig's own clock); the same game is played again here with those presses, by the same rules as
-- ArtifactClient's. Small differences in frame rate are forgiven (0.8 of the meter is enough).
local STEP = 1 / 120
local function played(dig, presses, clock)
	if type(presses) ~= "table" or type(clock) ~= "number" or not (clock >= dig.need and clock <= 900) or clock > os.clock() - dig.started + 1 or #presses > 4000 then
		return false
	end
	local before = 0
	for i = 1, #presses do
		local at = presses[i]
		if type(at) ~= "number" or not (at >= before and at <= clock) then
			return false
		end
		before = at
	end
	local cursor, speed, amount, best = 0.5, 0, 0, 0
	local pressed, awake, nextPress, now = false, false, 1, 0.5
	while now < clock do
		now += STEP
		while presses[nextPress] and presses[nextPress] <= now do
			pressed = not pressed
			nextPress += 1
		end
		awake = awake or pressed or now > 2
		speed = (speed + (if not awake then 0 elseif pressed then 2.3 else -2) * STEP) * 0.05 ^ STEP
		cursor += speed * STEP
		if cursor < 0 or cursor > 1 then
			cursor, speed = math.clamp(cursor, 0, 1), 0
		end
		local t = now - 0.5
		local at = 0.5 + (0.5 - dig.bar / 2) * 0.8 * math.sin(t * dig.speed * 4) * math.cos(t * dig.speed * 1.7)
		local on = math.abs(cursor - at) < dig.bar / 2 + 0.03
		amount = math.max(0, amount + (if on then 1 else -dig.drain) * STEP / dig.need)
		best = math.max(best, amount)
	end
	return best >= (if dig.need >= 7 then 0.6 else 0.8) -- long digs drift further from the player's own frames (2027-01-01)
end

local function finishDig(player, presses, clock)
	local dig = digging[player]
	local root = body(player)
	local spot = dig and spots[dig.model]
	if not dig or not root or not spot or spot.user ~= player then
		return
	end
	if os.clock() - dig.started < dig.need or (root.Position - spot.position).Magnitude > S.Reach or not Data.canFind(player, dig.id) or not played(dig, presses, clock) then
		stopDig(player, "fast") -- quicker than the bar allows, or not beside it
		return
	end
	digging[player] = nil
	local artifact = Data.byId[dig.id]
	local rarity = Data.rarity[artifact.rarity]
	local first = Data.held(player, dig.id) == 0 and not Data.onShelf(player, dig.id)
	player:SetAttribute("Art_" .. dig.id, Data.held(player, dig.id) + 1)
	local where = spot.position
	removeSpot(dig.model)
	pending += 1
	task.delay(S.Respawn, function()
		pending -= 1
	end)
	foundRemote:FireClient(player, "mine", { id = artifact.id, name = artifact.name, model = artifact.model, rarity = rarity.id, rarityName = rarity.name, price = rarity.price, first = first, position = where, lucky = dig.lucky })
	for _, other in Players:GetPlayers() do
		if other ~= player then
			-- a One of a Kind only for those who never had it; while a save still loads, only what can be had twice
			local got = Data.canFind(other, artifact.id) and (not rarity.once or other:GetAttribute("DataLoaded") == true)
			if got then
				local new = Data.held(other, artifact.id) == 0 and not Data.onShelf(other, artifact.id)
				other:SetAttribute("Art_" .. artifact.id, Data.held(other, artifact.id) + 1)
				foundRemote:FireClient(other, "shared", { name = artifact.name, model = artifact.model, rarity = rarity.id, rarityName = rarity.name, price = rarity.price, first = new, finder = player.DisplayName })
			end
			local there = body(other)
			if there and (there.Position - where).Magnitude < 300 then
				foundRemote:FireClient(other, "burst", where, rarity.id, artifact.model) -- (2027-01-01) they see the artifact itself rise
			end
			if rarity.once and not got then
				foundRemote:FireClient(other, "news", `{player.DisplayName} dug up a One of a Kind: {artifact.name}!`)
			end
		end
	end
end

-- ---------- selling ----------
local function sell(player, spotPart)
	local root = body(player)
	if not root or (root.Position - spotPart.Position).Magnitude > Data.SellReach or player:GetAttribute("DataLoaded") ~= true or os.clock() - (lastSell[player] or 0) < 0.5 then
		return
	end
	lastSell[player] = os.clock()
	local coins, count, new = 0, 0, {}
	for _, artifact in Data.Artifacts do
		local held = Data.held(player, artifact.id)
		if held > 0 then
			player:SetAttribute("Art_" .. artifact.id, 0) -- taken first, then paid
			coins += held * Data.rarity[artifact.rarity].price
			count += held
			if not Data.onShelf(player, artifact.id) then
				player:SetAttribute("Shelf_" .. artifact.id, true)
				table.insert(new, artifact.name)
			end
		end
	end
	if count == 0 then
		return
	end
	coins = ScarabData.coins(player, coins) -- the golden scarab's share on top
	player:SetAttribute("Coins", (player:GetAttribute("Coins") or 0) + coins)
	Analytics.earn(player, coins, "artifact")
	local shelf = 0
	for _, artifact in Data.Artifacts do
		if Data.onShelf(player, artifact.id) then
			shelf += 1
		end
	end
	soldRemote:FireClient(player, coins, count, new, shelf)
end

-- Studio-only test hook, as PlayerDataDebug: ("hold", player, id) puts that artifact in the nearest spot; ("nearest",
-- player) that spot; ("pick", player, n) how often each rarity comes in n picks; ("list") every spot; ("make", player, rarity)
-- one more spot of that rarity
local function debugHook()
	local hook = Instance.new("BindableFunction")
	hook.Name = "ArtifactDebug"
	hook.OnInvoke = function(command, player, extra)
		if command == "lucky" then -- ("lucky", nil, n): how often each rarity comes in n picks with the Luck Boost on
			local tally = {}
			for _ = 1, extra do
				local rarity = Data.roll(random)
				rarity = Data.lucky(rarity, Monetization.Boosts.Luck.times, random) or rarity
				tally[rarity] = (tally[rarity] or 0) + 1
			end
			return tally
		elseif command == "pick" then
			local tally = {}
			for _ = 1, extra do
				local rarity = Data.byId[Data.inside(player, Data.roll(random), random)].rarity
				tally[rarity] = (tally[rarity] or 0) + 1
			end
			return tally
		elseif command == "list" then
			local all = {}
			for model, spot in spots do
				table.insert(all, { model = model, position = spot.position, rarity = spot.rarity })
			end
			return all
		elseif command == "make" then
			return addSpot(extra)
		end
		local root = body(player)
		local best, near = nil, math.huge
		for model, spot in spots do
			local d = if root then (root.Position - spot.position).Magnitude else math.huge
			if d < near then
				best, near = model, d
			end
		end
		if command == "hold" and best and Data.byId[extra] then
			spots[best].holds = extra
		end
		return best, near
	end
	hook.Parent = game:GetService("ServerStorage")
end

-- (2027-01-01) for the Scout Goggles (Gear.GearServer): the mounds within `reach` studs that nobody digs at, nearest first, at most
-- `most` of them: { model, position, rarity, rarityName, color, away }
function ArtifactServer.near(position, reach, most)
	local near = {}
	for model, spot in spots do
		local away = (spot.position - position).Magnitude
		if not spot.user and model.Parent and away <= reach then
			table.insert(near, { model = model, position = spot.position, rarity = spot.rarity, away = away })
		end
	end
	table.sort(near, function(a, b)
		return a.away < b.away
	end)
	local look = require(ReplicatedStorage.Shared.Artifacts.ArtifactLook).Rarity
	for i = #near, 1, -1 do
		if i > most then
			near[i] = nil
		else
			near[i].rarityName, near[i].color = Data.rarity[near[i].rarity].name, look[near[i].rarity].color
		end
	end
	return near
end

-- ---------- starting ----------
function ArtifactServer.start()
	folder = Instance.new("Folder")
	folder.Name = "DigSpots"
	folder.Parent = workspace
	local events = Instance.new("Folder")
	events.Name = "ArtifactEvents"
	local function remote(name)
		local r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = events
		return r
	end
	digRemote, foundRemote, soldRemote = remote("Dig"), remote("Found"), remote("Sold")
	events.Parent = ReplicatedStorage

	digRemote.OnServerEvent:Connect(function(player, what, presses, clock)
		if what == "done" then
			finishDig(player, presses, clock)
		elseif what == "stop" then
			stopDig(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		stopDig(player)
	end)

	local market = workspace:WaitForChild("Map"):WaitForChild("Market")
	local sellPart = market:WaitForChild("ArtifactSellSpot")
	sellPart:WaitForChild("SellArtifacts").Triggered:Connect(function(player)
		sell(player, sellPart)
	end)
	if game:GetService("RunService"):IsStudio() then
		debugHook()
	end
	-- (2027-01-02, owner) the sign by the tent shows these (Features.ArtifactOdds), so it always says what Data.roll really does
	local oddsSign = market:FindFirstChild("ArtifactOddsSign")
	if oddsSign then
		for _, rarity in Data.Rarities do
			oddsSign:SetAttribute("Chance_" .. rarity.id, rarity.chance)
		end
	end

	task.spawn(function()
		pcall(Restore.awaitLand)
		local tent = market:FindFirstChild("TreasureTent")
		if tent then -- no grass or flowers through the deck and its walkway (the tent's own space: +Z goes in)
			local at = tent:GetPivot()
			for _, spot in { { 0, -34, 7 }, { 0, -28, 8 }, { 0, -21, 8 }, { 0, -14, 8 }, { -17, -3, 9 }, { -6, -3, 9 }, { 6, -3, 9 }, { 17, -3, 9 }, { -17, 9, 9 }, { -6, 9, 9 }, { 6, 9, 9 }, { 17, 9, 9 } } do
				local p = (at * CFrame.new(spot[1], 0, spot[2])).Position
				pcall(Restore.keepBare, p.X, p.Z, spot[3])
			end
		end
		if oddsSign then
			local p = oddsSign:GetPivot().Position
			pcall(Restore.keepBare, p.X, p.Z, 7)
		end
		local clock = 0
		while true do
			-- diggers who walked away, died or fell asleep
			for player, dig in digging do
				local root, spot = body(player), spots[dig.model]
				if not root or not spot or (root.Position - spot.position).Magnitude > S.Reach or os.clock() - dig.started > dig.need * 8 + 20 then
					stopDig(player, "away")
				end
			end
			clock += 1
			if clock % 2 == 0 and #Players:GetPlayers() > 0 then
				local have = 0
				for model, spot in spots do
					have += 1
					if clock % 10 == 0 and not spot.user and os.clock() - spot.born > S.Life then
						local company = false
						for _, player in Players:GetPlayers() do
							local root = body(player)
							company = company or (root ~= nil and (root.Position - spot.position).Magnitude < S.Near)
						end
						if not company then -- nobody dug it: it moves
							removeSpot(model)
							have -= 1
						end
					end
				end
				local want = math.min(S.Most, S.Base + S.PerPlayer * #Players:GetPlayers()) - pending
				for _ = 1, math.min(3, want - have) do
					addSpot()
				end
			end
			task.wait(0.5)
		end
	end)
end

return ArtifactServer
