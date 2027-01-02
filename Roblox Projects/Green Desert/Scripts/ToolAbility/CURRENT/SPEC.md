# ToolAbility — SPEC (V3, CURRENT)

## Changed in V3 (2027-01-02)
- The touch button for BEAM and DASH uses TouchButtons_V1. If a menu opens under the finger the beam's charge is dropped.
- Tested in the simulator (iPhone 13): beam and dash. Not tested: a real phone, two fingers at once.

**Files changed (exact Studio source):** `StarterPlayer.StarterPlayerScripts.Features.AbilityClient`.

## Changed in V2 (2027-01-02)
- The Restoration Boost: twice the ground with every splash (`Monetization.widen`). The Hydro Beam becomes twice as wide.
- Checked: compiles and loads without errors. The beam itself was not fired with the boost on.

- The two special moves of the big guns: the Terraformer's Hydro Beam (hold Q, let go: a thick water laser) and the Dual Water Guns' Water Dash.
- The server checks the tool, the water, the cooldown and the reach (`AbilityServer`); every screen draws the beam and the dash and plays the Blender key poses (`Clips`).
- Tool holding poses (`ToolPoser`) and the water seen in the tanks (`ToolTanks`) belong to it.

## Files in `ToolAbility_V2/` (scripts: exact Studio source, checked by length and checksum)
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
