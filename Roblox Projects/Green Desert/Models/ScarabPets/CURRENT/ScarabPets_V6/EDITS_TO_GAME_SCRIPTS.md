# Edits this version makes to nine existing scripts

Only these edits belong to the scarabs. The full files are not saved here: in Studio they also hold work that the owner has not
approved yet. The scripts as they were before are kept in the place at `ServerStorage.Archive["Scarabs_2026-12-28_Before"]`.

## ReplicatedStorage.Shared.Water.ToolStats
```diff
 local Config = require(ReplicatedStorage.Shared.Water.Config)
+local Scarabs = require(ReplicatedStorage.Shared:WaitForChild("Scarabs"):WaitForChild("ScarabConfig")) -- (2026-12-28) a scarab's bonus
```
In `ToolStats.capacity`:
```diff
-	local raw = math.floor((def.capacity + bonus) * (1 + upgrades.Stats.Capacity.per * ToolStats.level(player, id, "Capacity")) * pass + 0.5)
+	local raw = math.floor((def.capacity + bonus) * (1 + upgrades.Stats.Capacity.per * ToolStats.level(player, id, "Capacity")) * pass * Scarabs.times(player, "Water") + 0.5)
```
```diff
--- How much wider the patches are: 1 + Power per level.
+-- How much wider the patches are: 1 + Power per level, and the scarab's share.
 function ToolStats.power(player, id)
-	return 1 + upgrades.Stats.Power.per * ToolStats.level(player, id, "Power")
+	return (1 + upgrades.Stats.Power.per * ToolStats.level(player, id, "Power")) * Scarabs.times(player, "Radius")
```

## ServerScriptService.Water.Tools
In `Tools.refreshCapacity`:
```diff
 		if Config.Tools[id] then
-			tool:SetAttribute("Capacity", ToolStats.capacity(player, id))
+			local capacity = ToolStats.capacity(player, id)
+			tool:SetAttribute("Capacity", capacity)
+			if (tool:GetAttribute("Water") or 0) > capacity then -- (2026-12-28) the scarab with the bigger tanks was sent away
+				tool:SetAttribute("Water", capacity)
+			end
```

## ServerScriptService.Water.Restore
```diff
 local Analytics = require(script.Parent.Parent.Analytics)
+local ScarabData = require(script.Parent.Parent:WaitForChild("Scarabs"):WaitForChild("ScarabData")) -- (2026-12-28) the golden scarab's coins
```
```diff
 			-- (2026-12-05) a sandstorm pays more (Config.Economy.Weather)
-			local earned = added * Config.Economy.CoinsPerCell * (Config.Economy.weather().coins or 1)
+			local earned = ScarabData.coins(player, added * Config.Economy.CoinsPerCell * (Config.Economy.weather().coins or 1))
```

## ServerScriptService.Jetpack.JetpackServer
```diff
 local WaterConfig = require(ReplicatedStorage.Shared.Water.Config)
+local Scarabs = require(ReplicatedStorage.Shared:WaitForChild("Scarabs"):WaitForChild("ScarabConfig")) -- (2026-12-28) scarab bonuses
+local ScarabData = require(ServerScriptService:WaitForChild("Scarabs"):WaitForChild("ScarabData"))
```
```diff
 	if entry.cells > 0 then
-		local earned = entry.cells * WaterConfig.Economy.CoinsPerCell * (WaterConfig.Economy.weather().coins or 1)
+		local earned = ScarabData.coins(entry.player, entry.cells * WaterConfig.Economy.CoinsPerCell * (WaterConfig.Economy.weather().coins or 1))
```
```diff
 	local player, power = entry.player, height / Config.MaxFlightHeight
-	local radius = Config.WateringRadius + Config.WateringSpread * math.clamp(power, 0, 1)
+	local radius = (Config.WateringRadius + Config.WateringSpread * math.clamp(power, 0, 1)) * Scarabs.times(player, "Radius")
```

## ServerScriptService.Drone.DroneController
```diff
 local Party = require(ServerScriptService.Lobby.Party)
+local ScarabData = require(ServerScriptService:WaitForChild("Scarabs"):WaitForChild("ScarabData")) -- (2026-12-28)
```
```diff
 				if self.owner and self.owed and self.owed >= 1 and not PULSES[pulse] then
-					local earned = math.floor(self.owed)
+					local earned = ScarabData.coins(self.owner, math.floor(self.owed))
```

## ServerScriptService.Artifacts.ArtifactServer
```diff
 local Analytics = require(ServerScriptService.Analytics)
+local ScarabData = require(ServerScriptService:WaitForChild("Scarabs"):WaitForChild("ScarabData"))
```
In `sell`, once the price is added up and before it is paid:
```diff
+	coins = ScarabData.coins(player, coins) -- the golden scarab's share on top
```

## StarterPlayer.StarterPlayerScripts.Features.WaterClient
```diff
 local ToolStats = require(ReplicatedStorage.Shared.Water.ToolStats)
+local Scarabs = require(ReplicatedStorage.Shared:WaitForChild("Scarabs"):WaitForChild("ScarabConfig"))
```
```diff
 		lastPop = now
-		coinPop(target, restored * Config.Economy.CoinsPerCell * (Config.Economy.weather().coins or 1))
+		coinPop(target, math.floor(restored * Config.Economy.CoinsPerCell * (Config.Economy.weather().coins or 1) * Scarabs.times(player, "Coins") + 0.5))
```

## ServerScriptService.World.Atmosphere
```diff
 local Gear = require(ReplicatedStorage.Shared.Gear.GearConfig)
-local slowed = {} -- [humanoid] = { normal speed, slowed speed }
+-- (2026-12-28) A scarab's speed (Scarabs.ScarabServer, humanoid attribute ScarabSpeed) may come or go in the middle of a storm:
+-- both speeds kept here grow or shrink with it.
+local slowed = {} -- [humanoid] = { normal speed, slowed speed, the scarab's share in them }
```
```diff
 				local share = Gear.stormShare(player, weather.Slow or 0.65)
+				local boost = humanoid:GetAttribute("ScarabSpeed") or 1
+				if state and state[3] ~= boost then
+					state[1], state[2], state[3] = state[1] * boost / state[3], state[2] * boost / state[3], boost
+				end
```
```diff
 					local normal = humanoid.WalkSpeed
-					slowed[humanoid] = { normal, normal * share }
+					slowed[humanoid] = { normal, normal * share, boost }
```

## ServerScriptService.Water.PlayerData
```diff
 local ArtifactData = require(game:GetService("ServerScriptService"):WaitForChild("Artifacts"):WaitForChild("ArtifactData")) -- (2026-12-28)
+local ScarabData = require(game:GetService("ServerScriptService"):WaitForChild("Scarabs"):WaitForChild("ScarabData")) -- (2026-12-28)
```
In `fresh()`, at the end of the table:
```diff
-... helpers = {}, artifacts = {} }
+... helpers = {}, artifacts = {}, scarabs = {} }
```
In save:
```diff
 	data.artifacts = ArtifactData.save(player) -- (2026-12-28) artifacts carried, and those on the player's shelf
+	data.scarabs = ScarabData.save(player) -- (2026-12-28) scarabs opened, and the one that is out
```
In load, before the owned tools are given:
```diff
+	ScarabData.load(player, data.scarabs) -- (2026-12-28) before the tools and their water: one of them makes the tanks bigger
```
In the Studio "rejoin" test, where the player is wiped:
```diff
+			ScarabData.wipe(player)
```
