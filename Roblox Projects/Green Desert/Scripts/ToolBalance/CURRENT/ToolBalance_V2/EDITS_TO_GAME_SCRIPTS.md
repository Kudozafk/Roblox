# ToolBalance_V1: the exact numbers and edits

The full files are not saved here: in Studio they also hold work that the owner has not approved yet (the repo's newest is WaterSystem_V16).

## ReplicatedStorage.Shared.Water.Config (Tools)
| Tool | Before | Now |
|---|---|---|
| WateringCan | capacity 15, restore 1.0, cooldown 0.55 | capacity 16, restore 2.2, cooldown 0.55 |
| WaterBucket | capacity 15, restore 2.8, satRestore 1.07, cooldown 1.3 | capacity 18, restore 6.1, satRestore 2.3, cooldown 0.85 |
| WaterSprayer | capacity 20, restore 1.07, cooldown 0.22 | capacity 25, restore 2.9, cooldown 0.20 |
| WaterTank (Large Water Tank) | capacity 48, restore 1.6, cooldown 0.35 | capacity 52, restore 2.1, cooldown 0.25 |
| DualWaterGuns | price 5000, capacity 60, restore 2.0, cooldown 0.26 | price 4000, upShare 0.3, capacity 36, restore 4.3, cooldown 0.18 |
| Terraformer | price 12000, capacity 30, restore 5.2, cooldown 1.0 | price 72000, upShare 0.15, capacity 50, restore 11.3, cooldown 0.62 |
| MagicWaterStaff | restore 8, cooldown 0.75 | restore 16.5, cooldown 0.35 |
| CamelWater | restore 15, cooldown 1.0 | restore 25, cooldown 0.5 |

`WaterBottle` is unchanged. `upShare` is a tool's own share of its price for the first upgrade (default `Upgrades.CostShare`).
The reward text "+1 water capacity" now reads "More water in every tool" (here and in `ServerScriptService.Water.Springs`).

## ReplicatedStorage.Shared.Water.ToolStats (`upgradeCost`)
```lua
	return math.max(upgrades.MinCost, math.floor(base * (Config.Tools[id].upShare or upgrades.CostShare) * upgrades.CostGrowth ^ level + 0.5))
```

## ServerScriptService.Water.Use (every tool ends at exactly 0 water)
After `cost = math.min(cost, water)`:
```lua
	-- (2026-12-25) the water always ends at exactly 0: a shot that would leave less than one normal shot takes it all
	-- (a heatwave's dearer shots used to strand 1 water, which the screen then refused to fire)
	if water - cost < def.cost then
		cost = water
	end
```
`Staff.StaffServer` already had the same rule.

## ServerScriptService.Tutorial (`check`)
```lua
	elseif def.id == "shop" then
		-- (2026-12-25) a player who already bought the tool another way (e.g. a remote) must not stay stuck on "shop"
		if st.tool and player:GetAttribute("Owns_" .. st.tool) then
			setStep(player, st.step + 1)
		end
```

# Added in ToolBalance_V2

These numbers replace the ones above.

## ReplicatedStorage.Shared.Water.Config
```diff
@@ -79,6 +79,7 @@
 	-- The Terraformer replaces the Wide-Area Sprinkler in the same Shop slot. Old saves that own the Sprinkler get the
 	-- Terraformer (PlayerData.migrate). It fires a water blast that lands at the aimed spot and turns a wide patch green.
-	-- Max coverage (3 Power upgrades) 5.2 x 1.45 = 7.5 studs, below the Robux items.
-	Terraformer = { display = "Terraformer", mode = "blast", anim = "kick", capacity = 50, cost = 5, amount = 3, radius = 7, ahead = 8, range = 45, cooldown = 0.62, restore = 11.3, startFill = 1,
+	-- (2026-12-29, full game test) capacity 50 -> 120: a tank greened 322 cells against 492 of the fully upgraded Dual Water
+	-- Guns, so the dearest tool was a step back.
+	Terraformer = { display = "Terraformer", mode = "blast", anim = "kick", capacity = 120, cost = 5, amount = 3, radius = 7, ahead = 8, range = 45, cooldown = 0.62, restore = 11.3, startFill = 1,
 		price = 72000, upShare = 0.15, order = 7, blurb = "Fires a water blast that turns the desert green where it lands." },
 	-- (2026-12-06, owner: "camel behind a Robux paywall, water base capacity 150, stud coverage 15") The camel's water
@@ -94,5 +95,6 @@
 	-- best, 7.5, below the camel's 15) and amount 4; Spread 20 -> how far the wave of water runs on screen (spread / 2
 	-- studs; the green patch is `restore`); cast interval 0.75 s -> cooldown; water per cast -> cost. All TBD: tune here.
-	MagicWaterStaff = { display = "Magic Water Staff", mode = "oasis", anim = "kick", capacity = 120, cost = 5, amount = 4, radius = 9, ahead = 10, range = 35, spread = 20, cooldown = 0.35, restore = 16.5, startFill = 1,
+	MagicWaterStaff = { display = "Magic Water Staff", mode = "oasis", anim = "kick", capacity = 120, cost = 3, -- (2026-12-29) cost was 5: 40 casts a tank keep it above the new Terraformer
+		 amount = 4, radius = 9, ahead = 10, range = 35, spread = 20, cooldown = 0.35, restore = 16.5, startFill = 1,
 		pass = "MagicStaff", blurb = "An ancient staff: its water awakens an oasis wherever it lands.",
 		-- (2026-12-26, owner brief "Verdant Oasis Seal") hold the cast for the staff's charged spell: every number of it is in
@@ -118,5 +120,5 @@
 -- text: the notice everyone gets when it starts.
 Config.Economy = {
-	CoinsPerCell = 2,
+	CoinsPerCell = 3, -- (2026-12-29, owner: "change to 3 coins") was 2: there is 31% less ground since the rocks stay rock
 	Weather = {
 		Sandstorm = { coins = 2, text = "Sandstorm! Coins x2 for every patch you restore while it lasts." },
```
