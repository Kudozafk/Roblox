# TreasureTent — SPEC (V4, CURRENT)

## Changed in V4 (2027-01-01)
- Her name is Zarla; it stands over every line she says and on her prompt.

## Changed in V3 (2026-12-30)
- Every line of the Treasure Keeper is a recording now, made phrase by phrase with a neural voice (Kokoro); it was Roblox text-to-speech. One audio file per speaker; `Shared.VillagerVoice` says where each line starts. A line without a recording falls back to text-to-speech.

**Files changed (exact Studio source):** `ReplicatedStorage.Shared.VillagerVoice`, `StarterPlayer.StarterPlayerScripts.Features.TreasureKeeper`.
**Files added:** `Audio/Voice_TreasureKeeper.ogg`, `Source/say.py`, `Source/index.json`.

**What it is:** the tent on a wooden deck at the edge of the oasis where artifacts are sold. The Treasure Keeper stands behind the counter,
and twelve spots show each player their own collection.

**New in V2:** the Treasure Keeper is remodelled in the Desert Villager's style, with bones, a face and cloth that move. Selling, the shelf, her
words and her voice are the same.

## Files
| File | What |
|---|---|
| `Workspace.Map.Market.TreasureTent.rbxm` | The whole tent with deck, keeper, shelf spots, lights and invisible walls; native export |
| `Workspace.Map.Market.ArtifactSellSpot.rbxm` | The invisible counter spot with the "Treasure Keeper" prompt |
| `StarterPlayer.StarterPlayerScripts.Features.ArtifactShelf.luau` | LocalScript: fills the shelf and the sign for this player |
| `StarterPlayer.StarterPlayerScripts.Features.TreasureKeeper.luau` | LocalScript: she blinks, looks, waves, talks and celebrates a sale; her body is moved by `Shared.Intro.IntroFigure` |
| `ReplicatedStorage.Shared.VillagerVoice.luau` | ModuleScript shared with the Desert Villager, see below |
| `Blender/` | Her model as `.glb` and the script that made it (it needs `base.py` and the helpers in IntroCutscene_V1's `Blender/`) |
| `Previews/` | The concept sheet, the tent in Studio (with the V1 keeper) and the new keeper in the game |

## Place
Pivot (-48.05, 9, 114.10), turned so the door faces the market. Sell spot (-41.43, 13.6, 124.56). Its two torches belong to
DesertStandingTorch_V1 and the shrine by the path to ScarabPets_V1.

## Behaviour
- A sold artifact flies from the counter to its spot and stands there in colour. One not sold yet is a dark shape with "???".
- The sign counts the collection out of 12. Each player sees only their own shelf.
- The keeper greets at the door at most once a minute, gives hints when there is nothing to sell, and speaks aloud with Roblox text to speech.

## VillagerVoice
The file is DesertVillager_V5's with one addition: `speak(text, from, style)` takes another speaker's voice. The Desert Villager sounds as before.

## Depends on
**IntroCutscene_V1** (`ReplicatedStorage.Shared.Intro.IntroFigure`: do not delete it with the film), Artifacts_V1 (selling, `Shelf_` attributes, models, `ArtifactLook`), `HotbarTheme`, and `Map.Market`.

## Verified (Studio Play, PC)
- V2 (2026-12-29): she stands behind the counter, moves and looks right; no script errors.
- V1 (2026-12-28): selling at the counter, and artifacts appearing on and leaving the shelf.

## Not verified for this save
Selling to the new keeper by hand, her voice by ear, a second player, a phone, a published server.

**Fidelity:** scripts and `.rbxm` match Studio exactly. The tent's own Blender files and texture pictures were not available for V1 and are not
here. Earlier keepers are kept in the place: the man at `ServerStorage.Archive.TreasureKeeper_Man`, the first lady at
`ServerStorage.Archive["Intro_2026-12-29_FirstCut"].Keeper_Lady_1`.
