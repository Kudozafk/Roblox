# WellsAndDrones_V1: edits to shared scripts

The full files are not saved here: in Studio they also hold work that the owner has not approved yet (HUD redesign, phone pass, tutorial).
Each block below is the exact difference made by this work.

## ServerScriptService.Water.Shop
```diff
--- before
+++ after
@@ -12,4 +12,6 @@
 local ToolStats = require(ReplicatedStorage.Shared.Water.ToolStats)
 local Gear = require(ReplicatedStorage.Shared.Gear.GearConfig)
+local Helpers = require(ReplicatedStorage.Shared:WaitForChild("Helpers"):WaitForChild("HelperConfig")) -- (2026-12-27) wells and drones
+local HelperServer = require(game:GetService("ServerScriptService"):WaitForChild("Helpers"):WaitForChild("HelperServer"))
 local Tools = require(script.Parent.Tools)
 local Analytics = require(script.Parent.Parent.Analytics)
@@ -97,5 +99,5 @@
 
 local function request(player, action, id, stat)
-	if type(action) ~= "string" or type(id) ~= "string" or not (Config.Tools[id] or Gear.Items[id]) then
+	if type(action) ~= "string" or type(id) ~= "string" or not (Config.Tools[id] or Gear.Items[id] or Helpers.Items[id]) then
 		return
 	end
@@ -105,4 +107,14 @@
 	end
 	lastRequest[player] = now
+	if Helpers.Items[id] then -- (2026-12-27) wells and drones: up to three of each, upgrades shared
+		if not nearMerchant(player) then
+			events.Feedback:FireClient(player, "far")
+		elseif action == "buy" then
+			HelperServer.buy(player, id, events.Feedback)
+		elseif action == "upgrade" then
+			HelperServer.upgrade(player, id, stat, events.Feedback)
+		end
+		return
+	end
 	if Gear.Items[id] then
 		if Gear.owns(player, id) then
```

## ServerScriptService.Water.PlayerData
```diff
--- before
+++ after
@@ -244,5 +244,5 @@
 -- ---------- reading and writing a player ----------
 local function fresh()
-	return { schema = SCHEMA, coins = 0, owns = {}, upgrades = {}, water = {}, stats = {}, areas = {}, pending = {}, codes = {}, worlds = {}, thunderBottles = {}, thunderReceipts = {}, progress = {} }
+	return { schema = SCHEMA, coins = 0, owns = {}, upgrades = {}, water = {}, stats = {}, areas = {}, pending = {}, codes = {}, worlds = {}, thunderBottles = {}, thunderReceipts = {}, progress = {}, helpers = {} }
 end
 
@@ -311,4 +311,6 @@
 	-- (2026-12-06) Progress's record; if it is not in play yet, the saved one is kept as it was loaded
 	data.progress = Progress.snapshot(player) or session.progress or {}
+	-- (2026-12-27) bought wells and drones, and where the wells stand (Shared.Helpers.HelperConfig); their upgrades are in `upgrades`
+	data.helpers = { wells = player:GetAttribute("Count_DesertWell") or 0, drones = player:GetAttribute("Count_WateringDrone") or 0, spots = player:GetAttribute("WellSpots") or "" }
 	data.water = Tools.waterOf(player)
 	data.equipped = Tools.heldId(player)
@@ -363,4 +365,9 @@
 		end
 	end
+	-- (2026-12-27) wells and drones: Helpers.HelperServer builds and launches them when these are set
+	local helpers = if type(data.helpers) == "table" then data.helpers else {}
+	player:SetAttribute("Count_DesertWell", math.clamp(math.floor(tonumber(helpers.wells) or 0), 0, 3))
+	player:SetAttribute("WellSpots", if type(helpers.spots) == "string" then helpers.spots else "")
+	player:SetAttribute("Count_WateringDrone", math.clamp(math.floor(tonumber(helpers.drones) or 0), 0, 3))
 	-- areas saved before rewards were claimed in the journal are in `areas`: their reward was already given
 	for id in data.areas do
@@ -668,4 +675,7 @@
 				end
 			end
+			for _, name in { "Count_DesertWell", "Count_WateringDrone", "WellSpots" } do
+				player:SetAttribute(name, nil)
+			end
 			Areas.forget(player)
 			local wiped = summary(player)
```

