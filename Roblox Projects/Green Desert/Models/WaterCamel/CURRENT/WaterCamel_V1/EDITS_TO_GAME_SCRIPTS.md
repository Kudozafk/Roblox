# Edits this version makes to five existing scripts

Only these edits belong to the camel. The full files are not saved here: in Studio they also hold later water work that has not
been saved as a WaterSystem version yet (the repo's newest is WaterSystem_V16, 2026-12-09). Copies of the files as they were
before the edits are in the place, in `ServerStorage.Archive.Camel_V5.EditedScripts`. `CamelRide` and `CamelRider` changed too;
they are saved whole in `Scripts/CamelRide` (CamelRide_V6).

## ServerScriptService.Water.Use
```diff
+local CamelReserve = require(script.Parent.Parent:WaitForChild("Camel"):WaitForChild("CamelReserve"))
```
```diff
-local function impact(player, origin, mode, def, power, id, targets, list, main, reach, side)
-	local flight = Emitter.flightTime(id, (main - origin).Magnitude)
+-- `windup` (2026-12-26, camel rework): seconds the camel gathers the water in its mouth before it leaves; part of flight
+local function impact(player, origin, mode, def, power, id, targets, list, main, reach, side, windup)
+	local flight = Emitter.flightTime(id, (main - origin).Magnitude) + (windup or 0)
```
```diff
-		events.Effect:FireAllClients(origin, main, mode, def.radius * power, reach * power, 0, player.UserId, id, flight, impactId, side)
+		events.Effect:FireAllClients(origin, main, mode, def.radius * power, reach * power, 0, player.UserId, id, flight, impactId, side, windup)
```
```diff
+	-- (2026-12-26, camel rework) the camel sprays from its own mouth after a short build-up
+	local windup = nil
+	if def.rideOnly then
+		local mouth
+		windup, mouth = CamelReserve.spray(player)
+		origin = mouth or origin
+	end
```
```diff
-		impact(player, origin, mode, def, power, id, targets, patches, main, reach, side)
+		impact(player, origin, mode, def, power, id, targets, patches, main, reach, side, windup)
```

## ServerScriptService.Water.ToolModels
```diff
--- (2026-12-06) The camel's water skin (Config CamelWater): a fat leather bag with a brass spout, held by its strap.
+-- (2026-12-06; 2026-12-26 camel rework) The camel's water: the camel carries it in its own canister and sprays it from
+-- its mouth, so the rider holds nothing. The tool is only an unseen handle that carries the water amount.
```
Inside `BUILD.CamelWater`:
```diff
-	local leather, dark, brass = rgb(150, 98, 52), rgb(96, 58, 28), rgb(214, 170, 60)
-	local handle = part(m, "Handle", V(0.25, 0.25, 1.2), CF(0, 0, 0), dark)
-	part(m, "StrapFront", V(0.18, 0.5, 0.18), CF(0, -0.3, -0.45), dark)
-	part(m, "StrapBack", V(0.18, 0.5, 0.18), CF(0, -0.3, 0.45), dark)
-	local bag = part(m, "Bag", V(1.6, 1.3, 2.1), CF(0, -1.15, 0), leather, Enum.PartType.Ball)
-	bag.Material = Enum.Material.Fabric
-	part(m, "Neck", V(0.5, 0.45, 0.45), CF(0, -0.9, -1.15) * ALONG, leather, CYLINDER)
-	part(m, "Spout", V(0.35, 0.3, 0.3), CF(0, -0.9, -1.5) * ALONG, brass, CYLINDER).Material = Enum.Material.Metal
-	part(m, "Muzzle", V(0.2, 0.2, 0.2), CF(0, -0.9, -1.7), brass).Transparency = 1
+	local handle = part(m, "Handle", V(0.2, 0.2, 0.2), CF(0, 0, 0), rgb(96, 58, 28))
+	handle.Transparency = 1
```

## ReplicatedStorage.Shared.Water.Config
```diff
-	CamelWater = { display = "Camel Water Skin", mode = "spray", anim = "tilt", capacity = 150, cost = 10, amount = 4, radius = 15, ahead = 10, range = 30, cooldown = 0.5, restore = 25, startFill = 1,
-		pass = "Camel", rideOnly = true, blurb = "The camel soaks a huge circle of desert." },
+	-- (2026-12-26, camel rework) the water the camel carries in its saddle canister and sprays from its mouth
+	CamelWater = { display = "Camel Canister", mode = "spray", anim = "tilt", capacity = 150, cost = 10, amount = 4, radius = 15, ahead = 10, range = 30, cooldown = 0.5, restore = 25, startFill = 1,
+		pass = "Camel", rideOnly = true, blurb = "Your camel sprays a huge circle of desert, and drinks to refill." },
```

## ReplicatedStorage.WaterVFX.Modules.WaterEmitterConfig
```diff
---   WaterBottle -> Bottle      WaterBucket -> Bucket     CamelWater -> Bucket (bigger)
+--   WaterBottle -> Bottle      WaterBucket -> Bucket     CamelWater -> Camel (from its mouth)
```
```diff
+	-- (2026-12-26, camel rework) the camel's own jet (Shared.Camel.CamelVFX draws it; CamelConfig.Spit has the same speed)
+	Camel = {
+		flight = { speed = 58, min = 0.32, max = 0.8 }, streamWidth = 1.2, dropletCount = 18, dropletSize = { 0.18, 0.35 },
+		splash = { "Large", "Wide" }, splashRadius = 1.15, splashHeight = 1.05, mistDensity = 0.6,
+		impactStrength = 1.3, waterVolume = 1.6, soundIntensity = 1, impactBank = "heavy",
+		emission = { ids = { id(9114081514) }, pitch = 1, volume = 0.9, seconds = 1.2 },
+	},
```
```diff
-	CamelWater = { "Bucket", 1.35 },
+	CamelWater = { "Camel", 1.35 },
```

## StarterPlayer.StarterPlayerScripts.Features.ToolEffects
```diff
+local CamelSignals = require(ReplicatedStorage.Shared:WaitForChild("Camel"):WaitForChild("CamelSignals"))
+local camelRadius = 25 -- the camel's last green radius, for the leaves when its Impact comes
```
```diff
-effect.OnClientEvent:Connect(function(origin, target, mode, radius, restoreRadius, restored, who, toolId, flight, impactId, side)
+effect.OnClientEvent:Connect(function(origin, target, mode, radius, restoreRadius, restored, who, toolId, flight, impactId, side, windup)
+	if toolId == "CamelWater" then
+		-- (2026-12-26, camel rework) the camel sprays it from its mouth: Features.CamelAnimator and CamelEffects
+		camelRadius = restoreRadius
+		CamelSignals.fire("Spray", { who = who, target = target, flight = flight or 0.9, windup = windup or 0.45, radius = restoreRadius, id = impactId })
+		return
+	end
```
In the Impact handler:
```diff
+	if toolId == "CamelWater" then
+		CamelSignals.fire("RestoreArea", target, restored, camelRadius)
+		return -- its own leaves, pulse and growth sound; the grass grows from Restore as always
```
