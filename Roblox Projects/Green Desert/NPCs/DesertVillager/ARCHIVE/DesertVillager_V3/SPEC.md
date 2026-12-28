# DesertVillager — SPEC (V3, CURRENT)

Files in `DesertVillager_V3/`: VillagerLife (LocalScript, changed), `ReplicatedStorage.Shared.VillagerVoice.luau`
(ModuleScript, new) and the model's property list (carried over unchanged from V2; the model was not re-exported).

## Changes from V2 (new in V3)
- **He speaks:** every line is said aloud with Roblox text-to-speech (`Shared.VillagerVoice`, AudioTextToSpeech): an
  older British man's voice, a little lower and slower; a greeting when the player walks up. Owner: "implement voice
  lines for shopkeeper".
- One-line lobby guard in VillagerLife.

---
## Carried over from the previous SPEC (still accurate unless changed above)

**What it is:** the Desert Villager merchant NPC in the market, `Workspace.Map.Market.DesertVillager`, and the screen script that brings him to life, `StarterPlayer.StarterPlayerScripts.Features.VillagerLife`.

## Files in `DesertVillager_V2/`
| File | What it is |
|---|---|
| StarterPlayer.StarterPlayerScripts.Features.VillagerLife.luau | LocalScript, exact Studio source |
| Workspace.Map.Market.DesertVillager.properties.json | Property list of the whole model (581 instances): class, name, key properties, attributes, every part's CFrame relative to the model pivot, mesh asset IDs |

## Changes from V1 (new in V2)
- The staff's own water streams are gone from the model (the `WaterFlow` folder with Trails Stream1..3, the Stream attachments and the Droplets and Mist emitters on the Orb: 12 instances). VillagerLife now draws the staff's water at run time with `WaterFX.aura` (flowing ribbons, swirls, bubbles, drips and glints round the orb; WaterSystem_V10). The property list was made from V1's by removing exactly those 12 instances; nothing else on the model was re-exported.

## The model
- Stylized villager made from a generated mesh (published asset 92021455511619), auto-rigged as R15 (MeshParts with AnimationConstraint joints). Humanoid with `EvaluateStateMachine` off; anchored HumanoidRootPart.
- **Staff** (`VillagerStaff`, generated mesh published asset 74905792925640) welded to the right hand (Weld `StaffGrip`): shaft, fittings, hook, a glowing orb and an hourglass (Cup, SandTop, SandBottom, SandStream).
- **Gems:** neon parts named `Gem` on gold settings (`GemSetting`), a medallion with sun rays, one gem with a PointLight.
- **Talk prompt:** `Head.TalkPoint.Talk` (ProximityPrompt, action text "Shop"); speech bubble anchor `Head.BubblePoint`.

## VillagerLife (screen only)
- Talk prompt: shows a speech bubble and fires `PlayerGui.UIEvents.Open("Merchant")` (GameUI_V5 opens the merchant book).
- Breathing (Waist), head turns toward the near player (Neck, measured from the torso), gems pulse, the staff's WaterFX aura flows round the orb, the hourglass follows the time of day (day 06:00 to 18:00). Reduced effects turns the effects off.

## Dependencies
- GameUI_V5 (merchant book), WaterSystem_V10 (WaterFX; Shop measures the 18-stud trading reach to this model).

## Fidelity
- Script: native source, byte-for-byte match with Studio at save time.
- Model: no native .rbxm export was possible from this session; the JSON is a property list for reference and rebuilding, not a file Studio can open. For a native copy: in Studio, right-click `DesertVillager` > Save to File (.rbxm) and add it to this folder. The place file (Team Create) holds the live model.
- Earlier builds kept in Studio: `ServerStorage.ModelBuilders.DesertVillager` (parts builder), `DesertVillager_PartsBackup`, `DesertVillager_SourceMesh`.

## Not done / not verified
- The face veil from the concept board is not on the model.
