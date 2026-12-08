# CamelRide — SPEC (V5, CURRENT)

## What changed in V5 (2026-12-07)
Changed from V4 (1 file): `ServerScriptService.CamelRide` logs each ride at the seat (`Analytics.camelRide`).
**Dependency added:** `ServerScriptService.Analytics` (Analytics_V1).
Folder `CamelRide_V5/` holds the exact Studio source of the changed file; the other 3 are the V4 copies, unchanged.

## What changed in V4 (2026-12-06)
Changed from V3: spawn beside the tent, Robux sign and Buy prompt, water skin, footfall sounds, `Persistent` camel model (StreamingEnabled).
Folder `CamelRide_V5/` holds the exact Studio source (file names are Studio paths).


**What it is:** the rideable camel, now the rigged Blender camel with its own animations. Exact Studio source in `CamelRide_V5/`; each file name is its Studio path.

| File | Type | Role |
|---|---|---|
| `ServerScriptService.CamelRide.luau` | Script | Builds the camel from `ReplicatedStorage.Assets.Models.Camel` (4.5x scale), seats the rider, moves it with gaits, times the kneel, moves the rider's seat with the kneel |
| `StarterPlayer.StarterPlayerScripts.Features.CamelRider.luau` | LocalScript | Rider controls (keyboard, gamepad, phone through the PlayerModule controls; Shift / full stick to gallop; Jump gets off), footsteps, bells, snorts, "Unlock Ride" prompt text |
| `StarterPlayer.StarterPlayerScripts.Features.CamelAnimator.luau` | LocalScript | Plays the Blender clips on every rigged camel on the client (Idle / Walk / Trot / Gallop by the Gait attribute, rate from Speed, backwards when reversing, kneel from KneelAt), cross-fades 0.25 s, skips camels over 260 studs away |
| `ReplicatedStorage.Shared.CamelAnim.luau` | ModuleScript | Loads the clip data (child folder `Data`), samples / blends poses, binds a rig (`rig`), poses bones (`apply`), world position of a bone (`boneWorld`), kneel timing (`kneelLength`, `kneelPose`) |

## Behaviour
- Spawns on the stone bridge centre line at the landing, (308, 0, 227), facing back at the island; walks head first along its LookVector. (V3: moved from (292, 0, 247), which was off the bridge.)
- `SCALE = 4.5` (V3; V2 was 2). Owner: "increase camel size", then "make him 1.5 times bigger".
- Gaits: trot 18, gallop 32, back 7 studs/s; accel 16, brake 30; turn 95 deg/s (slower at a gallop). Attributes for clients: `Riding`, `Speed`, `Gait` (Stand / Walk / Trot / Gallop), `Reverse`, `KneelAt`.
- Kneels for a rider getting on or off (Sit sped up 2.6x, 0.35 s rest, StandUp); the seat follows the saddle down and up.
- Rider seat: the Blender `RiderSeat` bone is not in the exported Roblox rig (no skin weights), so the seat uses the `Saddle` bone when `RiderSeat` is missing (fix 2026-12-02; before it the script errored and nobody could ride).
- Collision unchanged from V1: Blockcast sweep with slide, steps up to 3 studs, deep water blocks it, turn probe.
- Behind the Camel Rider game pass (`Shared.Monetization`, pass "Camel"): pressing Ride without it opens the purchase; a buyer standing by the camel is seated straight away; ownership is re-checked once with `UserOwnsGamePassAsync`.
- Input remote `GameEvents.CamelInput` (throttle, steer, gallop): numbers only, NaN rejected, only the current rider.
- One-line lobby guard at the top of every script.

## Camel model (in the place file, not in this save)
`ReplicatedStorage.Assets.Models.Camel` (attribute `Rigged = true`): 4 MeshParts with SurfaceAppearance, 38 Bones, AnimationController.
- Camel_Body rbxassetid://88399168647107, Camel_Saddle rbxassetid://127967310984377, Camel_Bridle rbxassetid://90608712605943, Camel_Eyes rbxassetid://75918605162271 (texture rbxassetid://130985462587885).
- Source on the owner's PC: `Roblox Projects/Green Desert/Camel/` (Blender_Source.blend, Camel.glb, Camel_Body.fbx, Camel_Textures.zip, Camel_Animations.fbx).

## Animation data (in the place file, not in this save)
`ReplicatedStorage.Shared.CamelAnim.Data`: 8 generated ModuleScripts (Rest, Idle, Walk, Trot, Gallop, Sit, SitIdle, StandUp; about 490 KB of keyframes) sampled from the Blender actions. The same data is on the PC as `Camel/CamelAnimData.rbxmx` (492,601 bytes); insert that file under `Shared.CamelAnim` to restore them.

## Dependencies
- WaterSystem_V11 (`Shared.GameMode`), `Shared.Monetization` (game passes; not yet a saved asset), `Shared.World.WorldConfig` (sound IDs), `SoundService.Sfx` + `SfxKit`, DesertMap_V1 (ground it rides over).

## Verified / not verified
- Verified 2026-12-02 in a Studio play test: the camel spawns at 2x, animates (idle, walk, trot, gallop, kneel), the rider sits on the saddle with the Saddle-bone fallback, no script errors.
- Not verified: several riders at once, phones, the real game-pass purchase on a live server.

## Fidelity
- Native script source; each file matches Studio by length and git blob SHA-1 at save time. The model and the 8 data modules are not in this save (see above).
