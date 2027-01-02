-- ShopSpotlight (2027-01-01, owner: "pop up robux shop items like an ad, showing players the item"): a card that slides in at the
-- right edge now and then with one item of the Robux shop: its picture, what it does and Roblox's own price.
--   Only things that are really for sale and not owned yet (Shared.Monetization, Shared.ThunderBottle): a pass whose id is still 0
--   is never shown, and joins in by itself once its id is set.
--   It picks what helps right now (an empty tool: 2x Water; a long walk: the camel), else the next one in turn.
--   It never blocks the game: it takes no focus, has an X from the first moment, leaves by itself after SHOW seconds, and waits
--   while a menu, the title, a story, an artifact scene or the first tutorial steps have the screen. After QUIET closes it stays
--   away until the next visit. The Luck Boost is left out: luck for sale is not to be pushed (Roblox's rules on random items).
-- Player attribute SpotlightNow (the DEV panel): shows that item at once. That, and Studio, also show an item whose sale is still
-- switched off on the Creator Hub, at the price of Shared.Monetization; real players never see one of those.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local CollectionService = game:GetService("CollectionService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage.Shared
local Monetization = require(Shared:WaitForChild("Monetization"))
local Storm = require(Shared:WaitForChild("ThunderBottle"))
local Icons = require(Shared:WaitForChild("UI"):WaitForChild("HudIcons"))
local ItemIcons = require(Shared:WaitForChild("ItemIcons"))
local Look = require(Shared:WaitForChild("UILook"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local rgb = Color3.fromRGB

local FIRST = 270 -- seconds of play before the first card
local GAP = 330 -- at least this long between two cards
local TURN = 480 -- with no reason at all: the next one after this long
local SHOW = 15 -- seconds a card stays
local QUIET = 3 -- closed with the X this often: no more cards this visit
local MOST = 7 -- cards a visit
local AGAIN = 900 -- the same item not sooner than this

local function picture(name)
	return "rbxassetid://" .. Icons[name]
end
-- line: why it is nice to have, in a few words. tag: the sticker. top, low, ray: colours
local OFFERS = {
	{ key = "Camel", kind = "pass", image = picture("Camel"), line = "Ride fast and water from the saddle!", tag = "POPULAR!", top = rgb(255, 120, 60), low = rgb(160, 40, 20), ray = rgb(255, 210, 170) },
	{ key = "DoubleGold", kind = "boost", image = picture("Coin"), line = "Twice the gold for 15 minutes!", tag = "x2", top = rgb(255, 196, 40), low = rgb(196, 96, 8), ray = rgb(255, 238, 160) },
	{ key = "DoubleWater", kind = "boost", image = picture("Drop"), line = "Every tool holds twice the water!", tag = "x2", top = rgb(64, 170, 255), low = rgb(16, 74, 170), ray = rgb(170, 230, 255) },
	{ key = "Sprint", kind = "pass", image = picture("Boot"), line = "Walk 15% faster, forever!", tag = "FOREVER!", top = rgb(255, 196, 40), low = rgb(196, 96, 8), ray = rgb(255, 238, 160) },
	{ key = "Teleport", kind = "pass", image = ItemIcons.image("ScarabTeleporter"), line = "Five places, one swing away!", tag = "FOREVER!", top = rgb(96, 214, 72), low = rgb(24, 110, 36), ray = rgb(200, 255, 170) },
	{ key = "ThunderCloud", kind = "storm", image = picture("Thunderstorm"), line = "Your own rain cloud waters for you!", tag = "WOW!", top = rgb(120, 110, 190), low = rgb(40, 34, 84), ray = rgb(200, 200, 255) },
	{ key = "AutoRefill", kind = "pass", image = picture("Rocket"), line = "Your water never runs out!", tag = "INFINITE!", top = rgb(64, 170, 255), low = rgb(16, 74, 170), ray = rgb(170, 230, 255) },
	{ key = "Jetpack", kind = "pass", image = ItemIcons.image("WaterJetpack"), line = "Fly and water from above!", tag = "FLY!", top = rgb(196, 96, 232), low = rgb(84, 26, 140), ray = rgb(240, 190, 255) },
	{ key = "ExoSuit", kind = "pass", image = ItemIcons.image("AquaExoSuit"), line = "Become the ultimate water armor!", tag = "ULTIMATE!", top = rgb(40, 150, 235), low = rgb(10, 30, 84), ray = rgb(150, 235, 255) }, -- (2027-01-01)
	{ key = "MagicStaff", kind = "pass", image = ItemIcons.image("MagicWaterStaff"), line = "Awakens whole oases!", tag = "BEST!", top = rgb(64, 200, 230), low = rgb(12, 90, 130), ray = rgb(190, 250, 255) },
}
local byKey = {}
for index, offer in OFFERS do
	offer.data = if offer.kind == "pass" then Monetization.Passes[offer.key] elseif offer.kind == "boost" then Monetization.Boosts[offer.key] else Storm.Product
	offer.name = offer.data.name or "Thunder Cloud"
	offer.index, offer.at = index, -1e9
	byKey[offer.key] = offer
end

-- on sale, and of use to this player now
local function fits(offer)
	if not offer.data or (offer.data.id or 0) == 0 then
		return false
	end
	if offer.kind == "pass" then
		return not Monetization.owns(player, offer.key)
	elseif offer.kind == "boost" then
		return Monetization.boostLeft(player, offer.key) <= 0
	end
	return Storm.wait(player) <= 0 and #Storm.decode(player:GetAttribute("ThunderBottles")) == 0
end
-- Roblox's own price, asked once; nil: not for sale
local function price(offer)
	if offer.price == nil then
		local ok, info = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, offer.data.id, if offer.kind == "pass" then Enum.InfoType.GamePass else Enum.InfoType.Product)
		if not ok then
			return nil -- asked again next time
		end
		offer.price = if info.IsForSale ~= false and info.PriceInRobux then info.PriceInRobux else false
	end
	return offer.price or nil
end
local function shownPrice(offer, preview)
	return price(offer) or (if preview or RunService:IsStudio() then offer.data.price else nil)
end

-- ---------- the card ----------
local function new(class, props, parent)
	local inst = Instance.new(class)
	for key, value in props do
		inst[key] = value
	end
	inst.Parent = parent
	return inst
end
local function tween(inst, seconds, goal, style, direction)
	local t = TweenService:Create(inst, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end
local function round(parent, px)
	return new("UICorner", { CornerRadius = UDim.new(0, px) }, parent)
end
local W, H = 300, 214
local BLACK, WHITE = Look.stroke, Color3.new(1, 1, 1)
local gui = new("ScreenGui", { Name = "ShopSpotlight", ResetOnSpawn = false, DisplayOrder = 4, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
local card = new("Frame", { Name = "Card", AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromOffset(W, H) }, gui)
round(card, 16)
new("UIStroke", { Color = BLACK, Thickness = 4 }, card)
local fill = new("UIGradient", { Rotation = 90 }, card)
local fit = new("UIScale", {}, card)
local rays = new("CanvasGroup", { Name = "Rays", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), GroupTransparency = 0.2 }, card)
round(rays, 16)
local spin = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(74, 82), Size = UDim2.fromOffset(2, 2) }, rays)
local lit = {}
for k = 0, 8 do
	local ray = new("Frame", { BackgroundTransparency = 0.5, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(26, 620), Rotation = k * 20 }, spin)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.4), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(0.6, 0.4), NumberSequenceKeypoint.new(1, 1) }) }, ray)
	table.insert(lit, ray)
