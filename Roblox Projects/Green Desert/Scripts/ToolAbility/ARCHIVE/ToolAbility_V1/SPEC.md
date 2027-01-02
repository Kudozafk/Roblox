# ToolAbility — SPEC (V1, archived)

- The two special moves of the big guns: the Terraformer's Hydro Beam (hold Q, let go: a thick water laser) and the Dual Water Guns' Water Dash.
- The server checks the tool, the water, the cooldown and the reach (`AbilityServer`); every screen draws the beam and the dash and plays the Blender key poses (`Clips`).
- Tool holding poses (`ToolPoser`) and the water seen in the tanks (`ToolTanks`) belong to it.

## Files in `ToolAbility_V1/` (scripts: exact Studio source, checked by length and checksum)
| File |
|---|
| `ReplicatedStorage.Shared.ToolAbility.AbilityConfig.luau` |
| `ReplicatedStorage.Shared.ToolAbility.AbilityLink.luau` |
| `ReplicatedStorage.Shared.ToolAbility.BeamFx.luau` |
| `ReplicatedStorage.Shared.ToolAbility.Clips.luau` |
| `ReplicatedStorage.Shared.ToolAbility.DashFx.luau` |
| `ReplicatedStorage.Shared.ToolAbility.ToolAnim.luau` |
| `ServerScriptService.ToolAbility.AbilityServer.luau` |
| `ServerScriptService.ToolAbility.Run.luau` |
| `StarterPlayer.StarterPlayerScripts.Features.AbilityClient.luau` |
| `StarterPlayer.StarterPlayerScripts.Features.ToolPoser.luau` |
| `StarterPlayer.StarterPlayerScripts.Features.ToolTanks.luau` |
| `Textures/BeamFoam2.png` |
| `Textures/BeamStreaks2.png` |
| `Textures/WaterWeb.png` |
| `Blender/GunAnims.blend` |
| `Blender/anim.py` |
| `Audio/Beam_Blast.ogg` |
| `Audio/Beam_Charge.ogg` |
| `Audio/Dash_Drop.ogg` |
| `Audio/Tank_Refill.ogg` |
| `Audio/Water_Dash.ogg` |
