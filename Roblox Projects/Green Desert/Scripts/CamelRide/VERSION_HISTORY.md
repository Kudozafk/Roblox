# CamelRide — Version History

## CamelRide_V11 — 2027-01-01 (CURRENT)
- 24 normal and 40 in boost, and sandstorms slow it while it is ridden. Owner: "change the camel to 24 normal and 40 in boost", "for the sandstorm it needs to affect everything even if you're riding something".
- Changed `CamelRide`.
- Approved: "this all approved so save to github" (2027-01-01).
- Previous version: CamelRide_V10, kept in `ARCHIVE/CamelRide_V10/`.

## CamelRide_V10 — 2026-12-30
- The camel is behind its pass. Owner: "don't let anybody ride it unless you buy it".
- New sign.
- Approved: "approve, we'll work on pricing later" (2026-12-30), to the question whether all of this work is approved.
- Previous version: CamelRide_V9, kept in `ARCHIVE/CamelRide_V9/`.

## CamelRide_V9 — 2026-12-29
- More than one camel: there is always one by the tent, up to 6, and camels left behind go away.
- Changed `CamelRide` and `CamelReserve`; one edit to `WaterClient`.
- Approved: "yes approved" (2026-12-29), to the question whether the no-grass areas and these fixes are approved.
- Previous version: CamelRide_V8, kept in `ARCHIVE/CamelRide_V8/`.

## CamelRide_V8 — 2026-12-28
- The ride no longer shakes, and holding the button pours one unbroken water stream until it is let go or the canister is empty.
- Owner: "whenever someone gets on the camel it starts jittering and shaking" and "holding down the fire button and it keeps shooting
  water out until it runs out". Approved: "approved" (2026-12-28).
- Changed 6 scripts, 18 unchanged from V7, one new sound; edits to three shared water scripts.
- Previous version: CamelRide_V7, kept in `ARCHIVE/CamelRide_V7/`.

## CamelRide_V7 — 2026-12-27 (archived)
- The camel's water is not a hotbar item any more (owner: "remove camel skin item").
- Approved: "approve" (2026-12-27), answering a report that said it would save this work and the older fixes with it.
- Previous version: CamelRide_V6, kept in `ARCHIVE/CamelRide_V6/`.

## CamelRide_V6 — 2026-12-26
- The camel rework: new model (WaterCamel_V1), 13 new animations, drinking with the muzzle at the water, spraying from the mouth,
  a canister that shows the real water amount, new effects and 16 new sounds. Animation data is saved in the repo for the first time.
- Changed 4 scripts, added 6 plus 14 animation data modules. Matches Studio by length and checksum.
- Approved: "approved" (2026-12-26), after the Studio playtests listed in SPEC.md.
- Previous version preserved in `ARCHIVE/CamelRide_V5/`.

## CamelRide_V5 — 2026-12-07 (archived)
- Analytics: each ride is logged at the seat (Analytics_V1).
- Changed 1 script; the other 3 unchanged from V4.
- Approved: "delete a19 and approve it all" (2026-12-07), scope "Everything in Studio". Matches Studio by length and checksum.
- Previous version preserved in `ARCHIVE/CamelRide_V4/`.

## CamelRide_V4 — 2026-12-06 (archived)
- Camel now spawns beside the market tent's south side; a wooden Robux sign stands by it with a Buy prompt (hidden once the player owns the pass; a pass with id 0 shows the sign but opens no purchase).
- Riders who own the pass get the camel's water skin (150 water, 15 stud soak) while riding; it refills when the camel stands at water.
- Soft footfalls in time with the stride, jingle removed.
- Streaming: the camel model is `Persistent`, so its prompt and animator find it at the start.
- Approved: "approved" (2026-12-06), scope chosen as "Everything in Studio" (streaming plus all other unsaved work). Each file matches Studio by byte length and checksum. Not verified: a real phone, two players at once.
- Previous version preserved in `ARCHIVE/CamelRide_V3/`.

## CamelRide_V3 — 2026-12-05 (archived)
- Camel size 4.5x the template (`SCALE = 4.5`), owner: "increase camel size", then "make him 1.5 times bigger" (was 2x).
- Spawn moved onto the stone bridge's centre line at (308, 0, 227). Before, riding straight ahead ended in the lake 75 studs on.
- Ride prompt reach is `6 * SCALE` (was 12 studs), so it scales with the camel.
- Tested in Studio play: a full gallop crossed the bridge to the island. Owner: "approved camel" (2026-12-05).
- Previous version archived at `ARCHIVE/CamelRide_V2/`.

## CamelRide_V2 — 2026-12-03
- The camel is now the rigged Blender camel (one hump, textured, fixed eyes) with Blender animations played on its bones: idle, walk, trot, gallop, kneel to sit and stand up (new `Features.CamelAnimator` and `Shared.CamelAnim`; clip data in `Shared.CamelAnim.Data`, kept in the place file).
- Size 2x the template (`SCALE = 2`), owner: "make the camel bigger than a roblox model" (about 9 studs tall).
- Rider seat fix: falls back to the Saddle bone when the RiderSeat bone is missing from the imported rig (before this nobody could ride).
- Also carries the 2026-11-30 work that was in the place but never saved: gaits with easing (trot, Shift / full-stick gallop, slow reverse), lean into turns, kneel on mount / dismount, controls through the PlayerModule (keyboard, gamepad, phone), footsteps / bells / snorts, and the Camel Rider game-pass gate.
- Owner requests: "fix the camel in blender and follow the project board reference", "add color and texture", "fix the eyes than import it to studio replacing the camel ... and add the scripts", "make the camel bigger". Approved: "approved" (2026-12-03).
- Previous version archived at `ARCHIVE/CamelRide_V1/`.

## CamelRide_V1 — 2026-11-29
- First approved version as its own asset: the camel collides with the world (Blockcast sweep with slide, steps up to 3 studs, water blocks it, turn probe), spawns at the stone bridge's landing facing the island, keeps the NaN input fix, and carries the one-line lobby guard. The client script (CamelRider) is saved for the first time.
- Owner request: "the camel shouldn't be phasing through objects". Approved: "approved". Verified: stops at objects, climbs steps, turn near a post no longer sticks; the 2 scripts match Studio by length and checksum.
- The earlier CamelRide (NaN fix) stays in SecurityFixes_V1.
