-- ===== STYLE "garden-plot": grass-band dirt panels, stud-textured bright blocks with same-hue rims, white Fredoka with a black outline. Paste VERBATIM above the game body; change only content. =====
-- Every builder returns plain Roblox instances. Buttons are TextButtons with Text = "" and a child TextLabel named "Label".
-- Item tables for shopPanel are positional: { iconId, "Name", "Description", "price", priceIconId }.
-- Shops are a vertical list of dark soil rows (icon tile, name, note, green price button on the right), not a grid.
-- Icon asset ids in this style's look (Lemonade's catalog). Every icon is one of these, e.g. icon(card, ICONS.Trophy, 56).
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local ICONS = {
	Cash = "70565105539676", Coin = "84697600263846", Crystal = "73150429062000", Diamond = "75581768563141",
	Ticket = "123370754779214", Star = "112684829478873", Heart = "133958322179641", Settings = "119570973950437",
	House = "101953044632807", ShoppingCart = "123838677183783", ShoppingBag = "120628031716892",
	Stats = "92574857197960", Upgrade = "124300905660565", Rebirth = "80234316052758", Trade = "71704954911252",
	Codes = "83034712079665", Fire = "73214946386499", Lighting = "91519647625054", MagnifyingGlass = "124585991248748",
	SoundOn = "78863931900480", SoundOff = "130491537894606", MusicOn = "136121323044955", MusicOff = "94429222601544",
	Trophy = "77830885604568", Medal = "136770365348318", Crown = "78843852703854", Chest = "76137715921998",
	Gift = "122416766679510", Key = "96066489256923", Lock = "113981661296218", LocationPin = "108187453204701",
	Target = "120517988406723", Clock = "109014091086075", Calendar = "108944239950574", Backpack = "118915534669949",
	Sword = "94091032987086", Shield = "93114601642790", Potion = "71202349341308", Egg = "113316632422703",
	Rocket = "93379001930135", Teleporter = "121913397438916", Scroll = "76733867334368", Book = "117316658726625",
	Hammer = "95064026158349", Axe = "75127143522091", Shovel = "84998465111718", Torch = "121599159289303",
	Bomb = "96872034340553", LuckyBlock = "115410948249385", Checkmark = "128850290702187", Close = "109798318511632",
	Info = "119677199991519", Plus = "127726919558379", Minus = "115333097448632", QuestionMark = "80027380832882",
	Warning = "122437442880819", Player = "99097554161865", Friend = "87070401810152", Team = "135436588486118",
	Skull = "126528254643859", Leaf = "122842695290895", Clover = "133633878118883", Cloud = "104293709713395",
	Wheat = "117191338665794", Apple = "120786616810420", Thunderstorm = "72607541698873",
}
local TweenService = game:GetService("TweenService")
local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")

-- The palette, fonts and goal-card sizes, shared with the tutorial layer: assemble.mjs keeps these lines in the
-- GameUI script and also wraps them with the TUTORIAL table into the tutorial's look, so both read the same constants.
local rgb = Color3.fromRGB
local GRASS, GRASS_LIGHT, GRASS_DARK = rgb(83, 189, 43), rgb(128, 226, 78), rgb(46, 128, 24)
local DIRT, SOIL, SOIL_RIM = rgb(150, 78, 42), rgb(74, 35, 17), rgb(48, 22, 10)
local TILE_DIRT, TILE_RIM, TRACK = rgb(146, 90, 60), rgb(96, 54, 32), rgb(38, 18, 8)
local GREEN, GREEN_RIM, BLUE, BLUE_RIM, RED, RED_RIM = rgb(36, 226, 36), rgb(16, 120, 16), rgb(32, 132, 240), rgb(16, 76, 196), rgb(226, 26, 26), rgb(255, 112, 112)
local WHITE, MIST, SLOT, BLACK = rgb(255, 255, 255), rgb(218, 218, 218), rgb(30, 30, 30), rgb(0, 0, 0)
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")
local GOAL_RIM_PX, RADIUS = 4, 3
-- The tutorial layer's look in this style: its goal card (a soil row), bars (dark track, green fill), step pips and
-- reward pop (white Fredoka with a black outline, as every label in the style).

-- MIN_TEXT and MIN_TAP are design sizes; the minimums are in real screen px after every UIScale (a phone, 844x390,
-- shows the canvas at 0.6): text 14 px, taps 44 px. So 24 and 76 are the smallest a phone shows as they are.
local MIN_TEXT, MIN_TAP = 24, 76
local MIN_TEXT_PX, MIN_TAP_PX = 14, 44
local EDGE, PAD, HEAD = 6, 14, 100 -- soil frame, content padding, grass title band
local PANEL_MAX_W, PANEL_MAX_H = 1100, 560
local SHOP_W, ROW_H_MAX, ROW_GAP, BUY_W = 920, 150, 12, 250
local SCALE_MIN, SCALE_MAX, DESIGN_H = 0.6, 1.3, 1080
local TOP_MARGIN, BOTTOM_KEEPOUT = 40, 110 -- panel top margin; room kept for the hotbar row
-- A phone keeps no hotbar row at the bottom, so its panels keep only a thin margin there: Roblox's iPhone 14
-- landscape reports a 368 px tall viewport (its safe area), a 613 canvas, and a 560 tall panel still fits unshrunk.
local PHONE_BOTTOM_KEEPOUT = 12
local MENU_TOP_PC, MENU_TOP_PHONE = 410, 190 -- PC keeps clear of chat (top-left 500x400)
local PHONE_CANVAS_H = 900 -- a canvas shorter than this is a phone's
-- Phone hotbar: a column at the left edge under the top band, the menu column beside it. A phone's camera puts the
-- prompt under the player's feet at the bottom centre, where a centred hotbar slot covered its text.
local EDGE_X, MENU_W, ACTION_W, ZONE_GAP = 12, 190, 100, 10
local MAX_TOASTS = 2
-- Stud textures: Lemonade's own tiles, laid over every block like the reference's studded plastic.
local STUDS_DENSE, STUDS_SPARSE = "rbxassetid://92521981645530", "rbxassetid://102751665779866"
local STUD_TILE_DENSE, STUD_TILE_SPARSE = 112, 64 -- the dense tile holds 2x2 studs, the sparse one 2x2 (L and square)
-- Side-menu tiles take the next tint in order, as the reference's green, blue, yellow and brown column.
local MENU_TINTS = { GREEN, rgb(48, 164, 234), rgb(246, 204, 0), rgb(126, 62, 30) }

local HUD, CANVAS_H = nil, nil
local panelBottom = BOTTOM_KEEPOUT -- the room panels keep at the bottom of the canvas (relayout sets it)

local function new(className, props, parent)
	local inst = Instance.new(className)
	for key, value in props do
		inst[key] = value
	end
	inst.Parent = parent
	return inst
end

local function round(obj, px)
	new("UICorner", { CornerRadius = UDim.new(0, px) }, obj)
end

-- What one design px measures on screen at obj: every UIScale from obj up to its ScreenGui, multiplied.
local function screenScale(obj)
	local scale = 1
	while not obj:IsA("LayerCollector") do
		local uiScale = obj:FindFirstChildOfClass("UIScale")
		scale *= if uiScale then uiScale.Scale else 1
		obj = assert(obj.Parent, "Style: a size check needs the element inside a ScreenGui")
	end
	return scale
end

-- size, or when size shows under minPx on this screen at parent, the smallest design size that shows at minPx there.
-- A phone and a short window show the canvas at 0.6: what would be too small to read or tap there is grown, never
-- refused, since a refusal ends this script and the game has no UI on that screen. Each size it grows is warned once,
-- with the size to build at: what is grown may no longer fit the box it was given.
local grownSizes = {}
local function atLeast(size, minPx, parent)
	local scale = screenScale(parent)
	assert(scale > 0, "Style: a size is measured under a UIScale at 0")
	local least = math.ceil(minPx / scale)
	if size < least and not grownSizes[`{size}/{minPx}`] then
		grownSizes[`{size}/{minPx}`] = true
		warn(`Style: {if minPx == MIN_TAP_PX then "a button side" else "text"} of {size} is too small on this screen, so it is drawn at {least} and may no longer fit its box or may cover what is beside it. Build it at {math.max(least, math.ceil(minPx / 0.6))} or more: no screen grows that.`)
	end
	return math.max(size, least)
end

-- Border mode is load-bearing: the default (Contextual) draws nothing around an empty-text button.
local function edge(obj, color, px)
	return new("UIStroke", { Color = color, Thickness = px, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, obj)
end

-- Studded plastic over a block. Dense: small studs laid over the fill (grass, dirt). Sparse: the pale L-and-square
-- tile tinted with the block's own fill, so it replaces the fill (buttons, menu tiles).
local function studs(block, sparse)
	new("ImageLabel", {
		Name = "Studs", BackgroundTransparency = 1, Image = sparse and STUDS_SPARSE or STUDS_DENSE, ScaleType = Enum.ScaleType.Tile,
		TileSize = if sparse then UDim2.fromOffset(STUD_TILE_SPARSE, STUD_TILE_SPARSE) else UDim2.fromOffset(STUD_TILE_DENSE, STUD_TILE_DENSE),
		ImageColor3 = if sparse then block.BackgroundColor3 else WHITE, ImageTransparency = if sparse then 0 else 0.5,
		Size = UDim2.fromScale(1, 1), ZIndex = block.ZIndex,
	}, block)
end

-- Every label is white Fredoka with a black outline (thicker for bigger text); props override TextColor3 and the rest.
local function text(parent, str, size, props)
	size = atLeast(size, MIN_TEXT_PX, parent)
	local label = new("TextLabel", {
		BackgroundTransparency = 1, FontFace = FONT, Text = str, TextSize = size, TextWrapped = true,
		TextColor3 = WHITE, Size = UDim2.new(1, 0, 0, size + 6),
	}, parent)
	for key, value in props or {} do
		label[key] = value
	end
	new("UIStroke", { Color = BLACK, Thickness = if size >= 44 then 4 elseif size >= 30 then 3 else 2 }, label)
	return label
end

local function icon(parent, assetId, px, props)
	local image = new("ImageLabel", { BackgroundTransparency = 1, Image = "rbxassetid://" .. assetId, ScaleType = Enum.ScaleType.Fit, Size = UDim2.fromOffset(px, px) }, parent)
	for key, value in props or {} do
		image[key] = value
	end
	return image
end

-- Under the pointer a button jumps up a little and stays there, with a glowing outline, until the pointer leaves.
local HOVER_SCALE = 1.08
local HOVER_GLOW = Color3.fromRGB(255, 244, 170)
local function pressable(button)
	local scale = new("UIScale", {}, button)
	local info = TweenInfo.new(0.1, Enum.EasingStyle.Quad)
	local hop = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	local glow = new("Frame", { Name = "HoverGlow", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 8, 1, 8), ZIndex = button.ZIndex }, button)
	new("UICorner", { CornerRadius = UDim.new(0, 8) }, glow)
	local ring = new("UIStroke", { Color = HOVER_GLOW, Thickness = 4, Transparency = 1 }, glow)
	local haze = new("Frame", { Name = "Haze", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 16, 1, 16), ZIndex = button.ZIndex }, button)
	new("UICorner", { CornerRadius = UDim.new(0, 12) }, haze)
	local hazeRing = new("UIStroke", { Color = HOVER_GLOW, Thickness = 9, Transparency = 1 }, haze)
	local function to(value, style)
		TweenService:Create(scale, style or info, { Scale = value }):Play()
	end
	local function lit(on)
		TweenService:Create(ring, info, { Transparency = if on then 0 else 1 }):Play()
		TweenService:Create(hazeRing, info, { Transparency = if on then 0.55 else 1 }):Play()
	end
	button.MouseEnter:Connect(function()
		to(HOVER_SCALE, hop)
		lit(true)
	end)
	button.MouseLeave:Connect(function()
		to(1)
		lit(false)
	end)
	button.MouseButton1Down:Connect(function() to(0.95) end)
	button.MouseButton1Up:Connect(function() to(HOVER_SCALE, hop) end)
end

local function tapTarget(parent, w, h)
	w, h = atLeast(w, MIN_TAP_PX, parent), atLeast(h, MIN_TAP_PX, parent)
	return new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(w, h), LayoutOrder = #parent:GetChildren() }, parent)
end

-- A flat soil block with a dark rim: the shop rows, goal rows, sell figures and reward tile.
local function soilCard(parent, w, h)
	local card = new("Frame", { BackgroundColor3 = SOIL, BorderSizePixel = 0, Size = UDim2.fromOffset(w, h), LayoutOrder = #parent:GetChildren() }, parent)
	round(card, RADIUS)
	return card, edge(card, SOIL_RIM, GOAL_RIM_PX)
end

-- The lighter dirt square an item's icon sits in, with a dark inset rim.
local function iconTile(parent, px, iconId, x, y)
	local tile = new("Frame", { BackgroundColor3 = TILE_DIRT, BorderSizePixel = 0, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(px, px) }, parent)
	round(tile, RADIUS)
	edge(tile, TILE_RIM, 4)
	icon(tile, iconId, math.floor(px * 0.75), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	return tile
end

-- ===== screen: scaled root, zone frames, live relayout =====
local live = nil -- { root, scale, menu, action, actionList }
local panels = {} -- { wrap, scale, h }
local openWrap = nil

local function viewHeight()
	return workspace.CurrentCamera.ViewportSize.Y
end

local function fitPanel(p)
	local fit = math.min(1, (CANVAS_H - TOP_MARGIN - panelBottom) / p.h)
	local shown = p.h * fit
	local centred = CANVAS_H / 2 + shown / 2 <= CANVAS_H - panelBottom
	-- The panel sits in the ScreenGui, outside the scaled canvas, so it also takes the canvas scale (else a screen
	-- shorter than DESIGN_H showed it too low and cut off, a taller one too small).
	local canvasScale = if live then live.scale.Scale else 1
	p.scale.Scale = fit * canvasScale
	p.wrap.Position = UDim2.new(0.5, 0, 0, (centred and CANVAS_H / 2 or TOP_MARGIN + shown / 2) * canvasScale)
end

local function relayout()
	local s = math.clamp(viewHeight() / DESIGN_H, SCALE_MIN, SCALE_MAX)
	CANVAS_H = viewHeight() / s
	live.scale.Scale = s
	live.root.Size = UDim2.fromScale(1 / s, 1 / s)
	local phone = CANVAS_H < PHONE_CANVAS_H
	panelBottom = if phone then PHONE_BOTTOM_KEEPOUT else BOTTOM_KEEPOUT
	live.menu.Position = UDim2.fromOffset(if phone then EDGE_X + ACTION_W + ZONE_GAP else EDGE_X, if phone then MENU_TOP_PHONE else MENU_TOP_PC)
	if phone then
		live.action.AnchorPoint, live.action.Position, live.action.Size = Vector2.zero, UDim2.fromOffset(EDGE_X, MENU_TOP_PHONE), UDim2.fromOffset(ACTION_W, 400)
		live.actionList.FillDirection, live.actionList.VerticalAlignment = Enum.FillDirection.Vertical, Enum.VerticalAlignment.Top
	else
		live.action.AnchorPoint, live.action.Position, live.action.Size = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -12), UDim2.fromOffset(560, 100)
		live.actionList.FillDirection, live.actionList.VerticalAlignment = Enum.FillDirection.Horizontal, Enum.VerticalAlignment.Bottom
	end
	for _, p in panels do
		fitPanel(p)
	end
end

-- Zones: menu (left column of coloured tiles at mid height), currency (bottom-left, numerals on the world), action
-- (small dark hotbar, bottom centre; a left column on a phone), goals (right, below the tutorial band), toasts (above
-- the hotbar). Top-centre y 60-190 and the screen centre are left empty for other layers.
local function screen(name, order)
	assert(not live, "Style: screen() may be called once")
	local gui = new("ScreenGui", { Name = name, DisplayOrder = order, IgnoreGuiInset = true, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets }, playerGui)
	-- The client camera reports a 1 px tall viewport for its first frames (lemon-engine; Roblox can too), and the
	-- size checks read the real scale.
	while viewHeight() <= 1 do
		task.wait()
	end
	local root = new("Frame", { Name = "Root", BackgroundTransparency = 1 }, gui)
	local scale = new("UIScale", {}, root)
	local V, H = Enum.FillDirection.Vertical, Enum.FillDirection.Horizontal
	local VA, HA = Enum.VerticalAlignment, Enum.HorizontalAlignment
	local function zone(zoneName, anchor, pos, size, direction, align, halign, gap)
		local frame = new("Frame", { Name = zoneName, BackgroundTransparency = 1, AnchorPoint = anchor, Position = pos, Size = size }, root)
		new("UIListLayout", { FillDirection = direction, Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = halign, VerticalAlignment = align }, frame)
		return frame
	end
	HUD = {
		currency = zone("Currency", Vector2.new(0, 1), UDim2.new(0, 20, 1, -16), UDim2.fromOffset(360, 130), V, VA.Bottom, HA.Left, 6),
		-- relayout places it (bottom centre, or a left column on a phone).
		action = zone("Action", Vector2.zero, UDim2.new(), UDim2.new(), H, VA.Bottom, HA.Center, 6),
		goals = zone("Goals", Vector2.new(1, 0), UDim2.new(1, -20, 0, 200), UDim2.fromOffset(440, 300), V, VA.Top, HA.Right, 10),
		toasts = zone("Toasts", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -(BOTTOM_KEEPOUT + 22)), UDim2.fromOffset(620, 140), V, VA.Bottom, HA.Center, 4),
		menu = zone("Menu", Vector2.zero, UDim2.fromOffset(EDGE_X, MENU_TOP_PC), UDim2.fromOffset(MENU_W, 400), V, VA.Top, HA.Left, 12),
	}
	live = { root = root, scale = scale, menu = HUD.menu, action = HUD.action, actionList = HUD.action:FindFirstChildOfClass("UIListLayout") }
	relayout()
	local camera = workspace.CurrentCamera
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(relayout)
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(relayout)
		relayout()
	end)
	return gui, root, HUD
end

-- ===== buttons =====
-- Flat bright block, studded, square corners, a 4 px rim; white outlined label centred in the room right of the
-- optional icon. labelPx defaults to 0.6 x height.
local function blockButton(parent, str, w, h, fill, rim, iconId, labelPx)
	local b = tapTarget(parent, w, h)
	b.BackgroundColor3 = fill
	round(b, RADIUS)
	edge(b, rim, 4)
	studs(b, true)
	pressable(b)
	local left = iconId and h - 10 or 0
	if iconId then
		icon(b, iconId, h - 24, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0) })
	end
	local size = labelPx or math.max(MIN_TEXT, math.floor(h * 0.6))
	text(b, str, size, {
		Name = "Label", TextWrapped = false, AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, left, 0.5, 0), Size = UDim2.new(1, -left, 0, size + 6),
	})
	return b
end

-- Bright green block with a dark green rim and a caps label: buy, sell, claim.
local function primaryButton(parent, str, w, h, iconId)
	return blockButton(parent, string.upper(str), w, h, GREEN, GREEN_RIM, iconId)
end

-- Blue block with a darker blue rim: the secondary action beside a title (the reference's restock button).
local function secondaryButton(parent, str, w, h, iconId)
	return blockButton(parent, str, w, h, BLUE, BLUE_RIM, iconId)
end

-- Red square X with a pale red rim, inside the grass band at its right end.
local function closeButton(parent, onClose)
	local b = blockButton(parent, "X", MIN_TAP, MIN_TAP, RED, RED_RIM, nil, 60)
	b.AnchorPoint = Vector2.new(1, 0.5)
	b.Position = UDim2.new(1, -(EDGE + 14), 0, EDGE + HEAD / 2)
	b.ZIndex = 5
	b.MouseButton1Click:Connect(onClose)
	return b
end

-- Side-menu tile: a studded block in the next menu tint, icon left, label right (badge = unseen count).
local function menuButton(parent, iconId, str, badge)
	assert(utf8.len(str) <= 8, "Style: menu label longer than 8 characters")
	local b = tapTarget(parent, MENU_W, 80)
	-- The zone's UIListLayout is its first child, so the first tile has LayoutOrder 1.
	local tint = MENU_TINTS[(b.LayoutOrder - 1) % #MENU_TINTS + 1]
	b.BackgroundColor3 = tint
	round(b, RADIUS)
	edge(b, tint:Lerp(WHITE, 0.35), 3)
	studs(b, true)
	pressable(b)
	icon(b, iconId, 60, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0) })
	text(b, str, 40, { Name = "Label", TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Left, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 76, 0.5, 0), Size = UDim2.new(1, -82, 0, 46) })
	if badge then
		local dot = new("Frame", { BackgroundColor3 = RED, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(34, 34), ZIndex = 3 }, b)
		round(dot, 17)
		edge(dot, WHITE, 2)
		text(dot, tostring(badge), 24, { ZIndex = 3, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
	end
	return b
end

-- ===== HUD pieces =====
-- Icon and big outlined numerals. Returns the row and its amount label.
local function amountRow(parent, iconId, amount, w, h, numeralPx)
	local frame = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(w, h), LayoutOrder = #parent:GetChildren() }, parent)
	icon(frame, iconId, h - 8, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0) })
	local amountLabel = text(frame, amount, numeralPx, { TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Left, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, h + 4, 0.5, 0), Size = UDim2.new(1, -(h + 4), 0, h) })
	return frame, amountLabel
end

-- No pill: big white outlined numerals straight on the world, icon to the left.
local function currency(parent, iconId, amount)
	return amountRow(parent, iconId, amount, 340, 58, 50)
end

-- An amount inside a panel: the same row set in a soil card (340x52).
local function panelAmount(parent, iconId, amount)
	local card = soilCard(parent, 340, 52)
	local row, amountLabel = amountRow(card, iconId, amount, 320, 52, 36)
	row.Position = UDim2.fromOffset(10, 0)
	return card, amountLabel
