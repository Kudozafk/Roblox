-- ProgressPanel (2026-12-06, spec "Achievements, Titles & Daily Goals"): the Achievements screen, built in GameUI's own
-- "garden-plot" style from GameUI's pieces (passed in as `kit`, so nothing is copied). Four tabs: Achievements (all 24 with
-- progress), Titles (wear one you earned), Daily Goals (three, with the reset countdown) and Journey (the restoration
-- milestones). The server decides everything (ServerScriptService.Water.Progress); this screen only shows the state it is
-- sent (ProgressEvents.Sync), asks to wear a title (ProgressEvents.Equip) and shows the short notices (ProgressEvents.Notify).
-- Opened with the Achievements button or Y.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Defs = require(ReplicatedStorage.Shared.ProgressDefs)

local ProgressPanel = {}

local function comma(n)
	local s = tostring(math.floor(n + 0.5))
	local reversed = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (reversed:gsub("^,", ""))
end

local function clock(seconds)
	seconds = math.max(0, math.floor(seconds))
	return string.format("%02d:%02d:%02d", seconds // 3600, seconds % 3600 // 60, seconds % 60)
end

function ProgressPanel.build(kit)
	local new, text, icon, round, edge, bar = kit.new, kit.text, kit.icon, kit.round, kit.edge, kit.bar
	local C, ICONS, fx = kit.colors, kit.ICONS, kit.fx
	local LEFT = Enum.TextXAlignment.Left
	local state = { ach = {}, cur = {}, goals = {}, ms = {}, eq = nil, cells = 0, resetAt = 0, bonus = false }
	local equipRemote, syncRemote
	local ROW_W = 1028
	-- (2026-12-29) each achievement's own picture once it is unlocked, and each kind of daily goal's
	local ACH_ICON = {
		A01 = "Leaf", A02 = "Leaf", A03 = "Drop", A04 = "Tree", A05 = "House", A06 = "Cloud", A07 = "Leaf", A08 = "LocationPin", A09 = "Spring",
		A10 = "Splash", A11 = "Tree", A12 = "Ruins", A13 = "Sun", A14 = "Colosseum", A15 = "Chest", A16 = "Thunderstorm", A17 = "Ruins", A18 = "Star",
		A20 = "Colosseum", A21 = "Trophy", A22 = "Spring", A23 = "Medal", A24 = "Crown",
	}
	local GOAL_ICON = { plant = "Tree", cells = "Leaf", refill = "Drop", visit = "LocationPin", pour = "Cloud", areas = "Star" }

	local content, wrap = kit.panel(kit.gui, "Achievements", 1100, 560, { icon = ICONS.Trophy })

	-- a line of outlined text inside a row
	local function line(parent, str, size, x, y, w, props)
		local label = text(parent, str, size, { TextWrapped = false, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, size + 6) })
		for key, value in props or {} do
			label[key] = value
		end
		return label
	end

	local function scroller(parent)
		local frame = new("ScrollingFrame", {
			BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 12, ScrollBarImageColor3 = C.GRASS_LIGHT,
			ScrollingDirection = Enum.ScrollingDirection.Y, Visible = false,
		}, parent)
		new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, frame)
		new("UIPadding", { PaddingRight = UDim.new(0, 18), PaddingBottom = UDim.new(0, 6) }, frame)
		return frame
	end

	-- ---------- tabs ----------
	local tabBar = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 76) }, content)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, tabBar)
	local body = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 88), Size = UDim2.new(1, 0, 1, -88) }, content)
	local tabs, views = {}, {}
	local current = "Achievements"
	local refresh

	local function select(name)
		current = name
		for tabName, button in tabs do
			if tabName == name then
				fx.tint(button, C.GREEN, C.GREEN_RIM)
			else
				fx.tint(button, C.BLUE, C.BLUE_RIM)
			end
			views[tabName].Visible = tabName == name
		end
		refresh()
	end
	for index, def in { { "Achievements", "Achievements", 290 }, { "Titles", "Titles", 190 }, { "Daily", "Daily Goals", 270 }, { "Journey", "Journey", 230 } } do
		local button = kit.blockButton(tabBar, def[2], def[3], 76, C.BLUE, C.BLUE_RIM, nil, 30)
		button.LayoutOrder = index
		button.MouseButton1Click:Connect(function()
			select(def[1])
		end)
		tabs[def[1]] = button
		views[def[1]] = scroller(body)
	end

	-- ---------- achievements ----------
	local achRows = {}
	do
		local list = views.Achievements
		for _, id in Defs.Order do
			local def = Defs.ById[id]
			local row, rim = kit.soilCard(list, ROW_W, 108)
			row.LayoutOrder = def.n
			local tile = kit.iconTile(row, 84, ICONS.Lock, 10, 12)
			local tileIcon = tile:FindFirstChildOfClass("ImageLabel")
			local name = line(row, def.name, 32, 106, 4, 560)
			local req = line(row, def.req, 24, 106, 42, 560, { TextColor3 = C.MIST })
			local title = line(row, "Title: " .. def.title, 24, 106, 72, 560, { TextColor3 = Defs.Rarity[def.rarity].color })
			local rarity = line(row, Defs.Rarity[def.rarity].label, 24, ROW_W - 300, 8, 280, { TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Defs.Rarity[def.rarity].color })
			local track, fill = bar(row, 280, 34, 0)
			track.Position = UDim2.fromOffset(ROW_W - 300, 56)
			local count = text(track, "", 24, { TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), ZIndex = 3, TextWrapped = false })
			achRows[id] = { def = def, rim = rim, icon = tileIcon, name = name, fill = fill, count = count, row = row }
		end
	end

	local function refreshAchievements()
		for _, id in Defs.Order do
			local r = achRows[id]
			local def = r.def
			local color = Defs.Rarity[def.rarity].color
			if state.ach[id] then
				r.rim.Color = color
				r.icon.Image = "rbxassetid://" .. ICONS[ACH_ICON[id] or "Trophy"]
				r.name.TextTransparency = 0
				r.fill.Size = UDim2.fromScale(1, 1)
				r.count.Text = "Unlocked!"
			elseif def.future then
				r.rim.Color = C.SOIL_RIM
				r.icon.Image = "rbxassetid://" .. ICONS.Clock
				r.name.TextTransparency = 0.35
				r.fill.Size = UDim2.fromScale(0, 1)
				r.count.Text = "Coming soon"
			else
				r.rim.Color = C.SOIL_RIM
				r.icon.Image = "rbxassetid://" .. ICONS.Lock
				r.name.TextTransparency = 0.2
				local pair = state.cur[id]
				local cur, target = if pair then pair[1] else 0, if pair then pair[2] else (def.target or 1)
				target = math.max(target, 1)
				r.fill.Size = UDim2.fromScale(math.clamp(cur / target, 0, 1), 1)
				r.count.Text = if target > 1 then `{comma(cur)}/{comma(target)}` else "Not yet"
			end
		end
	end

	-- ---------- titles ----------
	local titleRows = {}
	local function wear(id)
		if equipRemote then
			equipRemote:FireServer(id)
		end
	end
	do
		local list = views.Titles
		-- a first row to take the title off
		local row, rim = kit.soilCard(list, ROW_W, 92)
		row.LayoutOrder = 0
		kit.iconTile(row, 68, ICONS.Player, 10, 12)
		line(row, "No title", 34, 96, 8, 560)
		line(row, "Wear only your name.", 24, 96, 50, 560, { TextColor3 = C.MIST })
		local none = kit.blockButton(row, "Remove", 220, 76, C.BLUE, C.BLUE_RIM, nil, 30)
		none.AnchorPoint, none.Position = Vector2.new(1, 0.5), UDim2.new(1, -14, 0.5, 0)
		none.MouseButton1Click:Connect(function()
			wear(nil)
		end)
		titleRows.none = { rim = rim, button = none }
		for _, id in Defs.Order do
			local def = Defs.ById[id]
			local card, cardRim = kit.soilCard(list, ROW_W, 92)
			card.LayoutOrder = def.n
			local tile = kit.iconTile(card, 68, ICONS.Lock, 10, 12)
			local tileIcon = tile:FindFirstChildOfClass("ImageLabel")
			local name = line(card, def.title, 34, 96, 4, 600, { TextColor3 = Defs.Rarity[def.rarity].color })
			local sub = line(card, def.req, 24, 96, 52, 640, { TextColor3 = C.MIST })
			local button = kit.blockButton(card, "Equip", 220, 76, C.GREEN, C.GREEN_RIM, nil, 30)
			button.AnchorPoint, button.Position = Vector2.new(1, 0.5), UDim2.new(1, -14, 0.5, 0)
			local label = button:FindFirstChild("Label")
			button.MouseButton1Click:Connect(function()
				if state.ach[id] and state.eq ~= id then
					wear(id)
				end
			end)
			titleRows[id] = { def = def, rim = cardRim, icon = tileIcon, name = name, sub = sub, button = button, label = label }
		end
	end

	local function refreshTitles()
		titleRows.none.rim.Color = if state.eq == nil then C.GREEN else C.SOIL_RIM
		fx.tint(titleRows.none.button, if state.eq == nil then C.SLOT else C.BLUE, if state.eq == nil then C.SOIL_RIM else C.BLUE_RIM)
		for _, id in Defs.Order do
			local r = titleRows[id]
			local owned = state.ach[id] == true
			r.icon.Image = "rbxassetid://" .. (if owned then ICONS.Medal elseif r.def.future then ICONS.Clock else ICONS.Lock)
			r.name.TextTransparency = if owned then 0 else 0.35
			r.sub.Text = if owned then `From: {r.def.name}` elseif r.def.future then "Coming soon" else `Locked: {r.def.req}`
			if state.eq == id then
				r.rim.Color = C.GREEN
				r.label.Text = "Wearing"
				fx.tint(r.button, C.SLOT, C.SOIL_RIM)
			elseif owned then
				r.rim.Color = C.SOIL_RIM
				r.label.Text = "Equip"
				fx.tint(r.button, C.GREEN, C.GREEN_RIM)
			else
				r.rim.Color = C.SOIL_RIM
				r.label.Text = "Locked"
				fx.tint(r.button, C.SLOT, C.SOIL_RIM)
			end
		end
	end

	-- ---------- daily goals ----------
	local daily = {}
	do
		local list = views.Daily
		local head, headRim = kit.soilCard(list, ROW_W, 70)
		head.LayoutOrder = 0
		daily.summary = line(head, "Today: 0/3 done", 34, 18, 8, 420)
		daily.reset = line(head, "Resets in --:--:--", 28, ROW_W - 470, 8, 450, { TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.MIST })
		daily.bonus = line(head, "", 24, 18, 40, 900, { TextColor3 = C.MIST })
		daily.headRim = headRim
		daily.rows = {}
		for index = 1, 3 do
			local row, rim = kit.soilCard(list, ROW_W, 100)
			row.LayoutOrder = index
			local tile = kit.iconTile(row, 76, ICONS.Calendar, 10, 12)
			daily.rows[index] = {
				row = row, rim = rim, icon = tile:FindFirstChildOfClass("ImageLabel"),
				name = line(row, "", 32, 100, 6, 560), desc = line(row, "", 24, 100, 44, 560, { TextColor3 = C.MIST }),
				reward = line(row, "", 28, ROW_W - 300, 8, 280, { TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.GRASS_LIGHT }),
			}
			local track, fill = bar(row, 280, 34, 0)
			track.Position = UDim2.fromOffset(ROW_W - 300, 54)
			daily.rows[index].fill = fill
			daily.rows[index].count = text(track, "", 24, { TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), ZIndex = 3, TextWrapped = false })
		end
	end

	local function refreshDaily()
		local doneCount = 0
		for index = 1, 3 do
			local r = daily.rows[index]
			local goal = state.goals[index]
			local def = goal and Defs.Daily.ById[goal[1]]
			r.row.Visible = def ~= nil
			if def then
				local p, done = goal[2], goal[3]
				r.name.Text = def.name
				r.desc.Text = def.desc
				r.reward.Text = `+{def.reward} coins`
				r.icon.Image = "rbxassetid://" .. (if done then ICONS.Checkmark else ICONS[GOAL_ICON[def.group] or "Calendar"])
				r.rim.Color = if done then C.GREEN else C.SOIL_RIM
				r.fill.Size = UDim2.fromScale(if done then 1 else math.clamp(p / def.target, 0, 1), 1)
				r.count.Text = if done then "Done!" else `{comma(math.min(p, def.target))}/{comma(def.target)}`
				if done then
					doneCount += 1
				end
			end
		end
		daily.summary.Text = `Today: {doneCount}/3 done`
		daily.bonus.Text = if state.bonus then `All three done: bonus +{Defs.Daily.Bonus} coins paid` else `Finish all three for a bonus of +{Defs.Daily.Bonus} coins`
		daily.headRim.Color = if state.bonus then C.GREEN else C.SOIL_RIM
	end

	-- ---------- journey ----------
	local journey = { rows = {} }
	do
		local list = views.Journey
		local head, headRim = kit.soilCard(list, ROW_W, 150)
		head.LayoutOrder = 0
		line(head, "Your Restoration Journey", 38, 18, 6, 900)
		journey.count = line(head, "", 32, 18, 54, 900, { TextColor3 = C.GRASS_LIGHT })
		local track, fill = bar(head, ROW_W - 40, 34, 0)
		track.Position = UDim2.fromOffset(20, 100)
		journey.fill = fill
		journey.ach = line(head, "", 24, 20, 62, 900, { TextColor3 = C.MIST, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(ROW_W - 940, 14), Size = UDim2.fromOffset(920, 30) })
		for index, milestone in Defs.Milestones do
			local row, rim = kit.soilCard(list, ROW_W, 80)
			row.LayoutOrder = index
			local tile = kit.iconTile(row, 60, ICONS.Lock, 10, 10)
			local name = line(row, `{comma(milestone.at)} patches restored`, 32, 86, 6, 640)
			local reward = line(row, if milestone.mark then milestone.mark else `Reward: {milestone.coins} coins`, 24, 86, 44, 640, { TextColor3 = C.MIST })
			local state2 = line(row, "", 28, ROW_W - 280, 22, 260, { TextXAlignment = Enum.TextXAlignment.Right })
			journey.rows[index] = { milestone = milestone, rim = rim, icon = tile:FindFirstChildOfClass("ImageLabel"), state = state2, name = name }
		end
	end

	local function refreshJourney()
		local cells = state.cells
		local nextGoal
		for _, milestone in Defs.Milestones do
			if cells < milestone.at then
				nextGoal = milestone
				break
			end
		end
		local last = Defs.Milestones[#Defs.Milestones]
		local target = (nextGoal or last).at
		journey.count.Text = `{comma(cells)} / {comma(target)} restored patches`
		journey.fill.Size = UDim2.fromScale(math.clamp(cells / target, 0, 1), 1)
		local unlocked = 0
		for _ in state.ach do
			unlocked += 1
		end
		journey.ach.Text = `Achievements {unlocked}/{#Defs.Order}`
		for _, r in journey.rows do
			local done = state.ms[tostring(r.milestone.at)] == true
			r.rim.Color = if done then (if r.milestone.mark then C.GRASS_LIGHT else C.GREEN) else C.SOIL_RIM
			r.icon.Image = "rbxassetid://" .. (if done then (if r.milestone.mark then ICONS.Crown else ICONS.Checkmark) else ICONS.Lock)
			r.state.Text = if done then "Reached!" else `{comma(math.max(r.milestone.at - cells, 0))} to go`
			r.state.TextColor3 = if done then C.GREEN else C.MIST
		end
	end

	function refresh()
		if not wrap.Visible then
			return
		end
		if current == "Achievements" then
			refreshAchievements()
		elseif current == "Titles" then
			refreshTitles()
		elseif current == "Daily" then
			refreshDaily()
		else
			refreshJourney()
		end
	end

	-- the countdown to the server's reset (the server's clock, not the device's)
	task.spawn(function()
		while true do
			task.wait(1)
			if wrap.Visible and current == "Daily" and state.resetAt > 0 then
				daily.reset.Text = "Resets in " .. clock(state.resetAt - workspace:GetServerTimeNow())
			end
		end
	end)

	-- ---------- opening ----------
	fx.wraps.Achievements = wrap
	fx.onOpen[wrap] = function()
		if syncRemote then
			syncRemote:FireServer()
		end
		select(current)
	end
	kit.nav.Achievements.MouseButton1Click:Connect(function()
		fx.toggle(wrap)
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and not fx.titleOpen and input.KeyCode == Enum.KeyCode.Y then
			fx.toggle(wrap)
		end
	end)
	select("Achievements")

	-- ---------- the server's word ----------
	local queue, running = {}, false
	local function say(iconId, str)
		table.insert(queue, { iconId, str })
		if not running then
			running = true
			task.spawn(function()
				while #queue > 0 do
					-- (2027-01-01) not over an artifact's scene or its nameplate: the news waits until it is over
					local screens = game:GetService("Players").LocalPlayer:FindFirstChild("PlayerGui")
					local plate = screens and screens:FindFirstChild("ArtifactCard")
					while screens and (screens:GetAttribute("ArtifactReveal") == true or (plate and plate.Enabled)) do
						task.wait(0.3)
					end
					local item = table.remove(queue, 1)
					fx.notify(item[1], item[2], 3.2)
					task.wait(1.1)
				end
				running = false
			end)
		end
	end
	local function onNotify(kind, a, b)
		if kind == "ach" then
			local def = Defs.ById[a]
			if def then
				say(ICONS.Trophy, "Achievement: " .. def.name)
				say(ICONS.Medal, "Title unlocked: " .. def.title)
			end
		elseif kind == "achMany" then
			say(ICONS.Trophy, `{a} achievements unlocked! Press Y`)
		elseif kind == "goal" then
			local def = Defs.Daily.ById[a]
			if def then
				say(ICONS.Calendar, `Daily goal done: {def.name} +{b}`)
			end
		elseif kind == "goalsAll" then
			say(ICONS.Star, `All daily goals done! +{a} bonus coins`)
		elseif kind == "ms" then
			say(ICONS.Leaf, `{comma(a)} patches restored!` .. (if b and b > 0 then ` +{b} coins` else ""))
		elseif kind == "equip" then
			local def = a and Defs.ById[a]
			say(ICONS.Medal, if def then `Title: {def.title}` else "Title removed")
		end
	end
	task.spawn(function()
		local events = ReplicatedStorage:WaitForChild("ProgressEvents", 60)
		if not events then
			warn("[ProgressPanel] ProgressEvents never appeared: achievements are off for this player")
			return
		end
		equipRemote, syncRemote = events:WaitForChild("Equip"), events:WaitForChild("Sync")
		events:WaitForChild("Notify").OnClientEvent:Connect(onNotify)
		local last = 0
		syncRemote.OnClientEvent:Connect(function(data)
			if type(data) ~= "table" then
				return
			end
			state.ach, state.cur, state.goals, state.ms = data.ach or {}, data.cur or {}, data.goals or {}, data.ms or {}
			state.eq, state.cells, state.resetAt, state.bonus = data.eq, data.cells or 0, data.resetAt or 0, data.bonus == true
			-- (kept to a few redraws a second)
			local now = os.clock()
			if now - last > 0.3 then
				last = now
				refresh()
			else
				task.delay(0.35, refresh)
			end
		end)
		syncRemote:FireServer()
	end)

	return wrap
end

return ProgressPanel
