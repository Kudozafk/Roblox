# MagicWaterStaff — SPEC (V6, CURRENT)

## Changed in V6 (2027-01-02)
- Holding the button while the last spell cools down starts the charge by itself when it is over (PC too). Before, nothing happened.
- The CAST button is in WaterSystem_V27. Tested in the simulator and on PC: tap, charge; hold during the cooldown in the simulator. Not tested: a real phone, two fingers at once.

**Files changed (exact Studio source):** `ReplicatedStorage.Shared.Staff.StaffCharge`.

## Changed in V5 (2027-01-01)
- Half the wait during the milestones' 2x watering speed.

## Changed in V4 (2026-12-31)
`StaffEffects`: spells near the player still play while the sky view's camera is high up (`Shared.SkyView.Eye`).

This version also takes in the edits to these scripts that were approved on 2026-12-29 and 2026-12-30 and were saved until now only as notes with other assets.

**Files changed (exact Studio source):** `ServerScriptService.Staff.StaffServer`, `StarterPlayer.StarterPlayerScripts.Features.StaffEffects`.

**What it is:** the Magic Water Staff, rebuilt from the owner's brief and reference board (2026-12-26): a twisted walnut staff with
antique gold, turquoise gems and a water orb, and its charged spell, the VERDANT OASIS SEAL. Hold to charge, let go, and five
orbs rise, float, fall one by one and turn the desert green for good. It replaces V1, its model and its charged spell.
How to use and tune it, event timing, and what was tested: [GUIDE.md](MagicWaterStaff_V5/GUIDE.md).

## What changed in V3 (2026-12-27)
Only `StaffConfig.Spell.restorationRadius`: 11 to 22, so the charged spell beats three taps with the same water (about 258 cells against 213, worked
out, **not measured in Play**). An orb let go early stays at 8.5. Quick-cast numbers are in ToolBalance_V1.
`Staff_Scripts.rbxm` holds V2's numbers, so it is only in `ARCHIVE/MagicWaterStaff_V2/`. Studio's `StaffServer` also has two newer lines that
tell the hotbar the cooldown (attributes `ReadyFor`, `ReadyAt`); they belong to the unsaved hotbar work and are not in this version.

## Files in `MagicWaterStaff_V5/`
| File | Role |
|---|---|
| `*.luau` with a Studio path as its name | Exact Studio source (10 scripts, checked by checksum) |
| `Build_MagicWaterStaff.luau` | Rebuilds the staff model and the effect meshes in Studio from the uploaded assets |
| `EDITS_TO_GAME_SCRIPTS.md` | The edits to five existing scripts |
| `Blender/MagicWaterStaff.blend` | Game model, high-detail source, effect meshes, rig, 6 actions; textures packed in |
| `Blender/*.glb` | The staff and the effect meshes for import |
| `Textures/`, `Audio/`, `Previews/` | Baked 2048 set and 11 effect pictures; 20 original sounds; stills |

**Fidelity:** scripts, Blender project, textures and sounds are the real files. The Studio model has no native `.rbxm` export here,
so it is saved as a rebuild script (compared with the live model: no differences). The gameplay clip (`Staff_In_Game.mp4`)
stays on the owner's PC in `Documents/GreenDesertStaff/`.

## Key values (Shared.Staff.StaffConfig, all TBD balance)
Charge 1.3 s, 5 orbs (2 to 4 when let go early), radius 22 per orb, spread 13, water 15 at full charge, cooldown 3 s, range 35.
Quick cast, tank and range as in V1 (`Water.Config`).

## Not on sale yet
Game pass `MagicStaff` in `Shared.Monetization`: id 0, price 499 R$ (TBD). Live players cannot own the staff until the pass is
created and its id set there. `freeInStudio = true` lets it be tried in Studio play tests only.

## Model
26,088 triangles in 6 meshes plus 4 markers, 7.83 studs tall, one shared 2048 PBR set. PrimaryPart `Staff_GripPoint` where the
hand holds it. `Staff_Water` turns on the `OrbSpin` motor. Attachments in `Staff_Wood`: CastOrigin, StaffTip, EnergyPathLow,
EnergyPathHigh.

## Uploaded assets (creator user 4196286786)
Models: staff 113279578879377, effect meshes 80884850512785, scripts 138896379070065. Mesh and staff texture ids are in
`Build_MagicWaterStaff.luau`; effect pictures and sounds are in `StaffConfig` (`Textures`, `Sounds`). `Orb_Launch_03.ogg` is not
uploaded or used.

## Depends on
- WaterSystem (`Use`, `Run`, `ToolModels`, `Tools`, `Restore`, `Growth`, `WaterGrowthBridge`, `Areas`, `Progress`, `ToolStats`,
  `Config`, `WaterEmitterConfig`, `MagicStaffFX`, `WaterEvents`) as it is in Studio on 2026-12-26, newer than WaterSystem_V16.
- Monetization (pass MagicStaff), FirstPerson (the `ThirdPerson` attribute).

## Not verified
Two or more real players at once, a phone, a controller, a live server, buying the pass.