end

-- Small dark see-through square (the classic backpack slot); the held one gets a white rim.
local function hotbarSlot(parent, iconId, index, countText, held)
	local b = tapTarget(parent, 84, 84)
	b.BackgroundColor3 = SLOT
	b.BackgroundTransparency = 0.3
	round(b, 6)
	if held then
		edge(b, WHITE, 3)
	end
	pressable(b)
	icon(b, iconId, 56, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	text(b, tostring(index), 24, { Position = UDim2.fromOffset(6, 0), Size = UDim2.fromOffset(30, 28), TextXAlignment = Enum.TextXAlignment.Left })
	text(b, countText, 24, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -6, 1, -2), Size = UDim2.fromOffset(64, 30), TextXAlignment = Enum.TextXAlignment.Right })
	return b
end

-- Dark track with a black rim and a bright green fill.
local function bar(parent, w, h, fraction)
	local track = new("Frame", { BackgroundColor3 = TRACK, Size = UDim2.fromOffset(w, h), BorderSizePixel = 0 }, parent)
	round(track, RADIUS)
	edge(track, BLACK, 2)
	local fill = new("Frame", { BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(math.clamp(fraction, 0, 1), 1) }, track)
	round(fill, RADIUS)
	new("UIGradient", { Color = ColorSequence.new(GRASS_LIGHT, GREEN), Rotation = 90 }, fill)
	return track, fill
end

-- A goal: a soil row with an icon tile, text, progress bar with "current/target". Returns row, setProgress, setDone.
local function goalRow(parent, iconId, str)
	local row, rim = soilCard(parent, 440, 88)
	iconTile(row, 68, iconId, 10, 10)
	text(row, str, 24, { TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(90, 6), Size = UDim2.new(1, -100, 0, 30) })
	local track, fill = bar(row, 336, 32, 0)
	track.Position = UDim2.fromOffset(90, 46)
	local count = text(track, "", 24, { TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), ZIndex = 3 })
	local function setDone()
		fill.Size = UDim2.fromScale(1, 1)
		count.Text = "Done!"
		rim.Color = GREEN
	end
	-- A full bar is not "Done!": a goal can need a purchase after its stat is reached, so only setDone says done.
	local function setProgress(current, target)
		assert(target > 0, "Style: goal target must be positive")
		fill.Size = UDim2.fromScale(math.clamp(current / target, 0, 1), 1)
		count.Text = current .. "/" .. target
		rim.Color = SOIL_RIM
	end
	return row, setProgress, setDone
end

-- No box: the icon and a line of white outlined text straight on the world, as the reference's notices.
local function toast(parent, iconId, str)
	local shown = {}
	for _, child in parent:GetChildren() do
		if child:IsA("Frame") then
			table.insert(shown, child)
		end
	end
	if #shown >= MAX_TOASTS then
		shown[1]:Destroy()
	end
	local t = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(620, 56), LayoutOrder = #parent:GetChildren() }, parent)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, t)
	icon(t, iconId, 48, { LayoutOrder = 1 })
	text(t, str, 34, { LayoutOrder = 2, TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Left, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 40) })
	return t
end

-- For a BillboardGui (about 150x46): a dark track, green fill and the seconds left centred on it.
local function growthBar(billboard, w)
	local track, fill = bar(billboard, w, 46, 0)
	track.AnchorPoint, track.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	local seconds = text(track, "", 26, { TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), ZIndex = 3 })
	return function(fraction, secondsText)
		fill.Size = UDim2.fromScale(math.clamp(fraction, 0, 1), 1)
		seconds.Text = secondsText
	end
end

-- ===== panels =====
local function openPanel(wrap)
	assert(HUD, "Style: call screen() before openPanel()")
	if openWrap and openWrap ~= wrap then
		openWrap.Visible = false
	end
	wrap.Visible = true
	openWrap = wrap
	HUD.action.Visible = false
	HUD.goals.Visible = false
end

local function closePanel(wrap)
	wrap.Visible = false
	if openWrap == wrap then
		openWrap = nil
		HUD.action.Visible = true
		HUD.goals.Visible = true
	end
end

-- Grass band: studded green with a light lip on top and grass tufts hanging over the dirt below it.
local function grassBand(frame, w)
	local band = new("Frame", { Name = "Band", BackgroundColor3 = GRASS, BorderSizePixel = 0, Position = UDim2.fromOffset(EDGE, EDGE), Size = UDim2.new(1, -2 * EDGE, 0, HEAD), ZIndex = 2 }, frame)
	studs(band, false)
	new("Frame", { BackgroundColor3 = GRASS_LIGHT, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 8), ZIndex = 2 }, band)
	new("Frame", { BackgroundColor3 = GRASS_DARK, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 4), ZIndex = 2 }, band)
	for x = 10, w - 2 * EDGE - 30, 44 do
		new("Frame", { BackgroundColor3 = GRASS_DARK, BorderSizePixel = 0, Position = UDim2.new(0, x, 1, 0), Size = UDim2.fromOffset(22, 10), ZIndex = 2 }, band)
	end
	return band
end

-- Title left in the band, the header icon before it.
local function title(band, str, iconId)
	local row = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(20, 4), Size = UDim2.new(1, -(MIN_TAP + 60), 1, -4), ZIndex = 3 }, band)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	if iconId then
		icon(row, iconId, 64, { LayoutOrder = 1, ZIndex = 3 })
	end
	return text(row, str, 56, { LayoutOrder = 2, ZIndex = 3, TextWrapped = false, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 62) })
end

-- Grass-band dirt panel. Content-fit: h = 2 * EDGE + HEAD + 2 * PAD + content height. Starts hidden; openPanel(wrap)
-- shows it. opts: icon (before the title), onClose. Returns content, wrap.
local function panel(parent, titleText, w, h, opts)
	opts = opts or {}
	assert(CANVAS_H, "Style: call screen() before panel()")
	assert(w <= PANEL_MAX_W and h <= PANEL_MAX_H, "Style: panels larger than 1100x560 do not fit a phone")
	local wrap = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(w, h), Visible = false }, parent)
	local scale = new("UIScale", {}, wrap)
	-- Fitted before anything is built in it: the size checks read the fitted scale.
	local p = { wrap = wrap, scale = scale, h = h }
	table.insert(panels, p)
	fitPanel(p)
	local frame = new("Frame", { BackgroundColor3 = SOIL_RIM, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, wrap)
	round(frame, RADIUS)
	local dirt = new("Frame", { BackgroundColor3 = DIRT, BorderSizePixel = 0, Position = UDim2.fromOffset(EDGE, EDGE + HEAD), Size = UDim2.new(1, -2 * EDGE, 1, -(2 * EDGE + HEAD)) }, frame)
	studs(dirt, false)
	local band = grassBand(frame, w)
	title(band, titleText, opts.icon)
	closeButton(frame, opts.onClose or function() closePanel(wrap) end)
	local inset = EDGE + PAD
	local content = new("Frame", { Name = "Content", BackgroundTransparency = 1, Position = UDim2.fromOffset(inset, EDGE + HEAD + PAD), Size = UDim2.new(1, -2 * inset, 1, -(EDGE + HEAD + PAD) - inset), ZIndex = 3 }, frame)
	return content, wrap
end

-- ===== shop =====
-- Item row: soil card, icon tile left, name and note (pale) beside it, green price button on the right.
local function itemRow(parent, w, h, item)
	local iconId, name, desc, price, priceIconId = table.unpack(item)
	local card = soilCard(parent, w, h)
	local tilePx = h - 20
	iconTile(card, tilePx, iconId, 10, 10)
	local textX = tilePx + 28
	local textW = w - textX - BUY_W - 28
	local nameSize = if h >= 130 then 46 else 34
	text(card, name, nameSize, { TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, textX, 0.5, 2), Size = UDim2.fromOffset(textW, nameSize + 6) })
	text(card, desc, 26, { TextColor3 = MIST, TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.new(0, textX, 0.5, 6), Size = UDim2.fromOffset(textW, 32) })
	local buy = primaryButton(card, price, BUY_W, MIN_TAP, priceIconId)
	buy.AnchorPoint, buy.Position = Vector2.new(1, 0.5), UDim2.new(1, -14, 0.5, 0)
	return buy
end

-- A shop: 1-4 item rows in one list, each row as tall as the panel allows up to ROW_H_MAX. Returns wrap and the buy
-- buttons in item order.
local function shopPanel(parent, titleText, headerIconId, items)
	local n = #items
	assert(n >= 1 and n <= 4, "Style: a shop panel holds 1-4 items; split bigger catalogues across panels")
	local frameH = 2 * EDGE + HEAD + 2 * PAD + (n - 1) * ROW_GAP
	local rowH = math.min(ROW_H_MAX, (PANEL_MAX_H - frameH) // n)
	assert(rowH >= MIN_TAP + 20, "Style: shop rows too short for the buy button")
	local content, wrap = panel(parent, titleText, SHOP_W, frameH + n * rowH, { icon = headerIconId })
	new("UIListLayout", { Padding = UDim.new(0, ROW_GAP), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, content)
	local buys = {}
	for i, item in items do
		buys[i] = itemRow(content, SHOP_W - 2 * (EDGE + PAD), rowH, item)
		buys[i].Parent.LayoutOrder = i
	end
	return wrap, buys
end

-- Reward popup: a soil tile with the hero icon and outlined amount, one wide green Claim bar that closes it.
local function rewardPopup(parent, titleText, heroIconId, amountText)
	local tileH, claimH = 140, MIN_TAP
	local content, wrap = panel(parent, titleText, 760, 2 * EDGE + HEAD + 2 * PAD + tileH + 18 + claimH, { icon = nil })
	local tile = soilCard(content, 760 - 2 * (EDGE + PAD), tileH)
	local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, tile)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 16) }, row)
	icon(row, heroIconId, 96)
	text(row, amountText, 52, { TextColor3 = GREEN, TextWrapped = false, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0) })
	local claim = primaryButton(content, "Claim", 420, claimH)
	claim.AnchorPoint, claim.Position = Vector2.new(0.5, 1), UDim2.fromScale(0.5, 1)
	claim.MouseButton1Click:Connect(function() closePanel(wrap) end)
	return wrap, claim
end

-- A cactus in a clean cartoon style: one rounded silhouette (trunk and two arms) with a single dark outline around the
-- whole shape, a light stripe and a shade stripe. Drawn on a 96-unit grid scaled to px.
local function cactusIcon(parent, px, props)
	local cactus = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(px, px) }, parent)
	for key, value in props or {} do
		cactus[key] = value
	end
	local u = px / 96
	local OUTLINE, FILL, LIGHT, SHADE = rgb(18, 84, 30), rgb(64, 196, 78), rgb(150, 240, 120), rgb(40, 150, 56)
	-- trunk, left arm (up, across), right arm (up, across): x, y, w, h, corner
	local PIECES = {
		{ 34, 6, 28, 86, 14 },
		{ 10, 26, 18, 38, 9 }, { 10, 46, 34, 18, 9 },
		{ 68, 14, 18, 36, 9 }, { 52, 34, 34, 18, 9 },
	}
	local function piece(x, y, w, h, corner, color, grow)
		local f = new("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, Position = UDim2.fromOffset((x - grow) * u, (y - grow) * u), Size = UDim2.fromOffset((w + 2 * grow) * u, (h + 2 * grow) * u) }, cactus)
		round(f, math.floor((corner + grow) * u + 0.5))
		return f
	end
	for _, p in PIECES do
		piece(p[1], p[2], p[3], p[4], p[5], OUTLINE, 4)
	end
	for _, p in PIECES do
		piece(p[1], p[2], p[3], p[4], p[5], FILL, 0)
	end
	piece(52, 14, 6, 70, 3, SHADE, 0)
	piece(40, 12, 6, 52, 3, LIGHT, 0)
	piece(14, 30, 5, 18, 2.5, LIGHT, 0)
	piece(72, 18, 5, 16, 2.5, LIGHT, 0)
	return cactus
end

-- A water droplet: a plain round body in the water's cyan, no point.
local function dropletIcon(parent, px, props)
	local CYAN_WATER = rgb(90, 225, 255)
	local drop = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(px, px) }, parent)
	for key, value in props or {} do
		drop[key] = value
	end
	local body = new("Frame", { BackgroundColor3 = CYAN_WATER, BorderSizePixel = 0, Position = UDim2.fromScale(0.1, 0.1), Size = UDim2.fromScale(0.8, 0.8) }, drop)
	round(body, px)
	local shine = new("Frame", { BackgroundColor3 = WHITE, BorderSizePixel = 0, Position = UDim2.fromScale(0.25, 0.25), Size = UDim2.fromScale(0.16, 0.16) }, drop)
	round(shine, px)
	return drop
end

-- ===== END STYLE =====

-- ===== GAME BODY: coin counter (bottom-left) and the watering-can upgrade panel (opened from the side menu) =====
local player = game:GetService("Players").LocalPlayer
local gui, root, hud = screen("GameHUD", 2)

-- Top green bar: how much of the desert is green, read from the DesertGreen attribute on Workspace (0 to 1).
local GOLD = rgb(255, 208, 0)
local CYAN = rgb(90, 225, 255)
local PURPLE = rgb(150, 80, 220)

-- Top-left: gold coin counter in a soil pill with a plus button.
local coinPill, coinEdge = soilCard(root, 330, 92)
coinPill.Name = "CoinPill"
studs(coinPill, true)
coinPill.Position = UDim2.fromOffset(20, 20)
local coinRow, coinAmount = currency(coinPill, ICONS.Coin, "0")
coinRow.Name = "CoinCounter"
coinAmount.Name = "Amount"
coinRow.Position = UDim2.fromOffset(10, 17)
coinRow.Size = UDim2.fromOffset(236, 58)
local coinPlus = blockButton(coinPill, "+", 76, 76, GREEN, GREEN_RIM, nil, 50)
coinPlus.Name = "CoinPlus"
coinPlus.AnchorPoint = Vector2.new(1, 0.5)
coinPlus.Position = UDim2.new(1, -8, 0.5, 0)
-- A solid colour tile: the sparse studs overlay that blockButton adds is taken off.
local plusStuds = coinPlus:FindFirstChild("Studs")
if plusStuds then
	plusStuds:Destroy()
end

-- Top-centre: sprout, wide green restoration bar with the percentage, and the next milestone under it.
local greenBar = new("Frame", { Name = "DesertGreenBar", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 20), Size = UDim2.fromOffset(700, 130) }, root)
-- The caption spans exactly the bar's track (x 92 to 692), so its centre is the bar's centre.
text(greenBar, "Desert Restoration", 24, { Name = "Caption", TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(92, 0), Size = UDim2.fromOffset(600, 30), ZIndex = 3 })
cactusIcon(greenBar, 96, { Name = "Sprout", Position = UDim2.fromOffset(-6, 18), ZIndex = 4 })
local greenTrack, greenFill = bar(greenBar, 600, 56, 0)
greenTrack.Name = "Track"
greenTrack.Position = UDim2.fromOffset(92, 34)
greenFill.Name = "Fill"
local greenLabel = text(greenTrack, "", 36, { Name = "Percent", TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), ZIndex = 3 })
-- The milestone line is removed from view; its label stays hidden so the HUD's text path still resolves.
local milestoneLabel = text(greenBar, "", 26, { Name = "Milestone", TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(92, 96), Size = UDim2.fromOffset(600, 32), ZIndex = 3 })
milestoneLabel.Visible = false

local MILESTONES = { 0.25, 0.5, 0.75, 1 }
local function refreshGreen()
	local fraction = math.clamp(tonumber(workspace:GetAttribute("DesertGreen")) or 0, 0, 1)
	TweenService:Create(greenFill, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(fraction, 1) }):Play()
	greenLabel.Text = string.format(if fraction < 0.1 then "%.2f%%" else "%.1f%%", fraction * 100)
	milestoneLabel.Text = "All milestones reached!"
	for _, m in MILESTONES do
		if fraction < m - 1e-6 then
			milestoneLabel.Text = `Next milestone: {math.floor(m * 100 + 0.5)}% Green!`
			break
		end
	end
end
workspace:GetAttributeChangedSignal("DesertGreen"):Connect(refreshGreen)
refreshGreen()

-- Top-right: stats and settings gears.
local statsButton = blockButton(root, "", 64, 64, BLUE, BLUE_RIM, ICONS.Stats)
statsButton.Name = "StatsButton"
statsButton.AnchorPoint = Vector2.new(1, 0)
statsButton.Position = UDim2.new(1, -104, 0, 20)
local settingsButton = blockButton(root, "", 64, 64, BLUE, BLUE_RIM, ICONS.Settings)
settingsButton.Name = "SettingsButton"
settingsButton.AnchorPoint = Vector2.new(1, 0)
settingsButton.Position = UDim2.new(1, -20, 0, 20)

-- Left side: Quests card with the sand goal, its bar and the reward line.
local questCard = soilCard(root, 360, 200)
questCard.Name = "QuestCard"
studs(questCard, true)
questCard.Position = UDim2.fromOffset(20, 130)
icon(questCard, ICONS.Scroll, 44, { Position = UDim2.fromOffset(10, 10) })
text(questCard, "Quests", 36, { TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(62, 8), Size = UDim2.fromOffset(280, 46) })
text(questCard, "Water 50 sand tiles", 26, { TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(14, 62), Size = UDim2.fromOffset(330, 32) })
local questTrack, questFill = bar(questCard, 260, 26, 0)
questTrack.Position = UDim2.fromOffset(14, 104)
questFill.Name = "QuestFill"
local questCount = text(questCard, "0 / 50", 26, { Name = "QuestCount", TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(282, 100), Size = UDim2.fromOffset(90, 34) })
icon(questCard, ICONS.Gift, 44, { Position = UDim2.fromOffset(10, 142) })
local claimLabel = text(questCard, "Claim reward!", 30, { Name = "ClaimLabel", TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(62, 146), Size = UDim2.fromOffset(280, 36) })
-- The Quests card is off the HUD (owner's list, 2026-11-27): area rewards are claimed in the Journal instead.
questCard.Visible = false

local function refreshQuest()
	local goal = math.max(1, tonumber(player:GetAttribute("SandGoal")) or 50)
	local done = math.clamp(tonumber(player:GetAttribute("SandWatered")) or 0, 0, goal)
	questFill.Size = UDim2.fromScale(done / goal, 1)
	questCount.Text = `{done} / {goal}`
	claimLabel.TextColor3 = if done >= goal then rgb(120, 255, 120) else GOLD
end
player:GetAttributeChangedSignal("SandWatered"):Connect(refreshQuest)
player:GetAttributeChangedSignal("SandGoal"):Connect(refreshQuest)
refreshQuest()

-- Bottom-left: water bucket with the water held and its capacity bar.
local waterCard = soilCard(root, 280, 108)
waterCard.Name = "WaterCard"
studs(waterCard, true)
waterCard.AnchorPoint = Vector2.new(0, 1)
waterCard.Position = UDim2.new(0, 20, 1, -20)
dropletIcon(waterCard, 66, { Position = UDim2.fromOffset(4, 12) })
text(waterCard, "Water", 30, { TextColor3 = CYAN, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(78, 6), Size = UDim2.fromOffset(190, 38) })
local waterCount = text(waterCard, "0 / 1,000", 30, { Name = "WaterCount", TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(78, 36), Size = UDim2.fromOffset(190, 38) })
local waterTrack, waterFill = bar(waterCard, 180, 20, 0)
waterTrack.Position = UDim2.fromOffset(78, 78)
waterFill.Name = "WaterFill"
waterFill.BackgroundColor3 = BLUE

local function refreshWater()
	-- The player's Water and WaterCapacity follow the water tool in hand (set by the server); no tool, no card.
	local capacity = tonumber(player:GetAttribute("WaterCapacity")) or 0
	waterCard.Visible = capacity > 0
	local cap = math.max(1, capacity)
	local held = math.clamp(tonumber(player:GetAttribute("Water")) or 0, 0, cap)
	TweenService:Create(waterFill, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(held / cap, 1) }):Play()
	waterCount.Text = `{math.floor(held + 0.5)} / {cap}`
end
player:GetAttributeChangedSignal("Water"):Connect(refreshWater)
player:GetAttributeChangedSignal("WaterCapacity"):Connect(refreshWater)
refreshWater()

-- Right side: round-cornered navigation blocks with their keys.
local navItems = {
	{ "Shop", "R", GREEN, GREEN_RIM, ICONS.ShoppingCart },
	{ "Collection", "C", PURPLE, rgb(96, 40, 150), ICONS.Leaf },
	{ "Achievements", "Y", GOLD, rgb(190, 120, 0), ICONS.Trophy },
}
local navButtons = {}
for i, item in navItems do
	local nav = blockButton(root, item[1], 250, 80, item[3], item[4], item[5], 26)
	nav.Name = item[1] .. "Button"
	nav.AnchorPoint = Vector2.new(1, 0)
	nav.Position = UDim2.new(1, -20, 0, 190 + (i - 1) * 90)
	local key = text(nav, item[2], 24, { Name = "Key", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 2), Size = UDim2.fromOffset(32, 30), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 4 })
	key.Size = UDim2.fromOffset(32, 30)
	navButtons[item[1]] = nav
end

