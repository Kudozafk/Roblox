# MagicWaterStaff_V2: how to use and tune it, with the Verdant Oasis Seal

Status: approved 2026-12-26.

## How to use it
- Hold the button to charge (1.3 s). Let go to cast.
- Full charge: 5 orbs, 15 water, 3 s cooldown.
- Let go early: 2 to 4 orbs, a smaller patch, less water, shorter cooldown.
- A quick tap is the normal cast (5 water).
- The staff's game pass does not exist yet (id 0), so live players cannot own it. It can be tried in Studio because of
  `freeInStudio = true` in `ReplicatedStorage.Shared.Monetization`. Live servers ignore that setting.

## Settings
All in `ReplicatedStorage.Shared.Staff.StaffConfig`, table `Spell`:

| Setting | Name | Now |
|---|---|---|
| Charge duration | chargeTime | 1.3 s |
| Projectile count | projectileCount | 5 |
| Launch height | launchHeight | 18 studs above the target |
| Hover duration | hoverDuration | 0.6 s |
| Falling speed | fallingSpeed | 108 studs/s at the ground |
| Impact spacing | impactSpacing | 0.22 s |
| Restoration radius | restorationRadius | 22 studs per orb (V2: 11) (weakRadius 8.5) |
| Cooldown | cooldown | 3 s |
| Water at full charge | fullChargeWaterCost | 3 x a normal cast |

The same file holds colours, sound volumes, and an on/off switch for each effect system.

## Scripts
| Script | Job |
|---|---|
| Shared.Staff.StaffConfig | settings |
| Shared.Staff.StaffPath | orb flight; server and screens use the same sums |
| Shared.Staff.StaffAnim | the six animations |
| Shared.Staff.StaffVFX | charging, full charge, launch, orbs, impact, seal, growth |
| Shared.Staff.StaffSFX | sounds |
| Shared.Staff.StaffCharge | the button, the charge meter, the landing rings |
| Features.StaffControl | body and staff movement |
| Features.StaffEffects | draws every player's spell |
| ServerScriptService.Staff.StaffServer | checks and times every cast |
| ServerScriptService.Staff.StaffRestoration | turns the ground green |

Existing scripts changed: Water.Use, Water.Config, WaterClient, ToolEffects, Monetization. Their originals, the old staff
and the old spell are in `ServerStorage.Archive.MagicWaterStaff_V1`.

## Timing after letting go
Orbs leave from 0.20 s, 0.075 s apart; climb 0.68 s; float 0.6 s after the last one is up; fall one by one, landing
0.22 s apart; each patch spreads over 0.75 s.

## Blender project: MagicWaterStaff.blend
- Collections: MagicWaterStaff, HighDetail, VFX_Meshes, VFX_Preview, Attachments, Character_Rig, Export_Roblox, Preview
- Actions (60 fps): Staff_Idle, Staff_Charging, Staff_FullCharge, Staff_Casting, Staff_QuickCast, Staff_Recovery
- Bones for the staff: Staff, Staff_OrbWater, Staff_RingA, Staff_RingB
- Attachments: CastOrigin_OrbCenter, GripPoint, StaffTip, StaffFoot, EnergyPath_Low, EnergyPath_High
- Game model: 26,088 triangles, one 2048 texture set

## Tested in Studio
- Full, half and tap casts; water cost and number of orbs
- Cooldown, empty water, low water, putting the staff away while charging, walking while charging
- Fake requests: no charge, instant release, aim 5,000 studs away, broken aim, 40 at once
- First person with the real mouse button, and third person
- About 125 fps while casting (143 standing still) on this PC; no leftover parts after repeated casts
- All 19 sounds and 11 textures load

## Not tested
- Two or more real players at once
- A real phone or tablet, or a controller
- The published game
