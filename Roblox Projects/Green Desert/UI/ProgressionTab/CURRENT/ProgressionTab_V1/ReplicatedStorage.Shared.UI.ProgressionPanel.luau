-- ProgressionPanel (2027-01-01, owner: "replacing the setting tab up there will be a progression tab ... that will show the progression
-- progress from 5% to 100% the one where you get the cape and rewards"): the way of the whole desert, from bare sand to green, as one
-- long valley to scroll along. It was painted twice in Blender, dry and alive; the living one is laid over the dry one as far as the
-- world is restored (workspace attribute DesertGreen). Twenty stops stand on its path, one every 5%: six of them give the rewards of
-- Shared.Milestones (15, 25, 35, 50, 75 and 100%, where the Legendary Water Cloak waits). Under it, the stop you picked in full.
-- Built from GameUI's pieces (passed in as `kit`). Opened with the button at the top right, U, or Menu > Progression. It only shows;
-- the rewards come by themselves (ServerScriptService.Milestones).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Milestones = require(ReplicatedStorage.Shared:WaitForChild("Milestones"))
local Gear = require(ReplicatedStorage.Shared:WaitForChild("Gear"):WaitForChild("GearConfig"))
local player = Players.LocalPlayer
local rgb = Color3.fromRGB

local Panel = {}

local DRY = { "rbxassetid://124765004845448", "rbxassetid://87394142262632", "rbxassetid://132172263671817" }
local ALIVE = { "rbxassetid://128732217048377", "rbxassetid://103064394858963", "rbxassetid://86231596287181" }
local MARKS = "rbxassetid://129584685279911" -- four pictures of 512: a big stop reached and ahead, a small one reached and ahead
local MARK = { StopOn = Vector2.new(0, 0), StopOff = Vector2.new(512, 0), DotOn = Vector2.new(0, 512), DotOff = Vector2.new(512, 512) }
-- where the stops are on the path, 5% to 100%, as shares of the picture (written down by the Blender script)
local PATH = {
	{ 0.0433, 0.7545 }, { 0.0914, 0.7827 }, { 0.1395, 0.8113 }, { 0.1875, 0.8147 }, { 0.2356, 0.7785 },
	{ 0.2837, 0.7581 }, { 0.3318, 0.7730 }, { 0.3798, 0.8093 }, { 0.4279, 0.8160 }, { 0.4760, 0.7869 },
	{ 0.5240, 0.7587 }, { 0.5721, 0.7675 }, { 0.6202, 0.8039 }, { 0.6682, 0.8171 }, { 0.7163, 0.7952 },
	{ 0.7644, 0.7598 }, { 0.8125, 0.7651 }, { 0.8605, 0.7945 }, { 0.9086, 0.8211 }, { 0.9567, 0.7977 },
}
-- what the land says at the stops without a reward
local WORDS = {
	[5] = { "First Sprouts", "A few brave blades of grass push through the sand." },
	[10] = { "A Patch of Hope", "From high up you can already see the green." },
	[20] = { "Flowers Return", "The first blossoms open and the bees find them." },
	[30] = { "Deep Roots", "The roots hold the sand now. It no longer blows away." },
	[40] = { "Birdsong", "Birds are circling over the young trees." },
	[45] = { "Almost Half", "More and more of the map turns from gold to green." },
	[55] = { "Past the Middle", "From here on there is more meadow than sand." },
	[60] = { "Cool Shade", "The palms throw shade. Even the noon heat feels softer." },
	[65] = { "Clear Water", "The pools stay full all day long." },
	[70] = { "Wide Meadows", "You can walk for minutes without touching sand." },
	[80] = { "A Living Valley", "Only the far corners are still dry." },
	[85] = { "The Last Dunes", "The desert is hiding in its last few dunes." },
	[90] = { "Nearly There", "Look for the dry spots that are left. Scout Goggles help!" },
	[95] = { "One Last Push", "A handful of sand stands between you and a green desert." },
}

function Panel.build(kit)
	local new, text, icon, round, edge = kit.new, kit.text, kit.icon, kit.round, kit.edge
	local C, ICONS, fx = kit.colors, kit.ICONS, kit.fx
	local LEFT, RIGHT, CENTRE = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center
	local MIDDLE = Vector2.new(0.5, 0.5)
	local content, wrap = kit.panel(kit.gui, "Progression", 1100, 640, { icon = ICONS.Progress, tallest = 640 })
	wrap.Name = "ProgressionPanel"
	fx.wraps.Progression = wrap
	local W, H = 1060, 500 -- the room inside
	local function words(parent, str, size, x, y, w, props)
		local label = text(parent, str, size, { TextWrapped = false, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, size + 8), ZIndex = 6 })
		for key, value in props or {} do
			label[key] = value
		end
		return label
	end
	local function picture(name)
		return if name == "Cloak" then Gear.Cloak.Icon else "rbxassetid://" .. (ICONS[name] or ICONS.Gift)
	end
	local function green()
		return math.clamp((tonumber(workspace:GetAttribute("DesertGreen")) or 0) * 100, 0, 100)
	end
	local function percentWords(p)
		if p >= 100 then
			return "100%"
		end
		return string.format(if p < 1 then "%.2f%%" else "%.1f%%", math.floor(p * 100) / 100)
	end

	-- ---------- the line above: how far it is, and what comes next ----------
	local head = kit.soilCard(content, W, 82)
	head.Position = UDim2.fromOffset(0, 0)
	local now = words(head, "", 54, 20, 8, 250, { TextColor3 = C.GRASS_LIGHT })
	words(head, "of the desert is green", 24, 22, 54, 270, { TextColor3 = C.MIST })
	local nextIcon = icon(head, ICONS.Gift, 66, { Position = UDim2.fromOffset(300, 8), ZIndex = 6 })
	local nextName = words(head, "", 34, 380, 8, 470, { TextColor3 = C.GOLD })
	local nextAway = words(head, "", 26, 380, 46, 470, { TextColor3 = C.MIST })
	local got = words(head, "", 34, W - 250, 8, 230, { TextXAlignment = RIGHT })
	words(head, "rewards reached", 24, W - 250, 48, 230, { TextXAlignment = RIGHT, TextColor3 = C.MIST })

	-- ---------- the valley ----------
	local VH, TILE = 282, 564 -- a picture of 1024 x 512, shown 564 x 282
	local LONG = TILE * 3
	local frame = new("Frame", { Name = "Valley", BackgroundColor3 = C.SOIL, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 94), Size = UDim2.fromOffset(W, VH), ZIndex = 3 }, content)
	round(frame, 6)
	edge(frame, C.SOIL_RIM, 5)
	local view = new("ScrollingFrame", {
		Name = "View", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.fromOffset(LONG, 0), ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 10, ScrollBarImageColor3 = C.GRASS_LIGHT, ElasticBehavior = Enum.ElasticBehavior.Never, ZIndex = 3,
	}, frame)
	local living = {}
	for i = 1, 3 do
		new("ImageLabel", { Name = "Dry", BackgroundTransparency = 1, Image = DRY[i], Position = UDim2.fromOffset((i - 1) * TILE, 0), Size = UDim2.fromOffset(TILE, VH), ZIndex = 3 }, view)
		local tile = new("ImageLabel", { Name = "Alive", BackgroundTransparency = 1, Image = ALIVE[i], Position = UDim2.fromOffset((i - 1) * TILE, 0), Size = UDim2.fromOffset(TILE, VH), ZIndex = 4 }, view)
		living[i] = { tile = tile, fade = new("UIGradient", {}, tile) }
	end
	-- the picture's x for a percentage: along the path, from the left edge at 0
	local function xAt(p)
		local k = p / 5
		if k < 1 then
			return PATH[1][1] * k * LONG
		end
		local i = math.clamp(math.floor(k), 1, 20)
		local a, b = PATH[i], PATH[math.min(i + 1, 20)]
		return (a[1] + (b[1] - a[1]) * (k - i)) * LONG
	end
	local function yAt(p)
		local k = math.clamp(p / 5, 1, 20)
		local i = math.floor(k)
		local a, b = PATH[i], PATH[math.min(i + 1, 20)]
		return (a[2] + (b[2] - a[2]) * (k - i)) * VH
	end
	local SOFT = 46 -- how wide the edge between alive and dry is
	local function paint(x)
		for i, item in living do
			local from, to = (i - 1) * TILE, i * TILE
			item.tile.Visible = x > from
			if x - SOFT >= to then
				item.fade.Transparency = NumberSequence.new(0)
			elseif x > from then
				local a, b = math.clamp((x - SOFT - from) / TILE, 0, 1), math.clamp((x - from) / TILE, 0.002, 1)
				local function clear(t) -- how see-through it is at t
					return math.clamp((from + t * TILE - (x - SOFT)) / SOFT, 0, 1)
				end
				local list = { NumberSequenceKeypoint.new(0, clear(0)) }
				if a > 0.001 and a < 0.998 then
					table.insert(list, NumberSequenceKeypoint.new(a, clear(a)))
				end
				if b > a + 0.001 and b < 0.999 then
					table.insert(list, NumberSequenceKeypoint.new(b, clear(b)))
				end
				table.insert(list, NumberSequenceKeypoint.new(1, clear(1)))
				item.fade.Transparency = NumberSequence.new(list)
			end
		end
	end

	-- ---------- the stops ----------
	local stops, chosen = {}, nil
	local choose
	for i = 1, 20 do
		local at = i * 5
		local reward = Milestones.at(at)
		local last = at == 100
		local size = if last then 112 elseif reward then 88 else 38
		local x, y = PATH[i][1] * LONG, PATH[i][2] * VH
		local stop = { at = at, reward = reward, size = size }
		if reward then -- it stands over the path, on a post
			local post = new("Frame", { Name = "Post", BackgroundColor3 = rgb(112, 66, 32), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(9, if last then 46 else 52), ZIndex = 5 }, view)
			edge(post, rgb(40, 20, 8), 3)
			y -= (if last then 40 else 46) + size / 2
		end
		local button = new("ImageButton", { Name = `Stop{at}`, AutoButtonColor = false, BackgroundTransparency = 1, AnchorPoint = MIDDLE, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size), Image = MARKS, ImageRectSize = Vector2.new(512, 512), ZIndex = 7 }, view)
		local glow = new("ImageLabel", { Name = "Glow", BackgroundTransparency = 1, Image = Gear.Lantern.Glow, ImageColor3 = if reward then reward.color else C.GRASS_LIGHT, AnchorPoint = MIDDLE, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size * 2.2, size * 2.2), ImageTransparency = 1, ZIndex = 6 }, view)
		local scale = new("UIScale", {}, button)
		stop.button, stop.scale, stop.glow = button, scale, glow
		if reward then
			local show = reward.rewards[#reward.rewards]
			stop.picture = new("ImageLabel", { BackgroundTransparency = 1, Image = picture(show[1]), ScaleType = Enum.ScaleType.Fit, AnchorPoint = MIDDLE, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.62, 0.62), ZIndex = 8 }, button)
			stop.tick = icon(button, ICONS.Checkmark, size * 0.36, { AnchorPoint = MIDDLE, Position = UDim2.fromScale(0.86, 0.16), Visible = false, ZIndex = 9 })
		end
		stop.label = text(view, `{at}%`, if reward then 28 else 24, { TextWrapped = false, TextXAlignment = CENTRE, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(x, PATH[i][2] * VH + (if reward then 2 else 17)), Size = UDim2.fromOffset(80, 30), ZIndex = 8 })
		-- a finger needs more room than the small stones
		if not reward then
			local tap = new("TextButton", { Text = "", BackgroundTransparency = 1, AnchorPoint = MIDDLE, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(74, 84), ZIndex = 9 }, button)
			tap.MouseButton1Click:Connect(function()
				fx.sound("ShopOpen")
				choose(stop)
			end)
		end
		button.MouseButton1Click:Connect(function()
			fx.sound("ShopOpen")
			choose(stop)
		end)
		button.MouseEnter:Connect(function()
			stop.over = true
		end)
		button.MouseLeave:Connect(function()
			stop.over = false
		end)
		stops[i] = stop
	end
	-- you are here
	local here = icon(view, ICONS.LocationPin, 62, { Name = "Here", AnchorPoint = Vector2.new(0.5, 1), ZIndex = 10 })

	-- ---------- the chosen stop in full ----------
	local card, rim = kit.soilCard(content, W, 112)
	card.Position = UDim2.fromOffset(0, 388)
	local medal = new("ImageLabel", { BackgroundTransparency = 1, Image = MARKS, ImageRectSize = Vector2.new(512, 512), Position = UDim2.fromOffset(10, 6), Size = UDim2.fromOffset(100, 100), ZIndex = 5 }, card)
	local medalArt = new("ImageLabel", { BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, AnchorPoint = MIDDLE, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.62, 0.62), ZIndex = 6 }, medal)
	local name = words(card, "", 36, 124, 8, 440)
	local says = text(card, "", 25, { TextColor3 = C.MIST, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(124, 50), Size = UDim2.fromOffset(410, 56), ZIndex = 6 })
	local status = words(card, "", 26, 560, 8, W - 576, { TextXAlignment = RIGHT })
	local tiles = {}
	for i = 1, 2 do
		local tile = new("Frame", { BackgroundColor3 = rgb(38, 18, 8), BorderSizePixel = 0, Position = UDim2.fromOffset(0, 42), Size = UDim2.fromOffset(300, 62), ZIndex = 5 }, card)
		round(tile, 8)
		local line = edge(tile, C.SOIL_RIM, 3)
		tiles[i] = {
			tile = tile, line = line,
			art = new("ImageLabel", { BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Position = UDim2.fromOffset(6, 5), Size = UDim2.fromOffset(52, 52), ZIndex = 6 }, tile),
			name = words(tile, "", 24, 64, 3, 230), time = words(tile, "", 22, 64, 32, 230, { TextColor3 = C.GRASS_LIGHT }),
		}
	end

	local function effectOf(reward) -- the timed effect of a stop that still runs for me
		for key in reward and reward.give or {} do
			local left = Milestones.left(player, key)
			if left > 0 then
				return left
			end
		end
		return 0
	end
	local function showCard()
		local stop = chosen
		if not stop then
			return
		end
		local p = green()
		local reached = p >= stop.at
		local reward = stop.reward
		medal.ImageRectOffset = MARK[if reward then (if reached then "StopOn" else "StopOff") else (if reached then "DotOn" else "DotOff")]
		medalArt.Visible = reward ~= nil
		rim.Color = if reached then C.GREEN elseif reward then reward.color else C.SOIL_RIM
		local left = effectOf(reward)
		if left > 0 then
			status.Text, status.TextColor3 = string.format("Running: %d:%02d left", left // 60, left % 60), C.GRASS_LIGHT
		elseif reached then
			status.Text, status.TextColor3 = "Reached!", C.GREEN
		else
			status.Text, status.TextColor3 = `{percentWords(stop.at - p)} to go`, C.GOLD
		end
		if reward then
			name.Text, says.Text = `{stop.at}%: ` .. (if stop.at == 100 then "A Green Desert" else `{reward.rewards[1][2]}`), if stop.at == 100 and not reached then `Did {math.floor(Milestones.Share * 100 + 0.5)}% of it yourself, or is it your own desert? Then the cloak is yours.` else reward.line
			medalArt.Image = picture(reward.rewards[#reward.rewards][1])
		else
			name.Text, says.Text = `{stop.at}%: {WORDS[stop.at][1]}`, WORDS[stop.at][2]
		end
		local many = if reward then #reward.rewards else 0
		for i, item in tiles do
			local give = reward and reward.rewards[i]
			item.tile.Visible = give ~= nil
			if give then
				local wide = if many == 1 then 420 elseif i == 1 then 196 else 312
				item.tile.Size = UDim2.fromOffset(wide, 62)
				item.tile.Position = UDim2.fromOffset(W - 16 - wide - (if many == 2 and i == 1 then 320 else 0), 42)
				item.art.Image = picture(give[1])
				item.name.Text, item.time.Text = give[2], give[3]
				item.name.Size, item.time.Size = UDim2.fromOffset(wide - 70, 32), UDim2.fromOffset(wide - 70, 30)
				item.line.Color = if give[1] == "Cloak" then C.GOLD else C.SOIL_RIM
			end
		end
		says.Size = UDim2.fromOffset(if many == 0 then W - 150 else 410, 56)
	end
	function choose(stop)
		chosen = stop
		showCard()
	end

	local shownAt = -1 -- what is painted now
	local function refresh()
		local p = green()
		now.Text = percentWords(p)
		local count, total, coming = 0, 0, nil
		for _, stop in stops do
			local reached = p >= stop.at
			stop.button.ImageRectOffset = MARK[if stop.reward then (if reached then "StopOn" else "StopOff") else (if reached then "DotOn" else "DotOff")]
			if stop.reward then
				total += 1
				count += if reached then 1 else 0
				stop.tick.Visible = reached
				stop.picture.ImageColor3 = if reached or stop.at == 100 then rgb(255, 255, 255) else rgb(205, 190, 170)
				if not reached and not coming then
					coming = stop
				end
			end
			stop.label.TextColor3 = if reached then C.GRASS_LIGHT elseif stop == coming then C.GOLD else C.WHITE
		end
		got.Text = `{count} of {total}`
		if coming then
			local show = coming.reward.rewards[#coming.reward.rewards]
			nextIcon.Image = picture(show[1])
			nextName.Text, nextAway.Text = `Next: {show[2]}`, `at {coming.at}%, {percentWords(coming.at - p)} to go`
		else
			nextIcon.Image = picture("Crown")
			nextName.Text, nextAway.Text = "Every stop is reached!", "The desert is green. You did it."
		end
		showCard()
		return coming, p
	end

	-- ---------- motion, only while it is open ----------
	local t, grown = 0, 0
	local second = 0
	RunService.RenderStepped:Connect(function(dt)
		if not wrap.Visible then
			return
		end
		t += dt
		second += dt
		if second > 0.5 then
			second = 0
			refresh()
		end
		local calm = player:GetAttribute("ReducedEffects") == true
		local p = green()
		-- the green runs along the valley when the panel opens, and follows the world after that
		grown = if calm then p else grown + (p - grown) * (1 - math.exp(-dt * 3.2))
		if math.abs(grown - shownAt) > 0.004 then
			shownAt = grown
			local x = xAt(grown)
			if grown > 95 then -- the last stretch takes the rest of the valley beyond the last stop with it
				x += (LONG + SOFT - xAt(100)) * (grown - 95) / 5
			end
			paint(x)
		end
		here.Position = UDim2.fromOffset(math.clamp(xAt(grown), 24, LONG - 24), yAt(grown) - 4 - (if calm then 0 else math.abs(math.sin(t * 2.6)) * 9))
		here.Visible = grown < 99.5
		for _, stop in stops do
			local want = if stop == chosen then 1.12 elseif stop.over then 1.07 else 1
			stop.scale.Scale += (want - stop.scale.Scale) * (1 - math.exp(-dt * 14))
			local bright = if stop == chosen then 0.25 elseif stop.at == 100 then 0.35 + 0.15 * math.sin(t * 2) else 1
			stop.glow.ImageTransparency = bright
			if stop.at == 100 and not calm then
				stop.picture.Rotation = math.sin(t * 1.7) * 4
			end
		end
	end)
	fx.onOpen[wrap] = function()
		grown, shownAt = 0, -1
		local coming, p = refresh()
		choose(coming or stops[20])
		local target = math.clamp(xAt(p) - W * 0.42, 0, LONG - W)
		view.CanvasPosition = Vector2.new(math.max(0, target - 260), 0)
		TweenService:Create(view, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CanvasPosition = Vector2.new(target, 0) }):Play()
	end

	-- ---------- the button: how far it is, under its picture ----------
	local small = text(kit.button, "", 20, { Name = "Percent", TextWrapped = false, TextXAlignment = CENTRE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, 2), Size = UDim2.fromOffset(74, 24), TextColor3 = C.WHITE, ZIndex = 7 })
	local function showPercent()
		small.Text = `{math.floor(green())}%`
	end
	workspace:GetAttributeChangedSignal("DesertGreen"):Connect(showPercent)
	showPercent()
	return wrap
end

return Panel
