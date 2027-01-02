-- JournalRecords (2027-01-01, owner: "the achievement tab will be integrated into the journal so you can work on that and make it look
-- detailed"): four chapters of the Restorer's Journal (Shared.UI.JournalPanel, whose pen draws them): Achievements (a wax seal in its
-- rarity's colour for every one you have), Titles (wear one you earned), Daily Goals (three, with the reset countdown) and My Journey
-- (your numbers, and the patches you restored). It took over everything the Achievements screen did (ProgressPanel, 2026-12-06).
-- The server decides everything (ServerScriptService.Water.Progress); this only shows the state it is sent (ProgressEvents.Sync), asks
-- to wear a title (ProgressEvents.Equip) and shows the short notices (ProgressEvents.Notify). What there is: Shared.ProgressDefs.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Defs = require(ReplicatedStorage.Shared.ProgressDefs)
local player = Players.LocalPlayer
local rgb = Color3.fromRGB

local Records = {}

-- each achievement's drawing, and each kind of daily goal's
local ACH = {
	A01 = "Leaf", A02 = "Cactus", A03 = "Drop", A04 = "Tree", A05 = "House", A06 = "Cloud", A07 = "Leaf", A08 = "LocationPin", A09 = "Spring",
	A10 = "Splash", A11 = "Tree", A12 = "Ruins", A13 = "Sun", A14 = "Colosseum", A15 = "OldChest", A16 = "Thunderstorm", A17 = "Ruins", A18 = "Star",
	A20 = "Colosseum", A21 = "Trophy", A22 = "Spring", A23 = "Medal", A24 = "Crown",
}
local GOAL = { plant = "Tree", cells = "Leaf", refill = "Drop", visit = "LocationPin", pour = "Cloud", areas = "Star" }
-- a rarity's wax, and its ink (dark enough to read on parchment)
local WAX = { Common = rgb(206, 222, 158), Uncommon = rgb(120, 222, 112), Rare = rgb(108, 206, 255), Epic = rgb(206, 142, 255), Legendary = rgb(255, 206, 76), Mythic = rgb(255, 106, 116) }
local INKS = { Common = rgb(88, 100, 40), Uncommon = rgb(30, 104, 44), Rare = rgb(18, 92, 132), Epic = rgb(108, 46, 158), Legendary = rgb(158, 96, 4), Mythic = rgb(170, 28, 48) }
local RARITIES = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" }
local STAT_ICONS = { StatCells = "Leaf", StatPours = "Cloud", StatWater = "Drop", StatPlants = "Tree", StatSprings = "Spring", StatAreas = "Star" }
-- shorter than Config.Stats' own labels, to fit the page
local STAT_WORDS = { StatCells = "Ground restored", StatPours = "Pours and sprays", StatWater = "Water used", StatPlants = "Plants started", StatSprings = "Springs found", StatAreas = "Areas completed" }

local function clock(seconds)
	seconds = math.max(0, math.floor(seconds))
	return string.format("%02d:%02d:%02d", seconds // 3600, seconds % 3600 // 60, seconds % 60)
end

-- pen: JournalPanel's drawing pieces
function Records.build(kit, pen)
	local new, fx, ICONS, comma = kit.new, kit.fx, kit.ICONS, kit.commas
	local line, sketch, drawing, progress, rule, pressed, leatherWords = pen.line, pen.sketch, pen.drawing, pen.progress, pen.rule, pen.pressed, pen.leatherWords
	local TITLE, INK, INK_SOFT, INK_RED, INK_GREEN, SCRAP = pen.TITLE, pen.INK, pen.INK_SOFT, pen.INK_RED, pen.INK_GREEN, pen.SCRAP
	local RIGHT, CENTRE = Enum.TextXAlignment.Right, Enum.TextXAlignment.Center
	local X, INNER, LIST_X, LIST_W = 62, 446, 588, 446
	local state = { ach = {}, cur = {}, goals = {}, ms = {}, eq = nil, cells = 0, resetAt = 0, bonus = false }
	local equipRemote, syncRemote
	local fresh = {} -- achievements unlocked since their chapter was last read
	local lead = {} -- the last ones of those: they stay at the top of the list

	-- a scrap of paler paper laid on the page
	local function scrap(parent, w, h, order, x, y)
		return new("ImageLabel", { Name = "Scrap", BackgroundTransparency = 1, Image = pen.IMAGES.Scrap, ImageColor3 = SCRAP, Position = UDim2.fromOffset(x or 0, y or 0), Size = UDim2.fromOffset(w, h), LayoutOrder = order or 0, ZIndex = 4 }, parent)
	end
	-- a wax seal with a drawing pressed into it. Returns a function: seal(colour or nil, drawing's name)
	local function seal(parent, px, x, y)
		local wax = new("ImageLabel", { Name = "Wax", BackgroundTransparency = 1, Image = pen.IMAGES.Wax, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(px, px), ZIndex = 5 }, parent)
		local picture = drawing(wax, "Lock", math.floor(px * 0.58), math.floor(px * 0.21), math.floor(px * 0.2))
		picture.ZIndex = 6
		return function(color, name)
			wax.ImageColor3, wax.ImageTransparency = color or rgb(176, 148, 108), if color then 0 else 0.55
			sketch(picture, name)
			picture.ImageTransparency = if color then 0 else 0.35
		end, wax
	end
	local function heading(page, name, words, x, w)
		drawing(page, name, 62, x - 4, 28)
		line(page, words, 48, x + 66, 36, w - 66, { FontFace = TITLE })
		rule(page, x, 98, w)
	end
	local function wrapped(parent, size, x, y, w, rows, props)
		local label = line(parent, "", size, x, y, w, props)
		label.TextWrapped, label.TextYAlignment, label.TextTruncate, label.LineHeight = true, Enum.TextYAlignment.Top, Enum.TextTruncate.AtEnd, 0.86
		label.Position, label.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, math.floor(size * 1.32 * rows))
		return label
	end
	local function share(id) -- how far along: 0 to 1, the count and its goal
		local def = Defs.ById[id]
		local pair = state.cur[id]
		local cur, target = if pair then pair[1] else 0, math.max(if pair then pair[2] else (def.target or 1), 1)
		return math.clamp(cur / target, 0, 1), cur, target
	end

	-- ---------- Achievements ----------
	local page = pen.chapter("Achievements")
	heading(page, "Trophy", "Achievements", X, INNER)
	local allFill, allCount = progress(page, X, 112, INNER, 46, 30)
	local tally = {}
	for i, rarity in RARITIES do
		local x, y = X + (i - 1) % 3 * 150, 168 + (i - 1) // 3 * 78
		local set = seal(page, 70, x - 2, y)
		set(WAX[rarity], "Star")
		tally[rarity] = { set = set, count = line(page, "", 32, x + 70, y + 8, 78, { FontFace = TITLE }) }
		line(page, rarity, 21, x + 70, y + 42, 84, { TextColor3 = INKS[rarity] })
	end
	line(page, "Almost there", 27, X + 4, 332, 260, { TextColor3 = INK_SOFT })
	local nextCard = scrap(page, INNER + 8, 156, 0, X - 4, 356)
	local nextSeal = seal(nextCard, 88, 18, 20)
	local nextName = line(nextCard, "", 34, 116, 20, INNER - 128, { FontFace = TITLE })
	local nextReq = wrapped(nextCard, 24, 116, 54, INNER - 132, 1, { TextColor3 = INK_SOFT })
	local nextFill, nextCount = progress(nextCard, 116, 92, INNER - 136, 38, 26)

	line(page, "All achievements", 44, LIST_X + 4, 40, 400, { FontFace = TITLE })
	rule(page, LIST_X, 92, LIST_W)
	local achList = pen.scroller(page, "List")
	local achRows = {}
	for index, id in Defs.Order do
		local def = Defs.ById[id]
		local card = scrap(achList, LIST_W, 176, index)
		card.Name = id
		local set, wax = seal(card, 100, 16, 24)
		local row = { def = def, card = card, set = set, wax = wax }
		row.name = line(card, def.name, 33, 124, 20, LIST_W - 144, { FontFace = TITLE })
		row.req = wrapped(card, 24, 124, 56, LIST_W - 146, 2, { TextColor3 = INK_SOFT })
		row.req.Text = def.req
		row.rarity = line(card, Defs.Rarity[def.rarity].label, 22, 16, 126, 100, { TextXAlignment = CENTRE, TextColor3 = INKS[def.rarity] })
		row.fill, row.count, row.track = progress(card, 124, 124, LIST_W - 146, 34, 25)
		row.title = line(card, `Title: {def.title}`, 26, 124, 124, LIST_W - 146, { TextColor3 = INKS[def.rarity], Visible = false })
		-- the stamp on a finished one
		row.stamp = line(card, "DONE", 25, LIST_W - 104, 74, 80, { TextXAlignment = CENTRE, TextColor3 = INK_GREEN, Rotation = -11, Visible = false, TextTransparency = 0.1 })
		new("UIStroke", { Color = INK_GREEN, Thickness = 2.5, Transparency = 0.15, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, row.stamp)
		kit.round(row.stamp, 6)
		achRows[id] = row
	end
	local function showAchievements()
		if next(fresh) then
			lead = table.clone(fresh)
		end
		local done, count, all = 0, {}, {}
		local best, bestShare = nil, -1
		for index, id in Defs.Order do
			local row = achRows[id]
			local def = row.def
			local have = state.ach[id] == true
			all[def.rarity] = (all[def.rarity] or 0) + 1
			local part, cur, target = share(id)
			if have then
				done += 1
				count[def.rarity] = (count[def.rarity] or 0) + 1
			elseif not def.future and part > bestShare then
				best, bestShare = id, part
			end
			row.set(if have then WAX[def.rarity] else nil, if have then ACH[id] or "Trophy" else "Lock")
			row.card.ImageColor3 = if have then rgb(255, 240, 200) else rgb(226, 206, 172)
			row.card.LayoutOrder = if lead[id] then index - 100 else index -- the newest first
			row.name.TextTransparency = if have then 0 else 0.2
			row.track.Visible, row.title.Visible, row.stamp.Visible = not have, have, have
			row.fill(part)
			row.count.Text = if def.future then "Coming soon" elseif target > 1 then `{comma(cur)} / {comma(target)}` else "Not yet"
		end
		for _, rarity in RARITIES do
			local t, n, of = tally[rarity], count[rarity] or 0, all[rarity] or 0
			t.count.Text = `{n}/{of}`
			t.set(if n > 0 then WAX[rarity] else nil, if n > 0 then (if n == of then "Crown" else "Star") else "Lock")
		end
		allFill(done / #Defs.Order)
		allCount.Text = `{done} of {#Defs.Order} unlocked`
		nextCard.Visible = best ~= nil
		if best then
			local def = Defs.ById[best]
			local part, cur, target = share(best)
			nextSeal(nil, ACH[best] or "Trophy")
			nextName.Text, nextReq.Text = def.name, def.req
			nextFill(part)
			nextCount.Text = if target > 1 then `{comma(cur)} / {comma(target)}` else "Not yet"
		end
		if pen.isOpen("Achievements") and next(fresh) then
			table.clear(fresh)
			pen.news("Achievements", false)
		end
	end

	-- ---------- Titles ----------
	page = pen.chapter("Titles")
	heading(page, "Medal", "Titles", X, INNER)
	line(page, "You are wearing", 27, X + 4, 116, INNER, { TextColor3 = INK_SOFT })
	local plate = scrap(page, INNER + 8, 168, 0, X - 4, 146)
	local plateSeal = seal(plate, 112, 18, 26)
	local plateTitle = wrapped(plate, 38, 140, 34, INNER - 154, 2, { FontFace = TITLE })
	local plateName = line(plate, player.DisplayName, 27, 140, 124, INNER - 154, { TextColor3 = INK_SOFT })
	local worn = 0
	local function wear(id)
		if equipRemote and os.clock() - worn > 0.25 then
			worn = os.clock()
			equipRemote:FireServer(id)
			fx.sound("ShopOpen")
		end
	end
	local off = pressed("TakeOff", page, pen.IMAGES.Tab, X + 88, 324, INNER - 176, 80, function()
		if state.eq then
			wear(nil)
		end
	end)
	local offWords = leatherWords(off, "Take it off", 32)
	wrapped(page, 26, X + 6, 424, INNER - 12, 2, { TextColor3 = INK_SOFT }).Text = "Every achievement gives a title. Others see it under your name."
	line(page, "My titles", 44, LIST_X + 4, 40, 400, { FontFace = TITLE })
	rule(page, LIST_X, 92, LIST_W)
	local titleList = pen.scroller(page, "List")
	local titleRows = {}
	for index, id in Defs.Order do
		local def = Defs.ById[id]
		local card = scrap(titleList, LIST_W, 112, index)
		card.Name = id
		local row = { def = def, card = card, set = seal(card, 74, 14, 18) }
		row.name = line(card, def.title, 31, 94, 22, LIST_W - 254, { FontFace = TITLE, TextColor3 = INKS[def.rarity], TextScaled = false })
		row.sub = wrapped(card, 21, 94, 54, LIST_W - 256, 2, { TextColor3 = INK_SOFT })
		row.button = pressed("Wear", card, pen.IMAGES.Tab, LIST_W - 156, 20, 142, 72, function()
			if state.ach[id] and state.eq ~= id then
				wear(id)
			end
		end)
		row.label = leatherWords(row.button, "Wear", 28)
		titleRows[id] = row
	end
	local function showTitles()
		local now = state.eq and Defs.ById[state.eq]
		plateSeal(if now then WAX[now.rarity] else nil, if now then ACH[state.eq] or "Medal" else "Player")
		plateTitle.Text, plateTitle.TextColor3 = if now then now.title else "No title", if now then INKS[now.rarity] else INK_SOFT
		plateName.Text = if now then `{player.DisplayName}, {Defs.Rarity[now.rarity].label} title` else player.DisplayName
		off.ImageColor3, offWords.TextTransparency = if now then rgb(255, 255, 255) else rgb(150, 138, 130), if now then 0 else 0.45
		for index, id in Defs.Order do
			local row = titleRows[id]
			local have, on = state.ach[id] == true, state.eq == id
			row.set(if have then WAX[row.def.rarity] else nil, if have then ACH[id] or "Medal" else "Lock")
			row.name.TextTransparency = if have then 0 else 0.35
			row.sub.Text = if have then `From: {row.def.name}` elseif row.def.future then "Coming soon" else row.def.req
			row.card.ImageColor3 = if on then rgb(232, 250, 190) elseif have then rgb(255, 240, 200) else rgb(226, 206, 172)
			row.card.LayoutOrder = if on then 0 elseif have then index else 100 + index -- what can be worn comes first
			row.button.Visible = have
			row.button.ImageColor3 = if on then rgb(168, 220, 140) else rgb(255, 255, 255)
			row.label.Text = if on then "Wearing" else "Wear"
		end
	end

	-- ---------- Daily Goals ----------
	page = pen.chapter("Daily")
	heading(page, "Calendar", "Daily Goals", X, INNER)
	drawing(page, "Clock", 92, X, 116)
	line(page, "New goals in", 27, X + 104, 124, INNER - 104, { TextColor3 = INK_SOFT })
	local reset = line(page, "--:--:--", 50, X + 104, 156, INNER - 104, { FontFace = TITLE })
	rule(page, X, 222, INNER)
	local dayWords = line(page, "", 33, X + 4, 240, INNER, { FontFace = TITLE })
	local lights = {}
	for i = 1, 3 do
		lights[i] = seal(page, 104, X + 24 + (i - 1) * 146, 278)
	end
	local bonusCard = scrap(page, INNER + 8, 108, 0, X - 4, 396)
	drawing(bonusCard, "OldChest", 82, 20, 13)
	local bonusName = line(bonusCard, "", 32, 116, 22, INNER - 128, { FontFace = TITLE })
	local bonusWords = line(bonusCard, "", 25, 116, 58, INNER - 128, { TextColor3 = INK_SOFT })
	line(page, "Today", 44, LIST_X + 4, 40, 320, { FontFace = TITLE })
	rule(page, LIST_X, 92, LIST_W)
	local goalRows = {}
	for i = 1, 3 do
		local card = scrap(page, LIST_W + 6, 138, 0, LIST_X - 2, 102 + (i - 1) * 138)
		local row = { card = card, picture = drawing(card, "Calendar", 92, 18, 20) }
		row.name = line(card, "", 33, 122, 18, LIST_W - 236, { FontFace = TITLE })
		row.desc = line(card, "", 25, 122, 52, LIST_W - 140, { TextColor3 = INK_SOFT })
		row.coin = drawing(card, "Coin", 34, LIST_W - 98, 15)
		row.reward = line(card, "", 30, LIST_W - 62, 19, 56, { TextColor3 = INK_RED })
		row.fill, row.count = progress(card, 122, 84, LIST_W - 142, 36, 26)
		goalRows[i] = row
	end
	local function showDaily()
		local done = 0
		for i, row in goalRows do
			local goal = state.goals[i]
			local def = goal and Defs.Daily.ById[goal[1]]
			row.card.Visible = def ~= nil
			if def then
				local finished = goal[3] == true
				done += if finished then 1 else 0
				sketch(row.picture, if finished then "Checkmark" else GOAL[def.group] or "Calendar")
				row.name.Text, row.desc.Text, row.reward.Text = def.name, def.desc, `+{def.reward}`
				row.card.ImageColor3 = if finished then rgb(232, 250, 190) else SCRAP
				row.fill(if finished then 1 else math.clamp(goal[2] / def.target, 0, 1))
				row.count.Text = if finished then "Done!" else `{comma(math.min(goal[2], def.target))} / {comma(def.target)}`
			end
			lights[i](if def and goal[3] == true then WAX.Uncommon else nil, if def then (if goal[3] == true then "Checkmark" else GOAL[def.group] or "Calendar") else "Calendar")
		end
		dayWords.Text = if done == 3 then "All three are done!" else `{done} of 3 done today`
		bonusName.Text = if state.bonus then "Bonus paid!" else "All three: a bonus"
		bonusWords.Text = `+{Defs.Daily.Bonus} coins on top`
		bonusCard.ImageColor3 = if state.bonus then rgb(232, 250, 190) else SCRAP
	end

	-- ---------- My Journey ----------
	page = pen.chapter("Journey")
	heading(page, "Leaf", "My Journey", X, INNER)
	local statLabels = {}
	local function stat(order, name, label)
		local row = new("Frame", { Name = label, BackgroundTransparency = 1, Position = UDim2.fromOffset(X, 108 + (order - 1) * 57), Size = UDim2.fromOffset(INNER, 56), ZIndex = 4 }, page)
		drawing(row, name, 52, 2, 1)
		line(row, label, 30, 64, 13, INNER - 210)
		rule(row, 58, 54, INNER - 60)
		return line(row, "", 34, INNER - 158, 11, 150, { TextXAlignment = RIGHT, TextColor3 = INK_RED })
	end
	for index, def in kit.WaterConfig.Stats do
		statLabels[def.key] = stat(index, STAT_ICONS[def.key] or "Star", STAT_WORDS[def.key] or def.label)
	end
	local allTime = stat(#kit.WaterConfig.Stats + 1, "Player", "By all players")
	line(page, "My green patches", 44, LIST_X + 4, 40, 400, { FontFace = TITLE })
	rule(page, LIST_X, 92, LIST_W)
	local wayFill, wayCount = progress(page, LIST_X, 102, LIST_W, 44, 29)
	local markRows = {}
	for i, mark in Defs.Milestones do
		local card = scrap(page, LIST_W + 6, 86, 0, LIST_X - 2, 150 + (i - 1) * 84)
		local row = { mark = mark, card = card, set = seal(card, 62, 14, 11) }
		line(card, `{comma(mark.at)} patches`, 30, 86, 13, 220, { FontFace = TITLE })
		line(card, if mark.mark then mark.mark else `Reward: {mark.coins} coins`, 22, 86, 47, 230, { TextColor3 = INK_SOFT })
		row.state = line(card, "", 25, LIST_W - 146, 29, 134, { TextXAlignment = RIGHT })
		markRows[i] = row
	end
	if fx.wraps then
		local far = pressed("ToProgression", page, pen.IMAGES.Tab, LIST_X + 34, 484, LIST_W - 68, 58, function()
			if fx.wraps.Progression then
				fx.open(fx.wraps.Progression)
			end
		end)
		far.ScaleType, far.SliceCenter, far.SliceScale = Enum.ScaleType.Slice, Rect.new(150, 120, 874, 243), 0.2
		drawing(far, "Progress", 44, 18, 7).ZIndex = 7
		leatherWords(far, "The whole desert's way", 27, 44)
	end
	local function showJourney()
		for key, label in statLabels do
			label.Text = comma(tonumber(player:GetAttribute(key)) or 0)
		end
		allTime.Text = comma(tonumber(workspace:GetAttribute("GlobalRestored")) or 0)
		local cells = state.cells
		local goal = Defs.Milestones[#Defs.Milestones]
		for _, mark in Defs.Milestones do
			if cells < mark.at then
				goal = mark
				break
			end
		end
		wayFill(cells / goal.at)
		wayCount.Text = `{comma(cells)} / {comma(goal.at)}`
		for _, row in markRows do
			local done = state.ms[tostring(row.mark.at)] == true
			row.set(if done then (if row.mark.mark then WAX.Legendary else WAX.Uncommon) else nil, if done then (if row.mark.mark then "Crown" else "Checkmark") else "Lock")
			row.card.ImageColor3 = if done then rgb(232, 250, 190) else SCRAP
			row.state.Text = if done then "Reached!" else `{comma(math.max(row.mark.at - cells, 0))} to go`
			row.state.TextColor3 = if done then INK_GREEN else INK_RED
		end
	end

	pen.onShow.Achievements, pen.onShow.Titles, pen.onShow.Daily, pen.onShow.Journey = showAchievements, showTitles, showDaily, showJourney
	local function refresh()
		for _, name in { "Achievements", "Titles", "Daily", "Journey" } do
			if pen.isOpen(name) then
				pen.onShow[name]()
			end
		end
	end
	-- the countdown to the server's reset (the server's clock, not the device's), and the numbers of the journey
	task.spawn(function()
		while true do
			if pen.isOpen("Daily") and state.resetAt > 0 then
				reset.Text = clock(state.resetAt - workspace:GetServerTimeNow())
			elseif pen.isOpen("Journey") then
				showJourney()
			end
			task.wait(0.5)
		end
	end)

	-- ---------- the server's word ----------
	local queue, running = {}, false
	local function say(iconId, str)
		table.insert(queue, { iconId, str })
		if not running then
			running = true
			task.spawn(function()
				while #queue > 0 do
					-- (2027-01-01) not over an artifact's scene or its nameplate: the news waits until it is over
					local screens = player:FindFirstChild("PlayerGui")
					local plateGui = screens and screens:FindFirstChild("ArtifactCard")
					while screens and (screens:GetAttribute("ArtifactReveal") == true or (plateGui and plateGui.Enabled)) do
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
				fresh[a] = true
				pen.news("Achievements", true)
				say(ICONS.Trophy, "Achievement: " .. def.name)
				say(ICONS.Medal, "Title unlocked: " .. def.title)
			end
		elseif kind == "achMany" then
			pen.news("Achievements", true)
			fresh.many = true
			say(ICONS.Trophy, `{a} achievements unlocked! See your Journal (Y)`)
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
			warn("[JournalRecords] ProgressEvents never appeared: achievements are off for this player")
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

	return {
		ask = function() -- the newest state, when the book is opened
			if syncRemote then
				syncRemote:FireServer()
			end
		end,
	}
end

return Records
