# Footsteps — SPEC (V1, CURRENT)

**What it is:** footsteps that match the ground: sand, wet sand, grass, dirt, rock, stone, wood, cloth and water.

- `Shared.World.GroundSense` finds what is under the feet. A part can name its own ground with the attribute `Ground`.
- `Features.Footsteps` plays a step for everyone near and tells other scripts (`GroundSense.stepped`), such as DesertSandBoots_V2.
- `Audio/Footsteps_Terrain.ogg` holds every step in one file. All recordings are CC0; see `Audio/CREDITS.md`.

## Tested in Studio Play
Every ground was walked on. Not tested: two players, judged by ear.

**Fidelity:** `.luau` files are the exact Studio source; `.rbxm` files are native Roblox exports (drag into Studio to restore).
