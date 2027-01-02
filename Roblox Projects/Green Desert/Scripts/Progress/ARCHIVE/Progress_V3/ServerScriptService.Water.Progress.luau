-- Progress (2026-12-06, spec "Achievements, Titles & Daily Goals"): the server's record of what each player has achieved.
-- Achievements (23, ProgressDefs), the titles they unlock (one each, one worn at a time), three daily goals, and the
-- restoration milestones. Everything is decided here: the screen only asks to wear a title it owns and to see the state.
-- Where the numbers come from (nothing is counted twice):
--   cells restored / plants / pours ........ the player Stat attributes (Config.Stats: StatCells, StatPlants, StatPours)
--   trees, refills ........................ counted here (Restore calls Progress.add, Sources calls it on a real refill)
--   water tools used ...................... Progress.toolUsed, called by Use after a real pour
--   hidden springs found .................. Progress.springFound, called by PlayerData's Springs hook
--   area stages ........................... the player attributes AreaReward_<stage id> (Areas)
--   oasis visit and time, sandstorm ........ the 1 second loop below (AreaMap says where the player is; Workspace Weather)
-- Saved inside the player's save (PlayerData: data.progress), nothing else is written. Rewards (daily coins, milestone
-- coins) are paid once: the "done" flag is set first and is saved in the same snapshot as the coins.
-- Daily goals reset at 00:00 UTC (Workspace:GetServerTimeNow(), the same on every server). A saved day AHEAD of this
-- server's clock is kept, never replaced, so two servers a moment apart cannot pay a goal twice. A goal's progress is
-- (counter now) - (counter when the day started), so nothing needs counting twice and it survives server changes.
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Water.Config)
local AreaMap = require(ReplicatedStorage.Shared.Water.AreaMap)
local Defs = require(ReplicatedStorage.Shared.ProgressDefs)
local Areas = require(script.Parent.Areas)
local Analytics = require(script.Parent.Parent.Analytics)

local Progress = {}

local DAY = 86400
local OASIS = "EverOasis"
local SPRING_NEAR = 20 -- studs: standing at a hidden spring you found
local OASIS_SECONDS_MAX = 3600
local COUNTERS = { "trees", "refills" }

local states = {} -- [player] = state
local remotes
local lastEquip, lastSync = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
local testDays = 0 -- Studio tests only: moves the clock forward by whole days

local function blank()
	return { ach = {}, eq = nil, c = { trees = 0, refills = 0 }, tools = {}, springs = {}, flags = {}, ms = {}, daily = nil, loaded = false, areaSet = {}, queued = false, lastJson = "" }
end

local function stateOf(player)
	local s = states[player]
	if not s then
		s = blank()
		states[player] = s
	end
	return s
end

local function copy(t)
	local out = {}
	for k, v in t do
		out[k] = if type(v) == "table" then copy(v) else v
	end
	return out
end

local function attr(player, name)
	return tonumber(player:GetAttribute(name)) or 0
end

local function dayKey()
	return math.floor(workspace:GetServerTimeNow() / DAY) + testDays
end

-- every water tool that is not behind a pass: "every tool available to the player" (achievement A10)
local requiredToolsCache
local function requiredTools()
	if not requiredToolsCache then
		requiredToolsCache = {}
		for id, def in Config.Tools do
			if not def.pass and not def.rideOnly and not def.hidden then
				table.insert(requiredToolsCache, id)
			end
		end
		table.sort(requiredToolsCache)
	end
	return requiredToolsCache
end

-- every area stage's reward id (an area's own id is its first stage)
local stageCache
local function stageIds()
	if not stageCache then
		stageCache = {}
		for _, area in Config.Areas.List do
			for _, stage in Config.Areas.stagesOf(area) do
				table.insert(stageCache, stage.id)
			end
		end
	end
	return stageCache
end

local function notify(player, kind, a, b)
	if remotes and player.Parent then
		remotes.Notify:FireClient(player, kind, a, b)
	end
end

