# ScoutGoggles — SPEC (V2, archived)

## Changed in V2 (2026-12-29)
- The button sits under the water card on touch screens (`Shared.Gear.GearRow`, WornGear_V2). Nothing else changed. Not tested on a real phone.

**What it is:** the Scout Goggle Wrap from the owner's board (2026-12-27). 10,000 coins (price TBD). Upgrades come later (owner).

## What it does
- G or its button: dry ground within 130 studs glows for 4 s, only on that player's screen. 30 s cooldown kept by the server.
- With nothing dry near, one tall pillar shows the nearest dry ground within 900 studs.
- Worn as an Accessory; hair, hats and glasses are hidden while it shows.

## Model
Wrap about 8,000 triangles, lens 448, one 1024 texture.

## Uploaded assets (user 1376127518, shared with the game)
Model 85246159766255, icon 116432424425373, marker 131582956375135, click 108018204151089, ping 119953563299899, ready 134546766919899.

## Depends on
WornGear_V1 (scan on the server), `Water.Restore.eachBare`, `Shared.UILook`, `Shared.ItemIcons`, `Shared.GameMode`.

## Verified (Studio Play)
Buying and the refusals; 60 patches lit and cleared; 15 spam requests did not move the cooldown; the far pillar; respawn and rejoin; six body shapes.

## Not verified
A real phone, two real players, sounds by ear.

**Fidelity:** scripts, Blender project, textures and sounds are the real files. The Studio model has no native `.rbxm` export here, so it
is saved as a rebuild script made from the live model's values. The same calls and values
were tried in Studio on 6 of the 11 gear parts and matched the live models; the whole script has not been run.
