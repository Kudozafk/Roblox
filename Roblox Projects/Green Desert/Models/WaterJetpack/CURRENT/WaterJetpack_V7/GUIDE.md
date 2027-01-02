# Water Jetpack: guide

**Fly:** put it on from the hotbar. Space takes off and climbs, Left Ctrl goes down (to the ground: lands), WASD steers, Shift boosts, C changes view. Gamepad: A up, B down, L2 boost. Touch: jump button up, DOWN and BOOST buttons.

**Refill:** stand (or hover low) at any water and hold F, like every other tool. It fills over about 3 seconds.

20,896 triangles, 28 meshes. Pivot: the middle of the wearer's upper back. 1 Blender metre = 1 stud.

## In Studio
- `ReplicatedStorage.Assets.Models.WaterJetpack`: the wearable model (asset 96981296188628) with its thruster joints and jet origins
- `ReplicatedStorage.Shared.Jetpack`: `JetpackConfig` (every number), `JetpackPoses` (flying animations), `JetpackEffects` (water and sound), `JetpackState`
- `ServerScriptService.Jetpack`: `Run`, `JetpackServer` (who has one, takeoff checks, watering), `JetpackWaterManager` (water, refill)
- `StarterPlayerScripts.Features`: `JetpackFlight` (the only movement controller), `JetpackVisuals`, `JetpackHud`
- `ReplicatedStorage.WaterJetpackRemotes.Flight`: the screen may only say takeoff, land, boost

The flying animations are numbers in `JetpackPoses`, not Animation assets: they blend by how the player is really moving and there is nothing to upload.

Small edits in existing scripts, each marked 2026-12-25: `Water.Config`, `ToolStats`, `Progress`, `Use`, `Tools`, `ToolModels`, `Sources`, `WaterClient`, `ToolEffects`.

## Who gets one
`JetpackConfig.GiveTo`: `"Studio"` (now: everyone in Studio, only the owner in live servers), `"Everyone"`, or `"Owners"` (players whose attribute `Owns_WaterJetpack` is true; a shop sets it and it is saved).

## To bring the model in again
Run `Build_WaterJetpack.luau` in the command bar. Or import `Blender/WaterJetpack.glb` at 1 metre = 1 stud. Studio turns it half round. Keep the existing `Assets.Models.WaterJetpack` and swap meshes one for one, so its joints stay.

## Test checklist
Tested in Studio, one player, on 25 Dec 2026:
- [x] Model complete, fits the avatar's back, no severe clipping
- [x] Two separate thrusters, turning by themselves, pointing the right way
- [x] Tank level visible: falls in flight, rises in a refill, empties
- [x] Equip and unequip, also in mid-air
- [x] Takeoff burst; hover (0.00 studs drift over 2 seconds)
- [x] Forward 34, boost 54, sideways 28.9, back 22.1, climb 17, sink 15 studs a second
- [x] Height limit; map edge limit is set but was not flown to
- [x] Turning banks the body; jets differ left and right
- [x] Only dry land is watered; grass, bushes, coins, titles and daily goals come from the game's own system
- [x] Water use, low-water and empty behaviour, refill and its stop at full
- [x] Soft landing; full boost into a wall stops without a bounce
- [x] Death and respawn clean up; the water left is kept
- [x] All 11 sounds load
- [x] 88 frames a second on average in flight while recording, slowest frame 36 ms (this PC, High quality)

Not tested: other players' view of the flight, phones and gamepads, R6 bodies, very small or very tall avatars, saving and rejoining, a full 75-second tank, sandstorm and heatwave.