local function pay(player, amount, source, id)
	if amount > 0 then
		amount = require(script.Parent.Parent:WaitForChild("Boosts")).gold(player, amount) -- (2026-12-30) 2x Gold
		Areas.bump(player, "Coins", amount)
		pcall(Analytics.earn, player, amount, source, id)
	end
end

-- ---------- achievements ----------
-- Returns how far the player is (current, target) for an achievement.
local function measure(player, s, def)
	local kind = def.kind
	if kind == "stat" then
		return math.min(attr(player, def.stat), def.target), def.target
	elseif kind == "counter" then
		return math.min(s.c[def.key] or 0, def.target), def.target
	elseif kind == "flag" then
		return if s.flags[def.key] then 1 else 0, 1
	elseif kind == "set" then
		local group, got = Defs.SpringGroups[def.group], 0
		for _, id in group do
			if s.springs[id] then
				got += 1
			end
		end
		return got, def.target or #group
	elseif kind == "tools" then
		local list, got = requiredTools(), 0
		for _, id in list do
			if s.tools[id] then
				got += 1
			end
		end
		return got, #list
	elseif kind == "stage" then
		return if player:GetAttribute("AreaReward_" .. def.stage) ~= nil then 1 else 0, 1
	elseif kind == "stages" then
		local list, got = stageIds(), 0
		for _, id in list do
			if player:GetAttribute("AreaReward_" .. id) ~= nil then
				got += 1
			end
		end
		return got, #list
	elseif kind == "land" then
		-- the share of the map's land: Workspace LandCells is fixed by the map (it does not move as the player restores)
		local land = tonumber(workspace:GetAttribute("LandCells")) or 0
		if land <= 0 then
			return 0, 1
		end
		local target = math.ceil(land * def.pct)
		return math.min(attr(player, "StatCells"), target), target
	elseif kind == "meta" then
		local got = 0
		for _, id in Defs.Order do
			if id ~= def.id and s.ach[id] then
				got += 1
			end
		end
		return got, #Defs.Order - 1
	end
	return 0, 1
end

-- ---------- titles ----------
local function applyTitle(player, s)
	local def = s.eq and Defs.ById[s.eq]
	player:SetAttribute("TitleId", if def then def.id else nil)
	player:SetAttribute("TitleText", if def then def.title else nil)
	local head = player.Character and player.Character:FindFirstChild("Head")
	if not head then
		return
	end
	local tag = head:FindFirstChild("TitleTag")
	if not def then
		if tag then
			tag:Destroy()
		end
		return
	end
	local rarity = Defs.Rarity[def.rarity]
	if not tag then
		tag = Instance.new("BillboardGui")
		tag.Name = "TitleTag"
		tag.Size = UDim2.fromOffset(240, 24)
		tag.StudsOffset = Vector3.new(0, 2.9, 0)
		tag.MaxDistance = 70
		tag.AlwaysOnTop = false
		tag.Active = false
		local label = Instance.new("TextLabel")
		label.Name = "Label"
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json")
		label.TextSize = 18
		label.TextStrokeTransparency = 0.35
		label.Parent = tag
		tag.Adornee = head
		tag.Parent = head
	end
	local label = tag.Label
	label.Text = def.title
	label.TextColor3 = rarity.color
end

-- ---------- daily goals ----------
local function counterNow(player, s, name)
	if name == "cells" then
		return attr(player, "StatCells")
	elseif name == "plants" then
		return attr(player, "StatPlants")
	elseif name == "pours" then
		return attr(player, "StatPours")
	end
	return s.c[name] or 0
end

local function waterToolsOwned(player)
	local owned = { WaterBottle = true }
	for name, value in player:GetAttributes() do
		if name:sub(1, 5) == "Owns_" and value == true and Config.Tools[name:sub(6)] then
			owned[name:sub(6)] = true
		end
	end
	local n = 0
	for _ in owned do
		n += 1
	end
	return n
end

local GREEN_GROUPS = { plant = true, cells = true, areas = true }
local function eligible(player, s, def)
	if def.future then
		return false
	elseif GREEN_GROUPS[def.group] and math.max(workspace:GetAttribute("DesertGreen") or 0, workspace:GetAttribute("SavedGreen") or 0) > 0.98 then
		return false -- (2026-12-29) (almost) no dry ground is left in this world to do it on
	elseif def.need == "spring" then
		return next(s.springs) ~= nil
	elseif def.need == "tools2" then
		return waterToolsOwned(player) >= 2
	end
	return true
