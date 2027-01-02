# WaterJetpack — SPEC (V8, CURRENT)

## Changed in V8 (2027-01-02)
- Same fix as the suit: FLY / UP, BOOST and DOWN buttons on touch (TouchButtons_V1).
- Tested in the simulator (iPhone 13): FLY and DOWN. Not tested: BOOST pressed, a real phone.

**Files changed (exact Studio source):** `ReplicatedStorage.Shared.Jetpack.JetpackState`, `StarterPlayer.StarterPlayerScripts.Features.JetpackFlight`, `StarterPlayer.StarterPlayerScripts.Features.JetpackHud`.

## Changed in V7 (2027-01-02)
- The Restoration Boost: twice the ground with every splash (`Monetization.widen`).
- Checked: flown with the boost on, in Studio.

## Changed in V6 (2027-01-01)
- It comes off in a saddle. Changing straight from the suit keeps third person. Ground is paid once.
- Saddle: tested in Studio.

## Changed in V5 (2027-01-01)
- The milestones' 2x speed and 3x power count for the ground it waters, and the 2x coins.

## Changed in V4 (2027-01-01)
- A sandstorm slows level flight by the same share as walking (WorldAtmosphere_V9): 13 and 20 studs/s instead of 34 and 54. Going up and down is unchanged.

Measured in Studio Play: 12.8 and 20.4 in a storm, 54.5 in clear weather.

**Files changed (exact Studio source):** `StarterPlayer.StarterPlayerScripts.Features.JetpackFlight`.

## Changed in V3 (2026-12-30)
- It belongs to the Jetpack pass (Monetization_V3) and is in the Robux shop. `GiveTo` is "Owners" now; before, the game's owner had it for nothing in live servers. The pass is not created yet, so no live player can have it.
- A gift still works: `Owns_WaterJetpack`, which is saved.
- With Auto Refill it never runs dry. Tested in Studio: 10 seconds of flight, always full.

**Files changed (exact Studio source):** `ReplicatedStorage.Shared.Jetpack.JetpackConfig`, `ServerScriptService.Jetpack.JetpackServer`.
**Files added:** `Previews/Infinite_Water_Flight.jpg`.

**What it is:** the water jetpack, third person only.

Files are in `WaterJetpack_V7/`.

## Changes from V1 (new in V2)
- `JetpackConfig.ThirdPersonOnly = true` replaces `AutoThirdPerson`: while the jetpack is worn the view is third person. C and Settings cannot change it (player attribute `ThirdPersonOnly`, FirstPerson_V4).
- Taking it off or dying gives the player's own view back.

Verified: third person on wearing, C and the setting refused, takeoff and hover, first person back after swapping tool and after dying. Not verified: the state after landing.

---
## Carried over from the previous SPEC (still accurate unless changed above)

**What it is:** a water-powered jetpack worn on the back (owner brief and reference board, 2026-12-25). The player flies freely
and its two water jets turn the ground below green. Separate from the watering drone.
How to use and tune it, and what was tested: [GUIDE.md](WaterJetpack_V3/GUIDE.md).

## Files in `WaterJetpack_V7/`
| File | Role |
|---|---|
| `*.luau` with a Studio path as its name | Exact Studio source (10 scripts, checked by checksum) |
| `Build_WaterJetpack.luau` | Rebuilds the wearable model, its joints and the remote in Studio from the uploaded meshes |
| `EDITS_TO_GAME_SCRIPTS.md` | The edits to nine existing scripts |
| `Blender/` | `.blend` (model, mannequin, 13 `JETPACK_` actions), `.glb` (use this to import), `.fbx`, pose and part tables |
| `Textures/`, `Audio/`, `Previews/` | Baked PBR set (1024); 11 original sounds; stills |

**Fidelity:** scripts, Blender project, textures and sounds are the real files. The Studio model has no native `.rbxm` export
here, so it is saved as a rebuild script. The gameplay video (`Jetpack_Gameplay.mp4`) stays on the owner's PC in
`Documents/GreenDesertDrone/Jetpack/Previews/`.

## Key values (JetpackConfig, all TBD balance)
Tank 120, 1.6 water a second (x2 boosting), refills at 34 a second. Speed 34, boost 54, climb 17, sink 15, hover height 9, highest
46. Two patches of radius 4 (up to 5.5 when high). Pays coins like any water tool: about 40 a second over fresh sand.
`GiveTo` is "Studio": everyone in Studio, only the owner in live servers.

## Model
29 parts (28 meshes and the handle), 20,896 triangles, one shared 1024 PBR set. PrimaryPart `PackHandle` at the middle of the
wearer's upper back, forward -Z, 1 stud per Blender metre. The thrusters turn on Motor6Ds `ThrusterGimbal_Left/Right`.

## Uploaded assets (creator user 4196286786)
Model 96981296188628 (its colour texture is replaced by 128846176477828); sounds: thrust 115605535813298, wind 125018577046867,
activate 106670954499490, takeoff 110702065542946, impact 127416026859738 and 73280211043836, low water 97144724624215, empty
121001458701917, landing 93711835653933, refill 131596044264554, refill complete 114232824549765.

## Depends on
- WaterSystem (`Tools`, `ToolModels`, `Sources`, `Restore`, `Growth`, `Areas`, `Config`, `ToolStats`, `Refill`, `RealWater`,
  `WaterFX`, `WaterEmitterConfig`, `WaterEvents`) as it is in Studio on 2026-12-25, newer than WaterSystem_V16.
- FlyingWateringDrone_V1's edit to `Restore.water` (its fourth value).
- Analytics, FirstPerson (the `ThirdPerson` attribute), GameUI (`WaterCard`, `UILook`), PreLobby (`Shared.GameMode`).

## Not verified
Other players' view, phones and gamepads, R6 bodies, very small or tall avatars, saving and rejoining, a live server.

## Not finished
How players get it (coins, Robux or free) is not decided. A shop only has to set the attribute `Owns_WaterJetpack`; then set
`GiveTo` to "Owners".
