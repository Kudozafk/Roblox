# TitleScreen_V1: edits to shared scripts

The full files are not saved here: in Studio they also hold work that the owner has not approved yet (HUD redesign, phone pass, tutorial).
Each block below is the exact difference made by this work.

## StarterPlayer.StarterPlayerScripts.UI.GameUI (title screen)
```diff
@@ -3111,26 +3165,57 @@
 	camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
 	fit()
+	-- (2026-12-27, owner: "fix the main menu hud to match the hud of the game") the logo sign and both buttons wear the
+	-- in-game HUD's look: the hotbar's deep green panels with glowing leaf edges and its vines (HotbarTheme), the
+	-- restoration bar's sand, dunes and grass, and the HUD's own lettering. No studs.
+	local Theme = require(game:GetService("ReplicatedStorage").Shared:WaitForChild("Kits"):WaitForChild("Items"):WaitForChild("HotbarTheme"))
+	local LEAF, PALE, INK_GREEN = Theme.Colors.leaf, Theme.Colors.pale, Theme.Colors.ink
 	local logo = new("Frame", { Name = "Logo", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 40), Size = UDim2.fromOffset(1100, 470) }, canvas)
-	local SAND, SAND_DARK, SAND_RIM = rgb(250, 204, 100), rgb(214, 150, 56), rgb(110, 62, 18)
-	local banner = new("Frame", { Name = "Banner", BackgroundColor3 = SAND, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, -30, 0, 10), Size = UDim2.fromOffset(740, 112), Rotation = -4 }, logo)
-	round(banner, 20)
-	edge(banner, SAND_RIM, 7)
-	local underside = new("Frame", { BackgroundColor3 = SAND_DARK, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 26) }, banner)
-	round(underside, 20)
-	studs(banner, false)
-	local bannerText = text(banner, "MAKE THE DESERT", 74, { Name = "Line1", TextWrapped = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -4), Size = UDim2.new(1, -20, 0, 84), ZIndex = 3 })
-	bannerText:FindFirstChildOfClass("UIStroke").Color = SAND_RIM
+	-- the hotbar's vine picture at both ends (the right one mirrored), hanging a little outside
+	local function vines(parent, h, out)
+		for side = 1, 2 do
+			new("ImageLabel", {
+				Name = "Vine" .. side, BackgroundTransparency = 1, Image = Theme.Images.Vine, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 4,
+				Position = UDim2.new(side - 1, if side == 1 then out else -out, 0.5, 0), Size = UDim2.fromOffset(h / 2, h),
+				ImageRectOffset = Vector2.new(if side == 1 then 0 else 256, 0), ImageRectSize = Vector2.new(if side == 1 then 256 else -256, 512),
+			}, parent)
+		end
+	end
+	-- the sign: the restoration bar's sand, with dunes along its foot and tufts of new grass
+	local SAND, SAND_DARK = rgb(226, 190, 124), rgb(160, 118, 64)
+	local banner = new("Frame", { Name = "Banner", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, -30, 0, 14), Size = UDim2.fromOffset(760, 116), Rotation = -3 }, logo)
+	Theme.fitPanel(Theme.panel(banner, {}), 0.62)
+	local sand = new("CanvasGroup", { Name = "Sand", BackgroundColor3 = SAND, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -28, 1, -28), ZIndex = 1 }, banner)
+	round(sand, 14)
+	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, rgb(214, 200, 180)) }, sand)
+	for _, d in { { 40, 150, 26 }, { 190, 210, 36 }, { 380, 170, 24 }, { 560, 220, 38 }, { 720, 140, 26 } } do
+		round(new("Frame", { BackgroundColor3 = SAND_DARK, BackgroundTransparency = 0.55, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, d[1], 1, 4), Size = UDim2.fromOffset(d[2], d[3] * 2) }, sand), d[3] * 2)
+	end
+	for index, spot in { { 26, 10 }, { 92, 12 }, { 676, 12 }, { 734, 10 } } do
+		local tuft = new("Frame", { Name = "Tuft", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(spot[1], spot[2]), Size = UDim2.fromOffset(34, 34), ZIndex = 5 }, banner)
+		for blade, angle in { -26, 0, 24 } do
+			round(new("Frame", { BackgroundColor3 = if blade == 2 then rgb(134, 220, 74) else rgb(62, 140, 40), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, (blade - 2) * 6, 1, 0), Size = UDim2.fromOffset(7, if blade == 2 then 30 else 22), Rotation = angle, ZIndex = 5 }, tuft), 4)
+		end
+		if index % 2 == 0 then
+			local flower = new("Frame", { BackgroundColor3 = if index == 2 then rgb(255, 214, 70) else rgb(240, 120, 170), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.05), Size = UDim2.fromOffset(14, 14), ZIndex = 6 }, tuft)
+			round(flower, 7)
+			edge(flower, rgb(120, 70, 30), 2)
+		end
+	end
+	local bannerText = text(banner, "MAKE THE DESERT", 74, { Name = "Line1", TextWrapped = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -20, 0, 84), ZIndex = 3 })
+	bannerText:FindFirstChildOfClass("UIStroke").Color = rgb(92, 54, 22)
 	bannerText:FindFirstChildOfClass("UIStroke").Thickness = 6
 
-	local word = new("Frame", { Name = "Word", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, -60, 0, 128), Size = UDim2.fromOffset(760, 250) }, logo)
+	vines(banner, 196, 12)
+
+	-- GREEN in one family: from the restoration bar's fresh green up to the leaf edge's yellow-green, water in the middle
+	local word = new("Frame", { Name = "Word", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, -60, 0, 134), Size = UDim2.fromOffset(760, 250) }, logo)
 	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, -4), SortOrder = Enum.SortOrder.LayoutOrder }, word)
 	local LETTERS = {
-		{ "G", 160, rgb(52, 210, 70), -7 },
-		{ "R", 146, rgb(150, 226, 40), 5 },
-		{ "E", 132, rgb(255, 204, 30), -4 },
-		{ "E", 132, rgb(40, 190, 240), 6 },
-		{ "N", 160, rgb(30, 168, 96), -5 },
+		{ "G", 160, rgb(150, 238, 84), -6 },
+		{ "R", 146, rgb(126, 224, 76), 4 },
+		{ "E", 132, rgb(104, 208, 70), -3 },
+		{ "E", 132, rgb(126, 224, 76), 5 },
+		{ "N", 160, rgb(150, 238, 84), -4 },
 	}
-	local OUTLINE = rgb(16, 52, 24)
 	for index, letter in LETTERS do
 		local holder = new("Frame", { Name = "Letter" .. index, BackgroundTransparency = 1, Size = UDim2.fromOffset(letter[2], 250), LayoutOrder = index }, word)
@@ -3138,11 +3223,11 @@
 		local bob = new("Frame", { Name = "Bob", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(letter[2] / 2, 125), Rotation = letter[4] }, holder)
 		new("UIScale", { Scale = 2 }, bob)
-		local under = text(bob, letter[1], 100, { Name = "Under", TextColor3 = OUTLINE, TextWrapped = false, Position = UDim2.fromOffset(3, 7), Size = UDim2.fromScale(1, 1) })
-		under:FindFirstChildOfClass("UIStroke").Color = OUTLINE
+		local under = text(bob, letter[1], 100, { Name = "Under", TextColor3 = INK_GREEN, TextWrapped = false, Position = UDim2.fromOffset(3, 7), Size = UDim2.fromScale(1, 1) })
+		under:FindFirstChildOfClass("UIStroke").Color = INK_GREEN
 		under:FindFirstChildOfClass("UIStroke").Thickness = 5
 		local face = text(bob, letter[1], 100, { Name = "Face", TextColor3 = letter[3], TextWrapped = false, Size = UDim2.fromScale(1, 1) })
-		face:FindFirstChildOfClass("UIStroke").Color = OUTLINE
+		face:FindFirstChildOfClass("UIStroke").Color = INK_GREEN
 		face:FindFirstChildOfClass("UIStroke").Thickness = 5
-		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, rgb(200, 200, 200)) }, face)
+		new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.45, WHITE), ColorSequenceKeypoint.new(1, rgb(120, 190, 120)) }) }, face)
 		-- A gentle bounce, each letter a beat after the last.
 		task.delay(index * 0.14, function()
@@ -3152,9 +3237,26 @@
 	cactusIcon(logo, 210, { Name = "Cactus", AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0.5, 280, 0, 156), Rotation = 10 })
 	local buttons = new("Frame", { Name = "Buttons", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 540), Size = UDim2.fromOffset(480, 230) }, canvas)
-	new("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 20) }, buttons)
-	local play = blockButton(buttons, "PLAY", 460, 110, GREEN, GREEN_RIM, nil, 70)
-	play.Name = "Play"
-	local settings = blockButton(buttons, "SETTINGS", 460, 90, BLUE, BLUE_RIM, ICONS.Settings, 44)
-	settings.Name = "Settings"
+	new("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 24) }, buttons)
+	-- a button cut from the hotbar: its panel, a glowing leaf rim that brightens under the pointer, white lettering
+	local function leafButton(name, label, w, h, size, iconId, lit)
+		local b = tapTarget(buttons, w, h)
+		b.Name = name
+		b.BackgroundTransparency = 1
+		Theme.fitPanel(Theme.panel(b, { Name = "Panel" }), if h > 100 then 0.62 else 0.5)
+		local shine = new("Frame", { Name = "Shine", BackgroundColor3 = if lit then rgb(74, 176, 52) else rgb(20, 78, 46), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -26, 1, -26), ZIndex = 1 }, b)
+		round(shine, 14)
+		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(if lit then rgb(255, 255, 255) else rgb(235, 255, 235), if lit then rgb(120, 170, 120) else rgb(120, 150, 130)) }, shine)
+		edge(shine, if lit then LEAF else Theme.Colors.edge, 3)
+		if iconId then
+			icon(b, iconId, h - 40, { Name = "Icon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 34, 0.5, 0), ZIndex = 3 })
+		end
+		local words = text(b, label, size, { Name = "Label", TextWrapped = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, if iconId then 26 else 0, 0.5, 0), Size = UDim2.new(1, -80, 0, size + 8), ZIndex = 3 })
+		words:FindFirstChildOfClass("UIStroke").Color = INK_GREEN
+		vines(b, h * 1.5, 8)
+		pressable(b)
+		return b
+	end
+	local play = leafButton("Play", "PLAY", 470, 116, 70, nil, true)
+	local settings = leafButton("Settings", "SETTINGS", 470, 92, 44, ICONS.Settings, false)
 	local hint = text(canvas, "Restore the desert, one drop at a time.", 30, { Name = "Hint", TextColor3 = MIST, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -30), Size = UDim2.fromOffset(1100, 40) })
 	-- The all-time total, once the server has read it.
```

## StarterPlayer.StarterPlayerScripts.UI.GameUI (UIEvents)
```diff
@@ -3368,5 +3470,7 @@
 		end
 	end)
-	local events = playerGui:FindFirstChild("UIEvents") or new("Folder", { Name = "UIEvents" }, playerGui)
+	-- (2026-12-27) an empty ScreenGui, not a Folder: a respawn clears folders out of PlayerGui, and after the first death the
+	-- villager could not open his book any more
+	local events = playerGui:FindFirstChild("UIEvents") or new("ScreenGui", { Name = "UIEvents", ResetOnSpawn = false }, playerGui)
 	local open = events:FindFirstChild("Open") or new("BindableEvent", { Name = "Open" }, events)
 	local _editHud = events:FindFirstChild("EditHud") or new("BindableEvent", { Name = "EditHud" }, events)
```
