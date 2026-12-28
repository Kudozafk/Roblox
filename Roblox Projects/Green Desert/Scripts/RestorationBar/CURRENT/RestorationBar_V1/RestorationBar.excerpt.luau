-- Top-centre: sprout, wide green restoration bar with the percentage, and the next milestone under it.
local greenBar = new("Frame", { Name = "DesertGreenBar", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 20), Size = UDim2.fromOffset(700, 130) }, root)
-- (2026-12-27, owner: "fix the hud for the restoration") the bar wears the hotbar's look: a leaf panel with vines
-- (drawn by buildDesertBar), the cactus in a hotbar slot, and a strip of sand that turns green from the left.
text(greenBar, "Desert Restoration", 24, { Name = "Caption", TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(112, 19), Size = UDim2.fromOffset(552, 28), ZIndex = 5 })
cactusIcon(new("ImageLabel", { Name = "Sprout", BackgroundTransparency = 1, Position = UDim2.fromOffset(4, 6), Size = UDim2.fromOffset(100, 100), ZIndex = 5 }, greenBar), 60, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.49), ZIndex = 6 })
local greenTrack, greenFill = bar(greenBar, 552, 40, 0)
greenTrack.Name = "Track"
greenTrack.Position = UDim2.fromOffset(112, 50)
greenTrack.ZIndex = 3
greenFill.Name = "Fill"
greenFill.ZIndex = 2
local greenLabel = text(greenTrack, "", 30, { Name = "Percent", TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), ZIndex = 5 })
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

-- ---------- GameUI lines 3792 to 3878 (called at the end of the script: buildDesertBar()) ----------

-- ===== The desert restoration bar (owner's list, 2026-11-27; new look 2026-12-27): the hotbar's leaf panel and vines hold
-- a strip of cracked, sun-baked sand. As the desert is restored the strip turns green from the left, the cracks close, and
-- grass tufts and flowers sprout along the panel's top edge one by one, on a log scale (the first tenths of a percent
-- already show; the last tufts take the whole map).
local function buildDesertBar()
	local Theme = require(game:GetService("ReplicatedStorage").Shared:WaitForChild("Kits"):WaitForChild("Items"):WaitForChild("HotbarTheme"))
	local SAND, SAND_DARK = rgb(232, 198, 134), rgb(160, 118, 64)
	local BLADE, BLADE_DARK = rgb(134, 232, 74), rgb(60, 156, 48)
	local FLOWERS = { rgb(255, 214, 70), rgb(250, 250, 245), rgb(240, 120, 170), rgb(160, 110, 220), rgb(250, 140, 60) }
	local FW, FH, TW = 642, 92, 552
	local frame = new("Frame", { Name = "DesertFrame", BackgroundTransparency = 1, Position = UDim2.fromOffset(44, 10), Size = UDim2.fromOffset(FW, FH), ZIndex = 1 }, greenBar)
	Theme.fitPanel(Theme.panel(frame, {}), 0.5)
	-- a vine at the right end, like the hotbar's; the cactus slot covers the left end
	new("ImageLabel", {
		Name = "Vine", BackgroundTransparency = 1, Image = Theme.Images.Vine, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 4,
		Position = UDim2.new(1, -2, 0.5, 0), Size = UDim2.fromOffset(56, 112), ImageRectOffset = Vector2.new(256, 0), ImageRectSize = Vector2.new(-256, 512),
	}, frame)
	local slot = greenBar:FindFirstChild("Sprout")
	if slot then
		slot.Image = Theme.Images.Selected
	end
	-- the strip of sand
	greenTrack.BackgroundColor3 = SAND
	local corner = greenTrack:FindFirstChildOfClass("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	greenFill:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 12)
	local rim = greenTrack:FindFirstChildOfClass("UIStroke")
	rim.Color, rim.Thickness = Theme.Colors.ink, 3
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(255, 255, 255), rgb(206, 186, 160)) }, greenTrack)
	greenFill:FindFirstChildOfClass("UIGradient").Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(190, 250, 110)), ColorSequenceKeypoint.new(0.45, rgb(98, 212, 62)), ColorSequenceKeypoint.new(1, rgb(38, 150, 44)) })
	-- cracks in the sand, and a fine mark at every quarter
	local cracks = {}
	for _, c in { { 70, 12, 20, 35 }, { 84, 24, 14, -50 }, { 168, 26, 22, -20 }, { 181, 14, 12, 60 }, { 330, 13, 20, 24 }, { 344, 25, 14, -46 }, { 405, 28, 18, 14 }, { 470, 13, 22, -30 }, { 486, 24, 12, 52 }, { 528, 27, 14, -24 } } do
		table.insert(cracks, new("Frame", { BackgroundColor3 = SAND_DARK, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(c[1], c[2]), Size = UDim2.fromOffset(c[3], 2), Rotation = c[4], ZIndex = 1 }, greenTrack))
	end
	for quarter = 1, 3 do
		new("Frame", { Name = "Quarter", BackgroundColor3 = Theme.Colors.ink, BackgroundTransparency = 0.55, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(quarter / 4, 1), Size = UDim2.fromOffset(2, 9), ZIndex = 3 }, greenTrack)
	end
	-- grass tufts (some with a flower) along the panel's top edge
	local spots = {}
	for x = 74, FW - 40, 34 do
		table.insert(spots, x)
	end
	local rng = Random.new(7)
	for index = #spots, 2, -1 do
		local j = rng:NextInteger(1, index)
		spots[index], spots[j] = spots[j], spots[index]
	end
	local tufts = {}
	for index, x in spots do
		local tuft = new("Frame", { Name = "Tuft", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(x, 3), Size = UDim2.fromOffset(20, 18), ZIndex = 2 }, frame)
		local grow = new("UIScale", { Scale = 0 }, tuft)
		for b, angle in { -26, 0, 24 } do
			local blade = new("Frame", { BackgroundColor3 = if b == 2 then BLADE else BLADE_DARK, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, (b - 2) * 4, 1, 0), Size = UDim2.fromOffset(4, if b == 2 then 15 else 11), Rotation = angle, ZIndex = 2 }, tuft)
			round(blade, 2)
		end
		if index % 3 == 0 then
			local flower = new("Frame", { BackgroundColor3 = FLOWERS[index % #FLOWERS + 1], BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(9, 9), ZIndex = 3 }, tuft)
			round(flower, 5)
			edge(flower, Theme.Colors.ink, 1)
		end
		tufts[index] = { scale = grow, at = index / (#spots + 1), up = false }
	end
	local LOG = math.log10(1001)
	local function refresh(animate)
		local fraction = math.clamp(tonumber(workspace:GetAttribute("DesertGreen")) or 0, 0, 1)
		local life = math.clamp(math.log10(1 + fraction * 1000) / LOG, 0, 1)
		for index, crack in cracks do
			crack.BackgroundTransparency = math.clamp(life * 1.5 - (index % 3) * 0.12, 0, 1)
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