end

local function pickGoals(player, s, key)
	local pool = {}
	for _, def in Defs.Daily.Pool do
		if eligible(player, s, def) then
			table.insert(pool, def)
		end
	end
	-- the same three for the same player and day, on any server
	local rng = Random.new((player.UserId % 1000003) * 131 + key)
	for i = #pool, 2, -1 do
		local j = rng:NextInteger(1, i)
		pool[i], pool[j] = pool[j], pool[i]
	end
	local picked, groups = {}, {}
	for _, def in pool do
		if #picked < 3 and not groups[def.group] then
			groups[def.group] = true
			table.insert(picked, def)
		end
	end
	for _, def in pool do
		if #picked < 3 and not table.find(picked, def) then
			table.insert(picked, def)
		end
	end
	local goals = {}
	for _, def in picked do
		table.insert(goals, { id = def.id, p = 0, done = false })
	end
	return goals
end

local function newDaily(player, s, key)
	local base = {}
	for _, name in { "cells", "plants", "pours", "trees", "refills" } do
		base[name] = counterNow(player, s, name)
	end
	return { key = key, goals = pickGoals(player, s, key), base = base, tools = {}, areas = {}, visited = {}, oasisSec = 0, oasisVisit = false, springVisit = false, bonus = false }
end

local function ensureDaily(player, s)
	local key = dayKey()
	if not s.daily or s.daily.key < key then
		s.daily = newDaily(player, s, key)
		s.areaSet = {}
	end
	return s.daily
end

local function goalValue(player, s, d, def)
	if def.count then
		local now = counterNow(player, s, def.count)
		local base = d.base[def.count]
		if base == nil or now < base then
			base = now -- a counter that went down (a wiped test save) starts over from here
			d.base[def.count] = now
		end
		return now - base
	elseif def.src == "oasisSec" then
		return d.oasisSec
	elseif def.src == "tools" then
		return #d.tools
	elseif def.src == "areas" then
		return #d.areas
	elseif def.src == "visited" then
		return #d.visited
	elseif def.src == "zone" then
		return if table.find(d.visited, def.zone) then 1 else 0
	elseif def.src == "oasisVisit" then
		return if d.oasisVisit then 1 else 0
	elseif def.src == "springVisit" then
		return if d.springVisit then 1 else 0
	end
	return 0
end

local function updateDaily(player, s)
	local d = s.daily
	if not d then
		return
	end
	local doneCount = 0
	for _, goal in d.goals do
		local def = Defs.Daily.ById[goal.id]
		if def and not goal.done then
			goal.p = math.max(goal.p, math.min(goalValue(player, s, d, def), def.target))
			if goal.p >= def.target then
				goal.done = true -- set first: the reward below can never be paid twice
				pay(player, def.reward, "daily_goal", def.id)
				notify(player, "goal", def.id, def.reward)
			end
		end
		if goal.done then
			doneCount += 1
		end
	end
	if doneCount >= #d.goals and #d.goals > 0 and not d.bonus then
		d.bonus = true
		pay(player, Defs.Daily.Bonus, "daily_bonus", "all3")
		notify(player, "goalsAll", Defs.Daily.Bonus)
	end
end

-- ---------- state for the screen ----------
local function payload(player, s)
	local cur = {}
	for _, id in Defs.Order do
		local def = Defs.ById[id]
		if not def.future and not s.ach[id] and def.kind ~= "flag" then
			local c, t = measure(player, s, def)
			cur[id] = { c, t }
		end
	end
	local goals = {}
	local d = s.daily
	if d then
		for _, goal in d.goals do
			table.insert(goals, { goal.id, goal.p, goal.done })
		end
	end
	return {
		ach = copy(s.ach),
		eq = s.eq,
		cur = cur,
		goals = goals,
		bonus = d ~= nil and d.bonus or false,
		resetAt = if d then (d.key + 1 - testDays) * DAY else 0,
		ms = copy(s.ms),
		cells = attr(player, "StatCells"),
	}
