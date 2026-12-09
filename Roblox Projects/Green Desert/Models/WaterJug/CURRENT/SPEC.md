# WaterJug — SPEC (V1, CURRENT)

**What it is:** Large Water Tank (5-gallon jug), the 3D model `ReplicatedStorage.Assets.Models.WaterJug`, made in Blender from the owner's concept board. A ribbed see-through blue 5-gallon water jug with a blue screw cap, a molded handle on its right side and the leaf logo on the front. Held hugged with both arms (DualGunsPose mirrors the right arm), tips forward to pour from its neck (ToolEffects `jug`).

**Used by:** tool `WaterTank (Large Water Tank)`, built by ToolModels.BUILD.WaterTank (mode `wide`). The script side is saved in WaterSystem_V16 (ItemsKit for the bottle).

**Fidelity:** this save is a property list, not a native model file. The model lives in the place file; the Blender source
is on the owner's PC: `Roblox Projects/Green Desert/WaterJug/` (`WaterJug_Source.blend`, `WaterJug.fbx`, `WaterJug.glb`,
`_previews/`). Uploaded model asset: 73468781322629 (creator user 1376127518, moderation Approved). Triangles: see the .blend.

## Model
- Model attribute `Source` points at the .blend and the asset id.
- Imported at 100x and scaled with `ScaleTo` (scale 0.0100); extents 2.01 x 2.89 x 1.91 studs.
- Markers: `Tank_GripPoint` (the handle bar), `Tank_FrontPoint`, `Tank_UpPoint`, `Tank_MuzzlePoint` (the neck). JUG_GRIP = CFrame.new(0, -0.85, 0.45). Marker parts are invisible (Transparency 1); the tool builder reads them and does not copy them.

| Part | Class | MeshId | Size (studs) | Colour (RGB 0-1) | Material | Transparency |
|---|---|---|---|---|---|---|
| Tank_Body | MeshPart | rbxassetid://81566786869481 | 1.760, 2.620, 1.760 | 0.122, 0.498, 0.878 | Glass | 0.45 |
| Tank_Cap | MeshPart | rbxassetid://103979126266752 | 0.640, 0.310, 0.640 | 0.082, 0.314, 0.722 | SmoothPlastic | 0.00 |
| Tank_FrontPoint.001 (marker) | MeshPart | rbxassetid://97831127647767 | 0.060, 0.060, 0.060 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Tank_GripPoint.001 (marker) | MeshPart | rbxassetid://96711658091033 | 0.060, 0.060, 0.060 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Tank_Handle | MeshPart | rbxassetid://91396613358049 | 0.395, 1.028, 0.460 | 0.102, 0.435, 0.812 | Glass | 0.30 |
| Tank_LeafVein | MeshPart | rbxassetid://113845716088071 | 0.482, 0.672, 0.019 | 0.243, 0.561, 0.165 | SmoothPlastic | 0.00 |
| Tank_Leaf | MeshPart | rbxassetid://92171560573890 | 0.738, 0.975, 0.032 | 0.471, 0.839, 0.294 | SmoothPlastic | 0.00 |
| Tank_MuzzlePoint.001 (marker) | MeshPart | rbxassetid://85161044250483 | 0.060, 0.060, 0.060 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Tank_UpPoint.001 (marker) | MeshPart | rbxassetid://138452608484324 | 0.060, 0.060, 0.060 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Tank_Water | MeshPart | rbxassetid://104291645295925 | 1.550, 1.570, 1.550 | 0.247, 0.710, 0.961 | SmoothPlastic | 0.30 |

## Verified / not verified
- Verified (Studio play tests, 2026-12-07 and 2026-12-09): Equips with both arms, pours from the neck, water use as before (Config unchanged). All seven water-tool templates build with no warnings.
- Not verified: a real phone, two players at once. Concept-board balance stats were not applied (Config numbers unchanged, all TBD).
