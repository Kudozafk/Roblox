# WornGear — SPEC (V5, CURRENT)

## Changed in V5 (2027-01-01)
- The Scout Goggles find buried artifacts at every tier, and see further in a sandstorm with every upgrade. Controller: press the left stick to scan.

## Changed in V4 (2027-01-01)
- `Gear.Items.WaterCloak`: a reward without a price. `Gear.Cloak`, `Gear.wearsCloak`.

## Changed in V3 (2027-01-01)
- `Gear.Upgrades`: tiers of worn gear, kept as `Up_<gear>_<path>` and saved with the tools' upgrades. Used by ScoutGoggles_V3.
- `GearServer`: tier parts on the goggles, cooldown and range by tier, scan mode, the artifact ping.
- `GearRow` also follows ForceMobileHud.

## Changed in V2 (2026-12-29)
- New `Shared.Gear.GearRow`: where the row of gear buttons starts. On touch screens it goes under the water card. Used by ScoutGoggles_V2, OasisLantern_V2 and ScarabPets_V2.
- Not tested: a real phone.

The system behind the gear players wear: Oasis Lantern, Scout Goggle Wrap, Desert Sand Boots. Each item's model, sounds and screen script
are saved as its own asset in `Models/`.

## Files in `WornGear_V5/` (exact Studio source, checked by checksum)
| File | Role |
|---|---|
| `ReplicatedStorage.Shared.Gear.GearConfig.luau` | Every number, colour, sound and price; `owns`, `stormShare`, `isNight` |
| `ReplicatedStorage.Shared.Gear.GearSound.luau` | Plays the gear's own sound once it loads, else a spare |
| `ServerScriptService.Gear.GearServer.luau` | Puts gear on its owner, goggles scan, lantern on/off |
| `ServerScriptService.Gear.Run.luau` | Starts it |
| `EDITS_TO_GAME_SCRIPTS.md` | The edits to existing scripts |

## Prices (coins, TBD)
Oasis Lantern 6,000, Scout Goggle Wrap 10,000, Desert Sand Boots 18,000. Bought once, kept as `Owns_<id>`. Hide in the book hides the look only.

## Remotes (made by the server)
`ReplicatedStorage.GearEvents.Scan`, `ReplicatedStorage.GearEvents.Lantern`. Both check ownership and limit how often they answer.

## Depends on
OasisLantern_V1, ScoutGoggles_V1, DesertSandBoots_V1, WorldAtmosphere_V5; `Water.Shop`, `PlayerData`, `Restore`, `GameUI` as in Studio on 2026-12-27.

## Not verified
A real phone, two real players.
