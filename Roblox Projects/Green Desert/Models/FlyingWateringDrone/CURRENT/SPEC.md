# FlyingWateringDrone — SPEC (V1, CURRENT)

**What it is:** an autonomous agricultural watering drone (owner brief and reference board, 2026-12-25). It patrols the map,
finds dry sand, waters it with eight nozzles, flies to water when its tank is low, refills and resumes its mission.
How to use and tune it: [GUIDE.md](FlyingWateringDrone_V1/GUIDE.md).

## Files in `FlyingWateringDrone_V1/`
| File | Role |
|---|---|
| `*.luau` with a Studio path as its name | Exact Studio source (10 scripts, checked by checksum) |
| `Build_FlyingWateringDrone.luau` | Rebuilds the model and the water markers in Studio from the uploaded meshes |
| `EDITS_TO_WATER_SCRIPTS.md` | The edits to `Water.Restore` and `Features.ToolEffects` |
| `Blender/` | `.blend` (model, 13 actions, water preview scene), `.glb` (use this to import), `.fbx`, clip and part tables |
| `Textures/`, `Audio/`, `Previews/` | Baked PBR set and rotor blur; 8 original sounds; stills |

**Fidelity:** scripts, Blender project, textures and sounds are the real files. The Studio model has no native `.rbxm` export
here, so it is saved as a rebuild script. The preview video (`Drone_Mission_Preview.mp4`) stays on the owner's PC in
`Documents/GreenDesertDrone/Previews/`.

## Key values (DroneConfig, all TBD balance)
Tank 100, 20 water per patch (4 patches), refills at 20 or less, about 7 s to fill, patch radius 15, cruise height 60, speed 42.
`WorldDrones` 1, `MaxDrones` 3, `PaysCoins` false: restored ground counts and saves for the player but pays no coins.

## Model
46 parts, 16,540 triangles, one shared 1024 PBR set. Boom 14.6 studs wide. PrimaryPart `Root`, forward -Z, 4 studs per Blender metre.
Nothing collides, touches or can be ray-hit. The server moves one invisible part per drone; each screen draws the model.

## Uploaded assets (creator user 4196286786)
Model 102316874540107; rotor blur 89627216418704; sounds: rotor fly 101720980382441, rotor hover 74613504101746, spray
83426665295591, refill 90373451558209, chime 79016691284241, splash 118523908631344 and 83590786492706, beep 102417749845965.

## Depends on
- WaterSystem (`Water.Restore`, `Water.Growth`, `Water.Config`, `RealWater`, `WaterFX`, `WaterEmitterConfig`, remote
  `WaterEvents.Impact`) as it is in Studio on 2026-12-25: `Restore.starter`, used to stay off the tutorial patch, is newer than
  WaterSystem_V16.
- PreLobby (`Shared.GameMode`, `Lobby.Party`), Map.Secrets (hidden springs).

## Verified / not verified (Studio, 2026-12-25)
- Verified: the full loop on a fresh save; refill 20 to 100 with one chime; remembered patch, and a new one when it was already
  watered; no water sources, then recovery; 150 of 150 simulated routes arrived, 1 brushed a palm frond; 3 drones at a median of
  about 8 ms a frame; no coins paid.
- Not verified: a live server with several players, phones, hidden springs as sources, heatwave, pausing, very long sessions.

## Not finished
- Not for sale yet. The owner's plan is a coin item, at most 3, each costing more; prices are TBD. For now every desert server
  flies one free drone (set `WorldDrones` to 0 to turn it off).
