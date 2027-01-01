# CamelRide — SPEC (V11, CURRENT)

## Changed in V11 (2027-01-01)
- **Speed:** 24 normal, 40 with boost, 9 backing up (were 18, 32, 7). It speeds up at 21 and brakes at 38 studs/s per second.
- **Gaits:** it runs from 20.5 studs/s up, trots from 10.5, walks below. At 24 the old trot would have had to scurry.
- **Sandstorm:** slows the ridden camel by the same share as a walker (`Shared.World.StormSlow`, WorldAtmosphere_V9): 9 and 15, with Sand Boots 18 and 30. Not in the Ever Oasis.
- The rider sits astride now (RidingPoses_V1).

Measured in Studio Play: 24.2 and 40.5; in a storm 9.0 and 15.1; with the boots 30.3 at full speed. Not tested: a phone, a controller, a second player watching.

**Files changed (exact Studio source):** `ServerScriptService.CamelRide`.

## Changed in V10 (2026-12-30)
- Only owners of the Camel Rider pass can ride. Anyone else who gets on the seat is taken off again within about a second.
- The sign beside the camel is the new model (CamelSign_V1).
- With the Auto Refill pass the camel's water never runs out (`Water.Tools`, WaterSystem_V17).

**Files changed (exact Studio source):** `ServerScriptService.CamelRide`.

## Changed in V9 (2026-12-29)
- **A herd:** a camel always waits by the tent. When it is ridden off another takes its place, up to 6. A camel left elsewhere for 120 s leaves, and
  so does a spare one at the tent after 15 s. All camels are named `Camel` in `Workspace.Gameplay`.
- `CamelReserve` keeps the water of every ridden camel (`clear`, `step` take the camel). The camel sign shows the real "25 stud soak".
- `WaterClient`: the aim looks past every camel (last part of `EDITS_TO_GAME_SCRIPTS.md`).
- Tested in Studio: riding off, the new camel, the idle one leaving. Not tested: two riders at once.

**What it is:** everything that makes the rideable camel work: riding, animation, drinking, the water stream, effects and sounds.

Files are in `CamelRide_V11/`.

## Changes from V7 (new in V8)
- **No more shaking.** The server and the rider's screen both moved the rider's seat, and the camera read it in between. Now
  `CamelRide` moves the camel and seat only when they have somewhere new to be, and `CamelAnimator` places everything just before the
  camera (`BindToRenderStep`, Camera - 1).
- **Gliding.** Each screen moves the camel smoothly between the server's positions (`glide` in `CamelAnimator`). Looks only: the server
  still decides where the camel is.
- Animation changes that interrupt each other, and the kneel, fade from the pose on the screen instead of jumping.
- **One held stream.** Holding the button pours an unbroken jet that follows the aim, until it is let go, the rider gets off or the
  canister is empty. A tap gives a short squirt. Build-up 0.30 s (was 0.45).
- Water: 5 every 0.25 s, growth amount 2 (was 10 every 0.5 s, amount 4), so the same per second. Every second helping counts as a pour.
- Signals: `StreamStart`, `StreamEnd` and `Hold` replace `WaterRelease`.
- New looping sound `WaterStream`, asset 94481272868715 (user 4196286786), made from the camel's own spray sound.
- Shared script edits: `CamelRide_V11/EDITS_TO_GAME_SCRIPTS.md`.

Verified (Studio Play, fresh save, PC): no back-and-forth standing, trotting, turning or braking (one 0.04 stud blip when galloping
into something); the canister drains to 0 with no break in the jet; letting go, a tap, pouring while trotting, and getting off
mid-pour all stop it cleanly; no script errors.

Not verified: a phone, a live server or real lag, a second player watching, braking from a full gallop in the open after the last
smoothing change, the new sound by ear (it loads and plays).

**Where older text below differs, this section is right** (0.45 s build-up, 0.12 s repeats, 10 a spray, cooldown 0.5 s and
`CamelRide_V7/` paths are the old values).

---
## Carried over from V7