-- ===== Feel (roadmap Phase 6): notices that pop in and fade, panels that pop open with a sound, flashes and bursts
-- for purchases, "+N" floating text. Sound effects play through the SoundGroup "Effects" (its volume is the Settings
-- slider, the LocalPlayer attribute SfxVolume).
local fx = { onOpen = {}, wraps = {}, titleOpen = false }
do
	local SoundService = game:GetService("SoundService")
	local sounds = SoundService:WaitForChild("Sfx")
	local Kit = require(sounds:WaitForChild("SfxKit"))
	local group = SoundService:FindFirstChild("Effects") or new("SoundGroup", { Name = "Effects" }, SoundService)
	-- Less bass (owner's list, 2026-11-27): every sound effect goes through an equalizer that cuts the lows and lifts
	-- the highs a little, so splashes, coins and chimes sound brighter and lighter.
	if not group:FindFirstChild("Brighter") then
		new("EqualizerSoundEffect", { Name = "Brighter", LowGain = -10, MidGain = 0, HighGain = 2 }, group)
	end
	for _, sound in sounds:GetChildren() do
		if sound:IsA("Sound") then
			sound.SoundGroup = group
		end
	end
	local function volume()
		group.Volume = math.clamp(tonumber(player:GetAttribute("SfxVolume")) or 1, 0, 1)
	end
	player:GetAttributeChangedSignal("SfxVolume"):Connect(volume)
	volume()

	function fx.sound(name)
		local sound = sounds:FindFirstChild(name)
		if sound then
			Kit.play(sound)
		end
	end

	-- A layer over everything for bursts and floating text, in the same screen coordinates as the HUD.
	local layer = new("ScreenGui", { Name = "FxLayer", DisplayOrder = 30, IgnoreGuiInset = true, ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.None }, playerGui)
	local function centreOf(obj)
		return obj.AbsolutePosition + obj.AbsoluteSize / 2 - layer.AbsolutePosition
	end

	function fx.burst(obj, iconId)
		if player:GetAttribute("ReducedEffects") then
			return
		end
		local at = centreOf(obj)
		for index = 1, 12 do
			local angle = index / 12 * math.pi * 2 + math.random() * 0.4
			local away = at + Vector2.new(math.cos(angle), math.sin(angle)) * (70 + math.random() * 90)
			local piece = new("ImageLabel", {
				BackgroundTransparency = 1, Image = "rbxassetid://" .. (iconId or ICONS.Star), AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(at.X, at.Y), Size = UDim2.fromOffset(40, 40), Rotation = math.random(0, 90),
			}, layer)
			TweenService:Create(piece, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.fromOffset(away.X, away.Y), Size = UDim2.fromOffset(18, 18), Rotation = piece.Rotation + 180, ImageTransparency = 1,
			}):Play()
			task.delay(0.75, piece.Destroy, piece)
		end
	end

	-- "+N" rising from the right side of obj.
	function fx.floatText(obj, str, color)
		local at = obj.AbsolutePosition + Vector2.new(obj.AbsoluteSize.X, obj.AbsoluteSize.Y / 2) - layer.AbsolutePosition
		local label = new("TextLabel", {
			BackgroundTransparency = 1, FontFace = FONT, Text = str, TextSize = 34, TextColor3 = color, AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromOffset(at.X + 8, at.Y), Size = UDim2.fromOffset(200, 40), TextXAlignment = Enum.TextXAlignment.Left,
		}, layer)
		local stroke = new("UIStroke", { Color = BLACK, Thickness = 3 }, label)
		local info = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(label, info, { Position = UDim2.fromOffset(at.X + 8, at.Y - 50), TextTransparency = 1 }):Play()
		TweenService:Create(stroke, info, { Transparency = 1 }):Play()
		task.delay(0.95, label.Destroy, label)
	end

	local function popScale(obj)
		return obj:FindFirstChildOfClass("UIScale") or new("UIScale", {}, obj)
	end

	function fx.pop(obj, from)
		local scale = popScale(obj)
		scale.Scale = from or 1.1
		TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end

	-- A white flash over a card, a pop and a burst of stars: a purchase or an upgrade landed.
	-- (2026-12-06, owner: "shop animation and upgrades have a more satisfying cool animation and sound") a gold shine
	-- sweeps across, the card punches harder and wobbles, a gold rim pulses out, two bursts of stars, and a rising
	-- three-note coin chime plays over the purchase sound.
	local function chime()
		local sfx = Services.SoundService:FindFirstChild("Sfx")
		local coin = sfx and sfx:FindFirstChild("CoinCountUp")
		if not coin then
			return
		end
		for k, pitch in { 1, 1.26, 1.5 } do
			task.delay((k - 1) * 0.09, function()
				local s = coin:Clone()
				s.Volume = coin.Volume * 0.5
				s.PlaybackSpeed = pitch
				s.SoundGroup = Services.SoundService:FindFirstChild("Effects")
				s.Parent = Services.SoundService
				s:Play()
				task.delay(0.5, s.Destroy, s)
			end)
		end
	end
	function fx.celebrate(card)
		local glow = new("Frame", { Name = "Flash", BackgroundColor3 = WHITE, BackgroundTransparency = 0.25, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 8 }, card)
		round(glow, RADIUS)
		TweenService:Create(glow, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
		task.delay(0.65, glow.Destroy, glow)
		-- the shine: a bright slanted band sweeping left to right
		local clip = new("Frame", { Name = "Shine", BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.fromScale(1, 1), ZIndex = 9 }, card)
		local band = new("Frame", { BackgroundColor3 = rgb(255, 230, 120), BackgroundTransparency = 0.3, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(-0.3, 0.5), Size = UDim2.new(0.18, 0, 2, 0), Rotation = 20, ZIndex = 9 }, clip)
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }, band)
		TweenService:Create(band, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromScale(1.3, 0.5) }):Play()
		task.delay(0.6, clip.Destroy, clip)
		-- a gold rim that grows out and fades
		local rim = new("Frame", { Name = "Rim", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 9 }, card)
		round(rim, RADIUS)
		local stroke = new("UIStroke", { Color = GOLD, Thickness = 5, Transparency = 0 }, rim)
		TweenService:Create(rim, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(1, 24, 1, 24) }):Play()
		TweenService:Create(stroke, TweenInfo.new(0.5), { Transparency = 1, Thickness = 1 }):Play()
		task.delay(0.55, rim.Destroy, rim)
		fx.pop(card, 1.12)
		local tilt = card.Rotation
		TweenService:Create(card, TweenInfo.new(0.08), { Rotation = tilt + 2 }):Play()
		task.delay(0.08, function()
			TweenService:Create(card, TweenInfo.new(0.35, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Rotation = tilt }):Play()
		end)
		fx.burst(card, ICONS.Star)
		task.delay(0.15, fx.burst, card, ICONS.Coin or ICONS.Star)
		chime()
	end

	-- A notice above the hotbar that pops in and fades after `seconds`; the same text again replaces it.
	function fx.notify(iconId, str, seconds)
		for _, child in hud.toasts:GetChildren() do
			if child:IsA("Frame") and child:GetAttribute("Text") == str then
				child:Destroy()
			end
		end
		local t = toast(hud.toasts, iconId, str)
		t:SetAttribute("Text", str)
		fx.pop(t, 0.6)
		task.delay(seconds or 3, function()
			if not t.Parent then
				return
			end
			local info = TweenInfo.new(0.4)
			for _, d in t:GetDescendants() do
				if d:IsA("TextLabel") then
					TweenService:Create(d, info, { TextTransparency = 1 }):Play()
				elseif d:IsA("UIStroke") then
					TweenService:Create(d, info, { Transparency = 1 }):Play()
				elseif d:IsA("ImageLabel") then
					TweenService:Create(d, info, { ImageTransparency = 1 }):Play()
				end
			end
			task.wait(0.45)
			t:Destroy()
		end)
		return t
	end

	-- Opens a panel with a pop and the shop sound (fx.onOpen[wrap] refreshes it first).
	function fx.open(wrap)
		local hook = fx.onOpen[wrap]
		if hook then
			hook()
		end
		if wrap.Visible then
			return
		end
		openPanel(wrap)
		fx.sound("ShopOpen")
		fx.pop(wrap:FindFirstChildOfClass("Frame"), 0.85)
	end

	function fx.toggle(wrap)
		if wrap.Visible then
			closePanel(wrap)
		else
			fx.open(wrap)
		end
	end

	-- A block button's colour (its fill, its sparse studs and its rim) after it was built.
	function fx.tint(button, fill, rim)
		button.BackgroundColor3 = fill
		local studsImage = button:FindFirstChild("Studs")
		if studsImage then
			studsImage.ImageColor3 = fill
		end
		local stroke = button:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Color = rim
		end
	end

	-- Panels need the mouse: while one is open (or the title screen), the mouse is free even in first person.
	-- The other HUD layers that would draw over a panel (the hotbar, the area card, the refill arrow, the crosshair)
	-- step aside while a panel or the title screen is up.
	fx.cover = { ItemsHotbar = true, AreaScreen = true, RefillArrow = true, Crosshair = true }
	local covered = {}
	local covering = false
	game:GetService("RunService"):BindToRenderStep("PanelMouse", Enum.RenderPriority.Camera.Value + 1, function()
		local cover = openWrap ~= nil or fx.titleOpen
		if cover ~= covering then
			covering = cover
			if cover then
				for _, g in playerGui:GetChildren() do
					if fx.cover[g.Name] and g:IsA("ScreenGui") and g.Enabled then
						g.Enabled = false
						covered[g] = true
					end
				end
			else
				for g in covered do
					g.Enabled = true
				end
				table.clear(covered)
			end
		end
		if openWrap or fx.titleOpen then
			local input = game:GetService("UserInputService")
			input.MouseBehavior = Enum.MouseBehavior.Default
			input.MouseIconEnabled = true
		end
	end)
end

