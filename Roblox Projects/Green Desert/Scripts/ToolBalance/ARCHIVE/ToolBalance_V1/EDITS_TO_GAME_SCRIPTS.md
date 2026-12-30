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