end

local function sync(player, s, force)
	if not remotes or not player.Parent then
		return
	end
	local data = payload(player, s)
	local json = HttpService:JSONEncode(data)
	if force or json ~= s.lastJson then
		s.lastJson = json
		remotes.Sync:FireClient(player, data)
	end
end

-- Looks at everything the player has done and unlocks what is due. Cheap: 23 comparisons and 3 goals.
local function evaluate(player, s)
	if not s.loaded or not player.Parent then
		return
	end
	ensureDaily(player, s)
	local unlocked = {}
	for _, id in Defs.Order do
		local def = Defs.ById[id]
		if not def.future and not s.ach[id] and def.kind ~= "meta" then
			local cur, target = measure(player, s, def)
			if target > 0 and cur >= target then
				s.ach[id] = true
				table.insert(unlocked, id)
			end
		end
	end
	local meta = Defs.ById.A24
	if not s.ach[meta.id] then
		local cur, target = measure(player, s, meta)
		if cur >= target then
			s.ach[meta.id] = true
			table.insert(unlocked, meta.id)
		end
	end
	local cells = attr(player, "StatCells")
	for _, milestone in Defs.Milestones do
		local key = tostring(milestone.at)
		if cells >= milestone.at and not s.ms[key] then
			s.ms[key] = true
			pay(player, milestone.coins, "restoration_milestone", key)
			notify(player, "ms", milestone.at, milestone.coins)
		end
	end
	updateDaily(player, s)
	-- a returning player may unlock many at once: one notice, not a pile
	if #unlocked <= 2 then
		for _, id in unlocked do
			notify(player, "ach", id)
		end
	elseif #unlocked > 2 then
		notify(player, "achMany", #unlocked)
	end
	sync(player, s)
end

local function queue(player)
	local s = states[player]
	if not s or not s.loaded or s.queued then
		return
	end
	s.queued = true
	task.delay(0.5, function()
		s.queued = false
		if states[player] == s then
			local ok, err = pcall(evaluate, player, s)
			if not ok then
				warn("[Progress] evaluate failed: " .. tostring(err))
			end
		end
	end)
end

-- ---------- events from the game ----------
-- A counter this module keeps (Restore: "trees"; Sources, on a real refill: "refills").
function Progress.add(player, key, amount)
	if not player or not table.find(COUNTERS, key) or type(amount) ~= "number" or amount <= 0 then
		return
	end
	local s = stateOf(player)
	s.c[key] = (s.c[key] or 0) + amount
	queue(player)
end

-- Use: after a real pour with this water tool.
function Progress.toolUsed(player, id)
	if not player or type(id) ~= "string" or not Config.Tools[id] then
		return
	end
	local s = stateOf(player)
	s.tools[id] = true
	if s.loaded then
		local d = ensureDaily(player, s)
		if not table.find(d.tools, id) then
			table.insert(d.tools, id)
		end
		queue(player)
	end
end

-- PlayerData's Springs hook: a hidden spring was found (its AreaId).
function Progress.springFound(player, id)
	if not player or type(id) ~= "string" or #id > 40 then
		return
	end
	stateOf(player).springs[id] = true
	queue(player)
end

-- PlayerData's Restore hook: a cell in this named area was restored by the player.
function Progress.cell(player, areaId)
	local s = states[player]
	local d = s and s.daily
	if d and type(areaId) == "string" and areaId ~= OASIS and not s.areaSet[areaId] and #d.areas < 8 then
		s.areaSet[areaId] = true
		table.insert(d.areas, areaId)
		queue(player)
	end
end

-- ---------- saving and loading ----------
-- The part of the player's save that is this module's. Nil until their save has loaded (PlayerData keeps what it
-- loaded in that case, so nothing is ever overwritten with an empty record).
function Progress.snapshot(player)
	local s = states[player]
	if not s or not s.loaded then
		return nil
	end
	local d = s.daily
	return {
		v = 1,
		ach = copy(s.ach),
		eq = s.eq,
		c = copy(s.c),
		tools = copy(s.tools),
		springs = copy(s.springs),
		flags = copy(s.flags),
		ms = copy(s.ms),
		daily = if d then { key = d.key, goals = copy(d.goals), base = copy(d.base), tools = copy(d.tools), areas = copy(d.areas), visited = copy(d.visited), oasisSec = d.oasisSec, oasisVisit = d.oasisVisit, springVisit = d.springVisit, bonus = d.bonus } else nil,
	}
end

local function cleanDaily(raw)
	if type(raw) ~= "table" or type(raw.key) ~= "number" or type(raw.goals) ~= "table" then
		return nil
	end
	local d = { key = math.floor(raw.key), goals = {}, base = {}, tools = {}, areas = {}, visited = {}, oasisSec = math.clamp(tonumber(raw.oasisSec) or 0, 0, OASIS_SECONDS_MAX), oasisVisit = raw.oasisVisit == true, springVisit = raw.springVisit == true, bonus = raw.bonus == true }
	for _, goal in raw.goals do
		if type(goal) == "table" and Defs.Daily.ById[goal.id] and #d.goals < 3 then
			table.insert(d.goals, { id = goal.id, p = math.max(tonumber(goal.p) or 0, 0), done = goal.done == true })
		end
	end
	if #d.goals == 0 then
		return nil
	end
	if type(raw.base) == "table" then
		for _, name in { "cells", "plants", "pours", "trees", "refills" } do
			d.base[name] = tonumber(raw.base[name])
		end
	end
	if type(raw.tools) == "table" then
		for _, id in raw.tools do
			if type(id) == "string" and Config.Tools[id] and not table.find(d.tools, id) then
				table.insert(d.tools, id)
			end
		end
	end
	if type(raw.visited) == "table" then
		for _, id in raw.visited do
			if type(id) == "string" and #id <= 40 and #d.visited < 12 and not table.find(d.visited, id) then
				table.insert(d.visited, id)
			end
		end
	end
	if type(raw.areas) == "table" then
		for _, id in raw.areas do
			if type(id) == "string" and #id <= 40 and #d.areas < 8 and not table.find(d.areas, id) then
				table.insert(d.areas, id)
			end
		end
	end
	return d
end

-- Puts the saved record into play (PlayerData.apply, after the Stat attributes and areas are in). Anything counted while
-- the save was loading is kept on top. worldSprings: every hidden spring found in any of the player's worlds, so a
-- returning player's finds count.
function Progress.load(player, data, worldSprings)
	local s = stateOf(player)
	data = if type(data) == "table" then data else {}
	if type(data.ach) == "table" then
		for id, value in data.ach do
			if value == true and Defs.ById[id] then
				s.ach[id] = true
			end
		end
	end
	if type(data.eq) == "string" and s.ach[data.eq] then
		s.eq = data.eq
	end
	if type(data.c) == "table" then
		for _, key in COUNTERS do
			s.c[key] = (s.c[key] or 0) + math.max(tonumber(data.c[key]) or 0, 0)
		end
	end
	if type(data.tools) == "table" then
		for id, value in data.tools do
			if value == true and Config.Tools[id] then
				s.tools[id] = true
			end
		end
	end
	if type(data.springs) == "table" then
		for id, value in data.springs do
			if value == true and type(id) == "string" and #id <= 40 then
				s.springs[id] = true
			end
		end
	end
	if type(worldSprings) == "table" then
		for id, value in worldSprings do
			if value and type(id) == "string" and #id <= 40 then
				s.springs[id] = true
			end
		end
	end
	if type(data.flags) == "table" then
		for _, key in { "oasis", "storm", "zone", "colosseum" } do
			if data.flags[key] == true then
				s.flags[key] = true
			end
		end
	end
	if type(data.ms) == "table" then
		for key, value in data.ms do
			if value == true and tonumber(key) then
				s.ms[tostring(key)] = true
			end
		end
	end
	s.daily = cleanDaily(data.daily)
	s.areaSet = {}
	if s.daily then
		for _, id in s.daily.areas do
			s.areaSet[id] = true
		end
	end
	s.loaded = true
	applyTitle(player, s)
	-- (a returning player's old progress unlocks quietly in one batch the first time: evaluate now)
	task.defer(function()
		if states[player] == s then
			local ok, err = pcall(evaluate, player, s)
			if not ok then
				warn("[Progress] first evaluate failed: " .. tostring(err))
			end
			sync(player, s, true)
		end
	end)
end

-- ---------- the 1 second watch: oasis, springs visited, sandstorm, day change ----------
-- The Colosseum (Workspace.Map.Landmarks.Colosseum): a circle inside its outer wall, worked out once from the model.
local colosseum
local function inColosseum(position)
	if colosseum == nil then
		colosseum = false
		local model = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Landmarks") and workspace.Map.Landmarks:FindFirstChild("Colosseum")
		local wall = model and model:FindFirstChild("CO_Ring3_Wall")
		if wall then
			local mn, mx
			for _, part in wall:GetDescendants() do
				if part:IsA("BasePart") then
					local half = part.Size / 2
					local lo, hi = part.Position - half, part.Position + half
					mn = if mn then Vector3.new(math.min(mn.X, lo.X), 0, math.min(mn.Z, lo.Z)) else Vector3.new(lo.X, 0, lo.Z)
					mx = if mx then Vector3.new(math.max(mx.X, hi.X), 0, math.max(mx.Z, hi.Z)) else Vector3.new(hi.X, 0, hi.Z)
				end
			end
			if mn then
				colosseum = { center = (mn + mx) / 2, radius = math.min(mx.X - mn.X, mx.Z - mn.Z) / 2 - 12 }
			end
		end
	end
	if not colosseum then
		return false
	end
	local dx, dz = position.X - colosseum.center.X, position.Z - colosseum.center.Z
	return dx * dx + dz * dz <= colosseum.radius * colosseum.radius
end

local function watchOnce()
	local storm = workspace:GetAttribute("Weather") == "Sandstorm"
	local day = dayKey()
	for player, s in states do
		if s.loaded and player.Parent then
			local d = s.daily
			if d and d.key < day then
				queue(player)
			end
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if root and humanoid and humanoid.Health > 0 and d then
				local changed = false
				local position = root.Position
				if storm and not s.flags.storm then
					s.flags.storm = true
					changed = true
				end
				local here = AreaMap.at(position.X, position.Z)
				-- (walking into an area counts for the "visit areas" daily goal; any area, the oasis too)
				if here and type(here.id) == "string" and #d.visited < 12 and not table.find(d.visited, here.id) then
					table.insert(d.visited, here.id)
					changed = true
				end
				if here and here.id ~= OASIS and not s.flags.zone then
					s.flags.zone = true -- (A08: any zone outside the Ever Oasis)
					changed = true
				end
				if not s.flags.colosseum and inColosseum(position) then
					s.flags.colosseum = true -- (A14: inside the Colosseum's outer wall)
					changed = true
				end
				if here and here.id == OASIS then
					if not s.flags.oasis then
						s.flags.oasis = true
						changed = true
					end
					if not d.oasisVisit then
						d.oasisVisit = true
						changed = true
					end
					if d.oasisSec < OASIS_SECONDS_MAX then
						d.oasisSec += 1
						changed = true
					end
				end
				if not d.springVisit and next(s.springs) then
					for _, spring in CollectionService:GetTagged(Config.Tags.Source) do
						if spring:GetAttribute("Hidden") and spring:GetAttribute("Discovered") == true then
							local id = spring:GetAttribute("AreaId") or spring.Name
							if s.springs[id] and (spring:GetPivot().Position - position).Magnitude <= SPRING_NEAR then
								d.springVisit = true
								changed = true
								break
							end
						end
					end
				end
				if changed then
					queue(player)
				end
			end
		end
	end
end

-- ---------- start ----------
local function remote(folder, name)
	local found = folder:FindFirstChild(name)
	if not found then
		found = Instance.new("RemoteEvent")
		found.Name = name
		found.Parent = folder
	end
	return found
end

local function watch(player)
	stateOf(player)
	player.AttributeChanged:Connect(function(name)
		if name:sub(1, 4) == "Stat" or name:sub(1, 11) == "AreaReward_" then
			queue(player)
		end
	end)
	player.CharacterAdded:Connect(function()
		local s = states[player]
		if s and s.loaded then
			task.defer(applyTitle, player, s)
			task.delay(1, applyTitle, player, s)
		end
	end)
end

function Progress.start()
	local folder = ReplicatedStorage:FindFirstChild("ProgressEvents")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "ProgressEvents"
		folder.Parent = ReplicatedStorage
	end
	remotes = { Sync = remote(folder, "Sync"), Notify = remote(folder, "Notify"), Equip = remote(folder, "Equip") }
	-- the screen asks for the state when it opens (at most once a second)
	remotes.Sync.OnServerEvent:Connect(function(player)
		local now = os.clock()
		if now - (lastSync[player] or 0) < 1 then
			return
		end
		lastSync[player] = now
		local s = states[player]
		if s and s.loaded then
			sync(player, s, true)
		end
	end)
	-- wear a title: only one the player has earned, or none
	remotes.Equip.OnServerEvent:Connect(function(player, id)
		local now = os.clock()
		if now - (lastEquip[player] or 0) < 0.25 then
			return
		end
		lastEquip[player] = now
		if id ~= nil and (type(id) ~= "string" or #id > 4) then
			return
		end
		local s = states[player]
		if not s or not s.loaded then
			return
		end
		if id == nil or id == "" then
			s.eq = nil
		elseif Defs.ById[id] and s.ach[id] then
			s.eq = id
		else
			return -- locked or made up: nothing changes
		end
		applyTitle(player, s)
		notify(player, "equip", s.eq)
		sync(player, s, true)
	end)
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		-- kept a little while: the leaving save may still be reading it
		task.delay(15, function()
			states[player] = nil
		end)
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			local ok, err = pcall(watchOnce)
			if not ok then
				warn("[Progress] watch failed: " .. tostring(err))
			end
		end
	end)
	-- Studio-only test hook (ServerStorage.ProgressDebug, a BindableFunction; not made on live servers)
	if RunService:IsStudio() then
		local hook = Instance.new("BindableFunction")
		hook.Name = "ProgressDebug"
		hook.OnInvoke = function(command, player, a, b)
			local s = states[player]
			if not s then
				return "no state"
			end
			if command == "state" then
				return HttpService:JSONEncode(Progress.snapshot(player) or "not loaded")
			elseif command == "payload" then
				return HttpService:JSONEncode(payload(player, s))
			elseif command == "set" then
				player:SetAttribute(a, b)
				evaluate(player, s)
				return "set"
			elseif command == "add" then
				Progress.add(player, a, b)
				evaluate(player, s)
				return "added"
			elseif command == "eval" then
				evaluate(player, s)
				return "evaluated"
			elseif command == "days" then
				testDays += a
				evaluate(player, s)
				return "day key " .. dayKey()
			elseif command == "tool" then
				Progress.toolUsed(player, a)
				evaluate(player, s)
				return "tool"
			elseif command == "spring" then
				Progress.springFound(player, a)
				evaluate(player, s)
				return "spring"
			elseif command == "cell" then
				Progress.cell(player, a)
				evaluate(player, s)
				return "cell"
			elseif command == "revoke" then
				s.ach[a] = nil -- (test clean-up: takes one achievement back)
				evaluate(player, s)
				return "revoked"
			elseif command == "newday" then
				s.daily = nil -- (test clean-up: a fresh daily set for today)
				evaluate(player, s)
				return "new day set"
			elseif command == "reload" then
				-- saves the record, wipes it, loads it back (what a rejoin or a server change does); returns before == after
				local before = HttpService:JSONEncode(Progress.snapshot(player))
				states[player] = blank()
				Progress.load(player, HttpService:JSONDecode(before), nil)
				task.wait(0.2)
				local after = HttpService:JSONEncode(Progress.snapshot(player))
				return before == after, #before
			end
			return "unknown"
		end
		hook.Parent = game:GetService("ServerStorage")
	end
end

return Progress
