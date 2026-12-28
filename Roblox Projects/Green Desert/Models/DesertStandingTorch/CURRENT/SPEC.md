# DesertStandingTorch — SPEC (V1, CURRENT)

**What it is:** the ground-planted torches of the start oasis, from the owner's reference board and Blender brief (2026-12-28).
They replace the 20 lamp posts (`Landmarks.IslandLamps`) and the 4 bridge braziers with their stone posts.

## Files
| File | What |
|---|---|
| `ServerStorage.TorchKit.DesertTorch.rbxm` | The live template, native export |
| `Place_DesertTorches.luau` | Puts the 16 torches back at their live positions |
| `StarterPlayer.StarterPlayerScripts.Features.DesertTorches.luau` | Client script: light and flicker |
| `Blender/` | `.blend` (named parts, flame, desert scene), upload `.glb`, scripts that built them |
| `Textures/` | 2048 px colour, normal, roughness, metalness; 4x4 flame sheet |
| `Previews/` | Board, in-game pictures, the owner's reference and brief |

## Placement (16, tag `DesertTorch`, attribute `Spot`)
MainTent 2, TreasureTent 2, BridgeStart 2, BridgeEnd 2, OasisBack 8. In `Workspace.Map.Landmarks.DesertTorches`.

## Model
- About 19,100 triangles in 4 meshes: Wood, Iron, Cloth, Coals. One shared texture set. Scale 4.6 studs per metre; the owner's brief says
  180 cm, but it stands about 7.8 studs above the sand so the fire is over players' heads.
- Only the invisible `Post` part collides. The pivot is where the sand meets the stake.
- `Flame` holds the animated fire, sparks and smoke. `Light.Shine` is the PointLight (range 40, no shadows).

## Behaviour
- The fire always burns. Light 0.35 by day, 1.9 from 17.4 to 6.4 h and in a sandstorm, with flicker.
- Particles rest beyond 320 studs from the camera. Lobby servers do not run the script.

## Uploaded assets (user 4196286786)
Model 133403405366671, colour 80576477786599, normal 136684770234869, roughness 73136523017678, metalness 97037303327154, flame 113034481459190.

## Depends on
`Shared.GameMode`, the day/night clock and the `Weather` attribute (WorldAtmosphere_V6), MarketTent, TreasureTent and WornBridges for the spots.

## Verified (Studio Play, fresh save, PC)
All 16 present, none touching other objects; all four areas looked at by day, main tent, bridge start and back shore at night (night was forced
on the client); light rises from about 0.35 to 1.9; no script errors.

## Not verified
A sandstorm, a phone, frame rate, the far bridge end and treasure tent up close at night. `Place_DesertTorches.luau` has not been run.

## Watch out
- `ServerStorage.ModelBuilders.DesertMap` still builds the old bridge braziers. Running it again would bring them back.
- The saved `WornBridges_V2` file still contains those braziers and posts.
- The old lights are kept in the place at `ServerStorage.Archive.TorchSwap_2026-12-28_Before`.
