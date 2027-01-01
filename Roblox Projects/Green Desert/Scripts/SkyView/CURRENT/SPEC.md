# SkyView — SPEC (V1, CURRENT)

**What it is:** the map view on M, after the owner's video of a moon game.
1. **M:** the camera rises about 330 studs over the player and the mini map opens in the corner (GameUI_V10, `Shared.UI.WorldMap`).
2. **M again:** it pulls back through a layer of cloud until the whole desert is in the picture, as one piece of land in the sky.
3. **M a third time:** it dives back into the player. The Map button of the HUD does the same (phones); Menu > Map still opens the World Map panel, which has a Sky View button.

It is the real world, live: the land turns green as anyone waters. The player walks, swims, rides, digs and waters all along; the cursor still aims. Wheel: zoom. Right mouse button: turn and tilt. Touch: one finger turns, a pinch zooms, and the bar at the top has its two buttons. Controller: right stick turns, B goes back.

## What the picture shows
Every player (picture, name, the way they face, a column of light; a friend outside the picture waits at its edge with the distance), the four lands with how green they are, water (hidden springs once found), the shop, the Treasure Tent, and the teleporters for Teleport Pass owners.

## How it works
- The game streams only 512 studs round a player. While somebody is up there, `ServerScriptService.SkyView` gives them nine more replication focuses over the whole map (`Player:AddReplicationFocus`), and takes them away 25 seconds after they come down. Ground that has not arrived yet is covered by cloud.
- Player attributes for the other scripts: `SkyStage` (1, 2 or nil), `SkyBody` (the body is seen from outside), `SkyLift` (0 to 1, how high). `DecorCentre` keeps the meadow round the player.
- `Shared.SkyView.Eye`: where small effects are seen from: the camera, or the player's body while up there.
- It closes by itself for a cutscene, the title screen and a dig. Dying up there is fine.

## Files
| File | What |
|---|---|
| `ReplicatedStorage.Shared.SkyView.SkyConfig` | Every number, picture and sound id |
| `ReplicatedStorage.Shared.SkyView.Eye` | See above |
| `ServerScriptService.SkyView` | Script: streaming |
| `StarterPlayer.StarterPlayerScripts.Features.SkyView` | LocalScript: camera, clouds, markers, keys |
| `Textures/`, `Audio/`, `Source/` | Clouds and sounds, and the scripts that made them |

Class names: `SkyConfig` and `Eye` are ModuleScripts. Asset ids: clouds 128258571129959, 140111056993065, 139736552439618; sounds 92103129776068 (rise), 103921972780953 (world), 119900558963451 (dive), 71695317686729 (wind).

## Depends on
GameUI_V10 (M, the Map button, `UIEvents.SkyView`, the mini map), WorldAtmosphere_V8 (light from up there), WaterSystem_V20 (aiming), FirstPerson_V5, AreaHud_V5, Artifacts_V4, ScarabPets_V4, MagicWaterStaff_V4.

## Tested in Studio Play
On the owner's PC: all three steps, walking, swimming and watering from up there, zoom and turning, day, night and sandstorm, dying up there, a dig started from up there, first and third person, the panel over the mini map. 72 frames a second over the whole desert, 84 on the ground. Friends were stand-ins. Previews were taken in Studio.
Not tested: a phone or a controller, two real players, the sounds by ear.

**Fidelity:** `.luau` files are the exact Studio source; `.rbxm` files are native Roblox exports (drag into Studio to restore).