### Changes from V6 (V7)
- The "Camel Canister" (CamelWater) has no hotbar slot or bag square and cannot be given. It exists only while riding.
- `CamelReserve`: when the rider's hands are empty the camel's water is in use again.
- An old save that holds `Owns_CamelWater` loses it when it is next written.
- Shared script edits: `CamelRide_V7/EDITS_TO_GAME_SCRIPTS.md`. WaterCamel_V1's `Camel_Scripts.rbxm` holds the older CamelReserve: use the file here.

Verified: no slot on foot or riding; ride, spray (150 to 130), bottle out and away again, getting off. Not verified: cleaning a real old save (read in code only).

---
## Carried over from the previous SPEC (still accurate unless changed above)

**What it is:** everything that makes the rideable camel work: riding, animation, drinking, spraying, effects and sounds. The model
is `Models/WaterCamel` (WaterCamel_V1). Exact Studio source in `CamelRide_V7/`; each file name is its Studio path.

| File | Type | Role |
|---|---|---|
| `ServerScriptService.CamelRide` | Script | Spawns the camel beside the tent, seats the rider, moves it, times the kneel |
| `ServerScriptService.Camel.CamelReserve` | ModuleScript | The camel's water: gives it to the rider, finds water in reach of the muzzle, drinking, spray build-up and origin |
| `ReplicatedStorage.Shared.Camel.CamelConfig` | ModuleScript | Every setting: refill, spray timing, effect switches, colours, sounds, size |
| `ReplicatedStorage.Shared.Camel.CamelSignals` | ModuleScript | The animation events on each screen |
| `ReplicatedStorage.Shared.Camel.CamelVFX`, `CamelSFX` | ModuleScripts | Effects and sounds |
| `ReplicatedStorage.Shared.CamelAnim` | ModuleScript | Loads the clips, samples and blends poses, poses the bones |
| `ReplicatedStorage.Shared.CamelAnim.Data.*` | 14 ModuleScripts | Rest pose and 13 clips made in Blender (children of the folder `CamelAnim.Data`) |
| `Features.CamelAnimator`, `Features.CamelEffects` | LocalScripts | Pose the camel and fire the events; answer them with effects and sounds |
| `Features.CamelRider` | LocalScript | Rider controls and the Ride prompt text |

## What changed in V6 (2026-12-26, camel rework)
- New model, rig and animations; `RiderSeat` is a real bone now, so the Saddle-bone fallback is gone.
- The camel sprays from its own mouth (0.45 s build-up, 0.12 s while spraying on) instead of the rider holding a water skin.
- Refilling is an animation: standing still at water it lowers its head and drinks 25% of the canister per gulp. It drinks only where
  its muzzle reaches water, or beside a discovered hidden spring.
- Footsteps and voice moved from CamelRider to CamelEffects with new sounds.
- Edits to five water scripts: `Models/WaterCamel/CURRENT/WaterCamel_V1/EDITS_TO_GAME_SCRIPTS.md`.

## Unchanged
- Spawn beside the market tent (16, 0, -21) with the Robux sign and Buy prompt; size 4.5x; collision (Blockcast sweep with slide,
  steps up to 3 studs, deep water blocks it); Camel Rider pass; `GameEvents.CamelInput` accepts numbers only, from the rider only.
- Water numbers (`Shared.Water.Config`, `Tools.CamelWater`): 150 water, 10 a spray, range 30, radius 15, cooldown 0.5 s. The server checks
  water, target, cooldown and radius (`Water.Use`).

## Dependencies
WaterCamel_V1, WaterSystem as in Studio on 2026-12-26 (newer than V16), Monetization, Analytics, PreLobby (`Shared.GameMode`).

## Verified / not verified
- Verified in Studio play tests on 2026-12-26: Ride prompt, kneel, riding, galloping, drinking 30 to 150, no drinking on dry sand, four
  sprays using 40 water and greening sand, the empty sound, getting off, no script errors.
- Not verified: phones, several players at once, a real purchase, a live server.

## Fidelity
Native script source; all 24 scripts match Studio by length and checksum at save time (checked again for V8).
