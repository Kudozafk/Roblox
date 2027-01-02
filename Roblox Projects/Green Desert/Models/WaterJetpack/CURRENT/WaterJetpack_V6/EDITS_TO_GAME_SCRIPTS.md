# Edits this version makes to nine existing scripts

Only these edits belong to the jetpack. The full files are not saved here: in Studio they also hold later water work that has
not been saved as a WaterSystem version yet (the repo's newest is WaterSystem_V16, 2026-12-09). It also uses the fourth value
of `Restore.water` (no coins) that FlyingWateringDrone_V1 added.

## ReplicatedStorage.Shared.Water.Config
```diff
+local ReplicatedStorage = game:GetService("ReplicatedStorage")
+
 local Config = {}
```
At the end of `Config.Tools`:
```diff
+	-- (2026-12-25, owner brief "Water Jetpack") worn on the back: flying waters the ground under it (Shared.Jetpack,
+	-- ServerScriptService.Jetpack), so the click-to-pour rules above do not apply to it. wearable: no hand, no aim ring, no
+	-- pouring. hidden: not in the Shop, the upgrades, the tutorial or the "use every tool" achievement (no price yet).
+	WaterJetpack = { display = "Water Jetpack", mode = "drop", anim = "none", capacity = require(ReplicatedStorage.Shared.Jetpack.JetpackConfig).MaxWaterCapacity, cost = 1, amount = 2, radius = 4, ahead = 3, range = 4, cooldown = 1, restore = 4, startFill = 1,
+		wearable = true, hidden = true, blurb = "Fly over the desert and water it from the air." },
```

## ReplicatedStorage.Shared.Water.ToolStats
```diff
-	if level >= upgrades.MaxLevel or Config.Tools[id].pass then
+	if level >= upgrades.MaxLevel or (Config.Tools[id].pass or Config.Tools[id].hidden) then
```
```diff
-		if not def.pass then -- (2026-12-06) Robux items are not in the Shop
+		if not def.pass and not def.hidden then -- (2026-12-06) Robux items are not in the Shop; (2026-12-25) nor hidden ones
```
In `ToolStats.owns`:
```diff
+	if def.hidden then
+		return player:GetAttribute("Owns_" .. id) == true
+	end
 	return def.price == nil or player:GetAttribute("Owns_" .. id) == true
```

## ServerScriptService.Water.Progress
```diff
-			if not def.pass and not def.rideOnly then
+			if not def.pass and not def.rideOnly and not def.hidden then
```

## ServerScriptService.Water.Use
In `Use.handle`, after `def` is known:
```diff
+	if def.wearable then
+		return -- (2026-12-25) the Water Jetpack waters by flying (ServerScriptService.Jetpack), never by clicking
+	end
```

## ServerScriptService.Water.ToolModels
Before `ToolModels.start`:
```diff
+-- (2026-12-25, owner brief "Water Jetpack") The jetpack is all backpack (nothing in the hand): the model
+-- ReplicatedStorage.Assets.Models.WaterJetpack (asset 96981296188628) already carries its welds, thruster joints and jet
+-- origins, so it is only copied.
+function BUILD.WaterJetpack(m)
+	local pack = ReplicatedStorage.Assets.Models.WaterJetpack:Clone()
+	pack.Name = "Backpack"
+	pack.Parent = m
+	return pack.PrimaryPart
+end
```

## ServerScriptService.Water.Tools
```diff
-			if part ~= packHandle then
+			if part ~= packHandle and not part:GetAttribute("Rigged") then -- (2026-12-25) Rigged: it has its own joints
```
```diff
-		grip.C0 = CFrame.new(0, 0.1, torso.Size.Z / 2 + 0.02) -- on the back, facing the same way as the body
+		grip.C0 = CFrame.new(0, 0, torso.Size.Z / 2) * CFrame.new(packHandle:GetAttribute("BackOffset") or Vector3.new(0, 0.1, 0.02)) -- on the back, facing the same way as the body
```
```diff
-	tool.RequiresHandle = true
+	tool.RequiresHandle = not def.wearable
```
In `Tools.refill`, before the tools are filled:
```diff
+	-- (2026-12-25) a worn jetpack fills over a few seconds (ServerScriptService.Jetpack sets Tools.fillWorn)
+	if held and targets[1] == held and Config.Tools[held:GetAttribute("WaterTool")].wearable and Tools.fillWorn then
+		return Tools.fillWorn(player, held)
+	end
```

## ServerScriptService.Water.Sources
```diff
-function Sources.refill(player)
-	local result = Tools.refill(player)
+-- (2026-12-25) `done`: the result of a fill that took a while (the Water Jetpack), told when it is full
+function Sources.refill(player, done)
+	local result = done or Tools.refill(player)
```

## StarterPlayer.StarterPlayerScripts.Features.WaterClient
```diff
-		if not def then
+		if not def or def.wearable then
```
```diff
-		if not waterId or not Config.Tools[waterId] or not UserInputService.TouchEnabled then
+		if not waterId or not Config.Tools[waterId] or Config.Tools[waterId].wearable or not UserInputService.TouchEnabled then
```
```diff
-	if not def or not humanoid or not root then
+	if not def or def.wearable or not humanoid or not root then
```

## StarterPlayer.StarterPlayerScripts.Features.ToolEffects
In the `WaterEvents.Impact` handler, just before `restoredLook(...)`:
```diff
+	-- (2026-12-25) the jetpack draws its own water (Shared.Jetpack.JetpackEffects): only the growth sound here
+	if toolId == "WaterJetpack" then
+		Audio.growth(target, restored, who == player.UserId)
+		return
+	end
```
