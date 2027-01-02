# RidingPoses — SPEC (V2, CURRENT)

## Changed in V2 (2027-01-01)
- The Aqua Exo-Suit counts as empty hands.

**What it is:** how a rider sits on the camel and the Prism Scarab: astride, a leg down each side, both hands on the saddle's handle. Roblox's own sitting animation put them there as if on a chair.

Files are in `RidingPoses_V2/`.

| File | Type | Role |
|---|---|---|
| `ReplicatedStorage.Shared.Riding.RidePoses` | ModuleScript | The numbers for each mount, and the pose worked out for a player's own body |
| `StarterPlayer.StarterPlayerScripts.Features.RiderPoser` | LocalScript | Poses every rider on this screen, before physics and after the animations |
| `Blender/RiderFit.blend` | Blender 5.3 | The camel and the scarab at game size, where the saddles were measured against the legs |
| `Previews/` | | Pictures from Studio Play |

## How it works
- Each mount has the place of the hips, the way thigh and shin point, the foot, and the handle. The joints are solved from the player's own joint positions, so small and tall bodies both reach.
- The body leans with speed and into turns, bounces with the camel's gait, breathes at rest, and crouches forward while the scarab hovers (attribute `HoverShown` on the mount, set by `ScarabClient`).
- A tool in the hand keeps its own arm animation; the legs stay astride. The camel's water and the jetpack leave the hands free.
- Looks only: nothing is sent over the network, and the seats and water are untouched.
- R15 bodies only (Motor6D and AnimationConstraint rigs). An R6 body keeps Roblox's own sitting pose.

## Depends on
CamelRide (seat `RideSeat`), ScarabPets_V5 (seat `ScarabSeat`), PreLobby (`Shared.GameMode`).

## Verified (Studio Play, PC)
Both mounts from several sides, standing and moving, hovering, with and without a tool, getting off, and a small, a normal and a tall body on the camel. No script errors.

## Not verified
A real phone, a second player watching, small and tall bodies on the scarab.
