# OasisWater — SPEC (V1, CURRENT)

**What it is:** the lake, the three waterfalls and how water feels to be in.

Files are in `OasisWater_V1/`.

| File | What |
|---|---|
| `Lake_Waterfalls.rbxm` | `Landmarks.Lake`: Waterfall1-3, WaterfallSource1-3, ShoreFoam |
| `StarterPlayer.StarterPlayerScripts.Features.WaterFeel.luau` | Splashes, rings, wake, drips, underwater tint and blur, foam wash; a fall pushes the player down and out |
| `ServerScriptService.World.Driftwood.luau` | Floating logs |
| `Textures/` | FallBody, FallStrands, FoamLace, MistPuff, RippleRing; `wtex.py` makes them |

Terrain water: WaterColor (12, 92, 104), WaterTransparency 0.46, WaterReflectance 0.5, WaterWaveSize 0.3, WaterWaveSpeed 13.
`World.Revival` (WorldAtmosphere_V6) blends toward the same numbers as the desert comes back. Plunge pool ground: `Terrain_Regions.rbxm` in AreaLandmarks_V2.

## Verified / not verified
Refill at a falls pool, under-fall push, swimming, underwater look on and off, 6 of 7 logs float, 60 fps at the lake. Not verified: sounds by ear, phone, two players.

**Fidelity:** `.rbxm` files are native exports from Studio (drag into Studio to restore); scripts are the exact Studio source.
