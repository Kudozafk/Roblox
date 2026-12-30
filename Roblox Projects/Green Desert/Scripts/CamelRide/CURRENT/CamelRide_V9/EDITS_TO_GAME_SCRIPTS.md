# CamelRide_V8: edits to shared scripts

The full files are not saved here: in Studio they also hold work that the owner has not approved yet.

## New in V8 (2026-12-28)

### ReplicatedStorage.Shared.Water.Config
```diff
@@
-	CamelWater = { display = "Camel Canister", mode = "spray", anim = "tilt", capacity = 150, cost = 10, amount = 4, radius = 15, ahead = 10, range = 30, cooldown = 0.5, restore = 25, startFill = 1,
-		pass = "Camel", rideOnly = true, blurb = "Your camel sprays a huge circle of desert, and drinks to refill." },
+	CamelWater = { display = "Camel Canister", mode = "spray", anim = "tilt", capacity = 150, cost = 5, amount = 2, radius = 15, ahead = 10, range = 30, cooldown = 0.25, restore = 25, startFill = 1,
+		-- (2026-12-28, owner: "holding down the fire button and it keeps shooting water out until it runs out") one unbroken
+		-- stream: a helping of 5 every 0.25 s (it was 10 every 0.5 s, so it uses and grows exactly as much a second)
+		stream = true,
+		pass = "Camel", rideOnly = true, blurb = "Hold to pour a stream over a huge circle of desert. Your camel drinks to refill." },
```

### ServerScriptService.Water.Use
```diff
@@
 local lastUse = setmetatable({}, { __mode = "k" })
+local streamHelpings = setmetatable({}, { __mode = "k" }) -- [player] = helpings of a held stream so far
 
@@
 	local _ = animate
-	Areas.bump(player, "StatPours", 1)
+	-- (2026-12-28) a held stream (Config `stream`) is many small helpings: every second one counts as a pour, so the
+	-- achievements move as fast as they did when the camel sprayed twice a second
+	local helping = 0
+	if def.stream then
+		helping = (streamHelpings[player] or 0) + 1
+		streamHelpings[player] = helping
+	end
+	if helping % 2 == 0 then
+		Areas.bump(player, "StatPours", 1)
+	end
 	Areas.bump(player, "StatWater", cost)
```

### StarterPlayer.StarterPlayerScripts.Features.WaterClient
```diff
@@
 local StaffCharge = require(ReplicatedStorage.Shared:WaitForChild("Staff"):WaitForChild("StaffCharge"))
+-- (2026-12-28) the camel pours one stream while the button is down: its animation is told when that starts and stops
+local CamelSignals = require(ReplicatedStorage.Shared:WaitForChild("Camel"):WaitForChild("CamelSignals"))
 
@@
 		end
+		if def.stream then
+			CamelSignals.fire("Hold", true)
+		end
 		local fresh = true -- (2026-12-07) the first shot of a hold: Dual Water Guns start on the left gun
@@
 				if not fresh and (tool:GetAttribute("Water") or 0) <= 0 then
+					if def.stream then
+						CamelSignals.fire("Empty") -- the canister ran dry in the middle of a hold
+					end
 					break -- (2026-12-07) out of water: stop the run (the first press still asks, for the "empty" notice)
@@
 				holding = false -- the loop ended by itself (tool put away): the next press starts a new one
+				if def.stream then
+					CamelSignals.fire("Hold", false)
+				end
 			end
@@
 		holding = false
+		if def and def.stream then
+			CamelSignals.fire("Hold", false)
+		end
 	end
```

## Carried over from V7 (still in the game)


### ReplicatedStorage.Shared.Kits.Items.Hotbar
New function; `present()` skips every tool it is true for:
```lua
-- (2026-12-27, owner: "remove camel skin item") the camel's own water is not an item: it never takes a slot or a bag square
local function rideOnly(tool)
	local def = waterDef(tool)
	return def ~= nil and def.rideOnly == true
end
```

### ServerScriptService.Water.Tools (`Tools.give`)
```lua
	if not def or def.item or def.rideOnly then -- (2026-12-27) the camel's water only exists on the camel (CamelReserve)
		return false
	end
```

### ServerScriptService.Water.PlayerData (`apply`)
The loop over saved tools does `continue` for a tool whose def has `rideOnly`, so an old `Owns_CamelWater` is dropped.

# Added in CamelRide_V9

## StarterPlayer.StarterPlayerScripts.Features.WaterClient
```diff
@@ -104,7 +104,8 @@
 	end
 	local gameplay = workspace:FindFirstChild("Gameplay")
-	local camel = gameplay and gameplay:FindFirstChild("Camel")
-	if camel then
-		table.insert(ignore, camel)
+	for _, camel in if gameplay then gameplay:GetChildren() else {} do
+		if camel.Name == "Camel" then -- (2026-12-29) there can be several
+			table.insert(ignore, camel)
+		end
 	end
 	local origin, direction = ray.Origin, ray.Direction * 400
```
