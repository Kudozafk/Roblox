# DualWaterGuns — SPEC (V2, CURRENT)

## Changed in V2 (2027-01-01)
- New model from the owner's boards, with full textures, water to be seen in the tanks and glowing parts. Its special move is in ToolAbility_V1.
- The model itself lives in the place file (`ReplicatedStorage.Assets.Models.DualWaterGuns`); the Blender source is here.

**What it is:** Dual Water Guns, the 3D model `ReplicatedStorage.Assets.Models.DualWaterGuns`, made in Blender from the owner's concept board. Two separate toy water guns, one per hand: white shell, safety-orange housing, charcoal grip, see-through cyan reservoir with water, blue cap and a green leaf on each gun's outer side. Right gun = the tool's Handle; left gun = Model LeftGun welded to the left hand on equip (LeftGunGrip).

**Used by:** tool `DualWaterGuns (replaced the High-Pressure Blaster)`, built by ToolModels.BUILD.DualWaterGuns (mode `dual`). The script side is saved in WaterSystem_V16 (ItemsKit for the bottle).

**Fidelity:** this save is a property list, not a native model file. The model lives in the place file; the Blender source
is on the owner's PC: `Roblox Projects/Green Desert/DualWaterGuns/` (`DualWaterGuns_Source.blend`, `DualWaterGuns.fbx`, `DualWaterGuns.glb`,
`_previews/`). Uploaded model asset: 73359621163495 (creator user 1376127518, moderation Approved). Triangles: about 18,400 triangles for the pair.

## Model
- Model attribute `Source` points at the .blend and the asset id.
- Imported at 100x and scaled with `ScaleTo` (scale 0.0100); extents 2.37 x 2.22 x 2.47 studs.
- Markers: `<Side>_GripPoint` where each hand holds, `<Side>_MuzzlePoint` at the nozzle, `<Side>_UpPoint` straight above the grip. Each gun is laid out from its own markers. Marker parts are invisible (Transparency 1); the tool builder reads them and does not copy them.

| Part | Class | MeshId | Size (studs) | Colour (RGB 0-1) | Material | Transparency |
|---|---|---|---|---|---|---|
| Left_Body | MeshPart | rbxassetid://103417431580572 | 0.460, 0.620, 1.850 | 0.906, 0.914, 0.910 | SmoothPlastic | 0.00 |
| Left_Cap | MeshPart | rbxassetid://130387035433375 | 0.300, 0.300, 0.210 | 0.071, 0.408, 0.710 | SmoothPlastic | 0.00 |
| Left_Dark | MeshPart | rbxassetid://122000854356142 | 0.478, 1.490, 2.313 | 0.188, 0.227, 0.263 | SmoothPlastic | 0.00 |
| Left_Grey | MeshPart | rbxassetid://81621520028459 | 0.569, 2.221, 2.041 | 0.400, 0.447, 0.482 | SmoothPlastic | 0.00 |
| Left_GripPoint.001 (marker) | MeshPart | rbxassetid://76026293751434 | 0.060, 0.060, 0.060 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Left_Leaf | MeshPart | rbxassetid://132787171938640 | 0.024, 0.199, 0.298 | 0.471, 0.839, 0.294 | SmoothPlastic | 0.00 |
| Left_MuzzlePoint.001 (marker) | MeshPart | rbxassetid://76174674419336 | 0.060, 0.060, 0.060 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Left_Orange | MeshPart | rbxassetid://131132312121082 | 0.540, 1.044, 2.390 | 0.957, 0.478, 0.094 | SmoothPlastic | 0.00 |
| Left_Reservoir.001 | MeshPart | rbxassetid://98021937620123 | 0.500, 0.500, 1.020 | 0.333, 0.784, 0.961 | Glass | 0.45 |
| Left_Trigger.001 | MeshPart | rbxassetid://75200995230130 | 0.080, 0.240, 0.131 | 0.188, 0.227, 0.263 | SmoothPlastic | 0.00 |
| Left_UpPoint.001 (marker) | MeshPart | rbxassetid://78307020313529 | 0.060, 0.060, 0.060 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Left_Water | MeshPart | rbxassetid://114254178745912 | 0.410, 0.753, 1.755 | 0.208, 0.741, 0.961 | SmoothPlastic | 0.25 |
| Right_Body | MeshPart | rbxassetid://119085925880610 | 0.460, 0.620, 1.850 | 0.906, 0.914, 0.910 | SmoothPlastic | 0.00 |
| Right_Cap | MeshPart | rbxassetid://124367748130349 | 0.300, 0.300, 0.210 | 0.071, 0.408, 0.710 | SmoothPlastic | 0.00 |
| Right_Dark | MeshPart | rbxassetid://97705858354828 | 0.478, 1.490, 2.313 | 0.188, 0.227, 0.263 | SmoothPlastic | 0.00 |
| Right_Grey | MeshPart | rbxassetid://90367877616734 | 0.569, 2.221, 2.041 | 0.400, 0.447, 0.482 | SmoothPlastic | 0.00 |
| Right_GripPoint.001 (marker) | MeshPart | rbxassetid://98099495693977 | 0.060, 0.060, 0.060 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Right_Leaf | MeshPart | rbxassetid://84873595852086 | 0.024, 0.199, 0.298 | 0.471, 0.839, 0.294 | SmoothPlastic | 0.00 |
| Right_MuzzlePoint.001 (marker) | MeshPart | rbxassetid://71066668448538 | 0.060, 0.060, 0.060 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Right_Orange | MeshPart | rbxassetid://86234533853445 | 0.540, 1.044, 2.390 | 0.957, 0.478, 0.094 | SmoothPlastic | 0.00 |
| Right_Reservoir.001 | MeshPart | rbxassetid://126367414718214 | 0.500, 0.500, 1.020 | 0.333, 0.784, 0.961 | Glass | 0.45 |
| Right_Trigger.001 | MeshPart | rbxassetid://135566078668621 | 0.080, 0.240, 0.131 | 0.188, 0.227, 0.263 | SmoothPlastic | 0.00 |
| Right_UpPoint.001 (marker) | MeshPart | rbxassetid://90851018932774 | 0.060, 0.060, 0.060 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Right_Water | MeshPart | rbxassetid://79170227194685 | 0.410, 0.753, 1.755 | 0.208, 0.741, 0.961 | SmoothPlastic | 0.25 |

## Verified / not verified
- Verified (Studio play tests, 2026-12-07 and 2026-12-09): Equip (both guns in their own hands, facing forward), alternating L R L R fire over the real remote, 1 water per shot, refused shots never skip a gun, mirrored left-arm pose. All seven water-tool templates build with no warnings.
- Not verified: a real phone, two players at once. Concept-board balance stats were not applied (Config numbers unchanged, all TBD).