-- ===== The merchant's book (water tools and upgrades). The Desert Villager behind the market tent's counter sells the
-- water tools and their upgrades: talking to him (VillagerLife fires UIEvents.Open "Merchant") opens an old, worn book.
-- The left page lists his wares (buy one, or equip one you own; tap an owned tool to pick it for the right page); the
-- right page improves the picked tool (Capacity, Power, Speed). It closes when you walk more than REACH studs away.
-- The server decides everything (WaterEvents.Shop) and only sells near him. The HUD's Shop button (R) is the Robux
-- shop; players switch tools on the hotbar.
local function buildMerchantBook()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local UserInputService = game:GetService("UserInputService")
	local WaterConfig = require(ReplicatedStorage.Shared.Water.Config)
	local ToolStats = require(ReplicatedStorage.Shared.Water.ToolStats)
	local shopRemote = ReplicatedStorage:WaitForChild("WaterEvents"):WaitForChild("Shop")
	local toolModels = ReplicatedStorage:WaitForChild("WaterToolModels")
	local TOOL_IDS = ToolStats.ordered()
	local MODE_NAMES = { drop = "Pour", spray = "Spray", fan = "Fan", jet = "Jet", blast = "Blast", splash = "Splash", mist = "Mist", wide = "Wide spray" }
	local BOOK_W, BOOK_H = PANEL_MAX_W, PANEL_MAX_H -- 1100 x 560: the largest a phone fits
	local MARGIN = 22 -- cover showing around the pages
	local PAGE_W, PAGE_H = (BOOK_W - 2 * MARGIN) / 2, BOOK_H - 2 * MARGIN
	local INSET = 30 -- writing area inside a page
	local REACH = 16 -- studs from the villager before the book closes (the server sells within 18)
	local INK, INK_SOFT, INK_FADED, INK_WATER = rgb(58, 36, 18), rgb(96, 66, 40), rgb(146, 112, 76), rgb(52, 98, 128)
	local PAGE, PAGE_DARK, PAGE_EDGE, PAGE_SPINE = rgb(234, 215, 170), rgb(214, 189, 138), rgb(178, 142, 90), rgb(156, 122, 78)
	local LEATHER, LEATHER_DARK, LEATHER_WORN = rgb(94, 54, 28), rgb(50, 27, 12), rgb(132, 86, 50)
	local BRASS, BRASS_DARK = rgb(186, 142, 62), rgb(110, 80, 30)
	local SEAL, SEAL_RIM, SEAL_TEXT = rgb(150, 44, 34), rgb(92, 22, 16), rgb(252, 234, 204)
	local MOSS, MOSS_RIM = rgb(74, 96, 52), rgb(42, 58, 28)
	local TITLE_FONT = Font.fromEnum(Enum.Font.Fondamento)
	local BODY = Font.fromEnum(Enum.Font.Merriweather)
	local ITALIC = Font.new(BODY.Family, Enum.FontWeight.Regular, Enum.FontStyle.Italic)
	local CSK, NSK = ColorSequenceKeypoint.new, NumberSequenceKeypoint.new

	local function ink(parent, str, size, props)
		size = atLeast(size, MIN_TEXT_PX, parent)
		local label = new("TextLabel", {
			BackgroundTransparency = 1, FontFace = BODY, Text = str, TextSize = size, TextColor3 = INK, TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, size + 6), ZIndex = 6,
		}, parent)
		for key, value in props or {} do
			label[key] = value
		end
		return label
	end

	local function blot(parent, color, transparency, x, y, w, h, rotation, z)
		local f = new("Frame", { BackgroundColor3 = color, BackgroundTransparency = transparency, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), Rotation = rotation or 0, ZIndex = z or 2 }, parent)
		return f
	end

	local function circle(parent, color, transparency, x, y, d, z)
		local f = blot(parent, color, transparency, x, y, d, d, 0, z)
		round(f, d)
		return f
	end

	-- a coffee ring: a faint fill and a darker rim
	local function stain(parent, x, y, d)
		local ring = circle(parent, rgb(150, 104, 56), 0.86, x, y, d, 3)
		new("UIStroke", { Color = rgb(122, 80, 40), Transparency = 0.4, Thickness = 3 }, ring)
		circle(parent, rgb(150, 104, 56), 0.93, x + d * 0.08, y - d * 0.05, d * 0.7, 3)
	end

	-- an ink ornament: a line, a diamond, a line
	local function ornament(parent, y)
		local w = PAGE_W - 2 * INSET
		blot(parent, INK_FADED, 0.2, PAGE_W / 2 - w / 4 - 10, y, w / 2 - 40, 2, 0, 4)
		blot(parent, INK_FADED, 0.2, PAGE_W / 2 + w / 4 + 10, y, w / 2 - 40, 2, 0, 4)
		blot(parent, INK_SOFT, 0, PAGE_W / 2, y, 12, 12, 45, 4)
	end

	-- Stamp button: a wax-seal red (or moss green) block with a pale Fondamento label, optional coin icon.
	local function stamp(parent, w, h, fill, rim)
		fill, rim = fill or SEAL, rim or SEAL_RIM
		local b = tapTarget(parent, w, h)
		b.BackgroundColor3 = fill
		b.ZIndex = 7
		round(b, 10)
		new("UIStroke", { Color = rim, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(255, 255, 255), rgb(200, 190, 185)) }, b)
		pressable(b)
		local row = new("Frame", { Name = "Row", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 8 }, b)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, row)
		local coin = icon(row, ICONS.Coin, 30, { Name = "Coin", LayoutOrder = 1, ZIndex = 8 })
		local label = new("TextLabel", { Name = "Label", BackgroundTransparency = 1, FontFace = TITLE_FONT, Text = "", TextSize = atLeast(28, MIN_TEXT_PX, b), TextColor3 = SEAL_TEXT, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 34), LayoutOrder = 2, ZIndex = 8 }, row)
		return b, label, coin
	end

	local function setStamp(b, label, coin, str, showCoin, fill, rim, faded)
		label.Text = str
		coin.Visible = showCoin
		b.BackgroundColor3 = fill
		b:FindFirstChildOfClass("UIStroke").Color = rim
		b.BackgroundTransparency = if faded then 0.45 else 0
		label.TextTransparency = if faded then 0.3 else 0
	end

	-- A sketch of a tool, taped into the page: a pale square, a sepia 3D view of the tool, two strips of tape.
	local function sketch(parent, px, x, y, rotation)
		local frame = new("Frame", { Name = "Sketch", BackgroundColor3 = rgb(240, 226, 190), BorderSizePixel = 0, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(px, px), Rotation = rotation, ZIndex = 6 }, parent)
		new("UIStroke", { Color = INK_FADED, Thickness = 2 }, frame)
		local view = new("ViewportFrame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Ambient = rgb(190, 160, 120), LightColor = rgb(255, 226, 180), ImageColor3 = rgb(255, 232, 196), ZIndex = 6 }, frame)
		for _, corner in { { 0, -18 }, { 1, 18 } } do
			blot(frame, rgb(236, 228, 200), 0.25, corner[1] * px, 0, px * 0.45, 16, corner[2], 7)
		end
		local function show(id)
			view:ClearAllChildren()
			local def = id and WaterConfig.Tools[id]
			local assets = ReplicatedStorage:FindFirstChild("Assets")
			local template = def and (toolModels:FindFirstChild(id) or (def.item and assets and assets:FindFirstChild("Models") and assets.Models:FindFirstChild(def.item)))
			if not template then
				return
			end
			local model = template:Clone()
			model.Parent = view
			local box, size = model:GetBoundingBox()
			local away = size.Magnitude / 2 * 1.1 / math.tan(math.rad(15))
			view.CurrentCamera = new("Camera", { FieldOfView = 30, CFrame = CFrame.lookAt(box.Position + Vector3.new(1, 0.6, -1).Unit * away, box.Position) }, view)
		end
		return frame, show
	end

	local function heldId()
		local tool = player.Character and player.Character:FindFirstChildOfClass("Tool")
		return tool and tool:GetAttribute("WaterTool")
	end

	local function needCoins(cost)
		local missing = cost - (player:GetAttribute("Coins") or 0)
		if missing > 0 then
			fx.notify(ICONS.Warning, `Need {missing} more coins`, 2.5)
			return true
		end
		return false
	end

	local function grouped(n)
		local s = tostring(math.floor(n))
		local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
		return (out:gsub("^,", ""))
	end

	-- ---------- the book ----------
	local wrap = new("Frame", { Name = "MerchantBook", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(BOOK_W, BOOK_H), Visible = false }, gui)
	local fitted = { wrap = wrap, scale = new("UIScale", {}, wrap), h = BOOK_H }
	table.insert(panels, fitted)
	fitPanel(fitted)
	local cover = new("Frame", { Name = "Cover", BackgroundColor3 = LEATHER, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, wrap)
	round(cover, 18)
	new("UIStroke", { Color = LEATHER_DARK, Thickness = 5 }, cover)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(255, 255, 255), rgb(176, 158, 146)) }, cover)
	-- scuffed, worn leather
	for _, s in { { 40, 10, 90, 8, -6 }, { 300, 548, 140, 7, 3 }, { 1080, 200, 8, 70, 0 }, { 14, 380, 8, 110, 0 }, { 760, 9, 60, 6, 4 }, { 880, 551, 70, 6, -3 } } do
		blot(cover, LEATHER_WORN, 0.45, s[1], s[2], s[3], s[4], s[5], 2)
	end
	-- brass corner brackets, tarnished; the bottom-right one has fallen off, leaving its rivet holes
	for _, c in { { 0, 0 }, { 1, 0 }, { 0, 1 } } do
		local cx, cy = c[1] * BOOK_W, c[2] * BOOK_H
		local sx, sy = if c[1] == 0 then 1 else -1, if c[2] == 0 then 1 else -1
		blot(cover, BRASS, 0, cx + sx * 26, cy + sy * 7, 52, 14, 0, 9)
		blot(cover, BRASS, 0, cx + sx * 7, cy + sy * 26, 14, 52, 0, 9)
		local rivet = circle(cover, BRASS_DARK, 0, cx + sx * 15, cy + sy * 15, 10, 10)
		new("UIGradient", { Rotation = 45, Color = ColorSequence.new(rgb(255, 240, 200), rgb(140, 110, 70)) }, rivet)
	end
	circle(cover, LEATHER_DARK, 0.1, BOOK_W - 15, BOOK_H - 15, 7, 9)
	circle(cover, LEATHER_DARK, 0.1, BOOK_W - 38, BOOK_H - 9, 6, 9)
	blot(cover, LEATHER_WORN, 0.2, BOOK_W - 22, BOOK_H - 22, 40, 40, 0, 2)

	local function page(side)
		local x = if side < 0 then MARGIN else MARGIN + PAGE_W
		-- the edges of the pages beneath, a little ragged
		for i = 3, 1, -1 do
			local under = new("Frame", { BackgroundColor3 = if i % 2 == 0 then PAGE_DARK else PAGE_EDGE, BorderSizePixel = 0, Position = UDim2.fromOffset(x + (if side < 0 then -i * 2 else 0), MARGIN + i * 2), Size = UDim2.fromOffset(PAGE_W + i * 2, PAGE_H), ZIndex = 3 }, cover)
			round(under, 6)
		end
		local pg = new("Frame", { Name = if side < 0 then "LeftPage" else "RightPage", BackgroundColor3 = PAGE, BorderSizePixel = 0, Position = UDim2.fromOffset(x, MARGIN), Size = UDim2.fromOffset(PAGE_W, PAGE_H), ZIndex = 4 }, cover)
		round(pg, 6)
		-- yellowed at the outer edge, in shadow at the spine
		local keys = if side < 0
			then { CSK(0, PAGE_EDGE), CSK(0.08, PAGE_DARK), CSK(0.2, PAGE), CSK(0.85, PAGE), CSK(1, PAGE_SPINE) }
			else { CSK(0, PAGE_SPINE), CSK(0.15, PAGE), CSK(0.8, PAGE), CSK(0.92, PAGE_DARK), CSK(1, PAGE_EDGE) }
		new("UIGradient", { Color = ColorSequence.new(keys) }, pg)
		-- its wear and damage, clipped to the page (a CanvasGroup clips rotated pieces too)
		local wear = new("CanvasGroup", { Name = "Wear", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 3 }, pg)
		round(wear, 6)
		-- foxing: small brown age spots
		for i = 1, 14 do
			local fx_, fy = (i * 137 + side * 61) % (PAGE_W - 20) + 10, (i * 89 + 40) % (PAGE_H - 20) + 10
			circle(wear, rgb(168, 118, 68), 0.72, fx_, fy, 4 + (i * 7) % 7, 2)
		end
		return pg, wear
	end
	local left, leftWear = page(-1)
	local right, rightWear = page(1)

	-- the spine: a shadow down the middle and the binding's stitches
	local spine = new("Frame", { Name = "Spine", BackgroundColor3 = rgb(60, 36, 18), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(BOOK_W / 2, MARGIN), Size = UDim2.fromOffset(44, PAGE_H), ZIndex = 5 }, cover)
	new("UIGradient", { Transparency = NumberSequence.new({ NSK(0, 1), NSK(0.45, 0.55), NSK(0.5, 0.4), NSK(0.55, 0.55), NSK(1, 1) }) }, spine)
	for y = 40, PAGE_H - 40, 78 do
		blot(cover, rgb(126, 96, 62), 0.2, BOOK_W / 2, MARGIN + y, 3, 16, 0, 6)
	end

	-- damage: a burnt, torn corner (bottom right), a dog-eared corner (top left), a tear in the bottom edge, stains and
	-- water marks, and a few cracks in the old paper
	blot(rightWear, rgb(84, 50, 24), 0.2, PAGE_W, PAGE_H, 120, 120, 45, 3)
	blot(rightWear, rgb(120, 76, 36), 0.45, PAGE_W, PAGE_H, 150, 150, 45, 3)
	blot(rightWear, rgb(150, 104, 56), 0.7, PAGE_W, PAGE_H, 190, 190, 45, 3)
	local burnt = blot(rightWear, LEATHER, 0, PAGE_W, PAGE_H, 92, 92, 45, 3)
	burnt.BackgroundColor3 = cover.BackgroundColor3
	for _, j in { { PAGE_W - 72, PAGE_H - 4, 18, 30 }, { PAGE_W - 50, PAGE_H - 24, 14, 60 }, { PAGE_W - 8, PAGE_H - 70, 16, 20 }, { PAGE_W - 28, PAGE_H - 50, 12, 70 } } do
		blot(rightWear, LEATHER, 0, j[1], j[2], j[3], j[3], j[4], 3)
	end
	blot(leftWear, LEATHER, 0, 0, 0, 58, 58, 45, 3)
	local fold = blot(leftWear, PAGE_DARK, 0, 20, 20, 30, 30, 45, 3)
	new("UIStroke", { Color = PAGE_EDGE, Thickness = 2, Transparency = 0.3 }, fold)
	blot(leftWear, LEATHER, 0, 190, PAGE_H, 24, 24, 45, 3)
	blot(leftWear, LEATHER, 0, 214, PAGE_H + 2, 16, 16, 30, 3)
	blot(leftWear, INK_FADED, 0.55, 205, PAGE_H - 22, 2, 34, 18, 3)
	stain(leftWear, PAGE_W - 120, PAGE_H - 110, 120)
	stain(rightWear, 110, PAGE_H - 70, 86)
	circle(rightWear, rgb(190, 160, 110), 0.72, 40, PAGE_H - 30, 150, 2)
	circle(leftWear, rgb(196, 168, 120), 0.8, 60, 220, 70, 2)
	-- tears in the left page's outer edge
	for _, t in { { 0, 150, 18, 40 }, { 0, 168, 12, 20 }, { 0, 330, 14, 50 } } do
		blot(leftWear, LEATHER, 0, t[1], t[2], t[3], t[3], t[4], 3).BackgroundColor3 = rgb(80, 46, 22)
	end
	for _, c in { { PAGE_W - 110, PAGE_H - 100, 60, 30 }, { PAGE_W - 140, PAGE_H - 70, 36, -12 }, { 40, 158, 50, 8 } } do
		blot(if c[1] < 100 then leftWear else rightWear, INK_FADED, 0.5, c[1], c[2], c[3], 2, c[4], 3)
	end

	-- the ribbon bookmark closes the book
	local ribbon = tapTarget(cover, MIN_TAP, 96)
	ribbon.Name = "Close"
	ribbon.BackgroundColor3 = SEAL
	ribbon.AnchorPoint = Vector2.new(0.5, 0)
	ribbon.Position = UDim2.fromOffset(BOOK_W - 64, -18)
	ribbon.ZIndex = 12
	new("UIGradient", { Color = ColorSequence.new({ CSK(0, rgb(200, 190, 190)), CSK(0.5, rgb(255, 255, 255)), CSK(1, rgb(190, 180, 180)) }) }, ribbon)
	pressable(ribbon)
	new("TextLabel", { BackgroundTransparency = 1, FontFace = TITLE_FONT, Text = "X", TextSize = 40, TextColor3 = SEAL_TEXT, Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 0, 44), ZIndex = 13 }, ribbon)
	-- the ribbon's notched end
	local notch = blot(ribbon, LEATHER, 0, MIN_TAP / 2, 96, 34, 34, 45, 13)
	notch.BackgroundColor3 = rgb(120, 76, 36)
	ribbon.MouseButton1Click:Connect(function()
		closePanel(wrap)
	end)

	-- ---------- left page: the wares ----------
	ink(left, "The Merchant's Wares", 40, { FontFace = TITLE_FONT, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(INSET, 14), Size = UDim2.fromOffset(PAGE_W - 2 * INSET, 48) })
	ornament(left, 70)
	local list = new("ScrollingFrame", {
		Name = "Wares", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(INSET - 8, 84), Size = UDim2.fromOffset(PAGE_W - 2 * INSET + 16, PAGE_H - 100),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 8, ScrollBarImageColor3 = INK_FADED, ZIndex = 6,
	}, left)
	new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingTop = UDim.new(0, 6) }, list)
	local ENTRY_W, ENTRY_H, STAMP_W = PAGE_W - 2 * INSET - 6, 124, 150
	local entries = {}
	local picked = "WaterBottle"
	local refresh -- set below

	for index, id in TOOL_IDS do
		local def = WaterConfig.Tools[id]
		local entry = new("TextButton", { Name = id, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, BackgroundColor3 = INK_WATER, Size = UDim2.fromOffset(ENTRY_W, ENTRY_H), LayoutOrder = index, ZIndex = 6 }, list)
		round(entry, 8)
		local _, show = sketch(entry, 92, 6, 14, if index % 2 == 0 then 2 else -2)
		show(id)
		local textX, textW = 114, ENTRY_W - 114 - STAMP_W - 10
		ink(entry, def.display, 30, { FontFace = TITLE_FONT, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(textX, 6), Size = UDim2.fromOffset(textW, 36) })
		ink(entry, def.blurb, 24, { FontFace = ITALIC, TextColor3 = INK_SOFT, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(textX, 42), Size = UDim2.fromOffset(textW, 52) })
		local stats = ink(entry, "", 24, { Name = "Stats", TextColor3 = INK_WATER, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(textX, 94), Size = UDim2.fromOffset(textW + STAMP_W, 28) })
		local button, label, coin = stamp(entry, STAMP_W, MIN_TAP)
		button.AnchorPoint, button.Position = Vector2.new(1, 0), UDim2.new(1, -4, 0, 12)
		blot(entry, INK_FADED, 0.6, ENTRY_W / 2, ENTRY_H - 1, ENTRY_W - 40, 2, 0, 6)
		button.MouseButton1Click:Connect(function()
			if ToolStats.owns(player, id) then
				shopRemote:FireServer("equip", id)
			elseif not needCoins(def.price or 0) then
				shopRemote:FireServer("buy", id)
			end
		end)
		entry.MouseButton1Click:Connect(function()
			if ToolStats.owns(player, id) then
				picked = id
				refresh()
			end
		end)
		entries[id] = { entry = entry, button = button, label = label, coin = coin, stats = stats }
	end

	-- ---------- right page: improvements ----------
	ink(right, "Improvements", 40, { FontFace = TITLE_FONT, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(INSET, 14), Size = UDim2.fromOffset(PAGE_W - 2 * INSET, 48) })
	ornament(right, 70)
	local function arrow(str, x)
		local b = tapTarget(right, MIN_TAP, MIN_TAP)
		b.BackgroundTransparency = 1
		b.Position = UDim2.fromOffset(x, 86)
		b.ZIndex = 7
		pressable(b)
		new("TextLabel", { BackgroundTransparency = 1, FontFace = TITLE_FONT, Text = str, TextSize = 52, TextColor3 = INK_SOFT, Size = UDim2.fromScale(1, 1), ZIndex = 7 }, b)
		return b
	end
	local previous = arrow("<", INSET - 10)
	previous.Name = "Previous"
	local following = arrow(">", PAGE_W - INSET - MIN_TAP + 10)
	following.Name = "Next"
	local _, showPicked = sketch(right, 74, INSET + MIN_TAP, 88, -3)
	local pickedName = ink(right, "", 32, { Name = "ToolName", FontFace = TITLE_FONT, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(INSET + MIN_TAP + 90, 92), Size = UDim2.fromOffset(PAGE_W - 2 * INSET - 2 * MIN_TAP - 96, 38) })
	ink(right, "A tool you own", 24, { FontFace = ITALIC, TextColor3 = INK_FADED, Position = UDim2.fromOffset(INSET + MIN_TAP + 90, 130), Size = UDim2.fromOffset(PAGE_W - 2 * INSET - 2 * MIN_TAP - 96, 28) })
	local ROW_W2 = PAGE_W - 2 * INSET
	local statRows = {}
	for index, stat in WaterConfig.Upgrades.Order do
		local info = WaterConfig.Upgrades.Stats[stat]
		local y = 174 + (index - 1) * 96
		local row = new("Frame", { Name = stat, BackgroundTransparency = 1, Position = UDim2.fromOffset(INSET, y), Size = UDim2.fromOffset(ROW_W2, 90), ZIndex = 6 }, right)
		ink(row, info.label, 30, { FontFace = TITLE_FONT, TextWrapped = false, Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(170, 36) })
		local pips = {}
		for i = 1, WaterConfig.Upgrades.MaxLevel do
			local pip = blot(row, PAGE, 0, 180 + (i - 1) * 26, 19, 18, 18, 45, 6)
			new("UIStroke", { Color = INK_SOFT, Thickness = 2 }, pip)
			pips[i] = pip
		end
		local detail = ink(row, "", 24, { Name = "Detail", FontFace = ITALIC, TextColor3 = INK_SOFT, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(0, 46), Size = UDim2.fromOffset(ROW_W2 - STAMP_W - 10, 30) })
		local button, label, coin = stamp(row, STAMP_W, MIN_TAP)
		button.AnchorPoint, button.Position = Vector2.new(1, 0.5), UDim2.new(1, 0, 0.5, 0)
		button.MouseButton1Click:Connect(function()
			local cost = ToolStats.upgradeCost(player, picked, stat)
			if cost and not needCoins(cost) then
				shopRemote:FireServer("upgrade", picked, stat)
			end
		end)
		if index < #WaterConfig.Upgrades.Order then
			blot(row, INK_FADED, 0.6, ROW_W2 / 2, 93, ROW_W2 - 60, 2, 0, 6)
		end
		statRows[stat] = { pips = pips, detail = detail, button = button, label = label, coin = coin, row = row }
	end
	local purse = new("Frame", { Name = "Purse", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, INSET, 1, -14), Size = UDim2.fromOffset(330, 40), ZIndex = 6 }, right)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Left, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, purse)
	ink(purse, "Your purse:", 26, { FontFace = ITALIC, TextColor3 = INK_SOFT, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 36), LayoutOrder = 1, TextWrapped = false })
	icon(purse, ICONS.Coin, 32, { LayoutOrder = 2, ZIndex = 6 })
	local purseAmount = ink(purse, "0", 28, { FontFace = TITLE_FONT, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 36), LayoutOrder = 3, TextWrapped = false })

	-- ---------- keeping it current ----------
	local function ownedList()
		local owned = {}
		for _, id in TOOL_IDS do
			if ToolStats.owns(player, id) then
				table.insert(owned, id)
			end
		end
		return owned
	end

	local function shown(stat, value)
		if stat == "Capacity" then
			return `{value} water`
		elseif stat == "Power" then
			return string.format("%.1f stud patch", value)
		end
		return string.format("every %.2f s", value)
	end

	refresh = function()
		local coins = player:GetAttribute("Coins") or 0
		purseAmount.Text = grouped(coins)
		local held = heldId()
		if not ToolStats.owns(player, picked) then
			picked = "WaterBottle"
		end
		for id, e in entries do
			local def = WaterConfig.Tools[id]
			local owns = ToolStats.owns(player, id)
			if owns then
				local inHand = held == id
				setStamp(e.button, e.label, e.coin, if inHand then "In hand" else "Equip", false, MOSS, MOSS_RIM, inHand)
			else
				setStamp(e.button, e.label, e.coin, grouped(def.price or 0), true, SEAL, SEAL_RIM, coins < (def.price or 0))
			end
			e.entry.BackgroundTransparency = if id == picked then 0.88 else 1
			e.stats.Text = `{MODE_NAMES[def.mode] or def.mode}  |  {ToolStats.capacity(player, id)} water  |  {string.format("%.1f", def.restore * ToolStats.power(player, id))} stud patch`
		end
		showPicked(picked)
		pickedName.Text = WaterConfig.Tools[picked].display
		for stat, row in statRows do
			local level = ToolStats.level(player, picked, stat)
			local cost = ToolStats.upgradeCost(player, picked, stat)
			for i, pip in row.pips do
				pip.BackgroundColor3 = if i <= level then INK_WATER else PAGE
			end
			local now = shown(stat, ToolStats.valueAt(player, picked, stat, level))
			if cost then
				row.detail.Text = `{now}  ->  {shown(stat, ToolStats.valueAt(player, picked, stat, level + 1))}`
				setStamp(row.button, row.label, row.coin, grouped(cost), true, SEAL, SEAL_RIM, coins < cost)
			else
				row.detail.Text = `{now}  (mastered)`
				setStamp(row.button, row.label, row.coin, "Mastered", false, MOSS, MOSS_RIM, true)
			end
		end
	end

	local function pick(step)
		local owned = ownedList()
		local at = table.find(owned, picked) or 1
		picked = owned[((at - 1 + step) % #owned) + 1]
		refresh()
	end
	previous.MouseButton1Click:Connect(function()
		pick(-1)
	end)
	following.MouseButton1Click:Connect(function()
		pick(1)
	end)

	local function villagerRoot()
		local map = workspace:FindFirstChild("Map")
		local market = map and map:FindFirstChild("Market")
		local villager = market and market:FindFirstChild("DesertVillager")
		return villager and villager:FindFirstChild("HumanoidRootPart")
	end
	local function near()
		local root = villagerRoot()
		local body = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		return root ~= nil and body ~= nil and (root.Position - body.Position).Magnitude <= REACH
	end

	-- Opens the book (the villager's Talk prompt): the held tool is picked for the right page.
	local function open()
		local held = heldId()
		if held and ToolStats.owns(player, held) then
			picked = held
		end
		refresh()
		fx.open(wrap)
		task.spawn(function()
			while wrap.Visible do
				if not near() then
					closePanel(wrap)
				end
				task.wait(0.4)
			end
		end)
	end

	player.AttributeChanged:Connect(function(name)
		if name == "Coins" or name:sub(1, 5) == "Owns_" or name:sub(1, 3) == "Up_" then
			if wrap.Visible then
				refresh()
			end
		end
		-- a purchase or an upgrade landed: its entry flashes and bursts
		if not wrap.Visible or not player:GetAttribute(name) then
			return
		end
		if name:sub(1, 5) == "Owns_" then
			local id = name:sub(6)
			if entries[id] then
				picked = id
				refresh()
				fx.celebrate(entries[id].entry)
			end
		elseif name:sub(1, 3) == "Up_" then
			local id, stat = name:match("^Up_(.-)_(%a+)$")
			if id == picked and statRows[stat] then
				fx.celebrate(statRows[stat].row)
			end
		end
	end)
	player:GetAttributeChangedSignal("AreaBonus"):Connect(function()
		if wrap.Visible then
			refresh()
		end
	end)
	local function onCharacter(character)
		local function changed()
			if wrap.Visible then
				refresh()
			end
		end
		character.ChildAdded:Connect(changed)
		character.ChildRemoved:Connect(changed)
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		onCharacter(player.Character)
	end

	-- The HUD's Shop button and R open the Robux shop now; T used to open Upgrades, so it points the way.
	local HINT = "Tools and upgrades: talk to the Desert Villager at the market tent."
	navButtons.Shop.MouseButton1Click:Connect(function()
		fx.toggle(fx.wraps.Robux)
	end)
	-- (2026-12-06) Achievements (Y) opens Shared.UI.ProgressPanel now; only Collection is still to come
	for _, name in { "Collection" } do
		navButtons[name].MouseButton1Click:Connect(function()
			fx.notify(ICONS.Info, `{name} coming soon`, 2.5)
		end)
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or fx.titleOpen or input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end
		if input.KeyCode == Enum.KeyCode.R then
			fx.toggle(fx.wraps.Robux)
		elseif input.KeyCode == Enum.KeyCode.T then
			fx.notify(ICONS.LocationPin, HINT, 4)
		end
	end)
	return { open = open, book = wrap, hint = HINT }
end
fx.merchant = buildMerchantBook()

-- (2026-12-06) Achievements, Titles & Daily Goals: the screen lives in Shared.UI.ProgressPanel and is built from this
-- script's own pieces. It must never stop the HUD from loading, so a failure only warns.
do
	local ok, err = pcall(function()
		local ProgressPanel = require(game:GetService("ReplicatedStorage").Shared.UI.ProgressPanel)
		ProgressPanel.build({
			new = new, text = text, icon = icon, round = round, edge = edge, bar = bar, panel = panel,
			blockButton = blockButton, soilCard = soilCard, iconTile = iconTile,
			gui = gui, fx = fx, ICONS = ICONS, nav = navButtons,
			colors = { GRASS_LIGHT = GRASS_LIGHT, GREEN = GREEN, GREEN_RIM = GREEN_RIM, BLUE = BLUE, BLUE_RIM = BLUE_RIM, SLOT = SLOT, SOIL_RIM = SOIL_RIM, MIST = MIST },
		})
	end)
	if not ok then
		warn("[GameUI] Achievements screen failed to build: " .. tostring(err))
	end
end

-- ===== Player experience (roadmap Phase 6) =====
local Services = {
	ReplicatedStorage = game:GetService("ReplicatedStorage"),
	UserInputService = game:GetService("UserInputService"),
	RunService = game:GetService("RunService"),
	CollectionService = game:GetService("CollectionService"),
	SoundService = game:GetService("SoundService"),
}
local WaterConfig = require(Services.ReplicatedStorage.Shared.Water.Config)

local function commas(n)
	local digits = tostring(math.floor(n + 0.5))
	return (digits:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

-- Coins roll up with a pop, a "+N" and a sound; the water card names the tool in hand and warns when it runs low;
-- the server's notices become HUD notices with sounds; a finished area shows a reward popup.
local function buildFeel()
	-- The coin counter and the Quests card sit just under Roblox's top bar, which is measured in real px.
	local GuiService = game:GetService("GuiService")
	local function placeTopLeft()
		local y = math.max(20, GuiService.TopbarInset.Height / live.scale.Scale + 10)
		coinPill.Position = UDim2.fromOffset(20, y)
		questCard.Position = UDim2.fromOffset(20, y + 92 + 12)
	end
	live.scale:GetPropertyChangedSignal("Scale"):Connect(placeTopLeft)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(placeTopLeft)
	placeTopLeft()

	local shownCoins = tonumber(player:GetAttribute("Coins")) or 0
	local counter = new("NumberValue", { Value = shownCoins })
	coinAmount.Text = commas(shownCoins)
	counter.Changed:Connect(function(value)
		coinAmount.Text = commas(value)
	end)
	-- (2026-12-06, owner: "incremental coin gain more satisfying") The counter rolls up over a time that grows with the
	-- gain (0.5 to 1.4 s), ticking as it goes: each tick a short coin sound a little higher than the last and a small
	-- punch of the counter; the numerals flash gold while it rolls and a bigger gain punches harder.
	local rollTween, rollRun = nil, 0
	local coinBase = coinAmount.TextColor3
	local coinSound = Services.SoundService:FindFirstChild("Sfx") and Services.SoundService.Sfx:FindFirstChild("CoinCountUp")
	local function tick(pitch)
		if not coinSound then
			return
		end
		local s = coinSound:Clone()
		s.Volume = coinSound.Volume * 0.35
		s.PlaybackSpeed = pitch
		s.SoundGroup = Services.SoundService:FindFirstChild("Effects")
		s.Parent = Services.SoundService
		s:Play()
		task.delay(0.25, function()
			s:Destroy()
		end)
	end
	player:GetAttributeChangedSignal("Coins"):Connect(function()
		local coins = tonumber(player:GetAttribute("Coins")) or 0
		local gained = coins - shownCoins
		shownCoins = coins
		local seconds = if gained > 0 then math.clamp(0.5 + math.log10(1 + gained) * 0.3, 0.5, 1.4) else 0.35
		if rollTween then
			rollTween:Cancel()
		end
		rollTween = TweenService:Create(counter, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Value = coins })
		rollTween:Play()
		if gained > 0 then
			fx.pop(coinPill, math.clamp(1.08 + math.log10(1 + gained) * 0.05, 1.08, 1.25))
			if fx.coinPop then
				fx.coinPop(gained)
			else
				fx.floatText(coinPill, "+" .. commas(gained), GOLD)
			end
			rollRun += 1
			local mine = rollRun
			coinAmount.TextColor3 = GOLD
			local ticks = math.clamp(math.floor(math.log10(1 + gained) * 3) + 2, 2, 9)
			task.spawn(function()
				for k = 1, ticks do
					if rollRun ~= mine then
						return
					end
					tick(1 + k * 0.06)
					fx.pop(coinAmount, 1.06)
					task.wait(seconds / ticks)
				end
				if rollRun == mine then
					TweenService:Create(coinAmount, TweenInfo.new(0.3), { TextColor3 = coinBase }):Play()
				end
			end)
		end
	end)

	local waterTitle
	for _, child in waterCard:GetChildren() do
		if child:IsA("TextLabel") and child.Text == "Water" then
			waterTitle = child
		end
	end
	waterTitle.Name = "ToolName"
	waterTitle.TextWrapped = false
	waterTitle.TextScaled = true
	new("UITextSizeConstraint", { MaxTextSize = 30 }, waterTitle)
	local waterRim = waterCard:FindFirstChildOfClass("UIStroke")
	local warning = nil
	local function refreshCard()
		local tool = player.Character and player.Character:FindFirstChildOfClass("Tool")
		local id = tool and tool:GetAttribute("WaterTool")
		local def = id and WaterConfig.Tools[id]
		local capacity = tonumber(player:GetAttribute("WaterCapacity")) or 0
		local water = tonumber(player:GetAttribute("Water")) or 0
		local low = capacity > 0 and water / capacity <= 0.25
		waterTitle.Text = if capacity > 0 and water < 1 then "Empty! Refill" elseif def then def.display else "Water"
		waterTitle.TextColor3 = if low then rgb(255, 130, 100) else CYAN
		waterFill.BackgroundColor3 = if low then RED else BLUE
		waterRim.Color = if low then RED else SOIL_RIM
		if low and not warning then
			warning = TweenService:Create(waterRim, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Thickness = 8 })
			warning:Play()
		elseif not low and warning then
			warning:Cancel()
			warning = nil
			waterRim.Thickness = GOAL_RIM_PX
		end
	end
	player:GetAttributeChangedSignal("Water"):Connect(refreshCard)
	player:GetAttributeChangedSignal("WaterCapacity"):Connect(refreshCard)
	refreshCard()

	-- Area complete: a reward popup with a sound and a burst.
	local areaContent, areaWrap = panel(gui, "Area Restored!", 760, 2 * EDGE + HEAD + 2 * PAD + 150 + 18 + MIN_TAP, { icon = ICONS.Trophy })
	areaWrap.Name = "AreaCompletePanel"
	local tile = soilCard(areaContent, 760 - 2 * (EDGE + PAD), 150)
	cactusIcon(tile, 110, { Position = UDim2.fromOffset(16, 20) })
	local areaName = text(tile, "", 44, { Name = "AreaName", TextColor3 = GREEN, TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(142, 14), Size = UDim2.new(1, -156, 0, 52) })
	local areaReward = text(tile, "", 28, { Name = "Reward", TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(142, 74), Size = UDim2.new(1, -156, 0, 66) })
	local claim = primaryButton(areaContent, "Open Journal", 420, MIN_TAP)
	claim.AnchorPoint, claim.Position = Vector2.new(0.5, 1), UDim2.fromScale(0.5, 1)
	claim.MouseButton1Click:Connect(function()
		closePanel(areaWrap)
		fx.sound("QuestClaim")
		if fx.wraps.Stats then
			fx.open(fx.wraps.Stats)
		end
	end)
	local function areaComplete(name, reward)
		areaName.Text = `{name} restored!`
		areaReward.Text = if reward then `Reward waiting in your Journal: {reward}` else "The desert is getting greener!"
		if not fx.titleOpen then
			fx.open(areaWrap)
			task.delay(0.25, fx.burst, tile, ICONS.Star)
		end
		fx.sound("RestorationMilestone")
		fx.notify(ICONS.Trophy, `{name} restored!`, 5)
	end

	local SIMPLE = {
		empty = { ICONS.Warning, "Out of water! Refill at a water source." },
		full = { ICONS.Info, "Already full." },
		none = { ICONS.Info, "Hold a water tool to refill it." },
		farWater = { ICONS.LocationPin, "Step closer to the water to refill." },
		maxed = { ICONS.Info, "That upgrade is at its top level." },
		nosave = { ICONS.Warning, "Your save couldn't load yet. Trying again; what you earn now is kept." },
		loaded = { ICONS.Checkmark, "Your save loaded. Your progress is back!" },
	}
	local feedback = Services.ReplicatedStorage:WaitForChild("WaterEvents"):WaitForChild("Feedback")
	feedback.OnClientEvent:Connect(function(kind, value, extra)
		if kind == "area" then
			areaComplete(value, extra)
		elseif kind == "milestone" then
			fx.notify(ICONS.Trophy, `The desert is {value}% restored!`, 5)
			fx.sound("RestorationMilestone")
		elseif kind == "spring" then
			fx.notify(ICONS.LocationPin, `Hidden spring found: {value}!`, 5)
			fx.sound("QuestClaim")
		elseif kind == "bought" then
			fx.notify(ICONS.Checkmark, `Bought the {value}!`, 3)
			fx.sound("UpgradePurchase")
		elseif kind == "upgraded" then
			fx.notify(ICONS.Upgrade, `Upgraded {value}!`, 3)
			fx.sound("UpgradePurchase")
		elseif kind == "far" then
			fx.notify(ICONS.LocationPin, "Come closer to the Desert Villager to trade.", 3)
		elseif kind == "nocoins" then
			fx.notify(ICONS.Warning, `You need {value} more coins.`, 2.5)
		elseif kind == "refilled" then
			fx.notify(ICONS.Checkmark, "Refilled!", 2)
			fx.sound("WaterBottlePickup")
		elseif kind == "revival" then
			fx.notify(ICONS.Leaf, tostring(value), 6)
			fx.sound("RestorationMilestone")
		elseif kind == "claimed" then
			fx.notify(ICONS.Gift, `Reward claimed: {value}!`, 3)
		elseif kind == "weather" then
			-- (2026-12-05) the weather turned: what it does to water and coins (Config.Economy.Weather)
			fx.notify(ICONS.Info, tostring(value), 7)
		elseif SIMPLE[kind] then
			fx.notify(SIMPLE[kind][1], SIMPLE[kind][2], if kind == "nosave" or kind == "loaded" then 10 else 2.5)
		end
	end)
end

-- Settings: sound effects volume, camera (first or third person), reduced effects, area names. Each is a LocalPlayer
-- attribute other scripts read: SfxVolume, ThirdPerson (FirstPerson), ReducedEffects (WaterClient, here),
-- ShowAreaNames (AreaHud).
local function buildSettings()
	local W = 820
	-- (2026-11-30) five rows now (Music added): rows MIN_TAP tall with a smaller gap, so the panel still fits a phone
	local RH, GAP = MIN_TAP, 8
	local content, wrap = panel(gui, "Settings", W, 2 * EDGE + HEAD + 2 * PAD + 5 * RH + 4 * GAP, { icon = ICONS.Settings })
	wrap.Name = "SettingsPanel"
	fx.wraps.Settings = wrap
	new("UIListLayout", { Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder }, content)
	local rowW = W - 2 * (EDGE + PAD)
	local function row(order, name, label, note)
		local card = soilCard(content, rowW, RH)
		card.Name = name
		card.LayoutOrder = order
		text(card, label, 30, { TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(18, 2), Size = UDim2.fromOffset(430, 38) })
		text(card, note, 24, { TextColor3 = MIST, TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(18, 40), Size = UDim2.fromOffset(430, 30) })
		return card
	end
	local function switch(card, attribute, default, onText, offText, sameColour)
		local button = blockButton(card, "", 240, MIN_TAP, GREEN, GREEN_RIM, nil, 30)
		button.Name = "Switch"
		button.AnchorPoint, button.Position = Vector2.new(1, 0.5), UDim2.new(1, -6, 0.5, 0)
		local function value()
			local v = player:GetAttribute(attribute)
			if v == nil then
				return default
			end
			return v == true
		end
		local function show()
			local on = value()
			button.Label.Text = if on then onText else offText
			if sameColour then
				fx.tint(button, BLUE, BLUE_RIM)
			else
				fx.tint(button, if on then GREEN else RED, if on then GREEN_RIM else RED_RIM)
			end
		end
		button.MouseButton1Click:Connect(function()
			player:SetAttribute(attribute, not value())
			fx.sound("ShopOpen")
		end)
		player:GetAttributeChangedSignal(attribute):Connect(show)
		show()
	end

	-- a - 100% + volume row for a LocalPlayer attribute (SfxVolume; MusicVolume, 2026-11-30, read by Features.Music)
	local function volumeRow(order, name, label, note, attribute, default)
		local sound = row(order, name, label, note)
		local minus = blockButton(sound, "-", MIN_TAP, MIN_TAP, BLUE, BLUE_RIM, nil, 50)
		minus.Name = "Lower"
		minus.AnchorPoint, minus.Position = Vector2.new(1, 0.5), UDim2.new(1, -170, 0.5, 0)
		local plus = blockButton(sound, "+", MIN_TAP, MIN_TAP, BLUE, BLUE_RIM, nil, 50)
		plus.Name = "Raise"
		plus.AnchorPoint, plus.Position = Vector2.new(1, 0.5), UDim2.new(1, -6, 0.5, 0)
		local level = text(sound, "", 32, { Name = "Level", TextWrapped = false, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -84, 0.5, 0), Size = UDim2.fromOffset(84, 40) })
		local function volume()
			return math.clamp(tonumber(player:GetAttribute(attribute)) or default, 0, 1)
		end
		local function showVolume()
			level.Text = `{math.floor(volume() * 100 + 0.5)}%`
		end
		-- (2026-12-06, owner: "increments of 5") steps of 5%
		minus.MouseButton1Click:Connect(function()
			player:SetAttribute(attribute, math.max(0, math.floor(volume() * 20 + 0.5) - 1) / 20)
			fx.sound("ShopOpen")
		end)
		plus.MouseButton1Click:Connect(function()
			player:SetAttribute(attribute, math.min(20, math.floor(volume() * 20 + 0.5) + 1) / 20)
			fx.sound("ShopOpen")
		end)
		player:GetAttributeChangedSignal(attribute):Connect(showVolume)
		showVolume()
	end
	volumeRow(1, "Sound", "Sound effects", "Volume of the game's sounds", "SfxVolume", 1)
	volumeRow(2, "Music", "Music", "Background music (turns tense in a sandstorm)", "MusicVolume", 0.6)

	switch(row(3, "Camera", "Camera", "First person, or third person behind you (C)"), "ThirdPerson", false, "Third person", "First person", true)
	switch(row(4, "Effects", "Reduced effects", "Fewer droplets, sparkles and bursts"), "ReducedEffects", false, "On", "Off")
	switch(row(5, "AreaNames", "Area names", "Show an area's name when you walk in"), "ShowAreaNames", true, "Shown", "Hidden")
