# DesertTrees — SPEC (V1, CURRENT)

**What it is:** every tree of the game remodelled in its own style: olive, acacia, cypress and bushes that grow back as the land is restored, and three palms with real trunks and fronds.

- `...DesertTrees_and_Palms.rbxm`: the templates in `ReplicatedStorage.Assets.Models` (`DesertTrees`, `PalmTree`, `PalmTreeB`, `PalmTreeC`).
- `Workspace.Map.Oasis.rbxm`, `Workspace.Map.Fill.rbxm`: the map folders with the placed palms, after the blocky plants of the start area were taken out.
- `Shared.Water.Decor` and `Water.Restore` (WaterSystem_V17) grow them. The order of the kinds is the old one, so saved worlds keep their trees in place.
- Leaning palms stand on their trunk's foot (`StandsOnPivot`, MapRuntime_V2).

## Tested in Studio Play
A restored world and the start oasis seen up close. Not tested: a phone.

**Fidelity:** `.luau` files are the exact Studio source; `.rbxm` files are native Roblox exports (drag into Studio to restore).
