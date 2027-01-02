# HudIcons — SPEC (V4, CURRENT)

## Changed in V4 (2027-01-01)
- New icon: Progress.

## Changed in V3 (2027-01-01)
- New pictures: Aqua Exo-Suit, Water Cloak.

## Changed in V2 (2027-01-01)
- New pictures: Dual Water Guns, Terraformer, Scout Goggles.

**What it is:** the game's own icon set for the HUD, menus and shop (36 desert icons, a flowering cactus for the restoration bar, and a camel, a winged boot and a clover for the shop). All were rendered in Blender for this game.

- `Shared.UI.HudIcons`: icon name to image id. `Shared.ItemIcons`: the picture of each tool and item.
- `Icons/`: the pictures as uploaded. `Source/`: the Blender scripts that make them (`kit.py` holds the shared materials and camera).

## Used by
GameUI_V9, RobuxShop_V1, RestorersJournal_V1, PreLobby_V5, AreaCelebration_V1 and the hotbar.

## Tested in Studio Play
Seen on the HUD, menus and shop on a PC window. Not tested: a real phone.

**Fidelity:** `.luau` files are the exact Studio source; `.rbxm` files are native Roblox exports (drag into Studio to restore).