end

-- Which way a spot lies from where the camera faces, and how far ("ahead right, 320 studs").
local WAYS = { "ahead", "ahead right", "right", "behind right", "behind", "behind left", "left", "ahead left" }
local function whereIs(x, z, radius)
	local rootPart = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local camera = workspace.CurrentCamera
	if not rootPart or not camera then
		return ""
	end
	local dx, dz = x - rootPart.Position.X, z - rootPart.Position.Z
	local distance = math.sqrt(dx * dx + dz * dz) - (radius or 0)
	if distance <= 0 then
		return "you are here"
	end
	local look = Vector3.new(camera.CFrame.LookVector.X, 0, camera.CFrame.LookVector.Z)
	look = if look.Magnitude > 0.01 then look.Unit else Vector3.new(0, 0, -1)
	local right = Vector3.new(-look.Z, 0, look.X)
	local angle = math.deg(math.atan2(dx * right.X + dz * right.Z, dx * look.X + dz * look.Z))
	local way = WAYS[math.floor(((angle % 360) + 22.5) / 45) % 8 + 1]
	return `{way}, {math.floor(distance / 10 + 0.5) * 10} studs`
end

-- (2026-12-05) Areas have stages (Config.Areas.stagesOf: the area's own goal, then 50% and 100%). The stage shown is
-- the first one this player is not finished with: not claimed, and not done on this server without a reward for them.
-- Returns percent, complete (that stage done here, or claimed), stage.
local function areaState(area)
	local percent = tonumber(workspace:GetAttribute("Area_" .. area.id)) or 0
	if not area.goal then
		return percent, workspace:GetAttribute("AreaDone_" .. area.id) == true, nil
	end
	local stages = WaterConfig.Areas.stagesOf(area)
	local current = stages[#stages]
	for _, stage in stages do
		local state = player:GetAttribute("AreaReward_" .. stage.id)
		local doneHere = workspace:GetAttribute("AreaDone_" .. stage.id) == true
		if state ~= "claimed" and not (doneHere and state == nil) then
			current = stage
			break
		end
	end
	local complete = workspace:GetAttribute("AreaDone_" .. current.id) == true or player:GetAttribute("AreaReward_" .. current.id) == "claimed"
	return percent, complete, current
end
-- every stage id -> its area's id (the Journal's rows are by area)
local stageArea = {}
for _, area in WaterConfig.Areas.List do
	for _, stage in WaterConfig.Areas.stagesOf(area) do
		stageArea[stage.id] = area.id
	end
end

-- Journal (J, the Statistics button, Menu > Statistics): the restorer's journal, an old leather book docked on the
-- right side of the screen that slides in. It holds the player's statistics; every area with its progress, where it
-- lies, its hidden spring and its reward ("Claim" once the area is complete, stamped when claimed); and the whole map.
-- Claiming fires WaterEvents.Claim ("area", id); the server checks it (Areas). A red "!" on the Statistics button and
-- a notice say when a reward is waiting.
local function buildStats()
	local claimRemote = Services.ReplicatedStorage:WaitForChild("WaterEvents"):WaitForChild("Claim")
	local BOOK_W, BOOK_H = 560, 700
	local ROW_W = BOOK_W - 60 - 36 - 16
	local INK, INK_SOFT, INK_FADED, INK_WATER = rgb(58, 36, 18), rgb(96, 66, 40), rgb(146, 112, 76), rgb(52, 98, 128)
	local PAGE, PAGE_EDGE = rgb(234, 215, 170), rgb(178, 142, 90)
	local LEATHER, LEATHER_DARK, BRASS = rgb(94, 54, 28), rgb(50, 27, 12), rgb(186, 142, 62)
	local SEAL, SEAL_RIM, SEAL_TEXT = rgb(150, 44, 34), rgb(92, 22, 16), rgb(252, 234, 204)
	local MOSS, MOSS_RIM = rgb(74, 96, 52), rgb(42, 58, 28)
	local TITLE_FONT = Font.fromEnum(Enum.Font.Fondamento)
	local BODY = Font.fromEnum(Enum.Font.Merriweather)
	local BOLD = Font.new(BODY.Family, Enum.FontWeight.Bold)
	local ITALIC = Font.new(BODY.Family, Enum.FontWeight.Regular, Enum.FontStyle.Italic)
	local LEFT, RIGHT, CENTRE = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center

	-- the book, docked on the right, fitted to the screen's height
	local wrap = new("Frame", { Name = "Journal", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Size = UDim2.fromOffset(BOOK_W, BOOK_H), Visible = false }, gui)
	local scale = new("UIScale", {}, wrap)
	local home = UDim2.new()
	local function place()
		local canvasScale = live.scale.Scale
		scale.Scale = math.min(1, (CANVAS_H - TOP_MARGIN - panelBottom) / BOOK_H) * canvasScale
		home = UDim2.new(1, -20 * canvasScale, 0.5, 0)
		wrap.Position = home
	end
	live.scale:GetPropertyChangedSignal("Scale"):Connect(place)
	place()
	fx.wraps.Stats = wrap

	local function ink(parent, str, size, props)
		local label = new("TextLabel", {
			BackgroundTransparency = 1, FontFace = BODY, Text = str, TextSize = atLeast(size, MIN_TEXT_PX, parent), TextColor3 = INK,
			TextWrapped = true, TextXAlignment = LEFT, Size = UDim2.new(1, 0, 0, size + 6), ZIndex = 6,
		}, parent)
		for key, value in props or {} do
			label[key] = value
		end
		return label
	end

	local cover = new("Frame", { Name = "Cover", BackgroundColor3 = LEATHER, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, wrap)
	round(cover, 16)
	new("UIStroke", { Color = LEATHER_DARK, Thickness = 5 }, cover)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(255, 255, 255), rgb(176, 158, 146)) }, cover)
	local spine = new("Frame", { Name = "Spine", BackgroundColor3 = LEATHER_DARK, BorderSizePixel = 0, Size = UDim2.new(0, 30, 1, 0), ZIndex = 2 }, cover)
	round(spine, 16)
	for _, y in { 0.12, 0.5, 0.88 } do
		new("Frame", { BackgroundColor3 = BRASS, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, y), Size = UDim2.new(1, 0, 0, 10), ZIndex = 3 }, spine)
	end
	-- the edges of the pages under the top one, then the page
	for index = 3, 1, -1 do
		local under = new("Frame", { BackgroundColor3 = PAGE_EDGE:Lerp(PAGE, index / 4), BorderSizePixel = 0, Position = UDim2.fromOffset(40, 16 + index * 3), Size = UDim2.new(1, -56 + index * 3, 1, -32 - index * 2), ZIndex = 3 }, cover)
		round(under, 8)
	end
	local page = new("Frame", { Name = "Page", BackgroundColor3 = WHITE, BorderSizePixel = 0, Position = UDim2.fromOffset(40, 16), Size = UDim2.new(1, -60, 1, -36), ZIndex = 4, ClipsDescendants = true }, cover)
	round(page, 8)
	new("UIStroke", { Color = PAGE_EDGE, Thickness = 2 }, page)
	new("UIGradient", { Rotation = 20, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(250, 238, 206)), ColorSequenceKeypoint.new(0.6, PAGE), ColorSequenceKeypoint.new(1, rgb(214, 192, 150)) }) }, page)
	-- wear: a coffee ring and a dog-eared corner
	local stain = new("Frame", { BackgroundColor3 = rgb(150, 104, 56), BackgroundTransparency = 0.9, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -70, 1, -90), Size = UDim2.fromOffset(110, 110), ZIndex = 4 }, page)
	round(stain, 55)
	new("UIStroke", { Color = rgb(122, 80, 40), Transparency = 0.55, Thickness = 3 }, stain)
	new("Frame", { BackgroundColor3 = PAGE_EDGE, BackgroundTransparency = 0.25, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, 0, 1, 0), Size = UDim2.fromOffset(44, 44), Rotation = 45, ZIndex = 5 }, page)
	-- the ribbon bookmark hanging over the top
	new("Frame", { Name = "Ribbon", BackgroundColor3 = SEAL, BorderSizePixel = 0, Position = UDim2.new(1, -130, 0, -8), Size = UDim2.fromOffset(24, 92), ZIndex = 9 }, cover)
	-- the close button: a wax seal on the corner
	local close = tapTarget(cover, MIN_TAP, MIN_TAP)
	close.AnchorPoint, close.Position, close.BackgroundColor3, close.ZIndex = Vector2.new(0.5, 0.5), UDim2.new(1, -16, 0, 16), SEAL, 10
	round(close, MIN_TAP)
	new("UIStroke", { Color = SEAL_RIM, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, close)
	pressable(close)
	new("TextLabel", { BackgroundTransparency = 1, FontFace = TITLE_FONT, Text = "X", TextSize = 42, TextColor3 = SEAL_TEXT, Size = UDim2.fromScale(1, 1), ZIndex = 11 }, close)
	close.MouseButton1Click:Connect(function()
		closePanel(wrap)
	end)

	new("TextLabel", { BackgroundTransparency = 1, FontFace = TITLE_FONT, Text = "Restorer's Journal", TextSize = 44, TextColor3 = INK, Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 52), ZIndex = 6 }, page)
	new("Frame", { BackgroundColor3 = INK_FADED, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 70), Size = UDim2.new(0.7, 0, 0, 2), ZIndex = 6 }, page)
	new("Frame", { BackgroundColor3 = INK_SOFT, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 71), Size = UDim2.fromOffset(12, 12), Rotation = 45, ZIndex = 6 }, page)
	-- (2026-12-06, owner: "remove the bottom left UI ... and add that as a tab to the journal") two tabs under the title:
	-- "Here" (the area you stand in and how far it is restored, the card that was on the HUD) and "Journal" (the rest)
	local TAB_H = 80 -- the smallest tap size a phone allows
	local TAB_Y, BODY_Y = 80, 80 + TAB_H + 8
	local tabs = new("Frame", { Name = "Tabs", BackgroundTransparency = 1, Position = UDim2.fromOffset(24, TAB_Y), Size = UDim2.new(1, -48, 0, TAB_H), ZIndex = 6 }, page)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, tabs)
	local tabButtons = {}
	local function tab(name, label, order)
		local b = tapTarget(tabs, 180, TAB_H)
		b.Name, b.LayoutOrder, b.ZIndex, b.BackgroundColor3 = name, order, 7, rgb(222, 204, 160)
		round(b, 10)
		new("UIStroke", { Color = INK_SOFT, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
		new("TextLabel", { Name = "Label", BackgroundTransparency = 1, FontFace = TITLE_FONT, Text = label, TextSize = 26, TextColor3 = INK, Size = UDim2.fromScale(1, 1), ZIndex = 8 }, b)
		tabButtons[name] = b
		return b
	end
	local hereTab = tab("HereTab", "Here", 1)
	local journalTab = tab("JournalTab", "Journal", 2)
	local here = new("Frame", { Name = "Here", BackgroundTransparency = 1, Position = UDim2.fromOffset(24, BODY_Y), Size = UDim2.new(1, -48, 1, -BODY_Y - 12), ZIndex = 6, Visible = false }, page)
	ink(here, "You are in", 20, { FontFace = ITALIC, TextColor3 = INK_FADED, Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 26) })
	local hereName = ink(here, "", 34, { FontFace = TITLE_FONT, Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 44) })
	local hereTrack = new("Frame", { BackgroundColor3 = rgb(222, 204, 160), BorderSizePixel = 0, Position = UDim2.fromOffset(0, 84), Size = UDim2.new(1, 0, 0, 30), ZIndex = 7 }, here)
	round(hereTrack, 15)
	new("UIStroke", { Color = INK_SOFT, Thickness = 2 }, hereTrack)
	local hereFill = new("Frame", { BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), ZIndex = 8 }, hereTrack)
	round(hereFill, 15)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(140, 210, 240), INK_WATER) }, hereFill)
	local hereCount = ink(hereTrack, "", 18, { FontFace = BOLD, TextXAlignment = CENTRE, Size = UDim2.fromScale(1, 1), ZIndex = 9 })
	local hereGoal = ink(here, "", 20, { TextColor3 = INK_SOFT, Position = UDim2.fromOffset(0, 126), Size = UDim2.new(1, 0, 0, 28) })
	local hereSpring = ink(here, "", 20, { TextColor3 = INK_SOFT, Position = UDim2.fromOffset(0, 160), Size = UDim2.new(1, 0, 0, 28) })
	local hereReward = ink(here, "", 20, { TextColor3 = INK_SOFT, Position = UDim2.fromOffset(0, 194), Size = UDim2.new(1, 0, 0, 56) })
	local hereDesert = ink(here, "", 20, { FontFace = ITALIC, TextColor3 = INK_FADED, Position = UDim2.fromOffset(0, 262), Size = UDim2.new(1, 0, 0, 28) })
	local list = new("ScrollingFrame", {
		Name = "List", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(24, BODY_Y), Size = UDim2.new(1, -36, 1, -BODY_Y - 12),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 8, ScrollBarImageColor3 = INK_FADED, ZIndex = 6,
	}, page)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end
	local function heading(str)
		ink(list, str, 30, { FontFace = TITLE_FONT, LayoutOrder = nextOrder(), Size = UDim2.fromOffset(ROW_W, 40) })
	end
	local function line(label)
		local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(ROW_W, 32), LayoutOrder = nextOrder(), ZIndex = 6 }, list)
		ink(row, label, 20, { TextColor3 = INK_SOFT, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -150, 1, 0) })
		local value = ink(row, "", 22, { FontFace = BOLD, TextXAlignment = RIGHT, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 150, 1, 0) })
		new("Frame", { BackgroundColor3 = INK_FADED, BackgroundTransparency = 0.6, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 1), ZIndex = 6 }, row)
		return value
	end

	local shownTab = "Here"
	local function showTab(name)
		shownTab = name
		here.Visible = name == "Here"
		list.Visible = name ~= "Here"
		for key, b in tabButtons do
			local on = (key == "HereTab") == (name == "Here")
			b.BackgroundColor3 = if on then rgb(250, 238, 206) else rgb(214, 192, 150)
			b.Label.TextColor3 = if on then INK else INK_FADED
		end
	end
	hereTab.MouseButton1Click:Connect(function()
		showTab("Here")
		fx.sound("ShopOpen")
	end)
	journalTab.MouseButton1Click:Connect(function()
		showTab("Journal")
		fx.sound("ShopOpen")
	end)
	showTab(shownTab)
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
	local function refreshHere()
		local area = areaById(player:GetAttribute("CurrentArea"))
		here.Visible = shownTab == "Here"
		hereName.Text = area.name
		hereDesert.Text = string.format("The whole desert: %.2f%% restored", math.clamp(tonumber(workspace:GetAttribute("DesertGreen")) or 0, 0, 1) * 100)
		if area.noRestore then
			hereFill.Size = UDim2.fromScale(1, 1)
			hereCount.Text = "Always alive"
			hereGoal.Text = "The living heart of the desert. Refill and rest."
			hereSpring.Text, hereReward.Text = "", ""
			return
		end
		if not area.goal then
			hereFill.Size = UDim2.fromScale(0, 1)
			hereCount.Text = ""
			hereGoal.Text = "Wide open desert"
			hereSpring.Text, hereReward.Text = "", ""
			return
		end
		local percent, complete, stage = areaState(area)
		local goal = if stage then stage.goal else area.goal
		hereFill.Size = UDim2.fromScale(if complete then 1 else math.clamp(percent / goal, 0, 1), 1)
		hereCount.Text = if complete then "Restored!" else string.format("%.1f%% of %s%%", percent, tostring(goal))
		hereGoal.Text = if stage and stage.count > 1 then `Stage {stage.index} of {stage.count}` else ""
		local found = workspace:GetAttribute("Spring_" .. area.id)
		hereSpring.Text = "Hidden spring: " .. (if found == true then "found" elseif found == false then "not found yet" else "none")
		local reward = if stage then stage.reward else area.reward
		hereReward.Text = if reward then `Reward: {reward.text}` else ""
	end

	heading("Your statistics")
	local statLabels = {}
	for _, stat in WaterConfig.Stats do
		statLabels[stat.key] = line(stat.label)
	end
	heading("Areas")
	local rows = {}
	for _, area in WaterConfig.Areas.List do
		local entry = new("Frame", { Name = area.id, BackgroundColor3 = rgb(240, 226, 190), BackgroundTransparency = 0.3, Size = UDim2.fromOffset(ROW_W, 172), LayoutOrder = nextOrder(), ZIndex = 6 }, list)
		round(entry, 8)
		new("UIStroke", { Color = INK_FADED, Transparency = 0.4, Thickness = 2 }, entry)
		ink(entry, area.name, 26, { FontFace = TITLE_FONT, Position = UDim2.fromOffset(12, 4), Size = UDim2.new(1, -24, 0, 32), ZIndex = 7 })
		local where = ink(entry, "", 17, { FontFace = ITALIC, TextColor3 = INK_FADED, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(12, 36), Size = UDim2.new(1, -24, 0, 22), ZIndex = 7 })
		local track = new("Frame", { BackgroundColor3 = rgb(222, 204, 160), BorderSizePixel = 0, Position = UDim2.fromOffset(12, 62), Size = UDim2.new(1, -24, 0, 22), ZIndex = 7 }, entry)
		round(track, 11)
		new("UIStroke", { Color = INK_SOFT, Thickness = 2 }, track)
		local fill = new("Frame", { BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), ZIndex = 8 }, track)
		round(fill, 11)
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(140, 210, 240), INK_WATER) }, fill)
		local count = ink(track, "", 15, { FontFace = BOLD, TextXAlignment = CENTRE, Size = UDim2.fromScale(1, 1), ZIndex = 9 })
		local spring = ink(entry, "", 17, { TextColor3 = INK_SOFT, TextWrapped = false, Position = UDim2.fromOffset(12, 90), Size = UDim2.new(1, -24, 0, 22), ZIndex = 7 })
		local reward = ink(entry, "", 18, { TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(12, 124), Size = UDim2.new(1, -196, 0, 30), ZIndex = 7 })
		local claim = tapTarget(entry, 170, 56)
		claim.AnchorPoint, claim.Position, claim.BackgroundColor3, claim.ZIndex = Vector2.new(1, 0), UDim2.new(1, -10, 0, 110), SEAL, 8
		round(claim, 10)
		local claimRim = new("UIStroke", { Color = SEAL_RIM, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, claim)
		pressable(claim)
		local claimLabel = new("TextLabel", { BackgroundTransparency = 1, FontFace = TITLE_FONT, Text = "Claim", TextSize = 28, TextColor3 = SEAL_TEXT, Size = UDim2.fromScale(1, 1), ZIndex = 9 }, claim)
		local pulse = TweenService:Create(claimRim, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Thickness = 7 })
		claim.MouseButton1Click:Connect(function()
			local _, _, stage = areaState(area)
			local id = if stage then stage.id else area.id
			if player:GetAttribute("AreaReward_" .. id) == "ready" then
				claimRemote:FireServer("area", id)
				fx.sound("QuestClaim")
			end
		end)
		rows[area.id] = { entry = entry, where = where, fill = fill, count = count, spring = spring, reward = reward, claim = claim, claimRim = claimRim, claimLabel = claimLabel, pulse = pulse }
	end
	heading("The whole desert")
	local openDesert = line("The Ever Oasis")
	local total = line("Desert restored (this server)")
	local allTime = line("Restored by all players, all time")

	local function refresh()
		for key, label in statLabels do
			label.Text = commas(tonumber(player:GetAttribute(key)) or 0)
		end
		for _, area in WaterConfig.Areas.List do
			local percent, complete, stage = areaState(area)
			local goal = if stage then stage.goal else area.goal
			local tag = if stage and stage.count > 1 then `Stage {stage.index}/{stage.count}: ` else ""
			local row = rows[area.id]
			row.where.Text = whereIs(area.center.X, area.center.Y, area.radius)
			row.fill.Size = UDim2.fromScale(if complete then 1 else math.clamp(percent / goal, 0, 1), 1)
			row.count.Text = if complete then `{tag}Restored!` else string.format("%s%.1f%% of %s%%", tag, percent, tostring(goal))
			local found = workspace:GetAttribute("Spring_" .. area.id)
			row.spring.Text = "Hidden spring: " .. (if found == true then "found" elseif found == false then "not found yet" else "none")
			local state = player:GetAttribute("AreaReward_" .. (if stage then stage.id else area.id))
			local reward = if stage then stage.reward else area.reward
			local rewardText = if reward then reward.text else "no reward"
			row.claim.Visible = state == "ready" or state == "claimed"
			if state == "ready" then
				row.reward.Text, row.reward.TextColor3 = `Reward: {rewardText}`, INK
				row.claim.BackgroundColor3, row.claimRim.Color, row.claimLabel.Text = SEAL, SEAL_RIM, "Claim"
				row.claim.BackgroundTransparency = 0
				if row.pulse.PlaybackState ~= Enum.PlaybackState.Playing then
					row.pulse:Play()
				end
			else
				row.pulse:Cancel()
				row.claimRim.Thickness = 3
				if state == "claimed" then
					row.reward.Text, row.reward.TextColor3 = `Claimed: {rewardText}`, MOSS
					row.claim.BackgroundColor3, row.claimRim.Color, row.claimLabel.Text = MOSS, MOSS_RIM, "Claimed"
					row.claim.BackgroundTransparency = 0.25
				else
					row.reward.Text, row.reward.TextColor3 = `Reward: {rewardText}`, INK_FADED
				end
			end
		end
		refreshHere()
		openDesert.Text = "Always alive"
		total.Text = string.format("%.2f%%", math.clamp(tonumber(workspace:GetAttribute("DesertGreen")) or 0, 0, 1) * 100)
		allTime.Text = commas(tonumber(workspace:GetAttribute("GlobalRestored")) or 0) .. " cells"
	end
	fx.onOpen[wrap] = refresh

	-- it slides in from the right edge
	wrap:GetPropertyChangedSignal("Visible"):Connect(function()
		if wrap.Visible and not player:GetAttribute("ReducedEffects") then
			wrap.Position = home + UDim2.fromOffset(BOOK_W * scale.Scale + 40, 0)
			TweenService:Create(wrap, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = home }):Play()
		end
	end)

	-- a waiting reward: a red "!" on the Statistics button and a notice; a claimed one celebrates its entry
	local badge = new("Frame", { Name = "RewardBadge", BackgroundColor3 = RED, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(30, 30), ZIndex = 6, Visible = false }, statsButton)
	round(badge, 15)
	edge(badge, WHITE, 2)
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
		-- (2026-12-06) rewards loaded from the save on joining only light the badge; the notice is for new ones
		if now == "ready" and before ~= "ready" and player:GetAttribute("OnTitle") ~= true and os.clock() - joinedAt > LOAD_QUIET then
			fx.notify(ICONS.Book, "An area reward is waiting in your Journal (J)!", 5)
		elseif now == "claimed" and before == "ready" and rows[stageArea[id] or id] then
			fx.celebrate(rows[stageArea[id] or id].entry)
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
end

