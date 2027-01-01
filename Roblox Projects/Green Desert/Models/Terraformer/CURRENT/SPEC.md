# Terraformer — SPEC (V2, CURRENT)

## Changed in V2 (2027-01-01)
- New model from the owner's boards, with full textures, water to be seen in the tanks and glowing parts. Its special move is in ToolAbility_V1.
- The model itself lives in the place file (`ReplicatedStorage.Assets.Models.Terraformer`); the Blender source is here.

**What it is:** the Terraformer water tool's 3D model, `ReplicatedStorage.Assets.Models.Terraformer`, made in Blender from the
owner's concept picture (owner: "use blender to make this and replace the sprinkler with this"). The code that uses it is
in WaterSystem_V12 (`ToolModels.BUILD.Terraformer`, mode `blast`).

**Fidelity:** this save is a property list, not a native model file. The model lives in the place file; the Blender source
is on the owner's PC: `Roblox Projects/Green Desert/Terraformer/` (`Terraformer_Source.blend`, `Terraformer.glb`,
`_previews/`). Uploaded mesh asset: 105525541494092 (creator user 1376127518).

## Model
- Model attribute `Source` = "Blender: Roblox Projects/Green Desert/Terraformer/Terraformer_Source.blend, asset 105525541494092".
- Scale 0.9 (`ScaleTo`), extents 1.26 x 1.96 x 4.41 studs.

| Part | Class | MeshId | Size (studs) | Colour (RGB 0-1) | Material |
|---|---|---|---|---|---|
| Terraformer_Glow | MeshPart | rbxassetid://117355713348075 | 3.667, 1.761, 0.936 | 0.180, 0.769, 1.000 | Neon |
| Terraformer_Gold | MeshPart | rbxassetid://118228314937108 | 3.285, 1.382, 1.260 | 0.851, 0.635, 0.122 | Metal |
| Terraformer_Leaf | MeshPart | rbxassetid://104653195558951 | 0.266, 0.301, 1.134 | 0.247, 0.796, 0.247 | Neon |
| Terraformer_Glass | MeshPart | rbxassetid://126785740225297 | 0.990, 0.846, 0.846 | 0.588, 0.863, 1.000 | Glass |
| Terraformer_Dark | MeshPart | rbxassetid://102117849044077 | 4.320, 1.892, 1.080 | 0.149, 0.169, 0.208 | Metal |
| Terraformer_White | MeshPart | rbxassetid://129694398768347 | 4.140, 1.456, 1.148 | 0.839, 0.839, 0.886 | SmoothPlastic |
| GripPoint | Part (marker) | | 0.18 cube | | |
| MuzzlePoint | Part (marker) | | 0.18 cube | | |

- `GripPoint`: where the hand holds it. `MuzzlePoint`: where the blast leaves.

## Verified / not verified
- Verified 2026-12-05: bought, upgraded and fired in a Studio play test (blast lands, ground turns green).
- Not verified: how it looks in the hand from every angle; the blast visual on phones.
