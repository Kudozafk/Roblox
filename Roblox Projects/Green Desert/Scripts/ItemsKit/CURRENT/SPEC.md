# ItemsKit — SPEC (V5, CURRENT)

## Changed in V5 (2027-01-01)
- Player attribute `BagOpen` while the backpack is open: the Aqua Exo-Suit lets the mouse go.

## Changed in V4 (2026-12-30)
- The hotbar shows a tool's own count (attribute `Count`) and writes long waits as minutes and seconds.
- **The hotbar as it is in the game is saved here for the first time.** V3 still had the old five slot bar. The restoration hotbar of 2026-12-26 (eight slots with pictures, drag and drop, sizes for every screen) needs three more modules, which are added: `HotbarLayout`, `HotbarTheme`, `ItemDrag`.

## Depends on
HudIcons_V1 (`Shared.ItemIcons`).

**Files changed (exact Studio source):** `ReplicatedStorage.Shared.Kits.Items.BagPanel`, `ReplicatedStorage.Shared.Kits.Items.Config`, `ReplicatedStorage.Shared.Kits.Items.Hotbar`, `ReplicatedStorage.Shared.Kits.Items.Picture`.
**Files added:** `ReplicatedStorage.Shared.Kits.Items.HotbarLayout`, `ReplicatedStorage.Shared.Kits.Items.HotbarTheme`, `ReplicatedStorage.Shared.Kits.Items.ItemDrag`.

## What changed in V3 (2026-12-07)
Changed from V2 (1 file): `ServerScriptService.Kits.Items.Loot` logs loot-container purchases as coin spending (`Analytics.spend`).
**Dependency added:** `ServerScriptService.Analytics` (Analytics_V1).
Folder `ItemsKit_V5/` holds the exact Studio source of the changed file; the other 27 are the V2 copies, unchanged.

## What changed in V2 (2026-12-06)
Changed from V1: `BagPanel` (wider, lists tools, move in/out) and `Hotbar` (selected-size fix, gamepad L1/R1, touch sizing).
Folder `ItemsKit_V5/` holds the exact Studio source (file names are Studio paths).


**What it is:** the Items kit (hotbar, bag, items in hand, pickups, loot, crafting, selling, wearables) that gives players the half water bottle and other items. Native Luau source in `ItemsKit_V5/`.

| File | Studio location | Bytes |
|---|---|---|
| ReplicatedStorage.Shared.GripUtil.luau | `ReplicatedStorage.Shared.GripUtil` | 4,416 |
| ReplicatedStorage.Shared.Kits.Items.BagPanel.luau | `ReplicatedStorage.Shared.Kits.Items.BagPanel` | 3,433 |
| ReplicatedStorage.Shared.Kits.Items.Clips.luau | `ReplicatedStorage.Shared.Kits.Items.Clips` | 4,720 |
| ReplicatedStorage.Shared.Kits.Items.Config.luau | `ReplicatedStorage.Shared.Kits.Items.Config` | 9,692 |
| ReplicatedStorage.Shared.Kits.Items.Hotbar.luau | `ReplicatedStorage.Shared.Kits.Items.Hotbar` | 8,593 |
| ReplicatedStorage.Shared.Kits.Items.Look.luau | `ReplicatedStorage.Shared.Kits.Items.Look` | 2,527 |
| ReplicatedStorage.Shared.Kits.Items.Picture.luau | `ReplicatedStorage.Shared.Kits.Items.Picture` | 2,260 |
| ReplicatedStorage.Shared.Kits.Items.Pose.luau | `ReplicatedStorage.Shared.Kits.Items.Pose` | 8,613 |
| ReplicatedStorage.Shared.UILook.luau | `ReplicatedStorage.Shared.UILook` | 562 |
| ServerScriptService.Kits.Items.Anchors.luau | `ServerScriptService.Kits.Items.Anchors` | 6,319 |
| ServerScriptService.Kits.Items.Bag.luau | `ServerScriptService.Kits.Items.Bag` | 4,483 |
| ServerScriptService.Kits.Items.Check.luau | `ServerScriptService.Kits.Items.Check` | 12,888 |
| ServerScriptService.Kits.Items.Craft.luau | `ServerScriptService.Kits.Items.Craft` | 5,638 |
| ServerScriptService.Kits.Items.Death.luau | `ServerScriptService.Kits.Items.Death` | 2,391 |
| ServerScriptService.Kits.Items.Hands.luau | `ServerScriptService.Kits.Items.Hands` | 2,341 |
| ServerScriptService.Kits.Items.Items.luau | `ServerScriptService.Kits.Items.Items` | 5,755 |
| ServerScriptService.Kits.Items.Loot.luau | `ServerScriptService.Kits.Items.Loot` | 3,899 |
| ServerScriptService.Kits.Items.Nodes.luau | `ServerScriptService.Kits.Items.Nodes` | 5,883 |
| ServerScriptService.Kits.Items.Pickups.luau | `ServerScriptService.Kits.Items.Pickups` | 4,791 |
| ServerScriptService.Kits.Items.Playtest.luau | `ServerScriptService.Kits.Items.Playtest` | 5,860 |
| ServerScriptService.Kits.Items.Run.luau | `ServerScriptService.Kits.Items.Run` | 227 |
| ServerScriptService.Kits.Items.Sell.luau | `ServerScriptService.Kits.Items.Sell` | 2,011 |
| ServerScriptService.Kits.Items.Shared.luau | `ServerScriptService.Kits.Items.Shared` | 7,096 |
| ServerScriptService.Kits.Items.Spawns.luau | `ServerScriptService.Kits.Items.Spawns` | 2,033 |
| ServerScriptService.Kits.Items.Tools.luau | `ServerScriptService.Kits.Items.Tools` | 5,443 |
| ServerScriptService.Kits.Items.Use.luau | `ServerScriptService.Kits.Items.Use` | 3,148 |
| ServerScriptService.Kits.Items.Wear.luau | `ServerScriptService.Kits.Items.Wear` | 5,194 |
| StarterPlayer.StarterPlayerScripts.Features.Kits.Items.luau | `StarterPlayer.StarterPlayerScripts.Features.Kits.Items` | 5,441 |

- `ReplicatedStorage.Shared.Kits.Items.Config` is the kit's only settings file; it is also versioned on its own as
  ItemsConfig_V1 (identical content). `Kits.Items.Playtest` is also in SecurityFixes_V1 (identical content).
- `Shared.GripUtil` (hand grips, used by Config, Check and Tools) and `Shared.UILook` (colours and font, used by Look)
  belong to the kit.
- Every kit script starts with the one-line lobby guard.
- Verified: all 28 files match Studio by git blob SHA-1.