-- World map (2026-11-30, owner's zone map): the real map, drawn from the terrain itself on this screen (a grid of
-- TILES x TILES tiles, each the ground's colour where it lies, shaded by height), laid out the way the owner's zone
-- picture is (the oasis in the middle, the Kingdom of Solara along the top). The four zones show as outlines with their
-- names; tapping the map picks the zone there. It is live: every patch of ground restored anywhere on the server
-- (WaterEvents.Cells, the same cells GroundDecor grows) turns its tile greener as it happens, and each zone's name
-- greens with its progress. Markers: water to refill (drops; a hidden spring only once found), the spawn and you (an
-- arrow the way the camera faces). M or the Map button opens it.
local function buildMap()
	local W = PANEL_MAX_W
	local content, wrap = panel(gui, "World Map", W, PANEL_MAX_H, { icon = ICONS.LocationPin })
	wrap.Name = "MapPanel"
	fx.wraps.Map = wrap
	local MAP = 412
	local TILES = 64
	local T = MAP / TILES
	local AreaMap = require(Services.ReplicatedStorage.Shared.Water.AreaMap)
	local zoneDef = WaterConfig.Restore.Zones[1]
	local X0, X1, Z0, Z1 = zoneDef.min.X, zoneDef.max.X, zoneDef.min.Y, zoneDef.max.Y
	-- the owner's picture: west (-X) at the top, south (+Z) on the left
	local function toMap(x, z)
		return (Z1 - z) / (Z1 - Z0) * MAP, (x - X0) / (X1 - X0) * MAP
	end
	local function toWorld(u, v)
		return X0 + v / MAP * (X1 - X0), Z1 - u / MAP * (Z1 - Z0)
	end
	local SAND = rgb(226, 190, 128)
	local box = new("Frame", { Name = "Map", BackgroundColor3 = rgb(196, 150, 96), BorderSizePixel = 0, Size = UDim2.fromOffset(MAP, MAP), ClipsDescendants = true, ZIndex = 3 }, content)
	round(box, RADIUS)
	edge(box, SOIL_RIM, 4)
	local details = new("Frame", { Name = "Details", BackgroundTransparency = 1, Position = UDim2.fromOffset(MAP + 24, 0), Size = UDim2.new(1, -(MAP + 24), 1, 0), ZIndex = 3 }, content)
	local card = soilCard(details, W - 2 * (EDGE + PAD) - MAP - 24, MAP)
	local dTitle = text(card, "", 40, { Name = "AreaName", TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(20, 12), Size = UDim2.new(1, -40, 0, 52) })
	local track, fill = bar(card, 400, 40, 0)
	track.Position = UDim2.fromOffset(20, 76)
	local dCount = text(track, "", 26, { TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), ZIndex = 3 })
	local dLines = text(card, "", 26, { Name = "Info", TextColor3 = MIST, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(20, 132), Size = UDim2.new(1, -40, 0, 190) })
	text(card, "Drop: water   House: spawn   Arrow: you", 24, { TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, 20, 1, -44), Size = UDim2.new(1, -40, 0, 30) })

	-- ---- the tiles ----
	local tiles = {} -- [i][j] = { frame, base Color3, zone, count }
	local tileLayer = new("Frame", { Name = "Tiles", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 3 }, box)
	local CELLS_PER_TILE = ((X1 - X0) / TILES) * ((Z1 - Z0) / TILES) / 16
	local FULL = CELLS_PER_TILE * 0.35 -- a tile looks fully green at this many grass cells (not every cell grows grass)
	local LIVE_GREEN = rgb(96, 176, 74)
	local GROUND = {
		Water = rgb(64, 150, 186), Grass = rgb(112, 168, 78), LeafyGrass = rgb(126, 168, 84), Sand = SAND,
		Sandstone = rgb(204, 128, 78), Rock = rgb(150, 112, 92), Slate = rgb(140, 118, 104), Basalt = rgb(120, 100, 92),
		Ground = rgb(196, 164, 122), Mud = rgb(150, 118, 86), Salt = rgb(226, 220, 204), Limestone = rgb(214, 196, 162),
	}
	local built = false
	-- (2026-12-06, owner: "make the map that you open more HD") The ground is drawn at HI x HI (was 64 x 64), its colours
	-- stepped a little so runs of one colour along a row merge into one frame (few frames for a sharp map). The live
	-- greening stays on the 64 x 64 grid: a see-through green frame over each tile with restored ground, as green as
	-- before (the same blend).
	local HI = 120 -- ~5,000 frames once merged (64 x 64 was 4,096 unmerged)
	local TH = MAP / HI
	local greenLayer = new("Frame", { Name = "Green", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 4 }, box)
	local function tileColour(t)
		return math.clamp(t.count / FULL, 0, 1) * 0.85
	end
	local function paintTile(t, i, j)
		if t.zone.noRestore or t.count <= 0 then
			return
		end
		if not t.frame then
			t.frame = new("Frame", { BorderSizePixel = 0, BackgroundColor3 = LIVE_GREEN, Position = UDim2.fromOffset(i * T, j * T), Size = UDim2.fromOffset(T + 0.6, T + 0.6), ZIndex = 4 }, greenLayer)
		end
		t.frame.BackgroundTransparency = 1 - tileColour(t)
	end
	local function buildTiles()
		built = true
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { workspace.Terrain }
		params.IgnoreWater = false
		for i = 0, TILES - 1 do
			tiles[i] = {}
			for j = 0, TILES - 1 do
				local x, z = toWorld((i + 0.5) * T, (j + 0.5) * T)
				tiles[i][j] = { zone = AreaMap.at(x, z), count = 0 }
			end
		end
		-- the sharp ground: colour and zone of every HI tile
		local hi = {}
		-- (2026-12-06, streaming) far ground isn't on this screen: use the server's reading (World.MapGround) when it's
		-- there, else read the ground here as before
		local packed = workspace:GetAttribute("MapGround")
		if type(packed) ~= "string" or #packed ~= HI * HI then
			packed = nil
		end
		local PACKED_MATERIALS = { "Water", "Grass", "LeafyGrass", "Sand", "Sandstone", "Rock", "Slate", "Basalt", "Ground", "Mud", "Salt", "Limestone" }
		for i = 0, HI - 1 do
			hi[i] = {}
			for j = 0, HI - 1 do
				local x, z = toWorld((i + 0.5) * TH, (j + 0.5) * TH)
				local base = SAND
				local name, step
				if packed then
					local code = string.byte(packed, i * HI + j + 1) - 48
					if code < 65 then
						name, step = PACKED_MATERIALS[code // 5 + 1] or "", code % 5
					end
				else
					local hit = workspace:Raycast(Vector3.new(x, 400, z), Vector3.new(0, -520, 0), params)
					if hit then
						name, step = hit.Material.Name, math.floor(math.clamp(hit.Position.Y / 140, 0, 1) * 4 + 0.5)
					end
				end
				if name then
					base = GROUND[name] or SAND
					local shade = 0.82 + step / 4 * 0.35
					base = Color3.new(math.min(base.R * shade, 1), math.min(base.G * shade, 1), math.min(base.B * shade, 1))
				end
				hi[i][j] = { base = base, zone = AreaMap.at(x, z) }
			end
			if i % 6 == 5 then
				task.wait()
			end
		end
		-- zone tint and outlines, then each row's runs of one colour as one frame
		-- colours snap to steps of 10, so near-equal neighbours join into one run
		local function key(c)
			return math.floor(c.R * 25.5 + 0.5) * 65536 + math.floor(c.G * 25.5 + 0.5) * 256 + math.floor(c.B * 25.5 + 0.5)
		end
		for j = 0, HI - 1 do
			local runStart, runColour, runKey = 0, nil, nil
			local function flush(endI)
				if runColour then
					new("Frame", { BorderSizePixel = 0, BackgroundColor3 = runColour, Position = UDim2.fromOffset(runStart * TH, j * TH), Size = UDim2.fromOffset((endI - runStart) * TH + 0.6, TH + 0.6), ZIndex = 3 }, tileLayer)
				end
			end
			for i = 0, HI - 1 do
				local t = hi[i][j]
				local border = false
				for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
					local n = hi[i + d[1]] and hi[i + d[1]][j + d[2]]
					if n and n.zone ~= t.zone then
						border = true
					end
				end
				local c = t.base:Lerp(t.zone.color or SAND, 0.12)
				if border then
					c = c:Lerp(rgb(60, 36, 20), 0.6)
				end
				local k = key(c)
				if k ~= runKey then
					flush(i)
					runStart, runColour, runKey = i, c, k
				end
			end
			flush(HI)
			if j % 16 == 15 then
				task.wait()
			end
		end
	end
	local function addCell(zoneIndex, key)
		local zdef = WaterConfig.Restore.Zones[zoneIndex]
		if not zdef then
			return
		end
		local column, row = key // 4096, key % 4096
		local x, z = zdef.min.X + (column + 0.5) * 4, zdef.min.Y + (row + 0.5) * 4
		local u, v = toMap(x, z)
		local i, j = math.floor(u / T), math.floor(v / T)
		local t = tiles[i] and tiles[i][j]
		if t then
			t.count += 1
			paintTile(t, i, j)
		end
	end
	-- cells that arrive before the tiles exist wait here
	local early = {}
	local seen = {}
	local Decor = require(Services.ReplicatedStorage.Shared.Water.Decor)
	local cellsRemote = Services.ReplicatedStorage:WaitForChild("WaterEvents"):WaitForChild("Cells")
	cellsRemote.OnClientEvent:Connect(function(_action, packed)
		if typeof(packed) ~= "buffer" then
			return
		end
		Decor.unpack(packed, function(zoneIndex, key)
			local id = zoneIndex * 16777216 + key
			if seen[id] then
				return
			end
			seen[id] = true
			if built and tiles[0] then
				addCell(zoneIndex, key)
			else
				table.insert(early, { zoneIndex, key })
			end
		end)
	end)

	-- ---- zone names (green with their progress) ----
	local labels = {}
	for _, area in AreaMap.all() do
		local u, v = toMap(area.center.X, area.center.Y)
		if area.noRestore then
			v += 52 -- below the island's spawn and the arrow, over the water
		end
		local label = text(box, area.name, 22, { Name = area.id, TextWrapped = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(u, v), Size = UDim2.fromOffset(150, 52), ZIndex = 6 })
		labels[area.id] = label
	end

	-- ---- markers ----
	local markers = new("Folder", { Name = "Markers" }, box)
	local spawnPart = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	if spawnPart then
		local u, v = toMap(spawnPart.Position.X, spawnPart.Position.Z)
		icon(box, ICONS.House, 30, { Name = "Spawn", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(u, v), ZIndex = 7 })
	end
	local arrow = text(box, "^", 56, { Name = "You", TextColor3 = RED, TextWrapped = false, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(40, 40), ZIndex = 9 })
	arrow:FindFirstChildOfClass("UIStroke").Color = WHITE
	arrow.BackgroundColor3 = WHITE
	arrow.BackgroundTransparency = 0.15
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, arrow)
	edge(arrow, RED, 3)
	local function partOf(source)
		if source:IsA("BasePart") then
			return source
		end
		return source:IsA("Model") and (source.PrimaryPart or source:FindFirstChildWhichIsA("BasePart", true)) or nil
	end

	-- ---- details of the picked zone ----
	local selected = nil
	local function showDetails()
		local area = selected
		if not area then
			return
		end
		dTitle.Text = area.name
		if area.noRestore then
			fill.Size = UDim2.fromScale(1, 1)
			dCount.Text = "Always alive"
			dLines.Text = `{whereIs(area.center.X, area.center.Y, area.radius)}\nThe living heart of the desert.\nNothing to restore here: refill and rest.`
		else
			local percent, complete, stage = areaState(area)
			local goal = if stage then stage.goal else area.goal
			local tag = if stage and stage.count > 1 then `Stage {stage.index}/{stage.count}: ` else ""
			fill.Size = UDim2.fromScale(if complete then 1 else math.clamp(percent / goal, 0, 1), 1)
			dCount.Text = if complete then `{tag}Complete!` else string.format("%s%.1f%% of %s%% goal", tag, percent, tostring(goal))
			local found = workspace:GetAttribute("Spring_" .. area.id)
			local spring = if found == true then "Hidden spring: found" else "Hidden spring: somewhere out there..."
			local stageReward = if stage then stage.reward else area.reward
			local reward = if stageReward and stageReward.text then `Reward: {stageReward.text}` else ""
			dLines.Text = `{whereIs(area.center.X, area.center.Y, area.radius)}\n{spring}\n{reward}`
		end
		for id, label in labels do
			label.TextColor3 = if id == area.id then GOLD else WHITE
		end
	end
	-- tapping the map picks the zone under the tap
	local picker = new("TextButton", { Name = "Pick", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 8 }, box)
	picker.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local rel = (Vector2.new(input.Position.X, input.Position.Y) - box.AbsolutePosition) / box.AbsoluteSize * MAP
		local x, z = toWorld(rel.X, rel.Y)
		selected = AreaMap.at(x, z)
		showDetails()
	end)

	local function refresh()
		if not built then
			buildTiles()
			for _, c in early do
				addCell(c[1], c[2])
			end
			early = {}
		end
		for _, area in AreaMap.all() do
			local label = labels[area.id]
			if area.noRestore then
				label.TextStrokeColor3 = rgb(30, 70, 30)
			else
				local percent, complete, stage = areaState(area)
				local share = if complete then 1 else math.clamp(percent / (if stage then stage.goal else area.goal), 0, 1)
				label.TextStrokeColor3 = rgb(60, 36, 20):Lerp(rgb(30, 90, 30), share)
			end
		end
		markers:ClearAllChildren()
		for _, source in Services.CollectionService:GetTagged("WaterSource") do
			local part = partOf(source)
			-- a hidden spring stays off the map until it has been found
			if part and part.Position.Y > -1000 and (source:GetAttribute("Hidden") ~= true or source:GetAttribute("Discovered") == true) then
				local u, v = toMap(part.Position.X, part.Position.Z)
				dropletIcon(markers, if source:GetAttribute("Hidden") then 34 else 26, { Name = "Water", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(u, v), ZIndex = 7 })
			end
		end
		if not selected then
			local rootPart = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			selected = if rootPart then AreaMap.at(rootPart.Position.X, rootPart.Position.Z) else WaterConfig.Areas.Oasis
		end
		showDetails()
	end
	fx.onOpen[wrap] = function()
		selected = nil -- opens on the zone you are in
		refresh()
	end
	Services.RunService.RenderStepped:Connect(function()
		if not wrap.Visible then
			return
		end
		local rootPart = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local camera = workspace.CurrentCamera
		arrow.Visible = rootPart ~= nil
		if rootPart then
			local u, v = toMap(rootPart.Position.X, rootPart.Position.Z)
			arrow.Position = UDim2.fromOffset(u, v)
			local look = camera.CFrame.LookVector
			-- on this map +Z is to the left and +X is down
			arrow.Rotation = math.deg(math.atan2(-look.Z, -look.X))
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			if wrap.Visible then
				refresh()
			end
		end
	end)
