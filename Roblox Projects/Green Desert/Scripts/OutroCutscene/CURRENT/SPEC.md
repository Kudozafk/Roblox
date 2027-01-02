# OutroCutscene — SPEC (V4, CURRENT)

## Changed in V4 (2027-01-02)
- A guest sees the ending of a finished world too, once per world, even if they join later or left halfway.
- Tested in Studio with a pretend finished world: played in full, saved, did not repeat. Not tested: two players, a live server.

**Files changed (exact Studio source):** `ServerScriptService.Outro.OutroServer`.

## Changed in V3 (2027-01-01)
- `AfterFireworks` is 63 s: the whole minute of fireworks goes before the film.

## Changed in V2 (2027-01-01)
**It can be skipped.** From 10 seconds in (`OutroConfig.SkipAt`) a Skip button fades in at the top right; gamepad B does the same. It is `Shared.Intro.SkipButton` (IntroCutscene_V2).
- A skipped ending counts as seen for that world. The server takes the word "skipped" only once the film has run long enough.
- This replaces "cannot be skipped" below.

Tested with the DEV panel's Play Outro on an emulated phone: the button came at 10.0 s and a tap ended the film cleanly. Not tested: skipping after truly reaching 100%, gamepad B.

**Files changed (exact Studio source):** `ReplicatedStorage.Shared.Outro.OutroConfig`, `ServerScriptService.Outro.OutroServer`, `StarterPlayer.StarterPlayerScripts.Features.OutroClient`.

**What it is:** the ending film of the game. 126 seconds, 28 camera shots, played on the real map over the green the player grew. It cannot be skipped.

The owner said when approving it that more work on it follows ("we'll work more on it tomorrow").

## Story
The land is green. The animals come home: songbirds, butterflies, rabbits, a squirrel, a deer family, foxes, a bear and her cub, cranes. In the canyon at the bottom right of the map the dry waterfall starts again and the lake fills; ducks land, fish jump, the deer drink. Golden light rises from the land and gathers in the sky, it bursts, and **Soalar** (the owner's spelling) forms in it, a giant. He wakes and thanks the player. Both villagers and a copy of the player's own character watch from the shore. It ends with a rainbow, "The desert is green again." and "Thank you for playing".

## When it plays, and for whom
- Every land 100% green (`Areas.allFull`, WaterSystem_V19). Live: 12 seconds later (`OutroConfig.AfterFireworks`), for everyone on the server. In a saved world that is already complete: for its owner, when they walk in, until they have seen it.
- Each world remembers it on its own: `worlds[slot].outro` in the save, player attribute `OutroSeen`. Only a finish that came late enough counts, so leaving halfway plays it again on the next join.
- A screen that fails twice in one visit is left alone until the next join; the river comes back all the same.

## What stays afterwards
The river over the cliff, the channel under the wooden bridge and the lake (Workspace attribute `CanyonFlows`). The water is terrain water put in by the server while the game runs; the place file is not changed. Bushes and trees in the lake's bed are removed, and no meadow grows under water. Players can swim in it, and it counts as water to refill at.

## While it plays
As in the intro: body anchored, tools away, HUD, prompts, touch and Reset off, chat stays. It sets `InIntro`, so every script that is quiet during the intro is quiet too. The viewer's screen loads the canyon through `ReplicationFocus`.

## Files
| File | What |
|---|---|
| `...Outro.OutroConfig` | Every time, word and sound id, and how Soalar's mouth moves |
| `...Outro.OutroScene` | What happens at second t: cast, camera, light, water, Soalar |
| `...Outro.OutroAnimals` | Moves the animals by their bones; no animation assets |
| `...Outro.OutroLake` | Where the water is (a map made from the terrain by `Source/lake.py`) and how it is filled |
| `...Outro.OutroFall` | The waterfall, the second step, foam and mist |
| `...Outro.OutroDress` | DEV replay in an unfinished world: paints the land green on that screen only, undone afterwards |
| `ServerScriptService.Outro.OutroServer`, `.Run` | Who sees it, the flag, the river for good |
| `...Features.OutroClient` | Screen, lock, sound, safety exit |
| `ServerStorage.OutroKit.rbxm` | The twelve animals and a rock; native export |
| `Blender/` | The animals as `.glb`, the script that models, paints and rigs them (it uses the intro's `base.py`, `keeper.py`, `go.py`, `art.py`, `lib.py`), the sky glow |
| `Audio/` | Music, sounds and voices, and the scripts that made them. Voices: Kokoro-82M (Apache 2.0) |
| `Previews/` | Pictures from Studio. Pictures 1, 10 and 13 of the storyboard are from earlier takes |

Class names: `Run` is a Script, `OutroClient` a LocalScript, all others ModuleScripts. The remote `ReplicatedStorage.OutroEvents.Outro` is made at run time.

## Depends on
IntroCutscene_V1 (`IntroFigure`, `IntroServer`, and Soalar, the Artifact Villager and the villager's cloth from `ServerStorage.IntroKit`), WaterSystem_V19, DevPanel_V4 (Play Outro, Reset This World's Ending), DesertTrees_V1, MagicWaterStaff, DesertVillager.

## Tested in Studio Play
The whole film in real time on the owner's PC (about 144 frames a second, sound in step with the picture); everything put back afterwards; the real start with "100%" pretended; the flag saved; a rejoin (river back, film not repeated); the intro still plays.
Not tested: a world really grown to 100%, a phone, two players, music and voices judged by ear.

**Fidelity:** `.luau` files are the exact Studio source; `.rbxm` files are native Roblox exports (drag into Studio to restore).
