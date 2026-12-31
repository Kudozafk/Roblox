# DesertSandBoots — SPEC (V2, CURRENT)

## Changed in V2 (2026-12-30)
- The boots' steps follow the real footfall (`GroundSense.stepped`, Footsteps_V1) instead of their own timer.

**Files changed (exact Studio source):** `StarterPlayer.StarterPlayerScripts.Features.BootsClient`.

**What it is:** worn boots from the owner's board "Desert Sand Boots" (2026-12-27). 18,000 coins (price TBD), always on.

## What they do
- Take 60% of the sandstorm's slowdown away, never all of it: 16 normally, 6 in a storm, 12 in a storm with boots.
- Sand puffs, fading boot prints (40 at most, 9 s), step sounds, soles that glow in a storm.

## Model
About 6,100 triangles a boot (body and gem), one 1024 texture. Scaled to each foot; on R6 it goes on the bottom of the leg.

## Uploaded assets (user 1376127518, shared with the game)
Model 77634670637134, icon 95366856327193, print 111957921004813, crunch 140457940232729 / 129352273630798 / 125274790533507,
leather 84387568044935 / 70376876568322.

## Depends on
WornGear_V1, WorldAtmosphere_V5 (the storm's slowdown).

## Verified (Studio Play)
Storm speeds, also when bought mid-storm; worn after respawn and rejoin; prints fade; R6, blocky, small, tall and wide bodies.

## Not verified
The direction of the boot prints after their last fix, a real phone, two real players, sounds by ear. The board's "Storm Stride" walk was not made.

**Fidelity:** scripts, Blender project, textures and sounds are the real files. The Studio model has no native `.rbxm` export here, so it
is saved as a rebuild script made from the live model's values. The same calls and values
were tried in Studio on 6 of the 11 gear parts and matched the live models; the whole script has not been run.