end

-- Robux shop (roadmap Phase 5): one long scrolling page, built to catch the eye like the best Roblox shops but in
-- the desert's look: a hero Starter Pack, Game Passes, Boosts, Cosmetics and Bundles. Every card has a category
-- gradient and rim; the big cards have desert sun rays slowly turning behind their art; tilted stickers bob; water
-- sparkles twinkle; the price buttons have a shine that sweeps across. Cards have a thick dark outline, pop in one
-- after another when the shop opens and grow a little under the mouse; their icons float, and jump and bounce on hover.
-- At the very bottom is the code box (WaterEvents.Code, the server's Codes). Purchases are not wired yet (Phase 5):
-- the prices below are suggestions, and Buy and Gift say "coming soon" (no Robux prompt until the server can deliver).
local function buildRobux()
	local RunService = game:GetService("RunService")
	-- Cards with a `key` are real game passes (Shared.Monetization): Buy asks the server for Roblox's prompt
	-- (GameEvents.BuyPass) once the pass has an id. Cards without a key still say "coming soon".
	local Monetization = require(game:GetService("ReplicatedStorage").Shared.Monetization)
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
			chips = { { ICONS.Cloud, "Refill", "x3" }, { ICONS.Clock, "2x Water", "x1" }, { ICONS.Leaf, "2x Growth", "x1" }, { ICONS.Star, "Tool Skin", "x1" } } },
		passes = {
			{ name = "VIP", icon = ICONS.Crown, theme = "gold", tag = "POPULAR!", text = "A VIP tag and VIP perks", price = 299 },
			{ name = "Double Water", icon = ICONS.Cloud, theme = "water", value = { "x1", "x2" }, text = "Every tool holds twice the water", price = 149 },
			{ name = "Fast Refill", icon = ICONS.Lighting, theme = "water", text = "Refill in a moment", price = 99 },
			{ name = "Auto Refill", icon = ICONS.Rocket, theme = "oasis", tag = "NEW!", text = "Tools refill on their own", price = 249 },
			{ name = "Premium Tools", icon = ICONS.Diamond, theme = "sunset", text = "Tools you can't buy with coins", price = 399 },
			{ name = "Exclusive Sprayers", icon = ICONS.Thunderstorm, theme = "sunset", text = "Sprayers with special patterns", price = 199 },
			{ name = "Thunder Cloud", key = "ThunderCloud", icon = ICONS.Thunderstorm, theme = "night", tag = "NEW!", text = "A thunderstorm follows you", price = Monetization.Passes.ThunderCloud.price },
		},
		boosts = {
			{ name = "Water Refill", icon = ICONS.Cloud, theme = "water", text = "Fill every tool, anywhere", price = 15 },
			{ name = "Double Water Boost", icon = ICONS.Clock, theme = "oasis", value = { "x1", "x2" }, text = "Twice the water for a while", price = 25 },
			{ name = "Restoration Boost", icon = ICONS.Leaf, theme = "gold", value = { "x1", "x2" }, text = "Restore ground faster for a while", price = 35 },
		},
		cosmetics = {
			{ name = "Tool Skins", icon = ICONS.Star, theme = "ember", text = "Exclusive looks for your tools", price = 79 },
			{ name = "Golden, Diamond, Rainbow", icon = ICONS.Crystal, theme = "gold", tag = "SHINY!", text = "Shiny tool effects", price = 149 },
			{ name = "Splash Effects", icon = ICONS.Heart, theme = "water", text = "Exclusive water splashes", price = 59 },
		},
		bundles = {
			{ name = "Explorer Bundle", icon = ICONS.Chest, theme = "oasis", tag = "OASIS!", note = "For finding every spring", price = 199,
				chips = { { ICONS.Leaf, "2x Growth", "x2" }, { ICONS.Clock, "2x Water", "x2" }, { ICONS.Lighting, "Fast Refill", "Pass" } } },
			{ name = "Ultimate Bundle", icon = ICONS.Crown, theme = "sunset", tag = "BEST VALUE!", note = "Everything, together", price = 999,
				chips = { { ICONS.Crown, "VIP", "Pass" }, { ICONS.Cloud, "2x Water", "Pass" }, { ICONS.Rocket, "Auto Refill", "Pass" }, { ICONS.Diamond, "Premium", "Pass" } } },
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
		text(row, tostring(item.price), 36, { TextWrapped = false, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 42), LayoutOrder = 2, ZIndex = 9 })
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
			local pass = item.key and Monetization.Passes[item.key]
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
			art(tile, chip[1], 46, 62, 29)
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
			art(c, item.icon, 110, cellW / 2, 78)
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
			text(c, item.text, 24, { TextColor3 = MIST, TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(290, 70), Size = UDim2.fromOffset(330, 30), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 7 })
		else
			text(c, item.text, 26, { TextColor3 = MIST, TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(140, 64), Size = UDim2.fromOffset(480, 32), ZIndex = 7 })
		end
		text(c, "You own: 0", 26, { Name = "Owned", TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 6), Size = UDim2.fromOffset(240, 32), ZIndex = 7 })
		priceRow(c, item, CW - 200 - MIN_TAP - 10 - 20, -10, 200)
	end

	-- ---------- Cosmetics ----------
	section("Cosmetics", "Make your tools and your splashes stand out.")
	grid(SHOP.cosmetics, 300)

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

-- The in-game Menu: every screen in one place.
local function buildMenu()
	local W = 760
	local content, wrap = panel(gui, "Menu", W, 2 * EDGE + HEAD + 2 * PAD + 4 * MIN_TAP + 3 * ROW_GAP, { icon = ICONS.House })
	wrap.Name = "MenuPanel"
	fx.wraps.Menu = wrap
	new("UIGridLayout", { CellSize = UDim2.fromOffset(350, MIN_TAP), CellPadding = UDim2.fromOffset(ROW_GAP, ROW_GAP), SortOrder = Enum.SortOrder.LayoutOrder }, content)
	local ITEMS = {
		{ "Resume", ICONS.Checkmark, GREEN, GREEN_RIM, function() closePanel(wrap) end },
		{ "Map", ICONS.LocationPin, BLUE, BLUE_RIM, function() fx.open(fx.wraps.Map) end },
		{ "Statistics", ICONS.Stats, BLUE, BLUE_RIM, function() fx.open(fx.wraps.Stats) end },
		{ "Settings", ICONS.Settings, BLUE, BLUE_RIM, function() fx.open(fx.wraps.Settings) end },
		{ "Robux Shop", ICONS.Diamond, GOLD, rgb(190, 120, 0), function() fx.open(fx.wraps.Robux) end },
		-- a party's desert (made by the lobby) goes back to the lobby instead of the title screen
		if workspace:GetAttribute("PartyServer") == true then { "Lobby", ICONS.Teleporter, PURPLE, rgb(96, 40, 150), function() closePanel(wrap); fx.toLobby() end }
		else { "Title Screen", ICONS.Star, PURPLE, rgb(96, 40, 150), function() closePanel(wrap); fx.showTitle() end },
	}
	for index, item in ITEMS do
		local button = blockButton(content, item[1], 350, MIN_TAP, item[3], item[4], item[2], 32)
		button.Name = item[1]:gsub(" ", "")
		button.LayoutOrder = index
		button.MouseButton1Click:Connect(item[5])
	end
end

-- The title screen on join: the logo, Play and Settings over a camera flying around the desert. The game's controls
-- and the HUD wait until Play. The Menu's "Title Screen" brings it back.
local function buildTitle()
	local camera = workspace.CurrentCamera
	local titleGui = new("ScreenGui", { Name = "TitleScreen", DisplayOrder = 1, IgnoreGuiInset = true, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false }, playerGui)
	local backdrop = new("TextButton", { Name = "Backdrop", Text = "", AutoButtonColor = false, BackgroundColor3 = BLACK, BackgroundTransparency = 0.7, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, titleGui)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.5, 1), NumberSequenceKeypoint.new(1, 0.2) }) }, backdrop)
	local canvas = new("Frame", { Name = "Root", BackgroundTransparency = 1 }, titleGui)
	local canvasScale = new("UIScale", {}, canvas)
	local function fit()
		canvasScale.Scale = live.scale.Scale
		canvas.Size = live.root.Size
	end
	live.scale:GetPropertyChangedSignal("Scale"):Connect(fit)
	fit()
	local logo = new("Frame", { Name = "Logo", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 40), Size = UDim2.fromOffset(1100, 470) }, canvas)
	local SAND, SAND_DARK, SAND_RIM = rgb(250, 204, 100), rgb(214, 150, 56), rgb(110, 62, 18)
	local banner = new("Frame", { Name = "Banner", BackgroundColor3 = SAND, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, -30, 0, 10), Size = UDim2.fromOffset(740, 112), Rotation = -4 }, logo)
	round(banner, 20)
	edge(banner, SAND_RIM, 7)
	local underside = new("Frame", { BackgroundColor3 = SAND_DARK, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 26) }, banner)
	round(underside, 20)
	studs(banner, false)
	local bannerText = text(banner, "MAKE THE DESERT", 74, { Name = "Line1", TextWrapped = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -4), Size = UDim2.new(1, -20, 0, 84), ZIndex = 3 })
	bannerText:FindFirstChildOfClass("UIStroke").Color = SAND_RIM
	bannerText:FindFirstChildOfClass("UIStroke").Thickness = 6

	local word = new("Frame", { Name = "Word", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, -60, 0, 128), Size = UDim2.fromOffset(760, 250) }, logo)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, -4), SortOrder = Enum.SortOrder.LayoutOrder }, word)
	local LETTERS = {
		{ "G", 160, rgb(52, 210, 70), -7 },
		{ "R", 146, rgb(150, 226, 40), 5 },
		{ "E", 132, rgb(255, 204, 30), -4 },
		{ "E", 132, rgb(40, 190, 240), 6 },
		{ "N", 160, rgb(30, 168, 96), -5 },
	}
	local OUTLINE = rgb(16, 52, 24)
	for index, letter in LETTERS do
		local holder = new("Frame", { Name = "Letter" .. index, BackgroundTransparency = 1, Size = UDim2.fromOffset(letter[2], 250), LayoutOrder = index }, word)
		-- Text stops at size 100, so each letter is drawn at 100 and doubled by a UIScale.
		local bob = new("Frame", { Name = "Bob", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(letter[2] / 2, 125), Rotation = letter[4] }, holder)
		new("UIScale", { Scale = 2 }, bob)
		local under = text(bob, letter[1], 100, { Name = "Under", TextColor3 = OUTLINE, TextWrapped = false, Position = UDim2.fromOffset(3, 7), Size = UDim2.fromScale(1, 1) })
		under:FindFirstChildOfClass("UIStroke").Color = OUTLINE
		under:FindFirstChildOfClass("UIStroke").Thickness = 5
		local face = text(bob, letter[1], 100, { Name = "Face", TextColor3 = letter[3], TextWrapped = false, Size = UDim2.fromScale(1, 1) })
		face:FindFirstChildOfClass("UIStroke").Color = OUTLINE
		face:FindFirstChildOfClass("UIStroke").Thickness = 5
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, rgb(200, 200, 200)) }, face)
		-- A gentle bounce, each letter a beat after the last.
		task.delay(index * 0.14, function()
			TweenService:Create(bob, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.new(0.5, 0, 0.5, -10) }):Play()
		end)
	end
	cactusIcon(logo, 210, { Name = "Cactus", AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0.5, 280, 0, 156), Rotation = 10 })
	local buttons = new("Frame", { Name = "Buttons", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 540), Size = UDim2.fromOffset(480, 230) }, canvas)
	new("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 20) }, buttons)
	local play = blockButton(buttons, "PLAY", 460, 110, GREEN, GREEN_RIM, nil, 70)
	play.Name = "Play"
	local settings = blockButton(buttons, "SETTINGS", 460, 90, BLUE, BLUE_RIM, ICONS.Settings, 44)
	settings.Name = "Settings"
	local hint = text(canvas, "Restore the desert, one drop at a time.", 30, { Name = "Hint", TextColor3 = MIST, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -30), Size = UDim2.fromOffset(1100, 40) })
	-- The all-time total, once the server has read it.
	local function showGlobal()
		local cells = tonumber(workspace:GetAttribute("GlobalRestored")) or 0
		hint.Text = if cells > 0 then `Players have restored {commas(cells)} cells of desert so far.` else "Restore the desert, one drop at a time."
	end
	workspace:GetAttributeChangedSignal("GlobalRestored"):Connect(showGlobal)
	showGlobal()

	local controls = nil
	task.spawn(function()
		local ok, module = pcall(function()
			return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule"))
		end)
		if ok then
			controls = module:GetControls()
			if fx.titleOpen then
				controls:Disable()
			end
		end
	end)
	local hidden = {}
	local function hide(g)
		if g:IsA("ScreenGui") and g ~= titleGui and g ~= gui and g.Name ~= "FxLayer" and not fx.cover[g.Name] and g.Enabled then
			g.Enabled = false
			hidden[g] = true
		end
	end
	playerGui.ChildAdded:Connect(function(g)
		if fx.titleOpen then
			task.defer(hide, g)
		end
	end)
	local started = os.clock()
	local function fly()
		camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Scriptable
		local a = (os.clock() - started) * 0.045
		local position = Vector3.new(math.cos(a) * 430, 150, math.sin(a) * 430 - 30)
		local target = Vector3.new(math.cos(a + 0.9) * 230, 10, math.sin(a + 0.9) * 230 - 30)
		camera.CFrame = CFrame.lookAt(position, target)
	end

	function fx.showTitle()
		if fx.titleOpen then
			return
		end
		fx.titleOpen = true
		-- (2026-12-06, owner: "no refill / storm cloud on the main menu") other scripts read OnTitle (RefillIndicator,
		-- ThunderCloud); every proximity prompt (Refill, Ride, Talk) is off while the title shows
		player:SetAttribute("OnTitle", true)
		game:GetService("ProximityPromptService").Enabled = false
		if openWrap then
			closePanel(openWrap)
		end
		root.Visible = false
		for _, g in playerGui:GetChildren() do
			hide(g)
		end
		if controls then
			controls:Disable()
		end
		titleGui.Enabled = true
		started = os.clock()
		Services.RunService:BindToRenderStep("TitleFlyover", Enum.RenderPriority.Camera.Value + 2, fly)
		fx.pop(logo, 0.7)
	end

	local function startPlaying()
		if not fx.titleOpen then
			return
		end
		fx.titleOpen = false
		player:SetAttribute("OnTitle", false)
		game:GetService("ProximityPromptService").Enabled = true
		Services.RunService:UnbindFromRenderStep("TitleFlyover")
		if openWrap then
			closePanel(openWrap)
		end
		workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
		if controls then
			controls:Enable()
		end
		for g in hidden do
			g.Enabled = true
		end
		table.clear(hidden)
		titleGui.Enabled = false
		root.Visible = true
		fx.sound("QuestClaim")
	end
	play.MouseButton1Click:Connect(startPlaying)
	settings.MouseButton1Click:Connect(function()
		fx.open(fx.wraps.Settings)
	end)

	-- Pre-lobby: a party's desert (made by the lobby) skips the title screen and shows "Landing..." until the player's
	-- save has loaded; the lobby link carries notices, the leader leaving, and the trip back ("Back to the lobby...").
	local LoadingScreen = require(game:GetService("ReplicatedStorage").Shared.UI.LoadingScreen)
	local TeleportService = game:GetService("TeleportService")
	local lobbyRemote = nil
	function fx.toLobby()
		if lobbyRemote then
			lobbyRemote:FireServer("lobby")
		end
	end
	task.spawn(function()
		local lobbyEvents = game:GetService("ReplicatedStorage"):WaitForChild("LobbyEvents", 30)
		lobbyRemote = lobbyEvents and lobbyEvents:WaitForChild("Lobby", 30)
		if not lobbyRemote then
			return
		end
		lobbyRemote.OnClientEvent:Connect(function(kind, data)
			if kind == "notice" then
				fx.notify(ICONS.Info, data, 4)
			elseif kind == "leaderLeft" then
				fx.notify(ICONS.Warning, `The leader left. Back to the lobby in {data} s.`, data)
			elseif kind == "leaving" then
				local trip = LoadingScreen.trip(data)
				pcall(function()
					TeleportService:SetTeleportGui(trip.gui)
				end)
			end
		end)
	end)
	local function landing()
		local screen = LoadingScreen.bar({ status = "Landing..." })
		task.spawn(function()
			local started = os.clock()
			while os.clock() - started < 15 do
				local loaded = player:GetAttribute("DataLoaded") == true
				local p = math.clamp((os.clock() - started) / 3, 0, if loaded then 1 else 0.9)
				screen.setProgress(p)
				if loaded and p >= 1 then
					break
				end
				task.wait(0.1)
			end
			screen.setProgress(1)
			screen.setStatus("Welcome to the desert!")
			task.wait(0.6)
			screen.finish()
		end)
	end
	if workspace:GetAttribute("PartyServer") == true then
		landing()
	else
		fx.showTitle()
	end
