# Flying Watering Drone: guide

## Change how it behaves

Everything is in **ReplicatedStorage > Shared > Drone > DroneConfig**.

| Setting | Now | What it does |
|---|---|---|
| WorldDrones | 1 | Drones the server flies by itself (0 = none until a shop spawns one) |
| MaxDrones | 3 | Most drones on one server |
| PaysCoins | false | true: ground the drone restores pays coins |
| MaxWaterCapacity / CurrentWater | 100 / 100 | Tank size / starting water |
| LowWaterThreshold | 20 | Goes to refill at or below this |
| ReturnSafetyReserve | 8 | Never sprayed (plus 1 per 100 studs to the nearest water) |
| WaterConsumptionPerSecond, NozzleCount, SprayDuration | 0.5, 8, 5 | 20 water per patch, so 4 patches per tank |
| SprayRadius | 15 | Size of the patch that turns green |
| RefillRate, RefillHoverHeight | 12, 11 | About 7 seconds per refill |
| FlightHeight, FlightSpeed, TurnSpeed, ObstacleClearance | 60, 42, 110, 12 | Short hops fly lower (HopHeight 24) |
| PatrolBoundary, TargetSearchRadius, TargetScanInterval | map, 320, 0.6 | Where and how often it looks for dry sand |
| NoWaterRetryDelay | 15 | Wait before looking for water again |
| RefillCompletionChime, Sounds | - | Sound IDs and volumes |
| DebugMode | false | Shows the state and water over the drone and prints each step |

Quick debug switch: add the attribute `DroneDebug` = true to Workspace.

## Water sources and home

`Workspace > Gameplay > DroneWaterSources`. Each marker is an invisible part over open water with the tag `DroneWaterSource`.
- Add one: copy a marker and move it over open water.
- Turn one off: set its attribute `Enabled` to false.
- `NeedsSpring`: the drone only uses it after a player has found that hidden spring.
- `DroneHome` is where the drone starts and waits.

## How it decides

```
IDLE > SEARCHING > SELECT_NEXT_TARGET > TRAVEL_TO_TARGET > WATERING > SEARCHING ...
                         | not enough water for the patch and the way back
                         v
   RETURNING_TO_WATER > POSITIONING_FOR_REFILL > REFILLING > RESUMING_MISSION > TRAVEL_TO_TARGET
                         | no usable water: NO_WATER_SOURCE (goes home, tries again)
```

## Where everything is in Studio

```
ReplicatedStorage.Shared.Drone
  DroneConfig            settings
  DroneClips             the Blender animation curves
  DroneEffects           spray, splash, refill, rotor wash, sounds
  FlyingWateringDrone    the model (PrimaryPart = Root, forward = -Z)
ServerScriptService.Drone
  Run                    starts it
  DroneController        the only script that changes the drone's state
  DroneNavigation, DroneTargetSelector, DroneWaterManager, DroneDebug
StarterPlayerScripts.Features.DroneClient    draws and animates drones on each screen
```

Two of your existing scripts were changed:
- `Water.Restore`: `Restore.water` takes an optional 4th value that skips the coins.
- `Features.ToolEffects`: the drone's patches play the growth sound without the flat green disc.

## Give a player a drone (for the shop later)

```lua
local Drones = require(game.ServerScriptService.Drone.DroneController)
local drone = Drones.spawn({ owner = player }) -- nil if the server already has MaxDrones
-- drone:setPaused(true), drone:destroy(); it is removed by itself when its owner leaves
```

## Model parts

DroneBody, TopFrame, LandingLeg_Left/Right, WaterTank, TankWaterBase, TankWaterVolume, TankWaterSurface, SprayBoom_Left/Right,
Nozzle_01-08, NozzleGlow_01-08, RotorArm_01-04, Propeller_01-04, RotorBlur_01-04, IndicatorLight_Green_01-05, Sensor_Front,
Sensor_Bottom. Attachments on Root: SprayOrigin_01-08, RefillEffectOrigin.
16,540 triangles, one shared 1024 texture set. 1 Blender metre = 4 studs. In Blender forward is +Y.

## Animations

In the .blend, on **DroneRig**: IDLE_HOVER, FLY_FORWARD, FLY_BACKWARD, BANK_LEFT, BANK_RIGHT, ASCEND, DESCEND, WATERING_HOVER,
REFILL_HOVER, TAKEOFF, LANDING. On the propellers: PROPELLER_SPIN_CCW / CW. Press Play in Blender for the preview mission.
The game plays the same curves from DroneClips, so there are no Animation assets to upload. TAKEOFF and LANDING are not used in
the game, because the drone hovers at home instead of landing.

## Import it again after changing the model

1. Select the drone parts in Blender (not RotorBlur) and export `Export/FlyingWateringDrone.glb`. Use the GLB, not the FBX: it
   keeps the textures on every part.
2. In Studio: Avatar or Home tab > Import 3D, and pick the GLB.
3. It arrives small and turned half round. Scale it x4, turn it 180 degrees, then replace the MeshIds in FlyingWateringDrone.

## Uploaded assets

Model 102316874540107, rotor blur 89627216418704. Sounds: rotor fly 101720980382441, rotor hover 74613504101746, spray
83426665295591, refill 90373451558209, chime 79016691284241, splash 118523908631344 and 83590786492706, beep 102417749845965.

## Test checklist

Checked in Studio playtests (2026-12-25, fresh test save):
- [x] Starts with a full tank, propellers spin, hovers smoothly
- [x] Finds dry sand, flies there without teleporting, sprays from all 8 nozzles
- [x] Watering uses water and grows your existing grass
- [x] Returns at 20 water to the nearest source, refills to 100, chimes once
- [x] Goes back to its remembered patch, or picks another if someone else watered it
- [x] All water sources off: goes home, waits, recovers when they are back on
- [x] 150 simulated routes across the map: all arrived; 1 lightly brushed a palm frond
- [x] 3 drones at once: about 8 ms a frame on this computer

Not tested yet:
- [ ] A real server with several players
- [ ] Phones and tablets
- [ ] Hidden springs as refill points after they are found
- [ ] Heatwave water use, and pausing a drone
- [ ] Long sessions, until most of the map is green
