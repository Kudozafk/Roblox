# Edits this version makes to two WaterSystem scripts

Only these edits belong to the drone. The full files are not saved here: in Studio they also hold later water work that has
not been saved as a WaterSystem version yet (the repo's newest is WaterSystem_V16, 2026-12-09).

## ServerScriptService.Water.Restore
`Restore.water` takes a fourth, optional value. Every existing call works as before.

```diff
-function Restore.water(position, radius, player)
+-- `noCoins` (2026-12-25, the watering drone): the ground counts and is saved for `player`, but pays no coins.
+function Restore.water(position, radius, player, noCoins)
```
```diff
-		-- (2026-12-05) a sandstorm pays more (Config.Economy.Weather)
-		local earned = added * Config.Economy.CoinsPerCell * (Config.Economy.weather().coins or 1)
-		Areas.bump(player, "Coins", earned)
-		Analytics.earn(player, earned, "restore")
+		if not noCoins then
+			-- (2026-12-05) a sandstorm pays more (Config.Economy.Weather)
+			local earned = added * Config.Economy.CoinsPerCell * (Config.Economy.weather().coins or 1)
+			Areas.bump(player, "Coins", earned)
+			Analytics.earn(player, earned, "restore")
+		end
```

## StarterPlayer.StarterPlayerScripts.Features.ToolEffects
In the `WaterEvents.Impact` handler, just before `restoredLook(...)`:

```diff
+	-- (2026-12-25) the watering drone's patch is wide and draws its own water (Shared.Drone.DroneEffects): only the
+	-- growth sound here, no green disc
+	if toolId == "WateringDrone" then
+		Audio.growth(target, restored, false)
+		return
+	end
 	restoredLook(target, math.max(2.26 * math.sqrt(restored), 3), restored)
```
