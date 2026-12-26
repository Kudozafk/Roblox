# Water Camel for Green Desert

How to use and tune the camel, its event timing, and what was tested. Scripts: `Scripts/CamelRide` (CamelRide_V6).

## Try it
1. Play, walk to the Camel Ride sign and use the Ride prompt. The camel kneels, you climb on, it stands up.
2. Stop at the oasis shore. After about half a second it lowers its head and drinks: 25% of the canister per gulp.
3. Aim at dry sand and spray. Each spray costs 10 of 150 water.

The oasis shore beside the sign works as the test spot in the game. `WaterCamel.blend` has a **TestScene** with a pool, dry sand and a restored green patch: press Space there to watch empty > drink > store > charge > spit > recover.

## Files
See SPEC.md. **In the .blend:** collections `Camel` (game model and rig), `VFX_Attachments` (MouthWaterPoint, ReservoirGlowPoint, GroundImpactPoint), `Preview`; the TestScene adds `TestGround` and `VFX_Preview`. The `HighDetail` and `Work` collections are only in the full file on the owner's PC.

## Model
About 37,000 triangles in 12 meshes on one 44-bone skeleton.
- **Body** 17,617, **Saddle** 9,342, **Tufts** 5,520, **Face** (eyes, teeth, tongue) 1,688, glow, glass, water and throat strips 2,856
- **Bones:** Root > Body > Hips, Spine1-2, Chest, Neck1-5, Head, Jaw; Ear, Eye and Lid left/right; Tail1-4; Saddle, RiderSeat, WaterLevel; front legs Scapula, UpperArm, Forearm, Cannon, Foot; back legs Thigh, Shin, Cannon, Foot
- The hump is an ordinary hump. Stored water shows only in the canister, the saddle lights and a throat glow while water moves.

## Animations (seconds)
Idle 8, ChargedIdle 4, EmptyIdle 6, Walk 1.05, Trot 0.62, Run 0.50, Drink 3.0, StoreWater 2.0, Charge 0.6, SpitWater 0.7, Recovery 0.8, KneelDown 1.25, StandUp 1.25.

They play from data modules (`CamelAnim.Data`) instead of uploaded animation ids. That lets the camel aim its head, reach down to the real water height and match its steps to its speed.

## Events, sounds and effects
| Event | When | Sound | Effect |
|---|---|---|---|
| Footstep | each foot lands | CamelFootsteps | FootDust |
| DrinkContact | 0.9 s into Drink | DrinkStart, then DrinkingLoop | DrinkSplash |
| DrinkTick | 1.25 s, then every 0.6 s | (loop) | WaterIntake, canister rises |
| RefillComplete | canister full | DrinkFinish | ReservoirCharge |
| StoreWater | head up, swallowing | WaterStore | glow runs throat to canister |
| ChargeStart | spray accepted by the server | AbilityCharge | MouthCharge |
| WaterRelease | 0.45 s later (0.12 s while spraying on) | WaterSpit | WaterJet, canister drops |
| GroundImpact | 0.32 to 0.80 s later, by distance | WaterImpact | GroundSplash |
| RestoreArea | server grows the ground | PlantGrowth | RestoreGrowth |
| AbilityComplete | end of Recovery | | back to Idle |
| Empty | sprayed with no water | AbilityEmpty | |

While idle it also plays CamelIdleBreath, CamelIdleSnort and CamelIdleGrumble.

## Settings
- **`Shared.Camel.CamelConfig`:** refill per gulp 0.25, seconds per gulp 0.6, charge 0.45, jet speed 58, `EFFECT_INTENSITY`, an on/off switch per effect, colours, sound ids and volumes, camel size 4.5
- **`Shared.Water.Config` > `Tools.CamelWater`:** maximum water 150, cost 10, range 30 studs, restoration radius 15 studs, cooldown 0.5 s

## Where things live in Studio
| Part | Place |
|---|---|
| Model | `ReplicatedStorage.Assets.Models.Camel` |
| Animation player and data | `ReplicatedStorage.Shared.CamelAnim` |
| Settings, events, VFX, SFX | `ReplicatedStorage.Shared.Camel` |
| Water reserve and drinking (server) | `ServerScriptService.Camel.CamelReserve` |
| Riding (server) | `ServerScriptService.CamelRide` |
| Spray check: water, target, cooldown, radius (server) | `ServerScriptService.Water.Use` |
| Animation, effects (each player's screen) | `StarterPlayerScripts.Features.CamelAnimator`, `CamelEffects` |
| Steering | `StarterPlayerScripts.Features.CamelRider` |

Changed game scripts: CamelRide, CamelRider, Water.Use, Water.ToolModels, Shared.Water.Config, WaterEmitterConfig, ToolEffects. The old camel and the originals of all of these are in `ServerStorage.Archive.Camel_V5`.

## Importing it again
1. Import `Camel_Roblox.glb` with Studio's 3D Importer, name it `CamelImport` and put it in ServerStorage.
2. Move the current `Assets.Models.Camel` out of the way.
3. Paste `Install_Camel_Model.luau` into the command bar. Keep the Motor6D joints: without them the skin stops bending.
4. Insert `Camel_Scripts.rbxm` and move each script to the place in the table above.

All sound and texture ids are real uploads on the owner's account. There are no placeholders.

## Checked in play mode
- Ride prompt, kneel, rider position, walking, galloping, dismounting
- Drinking 30 to 150 at the shore, with the muzzle at the water; no drinking on dry sand
- Spraying: four sprays used 40 water, landed on target and turned bare sand into grass and flowers
- Empty sound at 0 water; no script errors; about 130 frames per second

## Not checked, or worth knowing
- Phones, several players at once and a real purchase of the Camel Rider pass were not tested
- In Blender the canister's water level stays full. In the game it follows the real amount
- `WaterJet` in the .blend is a still for looking at the pose. The game draws its own moving jet
- On steep banks the camel stays level, so a foot can hang slightly over the edge
