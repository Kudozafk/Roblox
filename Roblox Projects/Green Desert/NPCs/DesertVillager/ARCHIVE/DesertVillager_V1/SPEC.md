# DesertVillager — SPEC (V1, CURRENT)

**What it is:** the Desert Villager merchant NPC in the market, `Workspace.Map.Market.DesertVillager`, and the screen script that brings him to life, `StarterPlayer.StarterPlayerScripts.Features.VillagerLife`.

## Files in `DesertVillager_V1/`
| File | What it is |
|---|---|
| StarterPlayer.StarterPlayerScripts.Features.VillagerLife.luau | LocalScript, exact Studio source |
| Workspace.Map.Market.DesertVillager.properties.json | Property list of the whole model (593 instances): class, name, key properties, attributes, every part's CFrame relative to the model pivot, mesh asset IDs |

## The model
- Stylized villager made from a generated mesh (published asset 92021455511619), auto-rigged as R15 (MeshParts with AnimationConstraint joints). Humanoid with `EvaluateStateMachine` off; anchored HumanoidRootPart.
- **Staff** (`VillagerStaff`, generated mesh published asset 74905792925640) welded to the right hand (Weld `StaffGrip`): shaft, fittings, hook, a glowing orb with three water-stream Trails (Stream1..3), Droplets and Mist particles, and an hourglass (Cup, SandTop, SandBottom, SandStream).
- **Gems:** neon parts named `Gem` on gold settings (`GemSetting`), a medallion with sun rays, one gem with a PointLight.
- **Talk prompt:** `Head.TalkPoint.Talk` (ProximityPrompt, action text "Shop"); speech bubble anchor `Head.BubblePoint`.

## VillagerLife (screen only)
- Talk prompt: shows a speech bubble and fires `PlayerGui.UIEvents.Open("Merchant")` (GameUI_V4 opens the merchant book).
- Breathing (Waist), head turns toward the near player (Neck, measured from the torso), gems pulse, staff water streams orbit the orb, the hourglass follows the time of day (day 06:00 to 18:00). Reduced effects turns the effects off.

## Dependencies
- GameUI_V4 (merchant book), WaterSystem_V9 (Shop measures the 18-stud trading reach to this model).

## Fidelity
- Script: native source, byte-for-byte match with Studio at save time.
- Model: no native .rbxm export was possible from this session; the JSON is a property list for reference and rebuilding, not a file Studio can open. For a native copy: in Studio, right-click `DesertVillager` > Save to File (.rbxm) and add it to this folder. The place file (Team Create) holds the live model.
- Earlier builds kept in Studio: `ServerStorage.ModelBuilders.DesertVillager` (parts builder), `DesertVillager_PartsBackup`, `DesertVillager_SourceMesh`.

## Not done / not verified
- The face veil from the concept board is not on the model.
