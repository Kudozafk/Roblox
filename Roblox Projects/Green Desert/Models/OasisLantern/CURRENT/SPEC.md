# OasisLantern — SPEC (V3, CURRENT)

## Changed in V3 (2027-01-01)
- Its button stays away during a dig and a discovery scene.

## Changed in V2 (2026-12-29)
- The button sits under the water card on touch screens (`Shared.Gear.GearRow`, WornGear_V2). Nothing else changed. Not tested on a real phone.

**What it is:** a brass lantern worn on the right hip, from the owner's board and build guide "Oasis Lantern" (2026-12-27).
6,000 coins in the Desert Villager's book (price TBD).

## What it does
- Lights itself at night (18.2 to 5.8) and in a sandstorm. L or its button switches it; that choice holds until day, night or storm
  next changes. The server decides (character attribute `LanternOn`).
- PointLight range 24, brightness 1.5, no shadows, seen by everyone.
- Takes 40% of the storm's haze away on the wearer's own screen (WorldAtmosphere_V5, `WorldClient`). Walk speed is unchanged.
- Swing, warm glow, fireflies on clear nights, a soft beam and an opening burst in storms; latch click, glass chime, soft hum.
- In first person the wearer sees the light but not the lantern; third person (C) and other players see it.

## Model
5 meshes (Frame, Glass, Drop, Flame, Belt), about 7,000 triangles. It hangs from its origin; scaled to the hip, at most 0.46 of the leg.

## Uploaded assets (user 1376127518, shared with the game)
Model 130781490831778, icon 88397870255923, click 93412403745553, chime 113703079889531, hum 120172252299955.

## Depends on
WornGear_V1 (numbers, wearing, on/off, selling), WorldAtmosphere_V5 (haze), `Shared.UILook`, `Shared.ItemIcons`, `Shared.GameMode`.

## Verified (Studio Play, fresh save)
Buying by click and the refusals; night, day storm, L, button, spam; respawn, rejoin (test store), Hide; six body shapes including R6;
24 lit lanterns at 60 fps on the owner's PC; no console errors.

## Not verified
A real phone, two real players, sounds by ear.

**Fidelity:** scripts, Blender project, textures and sounds are the real files. The Studio model has no native `.rbxm` export here, so it
is saved as a rebuild script made from the live model's values. The same calls and values
were tried in Studio on 6 of the 11 gear parts and matched the live models; the whole script has not been run.