## ServerScriptService.Water.Restore
```diff
--- before
+++ after
@@ -547,4 +547,19 @@
 end
 
+-- (2026-12-27, bought wells) The cells within radius of (x, z) still turn green and count, but grow no grass or flowers
+-- (they would stand in the well's water).
+function Restore.keepBare(x, z, radius)
+	for _, zone in zones do
+		for column = math.max(0, math.floor((x - radius - zone.minX) / CELL)), math.min(zone.cols - 1, math.floor((x + radius - zone.minX) / CELL)) do
+			for row = math.max(0, math.floor((z - radius - zone.minZ) / CELL)), math.min(zone.rows - 1, math.floor((z + radius - zone.minZ) / CELL)) do
+				local cx, cz = zone.minX + (column + 0.5) * CELL, zone.minZ + (row + 0.5) * CELL
+				if (cx - x) ^ 2 + (cz - z) ^ 2 <= radius * radius then
+					zone.bare[column * KEY + row] = true
+				end
+			end
+		end
+	end
+end
+
 -- (2026-12-15, tutorial) The centre of the nearest patch to `near` with at least `need` bare land cells within
 -- `radius`, searched up to `search` studs away on a `radius`-sized grid; nil when there is none (or not scanned yet).
```

## ReplicatedStorage.Shared.Water.Refill
```diff
--- before
+++ after
@@ -52,6 +52,7 @@
 	-- (2026-12-06, owner: "hidden spring / hidden basin when found can be used as a refill area") a found hidden
 	-- spring refills anyone within its RefillDistance (14 by default), whether or not its basin holds terrain water
+	-- (2026-12-27) so does a well a player built (Well = true); the third value is the source, for its own refill time
 	for _, source in CollectionService:GetTagged(Config.Tags.Source) do
-		if source:GetAttribute("Hidden") == true and source:GetAttribute("Discovered") == true then
+		if source:GetAttribute("Well") == true or (source:GetAttribute("Hidden") == true and source:GetAttribute("Discovered") == true) then
 			local at = source:GetPivot().Position
 			local distance = tonumber(source:GetAttribute("RefillDistance")) or 14
@@ -59,5 +60,5 @@
 			if flat <= distance + slack and math.abs(at.Y - position.Y) <= 12 + slack then
 				local name = source:GetAttribute("SourceName")
-				return true, if type(name) == "string" then name else "Spring"
+				return true, if type(name) == "string" then name else "Spring", source
 			end
 		end
```

## StarterPlayer.StarterPlayerScripts.Features.RefillPrompt
```diff
--- before
+++ after
@@ -62,8 +62,9 @@
 	if root and humanoid and humanoid.Health > 0 and needsWater(character) then
 		local feet = root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
-		local near, name = Refill.near(feet, 0, { character, holder, workspace:FindFirstChild("AimRing") })
+		local near, name, source = Refill.near(feet, 0, { character, holder, workspace:FindFirstChild("AimRing") })
 		if near then
 			show = true
 			prompt.ObjectText = name or "Water"
+			prompt.HoldDuration = Config.RefillSeconds * (source and tonumber(source:GetAttribute("HoldShare")) or 1) -- (2026-12-27) a well's Flow upgrade
 			holder.CFrame = CFrame.new(root.Position + root.CFrame.LookVector * 2)
 		end
```

