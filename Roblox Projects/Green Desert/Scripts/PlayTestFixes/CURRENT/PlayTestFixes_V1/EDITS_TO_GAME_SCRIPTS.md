# PlayTestFixes_V1: edits to shared scripts

The full files are not saved here: in Studio they also hold work saved with other assets or not approved yet (the repo's newest whole copy is WaterSystem_V16). Lines with `-` were there before, lines with `+` are new.

## ServerScriptService.Water.PlayerData
```diff
@@ -424,4 +424,8 @@
 		end
 	end
+	if session.owner then -- (2026-12-29) a nearly finished world gets no "grow" goals for the day (Progress)
+		local mine = type(data.worlds) == "table" and data.worlds[tostring(session.slot)]
+		workspace:SetAttribute("SavedGreen", type(mine) == "table" and tonumber(mine.green) or 0)
+	end
 	Progress.load(player, data.progress, found)
 	if type(data.equipped) == "string" and Config.Tools[data.equipped] then
@@ -458,5 +462,12 @@
 	end
 	-- The world comes back on this server, nearest to them first (yields while it rebuilds).
-	task.spawn(Restore.restoreSaved, function(index, column, row)
+	task.spawn(function(has, centre)
+		Restore.restoreSaved(has, centre)
+		-- (2026-12-29) a stage this world has passed without its reward ever being given (there is less land since the rocks
+		-- stopped growing grass, so old worlds jumped past 50% or 100%): it waits in the journal now
+		if player.Parent and sessions[player] == session then
+			Areas.giveDone(player)
+		end
+	end, function(index, column, row)
 		return hasCell(session.cells, index, column, row)
 	end, function()
@@ -510,4 +521,7 @@
 		return false
 	end
+	-- (2026-12-29, full game test) A leaving save is written down at once: while it waited for an autosave, Areas and Tools
+	-- forgot the player, and their area rewards and tool water were saved empty.
+	local last = if leaving then snapshot(player, session) else nil
 	if session.saving then
 		-- An autosave is still running. A leaving save waits for it, then saves again (with what came since) and
@@ -520,11 +534,11 @@
 			task.wait(0.2)
 		end
-		if session.saving then
-			return false
+		if session.saving or session.left then
+			return false -- (session.left: another leaving save has finished meanwhile; it had everything)
 		end
 	end
 	session.saving = true
 	local key = KEY_PREFIX .. player.UserId
-	local data = snapshot(player, session)
+	local data = last or snapshot(player, session)
 	data.lock = if leaving then nil else { job = game.JobId, time = os.time() }
 	local wrote = false
@@ -759,19 +773,25 @@
 		task.spawn(onPlayer, player)
 	end
+	-- (2026-12-29) every leaving save is counted, so a closing server waits for all of them: also for the last player's,
+	-- who is no longer in the player list when the server closes
+	local pending = 0
+	local function leavingSave(player)
+		pending += 1
+		local ok, err = pcall(save, player, true)
+		pending -= 1
+		if not ok then
+			warn(`[PlayerData] leaving save of {player.Name}: {err}`)
+		end
+	end
 	Players.PlayerRemoving:Connect(function(player)
-		save(player, true)
+		leavingSave(player)
 		sessions[player] = nil
 	end)
 	game:BindToClose(function()
-		local pending = 0
 		for _, player in Players:GetPlayers() do
-			pending += 1
-			task.spawn(function()
-				save(player, true)
-				pending -= 1
-			end)
+			task.spawn(leavingSave, player)
 		end
 		local started = os.clock()
-		while pending > 0 and os.clock() - started < 25 do
+		while pending > 0 and os.clock() - started < 27 do
 			task.wait(0.2)
 		end
```

## ServerScriptService.Water.Areas
```diff
@@ -150,4 +150,12 @@
 end
 
+-- (2026-12-29) Gives a world's owner every stage their world has completed and they do not have yet (no notice: the
+-- journal's badge shows it). PlayerData calls it when their saved world is back.
+function Areas.giveDone(player)
+	for id in done do
+		Areas.giveArea(player, id, true)
+	end
+end
+
 -- Called by Restore after every change with how much of the area's bare ground is restored.
 function Areas.progress(area, restored, land, quiet)
@@ -194,5 +202,7 @@
 	Players.PlayerAdded:Connect(addPlayer)
 	Players.PlayerRemoving:Connect(function(player)
-		earned[player] = nil
+		task.delay(40, function() -- (2026-12-29) not before their last save is written
+			earned[player] = nil
+		end)
 	end)
 	for _, player in Players:GetPlayers() do
```

## ServerScriptService.Water.Tools
```diff
@@ -456,7 +456,9 @@
 	Players.PlayerAdded:Connect(onPlayer)
 	Players.PlayerRemoving:Connect(function(player)
-		owned[player] = nil
-		kept[player] = nil
-		lastHeld[player] = nil
+		task.delay(40, function() -- (2026-12-29) not before their last save is written
+			owned[player] = nil
+			kept[player] = nil
+			lastHeld[player] = nil
+		end)
 	end)
 	for _, player in Players:GetPlayers() do
```

## ServerScriptService.Water.Restore
```diff
@@ -47,4 +47,7 @@
 local made = { Bush = 0, Tree = 0 }
 local lastMilestone = 0
+local rebuilding = 0 -- (2026-12-29) saved worlds coming back right now (Workspace attribute WorldRebuilding)
+local paying = 0 -- the cells of the pour being worked out that pay (Restore.water)
+local starterPaid = setmetatable({}, { __mode = "k" }) -- [player] = the starter patch's cells that have paid them
 local cellHooks = {} -- function(player, zoneIndex, column, row), for every cell a player restores
 local outgoing = {} -- cells restored this frame, sent to every screen at the end of it (they pop up)
@@ -158,4 +161,5 @@
 -- notices, so a returning player does not get every old accomplishment again.
 local function publish(quiet)
+	quiet = quiet or rebuilding > 0 -- (2026-12-29) old goals passed while a saved world comes back are never news
 	local total, done = 0, 0
 	local areaLand, areaDone = {}, {}
@@ -300,7 +304,8 @@
 		local spot = ground(cx + ox, cz + oz)
 		local y = (if spot and spot.Material ~= Enum.Material.Water then spot.Position.Y else position.Y) - SINK
-		if sprout(kind, name, Vector3.new(cx + ox, y, cz + oz), rng) then
-			return 1, kind == "Tree" -- (2026-12-06) the second value: it was a tree (Progress counts trees apart from bushes)
-		end
+		sprout(kind, name, Vector3.new(cx + ox, y, cz + oz), rng)
+		-- (2026-12-29) it counts as grown also when the world already holds MaxBushes / MaxTrees and no more are placed: the
+		-- "grow plants" and "grow trees" goals stopped moving there
+		return 1, kind == "Tree" -- (2026-12-06) the second value: it was a tree (Progress counts trees apart from bushes)
 	end
 	return 0
@@ -339,5 +344,11 @@
 	end
 	local key = column * KEY + row
-	return zone.restored[key] == true or zone.grassy[key] == true
+	return zone.restored[key] == true or zone.grassy[key] == true or zone.saved[key] == true
+end
+
+-- Ground that can still be restored: land, not green, and not green in a saved world that is still coming back
+-- (2026-12-29: such ground paid a second time when it was watered first).
+local function isBare(zone, key)
+	return zone.land[key] == true and not zone.restored[key] and not zone.saved[key]
 end
 
@@ -369,4 +380,18 @@
 	local key = column * KEY + row
 	zone.restored[key] = true
+	-- (2026-12-29) the starter patch dries and is watered again and again: each of its cells pays a player once a visit
+	if player and zone.starter[key] then
+		local paid = starterPaid[player]
+		if not paid then
+			paid = {}
+			starterPaid[player] = paid
+		end
+		if not paid[key] then
+			paid[key] = true
+			paying += 1
+		end
+	else
+		paying += 1
+	end
 	local cx = zone.minX + (column + 0.5) * CELL
 	local cz = zone.minZ + (row + 0.5) * CELL
@@ -399,5 +424,5 @@
 		for row = math.max(z0, 0), math.min(z1, zone.rows - 1) do
 			local start = column * KEY + row
-			if zone.land[start] and not zone.restored[start] and not seen[start] then
+			if isBare(zone, start) and not seen[start] then
 				-- the bare patch this cell belongs to; not a pocket once it grows past POCKET_MAX or reaches the edge
 				local patch, queue, head, open = {}, { start }, 1, false
@@ -419,5 +444,5 @@
 						end
 						local nk = nc * KEY + nr
-						if zone.land[nk] and not zone.restored[nk] and not seen[nk] then
+						if not seen[nk] and isBare(zone, nk) then
 							seen[nk] = true
 							table.insert(queue, nk)
@@ -440,4 +465,5 @@
 function Restore.water(position, radius, player, noCoins)
 	local added = 0
+	paying = 0
 	local radiusSquared = radius * radius
 	for _, zone in zones do
@@ -451,5 +477,5 @@
 				for row = firstZ, lastZ do
 					local key = column * KEY + row
-					if zone.land[key] and not zone.restored[key] then
+					if isBare(zone, key) then
 						local cx = zone.minX + (column + 0.5) * CELL
 						local cz = zone.minZ + (row + 0.5) * CELL
@@ -471,5 +497,5 @@
 						for row = math.max(firstZ - reach, 0), math.min(lastZ + reach, zone.rows - 1) do
 							local key = column * KEY + row
-							if zone.land[key] and not zone.restored[key] and closedIn(zone, column, row) then
+							if isBare(zone, key) and closedIn(zone, column, row) then
 								restoreOne(zone, column, row, position, player)
 								filled += 1
@@ -488,8 +514,8 @@
 	end
 	if added > 0 then
-		Areas.bump(player, "StatCells", added)
-		if not noCoins then
+		Areas.bump(player, "StatCells", paying)
+		if not noCoins and paying > 0 then
 			-- (2026-12-05) a sandstorm pays more (Config.Economy.Weather)
-			local earned = ScarabData.coins(player, added * Config.Economy.CoinsPerCell * (Config.Economy.weather().coins or 1))
+			local earned = ScarabData.coins(player, paying * Config.Economy.CoinsPerCell * (Config.Economy.weather().coins or 1))
 			Areas.bump(player, "Coins", earned)
 			Analytics.earn(player, earned, "restore")
@@ -518,5 +544,5 @@
 				for row = r0, r1 do
 					local key = column * KEY + row
-					if zone.land[key] and not zone.restored[key] then
+					if isBare(zone, key) then
 						local cx = zone.minX + (column + 0.5) * CELL
 						local cz = zone.minZ + (row + 0.5) * CELL
@@ -540,5 +566,5 @@
 				for row = math.max(0, math.floor((z - radius - zone.minZ) / CELL)), math.min(zone.rows - 1, math.floor((z + radius - zone.minZ) / CELL)) do
 					local key = column * KEY + row
-					if zone.land[key] and not zone.restored[key] then
+					if isBare(zone, key) then
 						local cz = zone.minZ + (row + 0.5) * CELL
 						if (cx - x) ^ 2 + (cz - z) ^ 2 <= radius * radius then
@@ -652,4 +678,6 @@
 -- starts with the cells nearest centre() (the joining player), and spends at most REBUILD_BUDGET of each frame.
 function Restore.restoreSaved(has, centre)
+	rebuilding += 1
+	workspace:SetAttribute("WorldRebuilding", true)
 	for _, zone in zones do
 		while not zone.ready do
@@ -661,4 +689,5 @@
 				local key = column * KEY + row
 				if zone.land[key] and not zone.restored[key] and has(zone.index, column, row) then
+					zone.saved[key] = true
 					table.insert(list, key)
 				end
@@ -685,4 +714,5 @@
 			local started, built = os.clock(), 0
 			for _, key in list do
+				zone.saved[key] = nil
 				if not zone.restored[key] then
 					zone.restored[key] = true
@@ -706,4 +736,44 @@
 		end
 	end
+	rebuilding -= 1
+	if rebuilding == 0 then
+		workspace:SetAttribute("WorldRebuilding", false)
+	end
+end
+
+-- True while a saved world is still coming back.
+function Restore.isRebuilding()
+	return rebuilding > 0
+end
+
+-- (2026-12-29) How many cells within `radius` of (x, z) are rock that never grows (NoGrowMap), and how many there are.
+function Restore.rockShare(x, z, radius)
+	local rock, all = 0, 0
+	for _, zone in zones do
+		for column = math.max(math.floor((x - radius - zone.minX) / CELL), 0), math.min(math.floor((x + radius - zone.minX) / CELL), zone.cols - 1) do
+			for row = math.max(math.floor((z - radius - zone.minZ) / CELL), 0), math.min(math.floor((z + radius - zone.minZ) / CELL), zone.rows - 1) do
+				local dx = math.max(math.abs(zone.minX + (column + 0.5) * CELL - x) - CELL / 2, 0)
+				local dz = math.max(math.abs(zone.minZ + (row + 0.5) * CELL - z) - CELL / 2, 0)
+				if dx * dx + dz * dz <= radius * radius then
+					all += 1
+					if zone.rock[column * KEY + row] then
+						rock += 1
+					end
+				end
+			end
+		end
+	end
+	return rock, all
+end
+
+-- True when a pour ({ { pos, r }, ... }) lands on nothing but rock.
+function Restore.allRock(patches)
+	for _, p in patches do
+		local rock, all = Restore.rockShare(p.pos.X, p.pos.Z, p.r)
+		if rock < all or all == 0 then
+			return false
+		end
+	end
+	return #patches > 0
 end
 
@@ -881,4 +951,5 @@
 	local shapes = noGrowShapes()
 	local rock = mappedRock(zone)
+	zone.rock = rock
 	local land, count, areaLand, grassy, starter = {}, 0, {}, {}, {}
 	for row = 0, zone.rows - 1 do
@@ -943,4 +1014,6 @@
 			areaRestored = {},
 			bare = {},
+			rock = {}, -- [key] = true where nothing ever grows (NoGrowMap)
+			saved = {}, -- [key] = true for the green of a saved world that is not back yet
 			grassy = {}, -- [key] = true where the map started as grass (green for the gap fill)
 			starter = {}, -- [key] = true for the cells of the tutorial's starter patch (Config.Restore.Starter)
```

## ServerScriptService.Water.Progress
```diff
@@ -233,7 +233,10 @@
 end
 
+local GREEN_GROUPS = { plant = true, cells = true, areas = true }
 local function eligible(player, s, def)
 	if def.future then
 		return false
+	elseif GREEN_GROUPS[def.group] and math.max(workspace:GetAttribute("DesertGreen") or 0, workspace:GetAttribute("SavedGreen") or 0) > 0.98 then
+		return false -- (2026-12-29) (almost) no dry ground is left in this world to do it on
 	elseif def.need == "spring" then
 		return next(s.springs) ~= nil
```

## ServerScriptService.Water.Use
```diff
@@ -20,4 +20,5 @@
 local events
 local lastUse = setmetatable({}, { __mode = "k" })
+local rockTold = setmetatable({}, { __mode = "k" }) -- [player] = when they were last told that rock grows nothing
 local streamHelpings = setmetatable({}, { __mode = "k" }) -- [player] = helpings of a held stream so far
 
@@ -201,4 +202,12 @@
 	end
 	local patches = ToolStats.patches(def, power, feet, spot, direction, distance, side)
+	-- (2026-12-29) nothing grows on rock: no water is spent there, and the player is told why
+	if Restore.allRock(patches) then
+		if now - (rockTold[player] or -math.huge) > 3 then
+			rockTold[player] = now
+			events.Feedback:FireClient(player, "rock")
+		end
+		return
+	end
 	-- the water is spent once the pour is worked out (review: not before, so an error never eats water)
 	tool:SetAttribute("Water", water - cost)
```

## ServerScriptService.Staff.StaffServer
```diff
@@ -14,4 +14,5 @@
 local WaterConfig = require(ReplicatedStorage.Shared.Water.Config)
 local ToolStats = require(ReplicatedStorage.Shared.Water.ToolStats)
+local Restore = require(game:GetService("ServerScriptService"):WaitForChild("Water"):WaitForChild("Restore"))
 local Areas = require(ServerScriptService.Water.Areas)
 local Bridge = require(ServerScriptService.Water.WaterGrowthBridge)
@@ -121,4 +122,14 @@
 		radius = StaffPath.radius(charge) * ToolStats.power(player, id), sentAt = workspace:GetServerTimeNow(),
 	}
+	-- (2026-12-29) nothing grows on rock: the seal is not cast there and the water stays
+	local rings = {}
+	for i, target in targets do
+		rings[i] = { pos = target, r = cast.radius }
+	end
+	if Restore.allRock(rings) then
+		events.Feedback:FireClient(player, "rock")
+		events.Seal:FireAllClients("cancel", player.UserId)
+		return false
+	end
 	local plan = StaffPath.plan(cast)
 
```

## StarterPlayer.StarterPlayerScripts.UI.GameUI (notices, in `SIMPLE`)
```lua
		rock = { ICONS.Info, "Nothing grows on rock. Aim at the sand!" },
```