end

-- Corner buttons, keys and the UIEvents.Open event other scripts use (AreaHud opens Statistics with J).
local function wireScreens()
	local function cornerButton(name, iconId, x, y, fill, rim)
		local button = blockButton(root, "", 64, 64, fill or BLUE, rim or BLUE_RIM, iconId)
		button.Name = name
		button.AnchorPoint = Vector2.new(1, 0)
		button.Position = UDim2.new(1, x, 0, y)
		return button
	end
	local menu = cornerButton("MenuButton", ICONS.House, -272, 20, GREEN, GREEN_RIM)
	menu.MouseButton1Click:Connect(function()
		fx.toggle(fx.wraps.Menu)
	end)
	local map = cornerButton("MapButton", ICONS.LocationPin, -188, 20)
	map.MouseButton1Click:Connect(function()
		fx.toggle(fx.wraps.Map)
	end)
	statsButton.MouseButton1Click:Connect(function()
		fx.toggle(fx.wraps.Stats)
	end)
	settingsButton.MouseButton1Click:Connect(function()
		fx.toggle(fx.wraps.Settings)
	end)
	coinPlus.MouseButton1Click:Connect(function()
		fx.toggle(fx.wraps.Robux)
	end)
	-- Touch screens: a Camera button (first or third person); keyboards have C.
	if Services.UserInputService.TouchEnabled and not Services.UserInputService.KeyboardEnabled then
		local cameraButton = cornerButton("CameraButton", ICONS.Player, -20, 104, PURPLE, rgb(96, 40, 150))
		cameraButton.MouseButton1Click:Connect(function()
			player:SetAttribute("ThirdPerson", not player:GetAttribute("ThirdPerson"))
		end)
	end
	Services.UserInputService.InputBegan:Connect(function(input, processed)
		if processed or fx.titleOpen or input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end
		if input.KeyCode == Enum.KeyCode.M then
			fx.toggle(fx.wraps.Map)
		end
	end)
	local events = playerGui:FindFirstChild("UIEvents") or new("Folder", { Name = "UIEvents" }, playerGui)
	local open = events:FindFirstChild("Open") or new("BindableEvent", { Name = "Open" }, events)
	open.Event:Connect(function(name)
		if fx.titleOpen then
			return
		end
		if name == "Merchant" then
			fx.merchant.open()
		elseif name == "Shop" then
			fx.toggle(fx.wraps.Robux)
		elseif name == "Upgrades" then
			fx.notify(ICONS.LocationPin, fx.merchant.hint, 4)
		elseif fx.wraps[name] then
			fx.toggle(fx.wraps[name])
		end
	end)
end

-- ===== Flair: attention-catching but subtle motion, after the reference games the owner recorded (big gold "+N" coin
-- pops, coins flying into the counter, a shine sweeping across key buttons, icons that wiggle under the pointer),
-- themed for the game: the shop button's cart bobs and it and the coin "+" shine now and then; the restoration bar
-- shimmers and the sprout dances when the desert greens; a refill shines across the water bar. Skipped with
-- ReducedEffects (the coin pop stays, without flying coins).
local function buildFlair()
	local RunService = game:GetService("RunService")
	local layer = playerGui:WaitForChild("FxLayer")
	local function calm()
		return player:GetAttribute("ReducedEffects") == true
	end
	local function centreOf(obj)
		return obj.AbsolutePosition + obj.AbsoluteSize / 2 - layer.AbsolutePosition
	end
	local function iconOf(button)
		for _, child in button:GetChildren() do
			if child:IsA("ImageLabel") and child.Name ~= "Studs" then
				return child
			end
		end
		return button:FindFirstChild("Label")
	end

	-- A white band that sweeps across obj once (obj keeps the overlay for next time). strength: its peak opacity.
	function fx.shine(obj, strength)
		if calm() or not obj.Visible or obj.AbsoluteSize.X < 4 then
			return
		end
		local overlay = obj:FindFirstChild("Shine")
		if not overlay then
			overlay = new("Frame", { Name = "Shine", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = obj.ZIndex + 4 }, obj)
			round(overlay, RADIUS)
			new("UIGradient", {
				Rotation = 20,
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.38, 1), NumberSequenceKeypoint.new(0.5, 0),
					NumberSequenceKeypoint.new(0.62, 1), NumberSequenceKeypoint.new(1, 1),
				}),
			}, overlay)
		end
		overlay.BackgroundTransparency = 1 - (strength or 0.45)
		local gradient = overlay:FindFirstChildOfClass("UIGradient")
		gradient.Offset = Vector2.new(-1, 0)
		TweenService:Create(gradient, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { Offset = Vector2.new(1, 0) }):Play()
	end

	-- Coins: a big gold "+N" that pops out beside the counter, rises and fades; coins fly from above the player's head
	-- into the counter's coin (at most every 0.5 s); the counter shines.
	local GOLD_TOP, GOLD_BOTTOM, COIN_INK = rgb(255, 246, 140), rgb(255, 160, 0), rgb(70, 34, 0)
	local coinIcon = coinRow:FindFirstChildOfClass("ImageLabel") or coinRow
	local lastFly = 0
	local function flyCoin(from, target, k)
		local size = math.floor(40 * k)
		local coin = new("ImageLabel", {
			BackgroundTransparency = 1, Image = "rbxassetid://" .. ICONS.Coin, AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(size, size), Position = UDim2.fromOffset(from.X, from.Y), ZIndex = 6,
		}, layer)
		local mid = from:Lerp(target, 0.4) + Vector2.new(math.random(-70, 70) * k, -math.random(70, 130) * k)
		local spin = math.random(-60, 60)
		local t = new("NumberValue", { Value = 0 })
		t.Changed:Connect(function(a)
			local p = from * (1 - a) * (1 - a) + mid * 2 * (1 - a) * a + target * a * a
			coin.Position = UDim2.fromOffset(p.X, p.Y)
			coin.Rotation = spin * a
			local s = size * (1 - 0.35 * a)
			coin.Size = UDim2.fromOffset(s, s)
		end)
		local tween = TweenService:Create(t, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Value = 1 })
		tween.Completed:Connect(function()
			coin:Destroy()
			t:Destroy()
			fx.pop(coinIcon, 1.25)
		end)
		tween:Play()
	end
	function fx.coinPop(gained)
		local k = math.clamp(coinPill.AbsoluteSize.Y / 92, 0.5, 1.5)
		local at = coinPill.AbsolutePosition + Vector2.new(coinPill.AbsoluteSize.X, coinPill.AbsoluteSize.Y * 0.5) - layer.AbsolutePosition
		local label = new("TextLabel", {
			BackgroundTransparency = 1, FontFace = FONT, Text = "+" .. commas(gained), TextSize = math.floor(46 * k), TextColor3 = WHITE,
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(at.X + 10 * k, at.Y), Size = UDim2.fromOffset(260 * k, 56 * k),
			TextXAlignment = Enum.TextXAlignment.Left, Rotation = math.random(-7, 7), ZIndex = 5,
		}, layer)
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(GOLD_TOP, GOLD_BOTTOM) }, label)
		local stroke = new("UIStroke", { Color = COIN_INK, Thickness = math.max(2, math.floor(4 * k)) }, label)
		local scale = new("UIScale", { Scale = 0.3 }, label)
		TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		task.delay(0.35, function()
			local info = TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			TweenService:Create(label, info, { Position = UDim2.fromOffset(at.X + 10 * k, at.Y - 60 * k), TextTransparency = 1 }):Play()
			TweenService:Create(stroke, info, { Transparency = 1 }):Play()
		end)
		task.delay(1.15, label.Destroy, label)
		if calm() or os.clock() - lastFly < 0.5 then
			return
		end
		lastFly = os.clock()
		fx.shine(coinPill, 0.35)
		local target = centreOf(coinIcon)
		local from = layer.AbsoluteSize / 2
		local character = player.Character
		local head = character and character:FindFirstChild("Head")
		if head then
			local v, onScreen = workspace.CurrentCamera:WorldToViewportPoint(head.Position + Vector3.new(0, 1.5, 0))
			if onScreen then
				from = Vector2.new(v.X, v.Y) - layer.AbsolutePosition
			end
		end
		for index = 1, math.clamp(1 + gained // 4, 1, 4) do
			task.delay((index - 1) * 0.07, flyCoin, from, target, k)
		end
	end

	-- Icons wiggle and grow a little when the pointer comes over their button.
	local function wiggle(button)
		local target = iconOf(button)
		if not target then
			return
		end
		local base = target.Rotation
		button.MouseEnter:Connect(function()
			if calm() then
				return
			end
			fx.pop(target, 1.18)
			task.spawn(function()
				for _, r in { -12, 9, -5, 0 } do
					TweenService:Create(target, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Rotation = base + r }):Play()
					task.wait(0.08)
				end
			end)
		end)
	end
	for _, nav in navButtons do
		wiggle(nav)
	end
	wiggle(statsButton)
	wiggle(settingsButton)
	wiggle(coinPlus)

	-- The shop button's cart bobs gently; it and the coin "+" shine now and then; the restoration bar shimmers.
	local shopButton = navButtons.Shop
	local cart = shopButton and iconOf(shopButton)
	local cartHome = cart and cart.Position
	if cart then
		RunService.Heartbeat:Connect(function()
			cart.Position = if calm() then cartHome else cartHome + UDim2.fromOffset(0, math.sin(os.clock() * 2.4) * 3)
		end)
	end
	task.spawn(function()
		while true do
			task.wait(6)
			if shopButton then
				fx.shine(shopButton, 0.5)
			end
			task.wait(0.35)
			fx.shine(coinPlus, 0.5)
			task.wait(2)
			fx.shine(greenFill, 0.3)
		end
	end)

	-- The sprout dances and the bar shines when the desert gets greener (at most every 1.2 s).
	local sprout = greenBar:FindFirstChild("Sprout")
	local lastGreen = tonumber(workspace:GetAttribute("DesertGreen")) or 0
	local lastDance = 0
	workspace:GetAttributeChangedSignal("DesertGreen"):Connect(function()
		local green = tonumber(workspace:GetAttribute("DesertGreen")) or 0
		if green > lastGreen and sprout and not calm() and os.clock() - lastDance > 1.2 then
			lastDance = os.clock()
			task.spawn(function()
				for _, r in { -10, 8, -4, 0 } do
					TweenService:Create(sprout, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Rotation = r }):Play()
					task.wait(0.1)
				end
			end)
			fx.shine(greenFill, 0.55)
		end
		lastGreen = green
	end)

	-- A refill (or a fuller tool taken in hand) shines across the water bar and pops the card.
	local lastWater = tonumber(player:GetAttribute("Water")) or 0
	player:GetAttributeChangedSignal("Water"):Connect(function()
		local water = tonumber(player:GetAttribute("Water")) or 0
		local capacity = math.max(1, tonumber(player:GetAttribute("WaterCapacity")) or 1)
		if water - lastWater >= capacity * 0.25 and not calm() then
			fx.shine(waterFill, 0.6)
			fx.pop(waterCard, 1.05)
		end
		lastWater = water
	end)
end

-- ===== Water holder (owner's list, 2026-11-27): the bottom-left water card is a big water drop. An empty glass drop
-- fills from the bottom as high as the tool's water, its surface bobbing and bubbles rising in it; it squashes a little
-- when water is used, swells and bubbles on a refill, and pulses red when low. The tool's name and count sit beside it.
local DROP_GLASS, DROP_WATER, DROP_BUBBLE = "rbxassetid://99524376445850", "rbxassetid://86584289910243", "rbxassetid://83367825234119"
local function buildWaterDrop()
	local RunService = game:GetService("RunService")
	local DROP_W, DROP_H = 100, 128 -- kept within the card's height: the area card sits just above it
	-- the old card's soil, bar and icon step aside; its tool name and count stay, beside the drop
	waterCard.BackgroundTransparency = 1
	for _, child in waterCard:GetChildren() do
		if child:IsA("UIStroke") then
			child.Transparency = 1
		elseif child:IsA("GuiObject") and not child:IsA("TextLabel") then
			child.Visible = false
		end
	end
	for _, child in waterCard:GetChildren() do
		if child:IsA("TextLabel") then
			child.Position = UDim2.fromOffset(DROP_W + 8, child.Position.Y.Offset + 14)
		end
	end
	local holder = new("Frame", { Name = "WaterDrop", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 16), Size = UDim2.fromOffset(DROP_W, DROP_H), ZIndex = 2 }, waterCard)
	local dropScale = new("UIScale", {}, holder)
	local glass = new("ImageLabel", { Name = "Glass", BackgroundTransparency = 1, Image = DROP_GLASS, Size = UDim2.fromScale(1, 1), ZIndex = 2 }, holder)
	local level = new("Frame", { Name = "Level", BackgroundTransparency = 1, ClipsDescendants = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), ZIndex = 3 }, holder)
	new("ImageLabel", { Name = "Water", BackgroundTransparency = 1, Image = DROP_WATER, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromOffset(DROP_W, DROP_H), ZIndex = 3 }, level)
	local surface = new("Frame", { Name = "Surface", BackgroundColor3 = WHITE, BackgroundTransparency = 0.3, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0.6, 0, 0, 3), ZIndex = 5 }, level)
	round(surface, 2)
	-- how wide the drop is at a fill height (0 bottom to 1 tip), as a share of its width
	local function widthAt(f)
		return if f <= 0.45 then 0.66 else math.max(0.66 - (f - 0.45) * 1.1, 0.08)
	end
	local shown, target, lastWater, lastBubble = 0, 0, tonumber(player:GetAttribute("Water")) or 0, 0
	local bubbles = {}
	local function bubble()
		local size = math.random(7, 12)
		local b = new("ImageLabel", { BackgroundTransparency = 1, Image = DROP_BUBBLE, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(size, size), ZIndex = 4 }, level)
		table.insert(bubbles, { image = b, x = 0.38 + math.random() * 0.24, y = 6, speed = 26 + math.random() * 18, wobble = math.random() * 6 })
	end
	local redPulse = TweenService:Create(glass, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { ImageColor3 = rgb(255, 110, 100) })
	local pulsing = false
	local function refresh()
		local capacity = tonumber(player:GetAttribute("WaterCapacity")) or 0
		local water = tonumber(player:GetAttribute("Water")) or 0
		target = if capacity > 0 then math.clamp(water / capacity, 0, 1) else 0
		local low = capacity > 0 and water / capacity <= 0.25
		if low and not pulsing then
			pulsing = true
			redPulse:Play()
		elseif not low and pulsing then
			pulsing = false
			redPulse:Cancel()
			glass.ImageColor3 = WHITE
		end
		if not player:GetAttribute("ReducedEffects") and capacity > 0 then
			if water < lastWater then
				dropScale.Scale = 0.93
				TweenService:Create(dropScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			elseif water - lastWater >= capacity * 0.25 then
				dropScale.Scale = 1.14
				TweenService:Create(dropScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				for _ = 1, 4 do
					bubble()
				end
			end
		end
		lastWater = water
	end
	player:GetAttributeChangedSignal("Water"):Connect(refresh)
	player:GetAttributeChangedSignal("WaterCapacity"):Connect(refresh)
	refresh()
	RunService.Heartbeat:Connect(function(dt)
		if not waterCard.Visible then
			return
		end
		local calm = player:GetAttribute("ReducedEffects") == true
		shown += (target - shown) * math.min(1, dt * 6)
		local bob = if calm or shown <= 0.02 or shown >= 0.98 then 0 else math.sin(os.clock() * 3) * 0.012
		local f = math.clamp(shown + bob, 0, 1)
		level.Size = UDim2.fromScale(1, f)
		surface.Visible = f > 0.03 and f < 0.97
		surface.Size = UDim2.new(widthAt(f), 0, 0, 3)
		if not calm and shown > 0.1 and os.clock() - lastBubble > 0.8 then
			lastBubble = os.clock()
			bubble()
		end
		local top = DROP_H * f
		for index = #bubbles, 1, -1 do
			local b = bubbles[index]
			b.y += b.speed * dt
			if b.y >= top - 2 then
				b.image:Destroy()
				table.remove(bubbles, index)
			else
				b.image.Position = UDim2.new(b.x, math.sin(os.clock() * 4 + b.wobble) * 2, 1, -b.y)
			end
		end
	end)
end

-- ===== The desert round the restoration bar (owner's list, 2026-11-27): the bar sits in a frame of cracked, sun-baked
-- sand with dunes along its foot. As the desert is restored the frame comes back to life with it: the sand greens, the
-- cracks close, and grass tufts and flowers sprout along its edges one by one, on a log scale (the first tenths of a
-- percent already show; the last tufts take the whole map).
local function buildDesertBar()
	local SAND, SAND_DARK = rgb(226, 190, 124), rgb(160, 118, 64)
	local LUSH, LUSH_DARK, BLADE, BLADE_DARK = rgb(132, 186, 80), rgb(66, 124, 40), rgb(96, 186, 60), rgb(52, 120, 30)
	local FLOWERS = { rgb(255, 214, 70), rgb(250, 250, 245), rgb(240, 120, 170), rgb(160, 110, 220), rgb(250, 140, 60) }
	local FW, FH = 624, 78
	local frame = new("Frame", { Name = "DesertFrame", BackgroundColor3 = SAND, BorderSizePixel = 0, Position = UDim2.fromOffset(80, 24), Size = UDim2.fromOffset(FW, FH), ZIndex = 0 }, greenBar)
	round(frame, 14)
	local rim = edge(frame, SAND_DARK, 4)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, rgb(215, 205, 190)) }, frame)
	local dunes = {}
	for _, d in { { 46, 96, 22 }, { 170, 130, 28 }, { 320, 104, 20 }, { 456, 140, 30 }, { 584, 92, 22 } } do
		local dune = new("Frame", { BackgroundColor3 = SAND, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(d[1], FH), Size = UDim2.fromOffset(d[2], d[3] * 2) }, frame)
		round(dune, d[3] * 2)
		table.insert(dunes, dune)
	end
	-- cracks in the margins round the bar
	local cracks = {}
	for _, c in { { 6, 20, 12, 60 }, { 7, 46, 10, -50 }, { 616, 24, 12, -60 }, { 617, 50, 10, 45 }, { 140, 5, 14, 10 }, { 520, 5, 12, -12 }, { 250, 73, 14, -8 }, { 400, 73, 12, 15 } } do
		table.insert(cracks, new("Frame", { BackgroundColor3 = SAND_DARK, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(c[1], c[2]), Size = UDim2.fromOffset(c[3], 2), Rotation = c[4] }, frame))
	end
	-- grass tufts (some with a flower) along the top edge, clear of the caption, and on the dunes
	local spots = {}
	for x = 18, FW - 18, 44 do
		if x < 190 or x > 440 then
			table.insert(spots, { x, 2 })
		end
		table.insert(spots, { x + 20, FH + 4 })
	end
	local rng = Random.new(7)
	for index = #spots, 2, -1 do
		local j = rng:NextInteger(1, index)
		spots[index], spots[j] = spots[j], spots[index]
	end
	local tufts = {}
	for index, spot in spots do
		local tuft = new("Frame", { Name = "Tuft", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(spot[1], spot[2]), Size = UDim2.fromOffset(20, 20) }, frame)
		local grow = new("UIScale", { Scale = 0 }, tuft)
		for b, angle in { -24, 0, 22 } do
			local blade = new("Frame", { BackgroundColor3 = if b == 2 then BLADE else BLADE_DARK, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, (b - 2) * 4, 1, 0), Size = UDim2.fromOffset(4, if b == 2 then 18 else 13), Rotation = angle }, tuft)
			round(blade, 2)
		end
		if index % 3 == 0 then
			local flower = new("Frame", { BackgroundColor3 = FLOWERS[index % #FLOWERS + 1], BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(9, 9) }, tuft)
			round(flower, 5)
			edge(flower, rgb(120, 70, 30), 1)
		end
		tufts[index] = { scale = grow, at = index / (#spots + 1), up = false }
	end
	local LOG = math.log10(1001)
	local function refresh(animate)
		local fraction = math.clamp(tonumber(workspace:GetAttribute("DesertGreen")) or 0, 0, 1)
		local life = math.clamp(math.log10(1 + fraction * 1000) / LOG, 0, 1)
		local sand = SAND:Lerp(LUSH, life * 0.85)
		frame.BackgroundColor3 = sand
		rim.Color = SAND_DARK:Lerp(LUSH_DARK, life)
		for _, dune in dunes do
			dune.BackgroundColor3 = sand
		end
		for _, crack in cracks do
			crack.BackgroundTransparency = math.clamp(life * 1.6, 0, 1)
		end
		for _, tuft in tufts do
			local up = life >= tuft.at
			if up ~= tuft.up then
				tuft.up = up
				if animate and up and not player:GetAttribute("ReducedEffects") then
					TweenService:Create(tuft.scale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				else
					tuft.scale.Scale = if up then 1 else 0
				end
			end
		end
	end
	workspace:GetAttributeChangedSignal("DesertGreen"):Connect(function()
		refresh(true)
	end)
	refresh(false)
end

-- The ambience gets a lighter bass cut too (owner's list: less bass).
task.spawn(function()
	local ambience = game:GetService("SoundService"):WaitForChild("Ambience", 30)
	if ambience and not ambience:FindFirstChild("Brighter") then
		new("EqualizerSoundEffect", { Name = "Brighter", LowGain = -6, MidGain = 0, HighGain = 1 }, ambience)
	end
end)

buildFeel()
buildFlair()
buildWaterDrop()
buildDesertBar()
buildSettings()
buildStats()
buildMap()
buildRobux()
buildMenu()
wireScreens()
buildTitle()
