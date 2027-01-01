# IntroCutscene — SPEC (V2, CURRENT)

## Changed in V2 (2027-01-01)
**It can be skipped.** From 10 seconds in (`IntroConfig.SkipAt`) a Skip button fades in at the top right; gamepad B does the same.
- `Shared.Intro.SkipButton` is used by both films (OutroCutscene_V2).
- A skipped film counts as seen (`IntroSeen`). The server takes the word "skipped" only once the film has run long enough.
- This replaces "cannot be skipped" and the 87 s rule below.

Tested in Studio Play as a new player: the button came at 10.0 s, a click ended the film, controls and HUD came back, and it counted as seen. Not tested: gamepad B, a real phone.

**Files changed (exact Studio source):** `ReplicatedStorage.Shared.Intro.IntroConfig`, `ServerScriptService.Intro.IntroServer`, `StarterPlayer.StarterPlayerScripts.Features.IntroClient`.
**Files added:** `ReplicatedStorage.Shared.Intro.SkipButton`.

**What it is:** the story film a player sees once, the first time they enter the world. 88.5 seconds, 15 shots, narrated, cannot be skipped.

## Story
The land was green, watched over by the god **Soalar** (the owner's spelling). His strength comes from the green. A sandstorm buried it;
he held it back, weakened and was lost. Two followers remain, the Desert Villager and the Artifact Villager. They plant again, build a home
and wait. The Prism Scarab at his side is the one players can get (ScarabPets_V1). It ends with "Bring Soalar back."

## Who sees it, and when
- After the title's PLAY, or after the party landing screen. Never in a lobby server, never on a respawn.
- The flag is `introSeen` in the player's own save (player attribute `IntroSeen`). A save without it counts as not seen, so players from
  before this version see it once too.
- Only a finish later than 87 s after the start sets the flag. Leaving, an error or a stop leave it unset: the next join plays it in full.
- If a save cannot be loaded, the film does not play.

## While it plays
The body is anchored and tools are put away (server). Every other screen, prompts, touch controls, the player list and Reset Character are
off, and all input is taken except "/" (client). Chat stays. The server frees the player after 163.5 s if their screen never reports back.
Each player gets their own set, far from the map at (0, 600, -14000), and it is destroyed at the end.

## Files
| File | What |
|---|---|
| `ReplicatedStorage.Shared.Intro.IntroConfig.luau` | Every time, word and sound id. `Subtitles = false` turns the words off |
| `ReplicatedStorage.Shared.Intro.IntroScene.luau` | What happens at second t: cast, power, shield, storm, camera, light |
| `ReplicatedStorage.Shared.Intro.IntroStage.luau` | The set: land, dunes, plants, buildings, the new home. `Stage.Places` lists the buildings |
| `ReplicatedStorage.Shared.Intro.IntroRuins.luau` | Builds a whole temple, arch, colonnade or house from one of the map's ruins |
| `ReplicatedStorage.Shared.Intro.IntroFigure.luau` | Moves a body: springs, reaching arms, faces, cloth physics. **TreasureTent_V2 uses it too** |
| `ReplicatedStorage.Shared.Intro.IntroActors.luau` | The camel and the scarab |
| `ServerScriptService.Intro.IntroServer.luau`, `.Run.luau` | Who sees it, the flag, hands the set to one player only |
| `StarterPlayer.StarterPlayerScripts.Features.IntroClient.luau` | LocalScript: screen, lock, sound, safety exit |
| `ServerStorage.IntroKit.rbxm` | Soalar, the Artifact Villager, the villager's cloth, whole and ruined Colosseum, copies of the map's ruins, land, storm, palms, rocks; native export |
| `EDITS_TO_GAME_SCRIPTS.md` | The lines added to three game scripts |
| `Audio/` | Music, sounds and narrator, and the scripts that made them |
| `Blender/` | Models as `.glb` and the Python scripts that made them (paths inside point to the workspace they ran in) |
| `Previews/` | Pictures from Studio |

Class names: `Run` is a Script, `IntroClient` a LocalScript, all others ModuleScripts. The remote `ReplicatedStorage.IntroEvents.Intro` is made at run time.

## Uploaded assets
Music 117405571305904, sounds 103268736139493, voice 90537105849428, leaf 79374476539571. Mesh and texture ids are inside the `.rbxm`.
The narrator is a computer voice (Kokoro). `Audio/make_voice.py` spells the name "Solar" so the voice says it right;
everything a player reads says "Soalar".

## Depends on
MagicWaterStaff_V3, ScarabPets_V1 (body and shrine), CamelRide (`Shared.CamelAnim` and the camel model), DesertVillager_V5, MarketTent,
TreasureTent_V2, DesertStandingTorch_V1 (`ServerStorage.TorchKit`), the water system's plants and player save, GameUI, WorldAtmosphere.

## Verified (Studio Play, PC, fresh save)
- The film from start to end in still pictures; about 60 fps, also in the phone simulator (Galaxy A06).
- Controls, camera and screens come back; the flag is set; the set is gone; keys do nothing while it plays.
- Broken off after 30 s and rejoined (simulated): it plays in full.
- Voice, music and sounds measured in sync inside the film.
- On the first cut only, with the same server and lock code: two players at once, an early "finished" refused, respawn, rejoin after the end,
  no film in the lobby, the party landing screen.

## Not verified
Sound by ear, the movement as live video, a real phone or gamepad, a published server with a real teleport and real saves.

**Fidelity:** scripts and `.rbxm` match Studio exactly (checked by hash). The place was not saved or published by Claude.
