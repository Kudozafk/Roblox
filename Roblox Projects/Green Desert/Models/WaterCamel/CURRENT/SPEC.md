# WaterCamel — SPEC (V1, CURRENT)

**What it is:** the rideable camel's model, rebuilt from the owner's brief and reference image (2026-12-25). It drinks water,
carries it in a glowing saddle canister and sprays it from its mouth to turn desert green. It replaces the earlier camel model,
which was never saved in this repo (it is kept in the place, in `ServerStorage.Archive.Camel_V5`).
The scripts that ride, animate and light it up are `Scripts/CamelRide` (CamelRide_V6).
How to use and tune it, event timing, and what was tested: [GUIDE.md](WaterCamel_V1/GUIDE.md).

## Files in `WaterCamel_V1/`
| File | Role |
|---|---|
| `Blender/WaterCamel.blend` | Game model, 44-bone rig, 13 actions, named VFX points, TestScene; textures packed in |
| `Blender/Camel_Roblox.glb` | The skinned model for Roblox |
| `Textures/`, `Audio/`, `Previews/` | Baked maps (body and saddle 2048); 16 original sounds; stills |
| `Install_Camel_Model.luau` | Turns a fresh import of the GLB into `ReplicatedStorage.Assets.Models.Camel` |
| `Camel_Scripts.rbxm` | The new scripts and animation data as one Studio import |
| `EDITS_TO_GAME_SCRIPTS.md` | The edits to five existing scripts |

**Fidelity:** the GLB, textures, sounds and scripts are the real files. The Studio model has no native `.rbxm` export here, so it is
saved as the GLB plus the install script. `WaterCamel.blend` leaves out the high-detail sculpt and fur the maps were baked from:
the full file (356 MB, over GitHub's limit) exists only on the owner's PC, in `Documents/GreenDesertCamel/Camel.blend`. The
gameplay clip is there too, in `Documents/GreenDesertDrone/Camel/`.

## Model
12 skinned MeshParts, about 37,000 triangles, scaled 4.5x in the game. PrimaryPart `RootPart` on the ground between the feet,
pivot facing the head (-Z). The Motor6Ds between `RootPart` and each mesh must stay, or the skin stops bending.

## Uploaded assets (creator user 4196286786)
Model 95049452143395; face texture 81707839618693. Sounds: breath 121490870833875, snort 102743005975137, grumble 70402247515873,
footsteps 132825833764861, 134026735511812, 132453381796693 and 78299855397479, drink start 83429470820402, drinking loop
136928407885209, drink finish 132060984398527, water store 91690492135062, charge 82007918322968, spit 124643860577760, impact
134300628676335, plant growth 121722069399907, empty 105999403393129.

## Depends on
- CamelRide_V6 (all behaviour), Monetization (Camel Rider pass).
- WaterSystem as it is in Studio on 2026-12-26, newer than WaterSystem_V16.

## Not verified
Phones, several players at once, a real purchase of the Camel Rider pass, a live server.
