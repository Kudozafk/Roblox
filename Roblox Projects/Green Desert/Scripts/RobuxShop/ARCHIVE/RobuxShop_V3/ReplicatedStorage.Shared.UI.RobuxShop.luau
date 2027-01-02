-- RobuxShop (2026-12-30): the Robux shop's page. It was part of GameUI, which had reached Roblox's 200,000 character limit;
-- GameUI builds it with its own pieces (K), as it does JournalPanel and ProgressPanel. What is for sale: Shared.Monetization.
return function(K)
	local BLACK = K.BLACK
	local EDGE = K.EDGE
	local FONT = K.FONT
	local GOLD = K.GOLD
	local GREEN = K.GREEN
	local GREEN_RIM = K.GREEN_RIM
	local ICONS = K.ICONS
	local MIN_TAP = K.MIN_TAP
	local MIST = K.MIST
	local PAD = K.PAD
	local PANEL_MAX_H = K.PANEL_MAX_H
	local PANEL_MAX_W = K.PANEL_MAX_W
	local RADIUS = K.RADIUS
	local TweenService = K.TweenService
	local WHITE = K.WHITE
	local blockButton = K.blockButton
	local fx = K.fx
	local gui = K.gui
	local icon = K.icon
	local live = K.live
	local new = K.new
	local panel = K.panel
	local rgb = K.rgb
	local round = K.round
	local text = K.text
	local player = K.player

	local RunService = game:GetService("RunService")
	-- Cards with a `key` are real game passes (Shared.Monetization): Buy asks the server for Roblox's prompt
	-- (GameEvents.BuyPass) once the pass has an id. Cards without a key still say "coming soon".
	local Monetization = require(game:GetService("ReplicatedStorage").Shared.Monetization)
	local Storm = require(game:GetService("ReplicatedStorage").Shared.ThunderBottle) -- (2026-12-30) the Thunder Cloud: bought one by one, 15 minutes between them
	local W = PANEL_MAX_W
	local content, wrap = panel(gui, "Robux Shop", W, PANEL_MAX_H, { icon = ICONS.Diamond })
	wrap.Name = "RobuxPanel"
	fx.wraps.Robux = wrap
	local ROBUX_ICON = "rbxasset://textures/ui/common/robux.png"
	local CW = W - 2 * (EDGE + PAD) - 24 -- card width inside the scroll bar
	local THEMES = {
		water = { rgb(64, 170, 255), rgb(16, 74, 170), rgb(170, 230, 255) },
		oasis = { rgb(96, 214, 72), rgb(24, 110, 36), rgb(200, 255, 170) },
		gold = { rgb(255, 196, 40), rgb(196, 96, 8), rgb(255, 238, 160) },
		sunset = { rgb(196, 96, 232), rgb(84, 26, 140), rgb(240, 190, 255) },
		ember = { rgb(255, 120, 60), rgb(160, 40, 20), rgb(255, 210, 170) },
		night = { rgb(92, 72, 56), rgb(34, 24, 18), rgb(190, 160, 120) },
	}
	-- The shop's items. price: suggested Robux (not yet sold). value: shown as a big before -> after.
	local SHOP = {
		hero = { name = "Gardener's Starter Pack", icon = ICONS.Gift, theme = "gold", tag = "STARTER!", note = "One-time bundle", price = 49,
			chips = { { ICONS.Cloud, "Refill", "x3" }, { ICONS.Clock, "2x Water", "x1" }, { ICONS.Leaf, "2x Growth", "x1" } } },
		passes = {
			-- (2026-12-30) all of these are real passes. Taken out, as the game has none of it: VIP, Fast Refill, Premium Tools (the
			-- jetpack and the staff are those), Exclusive Sprayers and the whole Cosmetics part.
			{ name = "Aqua Exo-Suit", key = "ExoSuit", icon = ICONS.Splash, picture = "AquaExoSuit", theme = "water", tag = "ULTIMATE!", text = "Become the water armor", price = Monetization.Passes.ExoSuit.price }, -- (2027-01-01)
			{ name = "Camel Rider", key = "Camel", icon = ICONS.Camel, theme = "ember", tag = "POPULAR!", text = "Ride and water together", price = Monetization.Passes.Camel.price },
			{ name = "Teleport Pass", key = "Teleport", icon = ICONS.Teleporter, picture = "ScarabTeleporter", theme = "oasis", tag = "NEW!", text = "Five places, one swing", price = Monetization.Passes.Teleport.price },
			{ name = "Auto Refill", key = "AutoRefill", icon = ICONS.Rocket, theme = "water", tag = "INFINITE!", text = "Water that never runs out", price = Monetization.Passes.AutoRefill.price },
			{ name = "Water Jetpack", key = "Jetpack", icon = ICONS.Rocket, picture = "WaterJetpack", theme = "sunset", tag = "FLY!", text = "Fly and water from above", price = Monetization.Passes.Jetpack.price },
			{ name = "Magic Water Staff", key = "MagicStaff", icon = ICONS.Splash, picture = "MagicWaterStaff", theme = "water", tag = "BEST!", text = "Awakens whole oases", price = Monetization.Passes.MagicStaff.price },
			{ name = "Sprint Boost", key = "Sprint", icon = ICONS.Boot, theme = "gold", text = "15% faster, forever", price = Monetization.Passes.Sprint.price },
		},
		boosts = {
			-- (2026-12-30) the three real boosts (Monetization.Boosts), 15 minutes each
			{ name = "2x Gold", key = "DoubleGold", icon = ICONS.Coin, theme = "gold", value = { "x1", "x2" }, text = "All your gold, for 15 minutes", price = Monetization.Boosts.DoubleGold.price },
			{ name = "2x Water", key = "DoubleWater", icon = ICONS.Drop, theme = "water", value = { "x1", "x2" }, text = "Every tool, for 15 minutes", price = Monetization.Boosts.DoubleWater.price },
			{ name = "Luck Boost", key = "Luck", icon = ICONS.Clover, theme = "oasis", value = { "+0%", "+10%" }, text = "Rare artifacts, for 15 minutes", price = Monetization.Boosts.Luck.price },
			{ name = "Thunder Cloud", storm = true, icon = ICONS.Thunderstorm, theme = "night", text = "A storm follows you. One every 15 minutes", price = Storm.Product.price },
			{ name = "Water Refill", icon = ICONS.Cloud, theme = "water", text = "Fill every tool, anywhere", price = 15 },
			{ name = "Restoration Boost", icon = ICONS.Leaf, theme = "gold", value = { "x1", "x2" }, text = "Restore ground faster for a while", price = 35 },
		},
		bundles = {
			{ name = "Explorer Bundle", icon = ICONS.Chest, theme = "oasis", tag = "OASIS!", note = "For finding every spring", price = 199,
				chips = { { ICONS.Leaf, "2x Growth", "x2" }, { ICONS.Clock, "2x Water", "x2" }, { ICONS.Clover, "Luck", "x2" } } },
			{ name = "Ultimate Bundle", icon = ICONS.Crown, theme = "sunset", tag = "BEST VALUE!", note = "Both items, endless water and the camel", price = 999,
				chips = { { ICONS.Splash, "Staff", "Pass", "MagicWaterStaff" }, { ICONS.Rocket, "Jetpack", "Pass", "WaterJetpack" }, { ICONS.Rocket, "Auto Refill", "Pass" }, { ICONS.Camel, "Camel", "Pass" } } },
		},
	}

	local spinners, tags, shines, sparkleCards = {}, {}, {}, {}
	local allCards, floating = {}, {}
	local QUICK = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	local list = new("ScrollingFrame", {
		Name = "List", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 12, ZIndex = 3,
	}, content)
	new("UIListLayout", { Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Left }, list)
	new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 16), PaddingLeft = UDim.new(0, 4) }, list)
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end

	local function section(titleText, subtitle)
		local head = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(CW, 78), LayoutOrder = nextOrder(), ZIndex = 3 }, list)
		text(head, titleText, 44, { TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 48), ZIndex = 3 })
		text(head, subtitle, 24, { TextColor3 = MIST, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 0, 28), ZIndex = 3 })
	end

	-- desert sun rays turning slowly behind a card's art (clipped by a CanvasGroup)
	local function sunRays(card, cx, cy, color, z)
		local group = new("CanvasGroup", { Name = "Rays", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z, GroupTransparency = 0.15 }, card)
		round(group, 14)
		local spin = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(2, 2), ZIndex = z }, group)
		for k = 0, 11 do
			local ray = new("Frame", { BackgroundColor3 = color, BackgroundTransparency = 0.55, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(40, 900), Rotation = k * 15, ZIndex = z }, spin)
			new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 0.35), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(0.58, 0.35), NumberSequenceKeypoint.new(1, 1) }) }, ray)
		end
		local glow = new("Frame", { BackgroundColor3 = color, BackgroundTransparency = 0.5, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(150, 150), ZIndex = z }, group)
		round(glow, 75)
		table.insert(spinners, spin)
	end

	local function card(parent, w, h, theme, order_)
		local t = THEMES[theme]
		local c = new("Frame", { BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromOffset(w, h), LayoutOrder = order_ or nextOrder(), ZIndex = 3 }, parent)
		round(c, 14)
		-- a thick dark outline so every card stands out, then the category's rim, then a light glossy edge
		new("UIStroke", { Color = BLACK, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, c)
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(t[1], t[2]) }, c)
		local rim = new("Frame", { Name = "Rim", BackgroundTransparency = 1, Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), ZIndex = 4 }, c)
		round(rim, 11)
		new("UIStroke", { Color = t[2], Thickness = 4 }, rim)
		local shine = new("Frame", { Name = "Gloss", BackgroundTransparency = 1, Position = UDim2.fromOffset(9, 9), Size = UDim2.new(1, -18, 1, -18), ZIndex = 4 }, c)
		round(shine, 8)
		new("UIStroke", { Color = t[3], Thickness = 2, Transparency = 0.3 }, shine)
		table.insert(sparkleCards, c)
		local scale = new("UIScale", {}, c)
		table.insert(allCards, scale)
		c.MouseEnter:Connect(function()
			TweenService:Create(scale, QUICK, { Scale = 1.03 }):Play()
		end)
		c.MouseLeave:Connect(function()
			TweenService:Create(scale, QUICK, { Scale = 1 }):Play()
		end)
		return c, t
	end

	local function art(c, iconId, px, x, y)
		local holder = new("Frame", { Name = "Art", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(px, px), ZIndex = 7 }, c)
		local img = icon(holder, iconId, px, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 7 })
		local grow = new("UIScale", {}, img)
		table.insert(floating, { holder = holder, x = x, y = y, phase = #floating * 0.9, lift = px / 12 })
		local jump = math.max(10, px / 6)
		c.MouseEnter:Connect(function()
			local up = TweenService:Create(img, TweenInfo.new(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0.5, -jump), Rotation = -8 })
			up.Completed:Connect(function(state)
				if state == Enum.PlaybackState.Completed then
					TweenService:Create(img, TweenInfo.new(0.5, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0.5, -jump * 0.3), Rotation = 0 }):Play()
				end
			end)
			up:Play()
			TweenService:Create(grow, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.15 }):Play()
		end)
		c.MouseLeave:Connect(function()
			TweenService:Create(img, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, 0.5), Rotation = 0 }):Play()
			TweenService:Create(grow, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end)
		return img
	end

	local function sticker(parent, str, x, y, rotation)
		local tag = new("TextLabel", {
			Name = "Sticker", BackgroundTransparency = 1, FontFace = FONT, Text = str, TextSize = 34, TextColor3 = rgb(255, 72, 72),
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, x, 0, y), Size = UDim2.fromOffset(260, 40), Rotation = rotation or 8,
			TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 9,
		}, parent)
		new("UIStroke", { Color = WHITE, Thickness = 3 }, tag)
		table.insert(tags, { label = tag, scale = new("UIScale", {}, tag), phase = #tags * 0.7 })
		return tag
	end

	-- green price button with the Robux icon and a shine that sweeps across; a gold gift button beside it
	local function priceRow(parent, item, x, y, w)
		local gift = blockButton(parent, "", MIN_TAP, MIN_TAP, GOLD, rgb(190, 120, 0), ICONS.Gift)
		gift.Name = "Gift"
		gift.AnchorPoint, gift.Position, gift.ZIndex = Vector2.new(0, 1), UDim2.new(0, x, 1, y), 8
		gift.MouseButton1Click:Connect(function()
			fx.notify(ICONS.Gift, `Gifting {item.name}: coming soon!`, 2.5)
		end)
		local buy = blockButton(parent, "", w, MIN_TAP, GREEN, GREEN_RIM)
		buy.Name = "Buy"
		buy.AnchorPoint, buy.Position, buy.ZIndex = Vector2.new(0, 1), UDim2.new(0, x + MIN_TAP + 10, 1, y), 8
		local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 9 }, buy)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8) }, row)
		new("ImageLabel", { BackgroundTransparency = 1, Image = ROBUX_ICON, ImageColor3 = WHITE, Size = UDim2.fromOffset(34, 34), ZIndex = 9, LayoutOrder = 1 }, row)
		local amount = text(row, tostring(item.price), 36, { TextWrapped = false, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 42), LayoutOrder = 2, ZIndex = 9 })
		-- (2026-12-30) the price Roblox really asks, once the item is on sale; a pass that is owned says so
		local pass, boost = item.key and Monetization.Passes[item.key], item.key and Monetization.Boosts[item.key]
		local storm = if item.storm then Storm.Product else nil
		local real = pass or boost or storm
		if real and real.id ~= 0 then
			task.spawn(function()
				local ok, info = pcall(function()
					return game:GetService("MarketplaceService"):GetProductInfoAsync(real.id, if pass then Enum.InfoType.GamePass else Enum.InfoType.Product)
				end)
				if ok and info and info.PriceInRobux then
					item.price = info.PriceInRobux
					if amount.Text ~= "Owned" then
						amount.Text = tostring(item.price)
					end
				end
			end)
		end
		if pass then
			local function showOwned()
				local owned = Monetization.owns(player, item.key)
				local coin = row:FindFirstChildOfClass("ImageLabel")
				if coin then
					coin.Visible = not owned
				end
				amount.Text = if owned then "Owned" else tostring(item.price)
			end
			showOwned()
			player:GetAttributeChangedSignal("Pass_" .. item.key):Connect(showOwned)
		end
		local label = buy:FindFirstChild("Label")
		if label then
			label:Destroy()
		end
		-- the shine: a white band in a gradient whose offset sweeps across now and then
		local sweep = new("Frame", { Name = "Shine", BackgroundColor3 = WHITE, BackgroundTransparency = 0, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 8 }, buy)
		round(sweep, RADIUS)
		local gradient = new("UIGradient", { Rotation = 20, Offset = Vector2.new(-1, 0), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1) }) }, sweep)
		table.insert(shines, gradient)
		buy.MouseButton1Click:Connect(function()
			if boost and boost.id ~= 0 then
				local events = game:GetService("ReplicatedStorage"):FindFirstChild("GameEvents")
				local buyPass = events and events:FindFirstChild("BuyPass")
				if buyPass then
					buyPass:FireServer(item.key)
				end
				return
			end
			if storm and storm.id ~= 0 then
				local events = game:GetService("ReplicatedStorage"):FindFirstChild("GameEvents")
				local bottles = events and events:FindFirstChild("ThunderBottle")
				if bottles then
					bottles:FireServer("buy")
				end
				return
			end
			if pass and pass.id ~= 0 then
				if Monetization.owns(game:GetService("Players").LocalPlayer, item.key) then
					fx.notify(ICONS.Diamond, `You already own {item.name}!`, 2.5)
				else
					local events = game:GetService("ReplicatedStorage"):FindFirstChild("GameEvents")
					local buyPass = events and events:FindFirstChild("BuyPass")
					if buyPass then
						buyPass:FireServer(item.key)
					end
				end
				return
			end
			fx.notify(ICONS.Diamond, `{item.name}: coming soon!`, 2.5)
		end)
		return buy, gift
	end

	local function valueLine(parent, value, x, y, size)
		local f = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(300, size + 10), ZIndex = 7 }, parent)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 10) }, f)
		text(f, value[1], size, { TextWrapped = false, TextColor3 = MIST, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, size + 6), LayoutOrder = 1, ZIndex = 7 })
		text(f, "->", size, { TextWrapped = false, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, size + 6), LayoutOrder = 2, ZIndex = 7 })
		text(f, value[2], size + 6, { TextWrapped = false, TextColor3 = rgb(140, 255, 120), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, size + 12), LayoutOrder = 3, ZIndex = 7 })
		return f
	end

	local function chips(parent, list_, x, y)
		local row = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(540, 92), ZIndex = 7 }, parent)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10) }, row)
		for i, chip in list_ do
			local tile = new("Frame", { BackgroundColor3 = rgb(30, 22, 14), BackgroundTransparency = 0.2, BorderSizePixel = 0, Size = UDim2.fromOffset(124, 92), LayoutOrder = i, ZIndex = 7 }, row)
			round(tile, 10)
			new("UIStroke", { Color = BLACK, Thickness = 3 }, tile)
			local picture = art(tile, chip[1], 46, 62, 29)
			if chip[4] then -- an item's own picture (Shared.ItemIcons)
				picture.Image = require(game:GetService("ReplicatedStorage").Shared.ItemIcons).image(chip[4]) or picture.Image
			end
			text(tile, chip[3], 24, { TextWrapped = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 38), Size = UDim2.fromOffset(60, 26), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 8 })
			text(tile, chip[2], 24, { TextWrapped = false, TextScaled = false, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(4, 62), Size = UDim2.new(1, -8, 0, 26), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 8 })
		end
		return row
	end

	-- ---------- the hero: Starter Pack ----------
	local function bigBundle(item, h)
		local c = card(list, CW, h, item.theme)
		sunRays(c, 120, h / 2, THEMES[item.theme][3], 4)
		art(c, item.icon, 150, 120, h / 2)
		chips(c, item.chips, 250, 18)
		text(c, item.name, 40, { TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(250, h - 90), Size = UDim2.fromOffset(420, 46), ZIndex = 7 })
		text(c, item.note, 24, { TextColor3 = MIST, TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(250, h - 44), Size = UDim2.fromOffset(420, 30), ZIndex = 7 })
		priceRow(c, item, CW - 260 - MIN_TAP - 10 - 20, -18, 260)
		sticker(c, item.tag, -20, 14, 8)
		return c
	end
	bigBundle(SHOP.hero, 220)

	-- ---------- Game Passes ----------
	local function grid(items, cellH)
		local cols = 3
		local cellW = math.floor((CW - (cols - 1) * 16) / cols)
		local holder = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(CW, math.ceil(#items / cols) * (cellH + 16) - 16), LayoutOrder = nextOrder(), ZIndex = 3 }, list)
		new("UIGridLayout", { CellSize = UDim2.fromOffset(cellW, cellH), CellPadding = UDim2.fromOffset(16, 16), SortOrder = Enum.SortOrder.LayoutOrder }, holder)
		for i, item in items do
			local c = card(holder, cellW, cellH, item.theme, i)
			sunRays(c, cellW / 2, 78, THEMES[item.theme][3], 4)
			local picture = art(c, item.icon, 110, cellW / 2, 78)
			if item.picture then -- the item's own picture (Shared.ItemIcons)
				picture.Image = require(game:GetService("ReplicatedStorage").Shared.ItemIcons).image(item.picture) or picture.Image
			end
			if item.value then
				valueLine(c, item.value, cellW / 2 + 40, 26, 28)
			end
			text(c, item.name, 34, { TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(8, 140), Size = UDim2.new(1, -16, 0, 40), ZIndex = 7 })
			text(c, item.text, 24, { TextColor3 = MIST, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(10, 180), Size = UDim2.new(1, -20, 0, 28), TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false, ZIndex = 7 })
			priceRow(c, item, 12, -12, cellW - MIN_TAP - 34)
			if item.tag then
				sticker(c, item.tag, -8, 8, 10)
			end
		end
	end
	section("Game Passes", "Permanent perks for your gardener.")
	grid(SHOP.passes, 300)

	-- ---------- Boosts ----------
	section("Boosts", "Use them when you need them most.")
	for _, item in SHOP.boosts do
		local h = 120
		local c = card(list, CW, h, item.theme)
		sunRays(c, 70, h / 2, THEMES[item.theme][3], 4)
		art(c, item.icon, 86, 70, h / 2)
		text(c, item.name, 36, { TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(140, 12), Size = UDim2.fromOffset(440, 42), ZIndex = 7 })
		if item.value then
			valueLine(c, item.value, 140, 60, 30)
			text(c, item.text, 24, { TextColor3 = MIST, TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(if #item.value[2] > 2 then 330 else 290, 70), Size = UDim2.fromOffset(330, 30), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 7 })
		else
			text(c, item.text, 26, { TextColor3 = MIST, TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(140, 64), Size = UDim2.fromOffset(480, 32), ZIndex = 7 })
		end
		local state = text(c, "You own: 0", 23, { Name = "Owned", TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 5), Size = UDim2.fromOffset(240, 27), ZIndex = 7 })
		if item.storm then -- how many are waiting in the bag, and when the next can be let out
			state.TextColor3 = rgb(140, 255, 120)
			task.spawn(function()
				while c.Parent do
					local have, left = #Storm.decode(player:GetAttribute("ThunderBottles")), Storm.wait(player)
					state.Text = `You have {have}` .. (if left > 0 then `, ready in {Storm.clock(left)}` else "")
					task.wait(if wrap.Visible then 0.25 else 1)
				end
			end)
		elseif item.key then -- how long it still runs
			state.Text = ""
			state.TextColor3 = rgb(140, 255, 120)
			task.spawn(function()
				while c.Parent do
					local left = Monetization.boostLeft(player, item.key)
					state.Text = if left > 0 then string.format("%d:%02d left", left // 60, left % 60) else ""
					task.wait(if wrap.Visible then 0.25 else 1)
				end
			end)
		end
		priceRow(c, item, CW - 200 - MIN_TAP - 10 - 20, -10, 200)
	end

	-- ---------- Bundles ----------
	section("Bundles", "The best value, all in one.")
	for _, item in SHOP.bundles do
		bigBundle(item, 200)
	end

	-- ---------- codes: the very bottom ----------
	do
		local h = 196
		local c = card(list, CW, h, "night")
		text(c, "Have a code? Redeem it here!", 42, { TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, 0, 0, 48), ZIndex = 7 })
		local hint = text(c, "New codes come with updates and events.", 26, { TextColor3 = rgb(150, 230, 120), TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 64), Size = UDim2.new(1, 0, 0, 32), ZIndex = 7 })
		local result = text(c, "", 30, { Name = "Result", Visible = false, TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 0, 36), ZIndex = 9 })
		local resultScale = new("UIScale", {}, result)
		local BUTTON_W = 240
		local field = new("Frame", { Name = "Field", BackgroundColor3 = rgb(22, 16, 10), BorderSizePixel = 0, Position = UDim2.fromOffset(30, 106), Size = UDim2.fromOffset(CW - 60 - BUTTON_W - 16, MIN_TAP), ZIndex = 7 }, c)
		round(field, 12)
		new("UIStroke", { Color = BLACK, Thickness = 3 }, field)
		local box = new("TextBox", {
			Name = "CodeBox", BackgroundTransparency = 1, FontFace = FONT, Text = "", PlaceholderText = "Enter code here...", PlaceholderColor3 = rgb(150, 138, 124),
			TextColor3 = WHITE, TextSize = 32, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -36, 1, 0), ZIndex = 8,
		}, field)
		local redeem = blockButton(c, "REDEEM", BUTTON_W, MIN_TAP, GREEN, GREEN_RIM, nil, 36)
		redeem.Name = "Redeem"
		redeem.AnchorPoint, redeem.Position, redeem.ZIndex = Vector2.new(1, 0), UDim2.new(1, -30, 0, 106), 8
		local shown = 0
		local function show(message, good)
			shown += 1
			local mine = shown
			result.Text = message
			result.TextColor3 = if good then rgb(140, 255, 120) else rgb(255, 120, 110)
			hint.Visible, result.Visible = false, true
			resultScale.Scale = 0.5
			TweenService:Create(resultScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			task.delay(3.5, function()
				if shown == mine then
					hint.Visible, result.Visible = true, false
				end
			end)
		end
		local busy = false
		local function submit()
			if busy then
				return
			end
			if box.Text:gsub("%s", "") == "" then
				show("Type a code first.", false)
				return
			end
			local events = game:GetService("ReplicatedStorage"):FindFirstChild("WaterEvents")
			local codeRemote = events and events:FindFirstChild("Code")
			if not codeRemote then
				show("Codes aren't ready yet. Try again in a moment.", false)
				return
			end
			busy = true
			local ok, good, message = pcall(function()
				return codeRemote:InvokeServer(box.Text)
			end)
			busy = false
			if not ok then
				show("Couldn't reach the server. Try again.", false)
				return
			end
			show(message or "", good == true)
			if good then
				box.Text = ""
				fx.sound("QuestClaim")
				fx.celebrate(c)
			end
		end
		redeem.MouseButton1Click:Connect(submit)
		box.FocusLost:Connect(function(enterPressed)
			if enterPressed then
				submit()
			end
		end)
	end

	-- ---------- motion: turning rays, bobbing stickers, sweeping shines, twinkling sparkles ----------
	local function sparkle(c)
		local star = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(22, 22), ZIndex = 10 }, c)
		for _, r in { 0, 90 } do
			local bar = new("Frame", { BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(22, 4), Rotation = r, ZIndex = 10 }, star)
			round(bar, 2)
		end
		local scale = new("UIScale", { Scale = 0 }, star)
		return star, scale
	end
	local twinkles = {}
	for _, c in sparkleCards do
		for _ = 1, 2 do
			local star, scale = sparkle(c)
			table.insert(twinkles, { card = c, star = star, scale = scale, t = math.random() * 3 })
		end
	end
	local lastShine = 0
	RunService.Heartbeat:Connect(function(dt)
		if not wrap.Visible then
			return
		end
		for _, spin in spinners do
			spin.Rotation = (spin.Rotation + dt * 10) % 360
		end
		local now = os.clock()
		for _, tag in tags do
			tag.scale.Scale = 1 + 0.06 * math.sin(now * 3 + tag.phase)
		end
		for _, f in floating do
			f.holder.Position = UDim2.fromOffset(f.x, f.y + math.sin(now * 2 + f.phase) * f.lift * 0.35)
		end
		if now - lastShine > 2.6 then
			lastShine = now
			for i, gradient in shines do
				gradient.Offset = Vector2.new(-1, 0)
				TweenService:Create(gradient, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, 0, false, (i % 4) * 0.08), { Offset = Vector2.new(1, 0) }):Play()
			end
		end
		for _, tw in twinkles do
			tw.t -= dt
			if tw.t <= 0 then
				tw.t = 1.2 + math.random() * 2.5
				local size = tw.card.AbsoluteSize / math.max(live.scale.Scale, 0.01)
				tw.star.Position = UDim2.fromOffset(math.random(20, math.max(21, math.floor(size.X) - 20)), math.random(14, math.max(15, math.floor(size.Y * 0.55))))
				tw.star.Rotation = math.random(0, 45)
				tw.scale.Scale = 0
				local up = TweenService:Create(tw.scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
				up.Completed:Connect(function()
					TweenService:Create(tw.scale, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0 }):Play()
				end)
				up:Play()
			end
		end
	end)
	fx.onOpen[wrap] = function()
		list.CanvasPosition = Vector2.zero
		for i, scale in allCards do
			scale.Scale = 0.82
			TweenService:Create(scale, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, math.min(i, 12) * 0.045), { Scale = 1 }):Play()
		end
	end
end