## StarterPlayer.StarterPlayerScripts.UI.GameUI (the merchant's book)
```diff
@@ -1082,8 +1082,17 @@
 		table.insert(WARES, gearId)
 	end
+	-- (2026-12-27) wells and drones (Shared.Helpers.HelperConfig): up to three of each, every one dearer; their upgrades
+	-- are shared by all of them and use the same three rows as a tool's
+	local Helpers = require(ReplicatedStorage.Shared:WaitForChild("Helpers"):WaitForChild("HelperConfig"))
+	for helperId in Helpers.Items do
+		table.insert(WARES, helperId)
+	end
 	local function wareOf(id)
-		return WaterConfig.Tools[id] or Gear.Items[id]
+		return WaterConfig.Tools[id] or Gear.Items[id] or Helpers.Items[id]
 	end
 	local function ownsWare(id)
+		if Helpers.Items[id] then
+			return Helpers.count(player, id) > 0
+		end
 		if Gear.Items[id] then
 			return Gear.owns(player, id)
@@ -1092,5 +1101,7 @@
 	end
 	table.sort(WARES, function(a, b)
-		return (wareOf(a).price or 0) < (wareOf(b).price or 0)
+		local pa, pb = wareOf(a), wareOf(b)
+		pa, pb = pa.price or (pa.prices and pa.prices[1]) or 0, pb.price or (pb.prices and pb.prices[1]) or 0
+		return if pa == pb then a < b else pa < pb
 	end)
 	local MODE_NAMES = { drop = "Pour", spray = "Spray", fan = "Fan", jet = "Jet", blast = "Blast", splash = "Splash", mist = "Mist", wide = "Wide spray", dual = "Dual guns", oasis = "Oasis cast" }
@@ -1196,4 +1207,10 @@
 			local assets = ReplicatedStorage:FindFirstChild("Assets")
 			local template = def and (toolModels:FindFirstChild(id) or (def.item and assets and assets:FindFirstChild("Models") and assets.Models:FindFirstChild(def.item)))
+			if id == "DesertWell" then
+				template = assets and assets:FindFirstChild("Models") and assets.Models:FindFirstChild("DesertWell")
+			elseif id == "WateringDrone" then
+				local shared = ReplicatedStorage.Shared:FindFirstChild("Drone")
+				template = shared and shared:FindFirstChild("FlyingWateringDrone")
+			end
 			if not template then
 				return
@@ -1202,5 +1219,5 @@
 			model.Parent = view
 			local box, size = model:GetBoundingBox()
-			local away = size.Magnitude / 2 * 1.1 / math.tan(math.rad(15))
+			local away = size.Magnitude / 2 * (if Helpers.Items[id] then 0.8 else 1.1) / math.tan(math.rad(15))
 			view.CurrentCamera = new("Camera", { FieldOfView = 30, CFrame = CFrame.lookAt(box.Position + Vector3.new(1, 0.6, -1).Unit * away, box.Position) }, view)
 		end
@@ -1362,5 +1379,17 @@
 		blot(entry, INK_FADED, 0.6, ENTRY_W / 2, ENTRY_H - 1, ENTRY_W - 40, 2, 0, 6)
 		button.MouseButton1Click:Connect(function()
-			if ownsWare(id) then
+			if Helpers.Items[id] then
+				local price = Helpers.price(player, id)
+				if id == "DesertWell" and Helpers.waiting(player) > 0 then
+					closePanel(wrap)
+					local uiEvents = playerGui:FindFirstChild("UIEvents")
+					local buildWell = uiEvents and uiEvents:FindFirstChild("BuildWell")
+					if buildWell then
+						buildWell:Fire()
+					end
+				elseif price and not needCoins(price) then
+					shopRemote:FireServer("buy", id)
+				end
+			elseif ownsWare(id) then
 				shopRemote:FireServer("equip", id)
 			elseif not needCoins(def.price or 0) then
@@ -1369,5 +1398,5 @@
 		end)
 		entry.MouseButton1Click:Connect(function()
-			if not Gear.Items[id] and ToolStats.owns(player, id) then
+			if not Gear.Items[id] and ownsWare(id) then
 				picked = id
 				refresh()
@@ -1395,5 +1424,5 @@
 	local _, showPicked = sketch(right, 74, INSET + MIN_TAP, 88, -3)
 	local pickedName = ink(right, "", 32, { Name = "ToolName", FontFace = TITLE_FONT, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(INSET + MIN_TAP + 90, 92), Size = UDim2.fromOffset(PAGE_W - 2 * INSET - 2 * MIN_TAP - 96, 38) })
-	ink(right, "A tool you own", 24, { FontFace = ITALIC, TextColor3 = INK_FADED, Position = UDim2.fromOffset(INSET + MIN_TAP + 90, 130), Size = UDim2.fromOffset(PAGE_W - 2 * INSET - 2 * MIN_TAP - 96, 28) })
+	local pickedNote = ink(right, "A tool you own", 24, { FontFace = ITALIC, TextColor3 = INK_FADED, Position = UDim2.fromOffset(INSET + MIN_TAP + 90, 130), Size = UDim2.fromOffset(PAGE_W - 2 * INSET - 2 * MIN_TAP - 96, 28) })
 	local ROW_W2 = PAGE_W - 2 * INSET
 	local statRows = {}
@@ -1402,5 +1431,5 @@
 		local y = 174 + (index - 1) * 96
 		local row = new("Frame", { Name = stat, BackgroundTransparency = 1, Position = UDim2.fromOffset(INSET, y), Size = UDim2.fromOffset(ROW_W2, 90), ZIndex = 6 }, right)
-		ink(row, info.label, 30, { FontFace = TITLE_FONT, TextWrapped = false, Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(170, 36) })
+		local nameLabel = ink(row, info.label, 30, { FontFace = TITLE_FONT, TextWrapped = false, Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(170, 36) })
 		local pips = {}
 		for i = 1, WaterConfig.Upgrades.MaxLevel do
@@ -1413,5 +1442,5 @@
 		button.AnchorPoint, button.Position = Vector2.new(1, 0.5), UDim2.new(1, 0, 0.5, 0)
 		button.MouseButton1Click:Connect(function()
-			local cost = ToolStats.upgradeCost(player, picked, stat)
+			local cost = if Helpers.Items[picked] then Helpers.upgradeCost(player, picked, stat) else ToolStats.upgradeCost(player, picked, stat)
 			if cost and not needCoins(cost) then
 				shopRemote:FireServer("upgrade", picked, stat)
@@ -1421,5 +1450,5 @@
 			blot(row, INK_FADED, 0.6, ROW_W2 / 2, 93, ROW_W2 - 60, 2, 0, 6)
 		end
-		statRows[stat] = { pips = pips, detail = detail, button = button, label = label, coin = coin, row = row }
+		statRows[stat] = { pips = pips, detail = detail, button = button, label = label, coin = coin, row = row, name = nameLabel, usual = info.label }
 	end
 	local purse = new("Frame", { Name = "Purse", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, INSET, 1, -14), Size = UDim2.fromOffset(330, 40), ZIndex = 6 }, right)
@@ -1437,4 +1466,9 @@
 			end
 		end
+		for _, id in WARES do
+			if Helpers.Items[id] and ownsWare(id) then
+				table.insert(owned, id)
+			end
+		end
 		return owned
 	end
@@ -1453,5 +1487,5 @@
 		purseAmount.Text = grouped(coins)
 		local held = heldId()
-		if not ToolStats.owns(player, picked) then
+		if not ownsWare(picked) then
 			picked = "WaterBottle"
 		end
@@ -1459,5 +1493,14 @@
 			local def = wareOf(id)
 			local owns = ownsWare(id)
-			if owns and Gear.Items[id] then
+			if Helpers.Items[id] then
+				local price = Helpers.price(player, id)
+				if id == "DesertWell" and Helpers.waiting(player) > 0 then
+					setStamp(e.button, e.label, e.coin, "Build it", false, MOSS, MOSS_RIM, false)
+				elseif price then
+					setStamp(e.button, e.label, e.coin, grouped(price), true, SEAL, SEAL_RIM, coins < price)
+				else
+					setStamp(e.button, e.label, e.coin, "All yours", false, MOSS, MOSS_RIM, true)
+				end
+			elseif owns and Gear.Items[id] then
 				setStamp(e.button, e.label, e.coin, if player:GetAttribute("GearHidden_" .. id) then "Show" else "Hide", false, MOSS, MOSS_RIM, false)
 			elseif owns then
@@ -1468,17 +1511,21 @@
 			end
 			e.entry.BackgroundTransparency = if id == picked then 0.88 else 1
-			e.stats.Text = if Gear.Items[id] then def.use else `{MODE_NAMES[def.mode] or def.mode}  |  {ToolStats.capacity(player, id)} water  |  {string.format("%.1f", def.restore * ToolStats.power(player, id))} stud patch`
+			e.stats.Text = if Helpers.Items[id] then `{Helpers.count(player, id)} of {#def.prices}  |  {def.use}` elseif Gear.Items[id] then def.use else `{MODE_NAMES[def.mode] or def.mode}  |  {ToolStats.capacity(player, id)} water  |  {string.format("%.1f", def.restore * ToolStats.power(player, id))} stud patch`
 		end
 		showPicked(picked)
-		pickedName.Text = WaterConfig.Tools[picked].display
+		pickedName.Text = wareOf(picked).display
+		local helper = Helpers.Items[picked]
+		pickedNote.Text = if helper then helper.many else "A tool you own"
 		for stat, row in statRows do
-			local level = ToolStats.level(player, picked, stat)
-			local cost = ToolStats.upgradeCost(player, picked, stat)
+			local level = if helper then Helpers.level(player, picked, stat) else ToolStats.level(player, picked, stat)
+			local cost = if helper then Helpers.upgradeCost(player, picked, stat) else ToolStats.upgradeCost(player, picked, stat)
+			row.name.Text = if helper then helper.lines[stat].label else row.usual
 			for i, pip in row.pips do
 				pip.BackgroundColor3 = if i <= level then INK_WATER else PAGE
 			end
-			local now = shown(stat, ToolStats.valueAt(player, picked, stat, level))
+			local now = if helper then Helpers.shown(picked, stat, level) else shown(stat, ToolStats.valueAt(player, picked, stat, level))
 			if cost then
-				row.detail.Text = `{now}  ->  {shown(stat, ToolStats.valueAt(player, picked, stat, level + 1))}`
+				-- a helper's line says only what the next level gives (its words are longer than the row)
+				row.detail.Text = if helper then `Next: {Helpers.shown(picked, stat, level + 1)}` else `{now}  ->  {shown(stat, ToolStats.valueAt(player, picked, stat, level + 1))}`
 				setStamp(row.button, row.label, row.coin, grouped(cost), true, SEAL, SEAL_RIM, coins < cost)
 			else
@@ -1533,5 +1580,5 @@
 
 	player.AttributeChanged:Connect(function(name)
-		if name == "Coins" or name:sub(1, 5) == "Owns_" or name:sub(1, 3) == "Up_" or name:sub(1, 11) == "GearHidden_" then
+		if name == "Coins" or name:sub(1, 5) == "Owns_" or name:sub(1, 3) == "Up_" or name:sub(1, 11) == "GearHidden_" or name:sub(1, 6) == "Count_" or name == "WellSpots" then
 			if wrap.Visible then
 				refresh()
@@ -1542,5 +1589,12 @@
 			return
 		end
-		if name:sub(1, 5) == "Owns_" then
+		if name:sub(1, 6) == "Count_" then
+			local id = name:sub(7)
+			if entries[id] and Helpers.count(player, id) > 0 then
+				picked = id
+				refresh()
+				fx.celebrate(entries[id].entry)
+			end
+		elseif name:sub(1, 5) == "Owns_" then
 			local id = name:sub(6)
 			if entries[id] then
```
