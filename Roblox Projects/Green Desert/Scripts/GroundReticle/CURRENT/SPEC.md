# GroundReticle — SPEC (V1, CURRENT)

**What it is:** the blue shape on the ground that shows what the held tool will water.

Files are in `GroundReticle_V1/`.

`GroundReticle.excerpt.luau` is the whole aim-ring part of `StarterPlayer.StarterPlayerScripts.Features.WaterClient` (lines 320 to 675 on 2026-12-27). It is an excerpt, not a script of its own: it uses names defined earlier in WaterClient. The full file also holds work that is not approved yet.

- Patches that touch are one shape with one outer line that follows the ground, with one even light-blue sheet inside.
- The sheet fades out where the ground is uneven; there only the line shows. White dot in the middle. At most 30 redraws a second.

Verified from above with can, bucket, sprayer, tank, dual guns and Terraformer, and the bucket on a slope: 60 fps, worst frame 20 ms. Not verified: the Staff's ring from above, phone.