end
local art = new("ImageLabel", { Name = "Picture", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(74, 82), Size = UDim2.fromOffset(122, 122), ScaleType = Enum.ScaleType.Fit, ZIndex = 3 }, card)
local artScale = new("UIScale", {}, art)
local function words(size, props)
	props.BackgroundTransparency, props.FontFace, props.TextSize, props.ZIndex = 1, Look.font, size, props.ZIndex or 3
	props.TextColor3 = props.TextColor3 or WHITE
	local label = new("TextLabel", props, card)
	new("UIStroke", { Color = BLACK, Thickness = 2 }, label)
	return label
end
local head = words(17, { Text = "ROBUX SHOP", TextColor3 = rgb(255, 236, 190), TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(142, 12), Size = UDim2.fromOffset(110, 20) })
local name = words(27, { Name = "Title", TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(142, 34), Size = UDim2.fromOffset(W - 152, 58) })
local line = words(18, { Name = "Line", TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(142, 92), Size = UDim2.fromOffset(W - 152, 58) })
local tag = words(23, { Name = "Tag", TextColor3 = rgb(255, 84, 72), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(62, 22), Size = UDim2.fromOffset(130, 28), Rotation = -8, ZIndex = 5 })
tag:FindFirstChildOfClass("UIStroke").Color = WHITE
local function button(label, x, w, color, rim)
	local b = new("TextButton", { Name = label, Text = "", AutoButtonColor = true, BackgroundColor3 = color, BorderSizePixel = 0, Position = UDim2.fromOffset(x, H - 62), Size = UDim2.fromOffset(w, 48), Selectable = false, ZIndex = 4 }, card)
	round(b, 10)
	new("UIStroke", { Color = rim, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	return b
end
local buy = button("Buy", 12, 172, rgb(36, 190, 50), rgb(14, 88, 22))
local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5 }, buy)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }, row)
new("ImageLabel", { BackgroundTransparency = 1, Image = "rbxasset://textures/ui/common/robux.png", Size = UDim2.fromOffset(28, 28), LayoutOrder = 1, ZIndex = 5 }, row)
local amount = new("TextLabel", { BackgroundTransparency = 1, FontFace = Look.font, TextSize = 29, TextColor3 = WHITE, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 34), LayoutOrder = 2, ZIndex = 5 }, row)
new("UIStroke", { Color = BLACK, Thickness = 2 }, amount)
local shop = button("Shop", 194, W - 206, rgb(58, 120, 220), rgb(20, 52, 120))
local shopText = new("TextLabel", { BackgroundTransparency = 1, FontFace = Look.font, TextSize = 22, TextColor3 = WHITE, Text = "See all", Size = UDim2.fromScale(1, 1), ZIndex = 5 }, shop)
new("UIStroke", { Color = BLACK, Thickness = 2 }, shopText)
local close = new("TextButton", { Name = "Close", Text = "X", FontFace = Look.font, TextSize = 24, TextColor3 = WHITE, BackgroundColor3 = Look.warn, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 12, 0, -12), Size = UDim2.fromOffset(44, 44), Selectable = false, ZIndex = 8 }, card)
round(close, 22)
new("UIStroke", { Color = BLACK, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, close)
local track = new("Frame", { BackgroundColor3 = BLACK, BackgroundTransparency = 0.5, BorderSizePixel = 0, Position = UDim2.new(0, 16, 1, -8), Size = UDim2.new(1, -32, 0, 4), ZIndex = 4 }, card)
round(track, 2)
local bar = new("Frame", { BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 4 }, track)
round(bar, 2)

-- ---------- when ----------
local up = nil -- the offer on screen
local closes, seen = 0, 0
local played, last = 0, 0 -- seconds of play; `played` of the last card
local turn = 0

local function busy()
	if player:GetAttribute("EnteredWorld") ~= true or player:GetAttribute("OnTitle") == true or player:GetAttribute("InIntro") == true or player:GetAttribute("IntroDue") == true then
		return true
	end
	local plate = playerGui:FindFirstChild("ArtifactCard")
	local scarabs = playerGui:FindFirstChild("ScarabMenu")
	if playerGui:GetAttribute("ArtifactReveal") == true or (plate and plate:IsA("ScreenGui") and plate.Enabled) or (scarabs and scarabs:IsA("ScreenGui") and scarabs.Enabled) or workspace:GetAttribute("WeatherSoon") ~= nil or (player:GetAttribute("SkyLift") or 0) > 0.05 then
		return true
	end
	for _, wrap in CollectionService:GetTagged("OpenPanel") do
		if wrap.Visible and wrap:IsDescendantOf(playerGui) then
			return true
		end
	end
	return false
end
-- the first steps of a new player are theirs alone
local function learning()
	local step, total = tonumber(player:GetAttribute("TutStep")), tonumber(player:GetAttribute("TutTotal"))
	return step ~= nil and total ~= nil and step <= math.min(total, 3)
end

local function leave()
	if not up then
		return
	end
	up = nil
	local away = tween(card, 0.3, { Position = UDim2.new(1, W + 60, 0, card.Position.Y.Offset) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	away.Completed:Once(function()
		if not up then
			gui.Enabled = false
		end
	end)
end
-- under the column of round-the-corner buttons at the right; on a phone there is no room there: beside it
local function place()
	local wide, high, tall = gui.AbsoluteSize.X, gui.AbsoluteSize.Y, H * fit.Scale
	local hud = playerGui:FindFirstChild("GameHUD")
	local last = hud and hud:FindFirstChild("ShopButton", true)
	local under = if last and last.Visible then last.AbsolutePosition.Y + last.AbsoluteSize.Y + 30 else 0
	local y = math.max(high * 0.5, under + tall / 2)
	if y + tall / 2 < high * 0.84 then
		return -24, y
	end
	local edge = if last then last.AbsolutePosition.X else wide
	return -(wide - edge) - 22, high * 0.4
end
local function show(offer, preview)
	local cost = shownPrice(offer, preview)
	if not cost or up then
		return false
	end
	up = offer
	offer.at = played
	seen += 1
	last = played
	fill.Color = ColorSequence.new(offer.top, offer.low)
	for _, ray in lit do
		ray.BackgroundColor3 = offer.ray
	end
	art.Image, name.Text, line.Text, tag.Text, amount.Text = offer.image, offer.name, offer.line, offer.tag, tostring(cost)
	local screen = workspace.CurrentCamera.ViewportSize
	fit.Scale = math.clamp(screen.Y / 760, 0.72, 1.15)
	gui.Enabled = true
	-- (2027-01-01) in first person the mouse is locked and the button cannot be clicked: then it names the shop's key
	shopText.Text = if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then "Press R" else "See all"
	local x, y = place()
	card.Position = UDim2.new(1, W + 60, 0, y)
	artScale.Scale = 0.5
	tween(card, 0.5, { Position = UDim2.new(1, x, 0, y) }, Enum.EasingStyle.Back)
	task.delay(0.25, tween, artScale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
	local t, over = 0, false
	local calm = player:GetAttribute("ReducedEffects") == true
	while up == offer do
		local dt = RunService.RenderStepped:Wait()
		if not over then
			t += dt
		end
		bar.Size = UDim2.fromScale(math.max(0, 1 - t / SHOW), 1)
		if not calm then
			spin.Rotation = (spin.Rotation + dt * 14) % 360
			tag.Rotation = -8 + 3 * math.sin(os.clock() * 3)
			art.Position = UDim2.fromOffset(74, 82 + 3 * math.sin(os.clock() * 2))
		end
		if t >= SHOW or busy() or (not preview and not fits(offer)) then
			leave()
		end
	end
	return true
end

buy.Activated:Connect(function()
	local offer = up
	local events = ReplicatedStorage:FindFirstChild("GameEvents")
	if not offer or not events then
		return
	end
	if offer.kind == "storm" then
		events.ThunderBottle:FireServer("buy")
	else
		events.BuyPass:FireServer(offer.key)
	end
	leave()
end)
shop.Activated:Connect(function()
	leave()
	local events = playerGui:FindFirstChild("UIEvents")
	if events and events:FindFirstChild("Open") then
		events.Open:Fire("Robux")
	end
end)
close.Activated:Connect(function()
	closes += 1
	leave()
end)

-- ---------- what helps right now ----------
local walked = 0
local wish, wishAt = nil, -1e9
local function want(key)
	local offer = byKey[key]
	if offer and fits(offer) and played - offer.at > AGAIN then
		wish, wishAt = offer, played
	end
end
workspace:GetAttributeChangedSignal("Weather"):Connect(function()
	local weather = workspace:GetAttribute("Weather")
	if weather == "Sandstorm" then
		want("DoubleGold") -- the storm pays twice: with the boost, four times
	elseif weather == "Heatwave" then
		want("ThunderCloud")
	end
end)

player:GetAttributeChangedSignal("SpotlightNow"):Connect(function()
	local offer = byKey[player:GetAttribute("SpotlightNow")]
	if offer then
		player:SetAttribute("SpotlightNow", nil)
		leave()
		task.wait(0.4)
		show(offer, true)
	end
end)

local before
while true do
	task.wait(1)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if busy() then
		before = nil
		continue
	end
	played += 1
	if root and humanoid then
		local step = if before then (root.Position - before).Magnitude else 0
		before = root.Position
		if step < 60 and not humanoid.SeatPart and player.Character:GetAttribute("Riding") ~= true then
			walked += step
		end
		if walked > 1400 then
			walked = 0
			want("Camel")
			if not wish then
				want("Sprint")
			end
		end
		local tool = player.Character:FindFirstChildOfClass("Tool")
		if tool and tool:GetAttribute("WaterTool") and (tonumber(tool:GetAttribute("Water")) or 1) <= 0 then
			want("AutoRefill")
			if not wish then
				want("DoubleWater")
			end
		end
	end
	if wish and played - wishAt > 90 then
		wish = nil -- the moment has passed
	end
	if up or closes >= QUIET or seen >= MOST or played < FIRST or (seen > 0 and played - last < GAP) or learning() then
		continue
	end
	local offer = wish
	if not offer and (played - last >= TURN or seen == 0) then
		for _ = 1, #OFFERS do
			turn = turn % #OFFERS + 1
			local try = OFFERS[turn]
			if fits(try) and played - try.at > AGAIN then
				offer = try
				break
			end
		end
	end
	if offer then
		wish = nil
		if not show(offer) then
			offer.at = played -- not for sale, or Roblox did not answer: another one next time
		end
	end
end
