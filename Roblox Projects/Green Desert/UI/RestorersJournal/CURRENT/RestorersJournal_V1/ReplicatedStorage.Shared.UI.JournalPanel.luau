-- JournalPanel: the Restorer's Journal, an old book found in the desert (2026-12-30, owner: "make the journal an actual desert
-- weathered down book"). It lies open: cracked leather, tarnished brass corners (one has lost its stone), thread in the
-- binding, sand in the fold, and two torn parchment pages with stains, creases and somebody's drawings. The book itself is
-- a Blender render in two halves; the words are ink, the pictures are the HUD's icons redrawn in ink and watercolour, the
-- bars are painted by hand, the areas are scraps of paper laid on the page and the close button is a wax seal.
-- Left page: where you are (the area, how far it is restored, its spring and reward, the whole desert). Right page, two
-- leather tabs: every area with its reward to claim, and your statistics.
-- Built from GameUI's pieces (passed in as `kit`). Opened with J, the Journal button or Menu > Journal.
-- Claiming fires WaterEvents.Claim ("area", id); the server checks it (Water.Areas). A red "!" on the Journal button and a
-- notice say when a reward is waiting.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local JournalPanel = {}

local STAT_ICONS = { StatCells = "Leaf", StatPours = "Cloud", StatWater = "Drop", StatPlants = "Tree", StatSprings = "Spring", StatAreas = "Star" }
local AREA_ICONS = { KingdomOfSolara = "Colosseum", RuinsOfSolara = "Ruins", SunScarBasin = "Sun" }
local IMAGES = {
	Left = "rbxassetid://91050113060898", Right = "rbxassetid://76092921360974", Tab = "rbxassetid://87072731965574", Seal = "rbxassetid://101377335549846",
	Scrap = "rbxassetid://71864792857200", BarFrame = "rbxassetid://139933853892519", BarFill = "rbxassetid://138398973994495", BarBack = "rbxassetid://129163618697164",
	Sketches = "rbxassetid://86338444451715",
}
-- the drawings' places on the sheet (1024 x 1024, four in a row, 256 each)
local SKETCHES = {}
for index, name in { "Tree", "Colosseum", "Ruins", "Sun", "Spring", "Drop", "ShoppingCart", "Chest", "LocationPin", "Leaf", "Coin", "Upgrade", "Gift", "Cloud", "Star", "Player" } do
	SKETCHES[name] = Vector2.new((index - 1) % 4 * 256, (index - 1) // 4 * 256)
end
local TITLE = Font.new("rbxasset://fonts/families/Fondamento.json") -- a pen's broad strokes
local HAND = Font.new("rbxasset://fonts/families/Kalam.json", Enum.FontWeight.Bold) -- handwriting

function JournalPanel.build(kit)
	local new, text, round, edge = kit.new, kit.text, kit.round, kit.edge
	local C, ICONS, fx = kit.colors, kit.ICONS, kit.fx
	local WaterConfig = kit.WaterConfig
	local player = Players.LocalPlayer
	local claimRemote = ReplicatedStorage:WaitForChild("WaterEvents"):WaitForChild("Claim")
	local rgb = Color3.fromRGB
	local INK, INK_SOFT, INK_RED, INK_GREEN = rgb(62, 32, 12), rgb(104, 66, 34), rgb(152, 34, 20), rgb(52, 98, 26)
	local SCRAP, CREAM = rgb(250, 234, 204), rgb(255, 238, 206)
	local LEFT, RIGHT, CENTRE = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center

	-- the panel gives the size, the fit to any screen and the opening; everything it draws makes way for the book
	local content, wrap = kit.panel(kit.gui, "Restorer's Journal", 1100, 560, { icon = ICONS.Book })
	wrap.Name = "Journal"
	fx.wraps.Stats = wrap
	local book = content.Parent
	book:ClearAllChildren()
	book.Name, book.BackgroundTransparency = "Book", 1
	for index, side in { "Left", "Right" } do
		new("ImageLabel", { Name = side .. "Half", BackgroundTransparency = 1, Image = IMAGES[side], Position = UDim2.fromScale((index - 1) * 0.5, 0), Size = UDim2.fromScale(0.5, 1), ZIndex = 1 }, book)
	end

	-- ---------- pen, brush and paper ----------
	local function line(parent, str, size, x, y, w, props)
		local tall = math.floor(size * 1.5)
		local label = text(parent, str, size, { TextWrapped = false, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 5 })
		label:FindFirstChildOfClass("UIStroke"):Destroy()
		label.FontFace, label.TextColor3 = HAND, INK
		label.Position, label.Size = UDim2.fromOffset(x, y - math.floor((tall - size) / 2)), UDim2.fromOffset(w, tall)
		for key, value in props or {} do
			label[key] = value
		end
		return label
	end
	local function sketch(picture, name)
		picture.ImageRectOffset = SKETCHES[name] or SKETCHES.Star
	end
	local function drawing(parent, name, px, x, y)
		local picture = new("ImageLabel", { Name = "Drawing", BackgroundTransparency = 1, Image = IMAGES.Sketches, ImageRectSize = Vector2.new(256, 256), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(px, px), ZIndex = 5 }, parent)
		sketch(picture, name)
		return picture
	end
	-- a bar drawn in ink and filled with a green wash. Returns a function that sets how full it is (0-1), and its words
	local function progress(parent, x, y, w, h, size)
		local function layer(image, z, within)
			return new("ImageLabel", { BackgroundTransparency = 1, Image = image, ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(60, 40, 708, 88), SliceScale = 0.42, Size = UDim2.fromOffset(w, h), ZIndex = z }, within)
		end
		local track = new("Frame", { Name = "Bar", BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), ZIndex = 5 }, parent)
		local back = layer(IMAGES.BarBack, 5, track)
		back.Position, back.Size = UDim2.fromOffset(4, 4), UDim2.fromOffset(w - 8, h - 8)
		local window = new("Frame", { Name = "Fill", BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.fromOffset(5, 5), Size = UDim2.fromOffset(0, h - 10), ZIndex = 6 }, track)
		local wash = layer(IMAGES.BarFill, 6, window)
		wash.Size = UDim2.fromOffset(w - 10, h - 10)
		layer(IMAGES.BarFrame, 7, track)
		local count = line(track, "", size, 0, math.floor((h - size) / 2), w, { TextXAlignment = CENTRE, ZIndex = 8 })
		new("UIStroke", { Color = CREAM, Thickness = 2.5, Transparency = 0.15 }, count)
		return function(fraction)
			window.Size = UDim2.fromOffset(math.floor((w - 10) * math.clamp(fraction, 0, 1) + 0.5), h - 10)
		end, count, track
	end
	local function rule(parent, x, y, w)
		local stroke = new("Frame", { Name = "Rule", BackgroundColor3 = INK, BorderSizePixel = 0, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 2), ZIndex = 4 }, parent)
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.08, 0.45), NumberSequenceKeypoint.new(0.9, 0.6), NumberSequenceKeypoint.new(1, 1) }) }, stroke)
	end
	-- a piece of leather or wax you can press: it swells a little under the pointer and gives when pressed
	local function pressed(name, parent, image, x, y, w, h, onClick)
		local button = new("ImageButton", { Name = name, BackgroundTransparency = 1, AutoButtonColor = false, Image = image, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + w / 2, y + h / 2), Size = UDim2.fromOffset(w, h), ZIndex = 6 }, parent)
		local scale = new("UIScale", {}, button)
		local function to(size)
			return function()
				TweenService:Create(scale, TweenInfo.new(0.1), { Scale = size }):Play()
			end
		end
		button.MouseEnter:Connect(to(1.035))
		button.MouseLeave:Connect(to(1))
		button.MouseButton1Down:Connect(to(0.96))
		button.MouseButton1Up:Connect(to(1.035))
		button.MouseButton1Click:Connect(onClick)
		return button, scale
	end
	local function leatherWords(button, str, size, inset)
		local label = line(button, str, size, 0, 0, 10, { TextXAlignment = CENTRE, TextColor3 = CREAM, ZIndex = 7, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, inset or 0, 0.5, 1), Size = UDim2.new(1, -(inset or 0), 0, math.floor(size * 1.5)) })
		label.Name = "Label"
		new("UIStroke", { Color = rgb(40, 18, 6), Thickness = 2.5 }, label)
		return label
	end
	pressed("Close", book, IMAGES.Seal, 1002, 4, 92, 92, function()
		kit.close(wrap)
	end)

	-- ---------- the left page: where you are ----------
	local X, INNER = 62, 446
	line(book, "Restorer's Journal", 50, X + 30, 34, INNER - 30, { FontFace = TITLE })
	rule(book, X, 98, INNER)
	local areaIcon = drawing(book, "Tree", 98, X - 6, 106)
	line(book, "You are in", 28, X + 104, 112, INNER - 104, { TextColor3 = INK_SOFT })
	local hereName = line(book, "", 44, X + 104, 146, INNER - 98, { FontFace = TITLE })
	local hereFill, hereCount = progress(book, X, 212, INNER, 46, 31)
	local function fact(y, name)
		local picture = drawing(book, name, 56, X, y)
		local label = line(book, "", 32, X + 70, y + 13, INNER - 66)
		rule(book, X + 60, y + 59, INNER - 70)
		return label, picture
	end
	local hereGoal, goalIcon = fact(264, "Upgrade")
	local hereSpring, springIcon = fact(326, "Spring")
	local hereReward, rewardIcon = fact(388, "Gift")
	drawing(book, "Leaf", 50, X, 458)
	local desertFill, desertCount = progress(book, X + 60, 464, INNER - 60, 40, 29)

	-- ---------- the right page: areas and statistics ----------
	local tabButtons, views = {}, {}
	local LIST_X, LIST_Y, LIST_W = 588, 100, 446
	local function scroller(name)
		local list = new("ScrollingFrame", {
			Name = name, BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(LIST_X, LIST_Y), Size = UDim2.fromOffset(LIST_W + 20, 412),
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
			ScrollBarThickness = 10, ScrollBarImageColor3 = rgb(120, 70, 34), ZIndex = 5, Visible = false,
		}, book)
		new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)
		new("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 8) }, list)
		return list
	end
	local function show(name)
		for key, button in tabButtons do
			local on = key == name
			button.ImageColor3 = if on then rgb(255, 255, 255) else rgb(150, 138, 130)
			button.Label.TextColor3 = if on then rgb(255, 214, 112) else rgb(214, 190, 160)
			views[key].Visible = on
		end
	end
	for index, def in { { "Areas", "Areas" }, { "Stats", "My Stats" } } do
		views[def[1]] = scroller(def[1])
		local button = pressed(def[1] .. "Tab", book, IMAGES.Tab, 588 + (index - 1) * 204, 20, 200, 76, function()
			show(def[1])
			fx.sound("ShopOpen")
		end)
		leatherWords(button, def[2], 37)
		tabButtons[def[1]] = button
	end
	show("Areas")

	local CARD_H, CLAIM_H = 194, 84
	local rows = {}
	for index, area in WaterConfig.Areas.List do
		local card = new("ImageLabel", { Name = area.id, BackgroundTransparency = 1, Image = IMAGES.Scrap, ImageColor3 = SCRAP, ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(90, 90, 678, 294), SliceScale = 0.62, Size = UDim2.fromOffset(LIST_W, CARD_H), LayoutOrder = index, ZIndex = 4 }, views.Areas)
		drawing(card, AREA_ICONS[area.id] or "Spring", 86, 22, 20)
		line(card, area.name, 36, 116, 24, LIST_W - 138, { FontFace = TITLE })
		local where = line(card, "", 26, 116, 59, LIST_W - 138, { TextColor3 = INK_SOFT })
		local fill, count = progress(card, 114, 86, LIST_W - 138, 34, 26)
		local spring = line(card, "", 26, 28, 122, LIST_W - 56, { TextColor3 = INK_SOFT })
		local reward = line(card, "", 26, 28, 150, LIST_W - 56)
		-- inside the scrap's torn edge with room to swell, so nothing cuts it off
		local claim, claimScale = pressed("Claim", card, IMAGES.Tab, 44, CARD_H - 16, LIST_W - 88, 78, function()
			local _, _, stage = kit.areaState(area)
			local id = if stage then stage.id else area.id
			if player:GetAttribute("AreaReward_" .. id) == "ready" then
				claimRemote:FireServer("area", id)
				fx.sound("QuestClaim")
			end
		end)
		claim.ScaleType, claim.SliceCenter, claim.SliceScale = Enum.ScaleType.Slice, Rect.new(150, 120, 874, 243), 0.24
		claim.ImageColor3 = rgb(225, 255, 170) -- leather dyed green, with a gilded edge
		round(claim, 12)
		edge(claim, rgb(214, 158, 52), 3)
		claim.Visible = false
		drawing(claim, "Gift", 60, 24, 8).ZIndex = 7
		leatherWords(claim, "Claim Reward", 40, 66).TextColor3 = rgb(255, 226, 130)
		local pulse = TweenService:Create(claimScale, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.035 })
		rows[area.id] = { card = card, where = where, fill = fill, count = count, spring = spring, reward = reward, claim = claim, pulse = pulse, claimScale = claimScale }
	end

	local statLabels = {}
	local function stat(order, name, label)
		local row = new("Frame", { Name = label, BackgroundTransparency = 1, Size = UDim2.fromOffset(LIST_W, 53), LayoutOrder = order, ZIndex = 4 }, views.Stats)
		drawing(row, name, 52, 4, 1)
		line(row, label, 30, 66, 13, LIST_W - 200)
		rule(row, 60, 51, LIST_W - 70)
		return line(row, "", 34, LIST_W - 152, 11, 138, { TextXAlignment = RIGHT, TextColor3 = INK_RED })
	end
	-- shorter than Config.Stats' own labels, to fit the page
	local STAT_WORDS = { StatCells = "Ground restored", StatPours = "Pours and sprays", StatWater = "Water used", StatPlants = "Plants started", StatSprings = "Springs found", StatAreas = "Areas completed" }
	for index, def in WaterConfig.Stats do
		statLabels[def.key] = stat(index, STAT_ICONS[def.key] or "Star", STAT_WORDS[def.key] or def.label)
	end
	local allTime = stat(100, "Player", "By all players")

	-- ---------- filling it in ----------
	local function areaById(id)
		if id == WaterConfig.Areas.Oasis.id then
			return WaterConfig.Areas.Oasis
		end
		for _, area in WaterConfig.Areas.List do
			if area.id == id then
				return area
			end
		end
		return WaterConfig.Areas.Fallback
	end
	local function springText(area)
		local found = workspace:GetAttribute("Spring_" .. area.id)
		return "Hidden spring: " .. (if found == true then "found" elseif found == false then "not found yet" else "none"), found == true
	end
	local function refreshHere()
		local area = areaById(player:GetAttribute("CurrentArea"))
		hereName.Text = area.name
		sketch(areaIcon, if area.id == WaterConfig.Areas.Oasis.id then "Tree" else AREA_ICONS[area.id] or (if area.goal then "Spring" else "Sun"))
		local desert = math.clamp(tonumber(workspace:GetAttribute("DesertGreen")) or 0, 0, 1)
		desertFill(desert)
		desertCount.Text = string.format("Whole desert: %.1f%%", desert * 100)
		local function facts(goalPicture, goalWords, springPicture, springWords, rewardPicture, rewardWords)
			sketch(goalIcon, goalPicture)
			hereGoal.Text = goalWords
			sketch(springIcon, springPicture)
			hereSpring.Text = springWords
			sketch(rewardIcon, rewardPicture)
			hereReward.Text = rewardWords
		end
		springIcon.ImageTransparency = 0
		local percent, complete, stage = kit.areaState(area)
		local goal = if stage then stage.goal else area.goal
		if area.noRestore or not goal then
			hereFill(if area.noRestore then 1 else 0)
			hereCount.Text = if area.noRestore then "Always alive" else "Wide open desert"
		else
			hereFill(if complete then 1 else math.clamp(percent / goal, 0, 1))
			hereCount.Text = if complete then "Restored!" else string.format("%.1f%% of %s%%", percent, tostring(goal))
		end
		local reward = if stage then stage.reward else area.reward
		if area.id == WaterConfig.Areas.Oasis.id then
			facts("Drop", "Refill your tools at the water", "ShoppingCart", "The market sells tools and gear", "Chest", "Sell your artifacts at the tent")
			return
		elseif not goal then
			facts("LocationPin", "Find an area on the map (M)", "Leaf", "Water the sand to turn it green", "Coin", "Every green patch pays coins")
			return
		end
		local words, found = springText(area)
		facts("Upgrade", if stage and stage.count > 1 then `Stage {stage.index} of {stage.count}` else "One goal", "Spring", words, "Gift", if reward then reward.text else "No reward here")
		springIcon.ImageTransparency = if found then 0 else 0.5
	end
	local function refresh()
		for key, label in statLabels do
			label.Text = kit.commas(tonumber(player:GetAttribute(key)) or 0)
		end
		allTime.Text = kit.commas(tonumber(workspace:GetAttribute("GlobalRestored")) or 0)
		for index, area in WaterConfig.Areas.List do
			local percent, complete, stage = kit.areaState(area)
			local goal = if stage then stage.goal else area.goal
			local tag = if stage and stage.count > 1 then `Stage {stage.index}/{stage.count}: ` else ""
			local row = rows[area.id]
			row.where.Text = kit.whereIs(area.center.X, area.center.Y, area.radius)
			row.fill(if complete then 1 else math.clamp(percent / goal, 0, 1))
			row.count.Text = if complete then `{tag}Restored!` else string.format("%s%.1f%% of %s%%", tag, percent, tostring(goal))
			row.spring.Text = springText(area)
			local state = player:GetAttribute("AreaReward_" .. (if stage then stage.id else area.id))
			local reward = if stage then stage.reward else area.reward
			local words = if reward then reward.text else "no reward"
			local ready = state == "ready"
			row.reward.Text = if state == "claimed" then `Claimed: {words}` else `Reward: {words}`
			row.reward.TextColor3 = if state == "claimed" then INK_GREEN elseif ready then INK_RED else INK_SOFT
			row.card.ImageColor3 = if ready then rgb(255, 230, 168) else SCRAP
			if row.claim.Visible ~= ready then
				row.claim.Visible = ready
				row.card.Size = UDim2.fromOffset(LIST_W, if ready then CARD_H + CLAIM_H else CARD_H)
				if ready then
					row.pulse:Play()
				else
					row.pulse:Cancel()
					row.claimScale.Scale = 1
				end
			end
			row.card.LayoutOrder = if ready then 0 else index -- a waiting reward comes first
		end
		refreshHere()
	end
	fx.onOpen[wrap] = refresh

	-- ---------- a waiting reward: a red "!" on the Journal button and a notice; a claimed one celebrates its card ----------
	local stageArea = {} -- every stage id -> its area's id
	for _, area in WaterConfig.Areas.List do
		for _, stage in WaterConfig.Areas.stagesOf(area) do
			stageArea[stage.id] = area.id
		end
	end
	local badge = new("Frame", { Name = "RewardBadge", BackgroundColor3 = C.RED, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(30, 30), ZIndex = 6, Visible = false }, kit.button)
	round(badge, 15)
	edge(badge, rgb(255, 255, 255), 2)
	text(badge, "!", 24, { Size = UDim2.fromScale(1, 1), TextXAlignment = CENTRE, ZIndex = 7 })
	local states = {}
	local joinedAt, LOAD_QUIET = os.clock(), 20
	-- a save loads when a slot is picked on the title screen: quiet until 20 s after leaving it
	player:GetAttributeChangedSignal("OnTitle"):Connect(function()
		joinedAt = os.clock()
	end)
	local function anyReady()
		for id in stageArea do
			if player:GetAttribute("AreaReward_" .. id) == "ready" then
				return true
			end
		end
		return false
	end
	for id in stageArea do
		states[id] = player:GetAttribute("AreaReward_" .. id)
	end
	badge.Visible = anyReady()
	player.AttributeChanged:Connect(function(name)
		if name:sub(1, 11) ~= "AreaReward_" then
			return
		end
		local id = name:sub(12)
		local now, before = player:GetAttribute(name), states[id]
		states[id] = now
		badge.Visible = anyReady()
		-- rewards loaded from the save on joining only light the badge; the notice is for new ones
		if now == "ready" and before ~= "ready" and player:GetAttribute("OnTitle") ~= true and os.clock() - joinedAt > LOAD_QUIET then
			fx.notify(ICONS.Book, "An area reward is waiting in your Journal (J)!", 5)
		elseif now == "claimed" and before == "ready" and rows[stageArea[id] or id] then
			fx.celebrate(rows[stageArea[id] or id].card)
			fx.sound("UpgradePurchase")
		end
		if wrap.Visible then
			refresh()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			if wrap.Visible then
				refresh()
			end
		end
	end)
	return wrap
end

return JournalPanel
