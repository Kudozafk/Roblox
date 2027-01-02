# Artifacts — SPEC (V7, CURRENT)

## Changed in V7 (2027-01-02)
- New: a sign by the Treasure Tent shows each rarity's chance per dig (55 / 28 / 12 / 4.5 / 0.5 %). `ArtifactServer` writes the real numbers on it, so it follows `ArtifactData`.
- While the player's Luck Boost runs it shows their boosted chances. Once both One of a Kind artifacts are found that row says "Found!" and Legendary shows 5%.
- The chances themselves did not change.
- Tested in Studio: normal, boost on and ended, both found, day and night; 200,000 simulated picks match the sign. Not tested: a phone, a live server.

**Files changed (exact Studio source):** `ServerScriptService.Artifacts.ArtifactData`, `ServerScriptService.Artifacts.ArtifactServer`.
**Files added:** `StarterPlayer.StarterPlayerScripts.Features.ArtifactOdds`, `Workspace.Map.Market.ArtifactOddsSign.rbxm`.

## Changed in V6 (2027-01-01)
- The goggles find the nearest artifacts (`ArtifactServer.near`).
- No digging from a saddle. Long digs (Legendary, One of a Kind) are judged a little more kindly. The gear buttons stay away during a dig.

## Changed in V5 (2027-01-01)
- The discovery scenes (ArtifactFinds_V1) play when one is dug up.
- `ArtifactServer.around`: one of the mounds near a place, by chance, for the goggles' ping.

## Changed in V4 (2026-12-31)
**Artifacts are shared.** Whoever digs one up, every player on the server gets one of their own: it counts for their scarabs and shelf, and they sell it for their own coins.
- A One of a Kind goes only to those who never had it (the others read the news line, as before).
- The others see a card with the artifact, its finder and its price (`ArtifactEvents.Found` "shared").
- Money, tools and upgrades were already each player's own, and stay so.

Tested with three stand-in friends (one who had the One of a Kinds already, one whose save was still loading); not with real ones.

**Files changed (exact Studio source):** `ServerScriptService.Artifacts.ArtifactServer`, `StarterPlayer.StarterPlayerScripts.Features.ArtifactClient`.

## Changed in V3 (2026-12-30)
- **Luck Boost:** every rarity above Common comes 10% more often than normal (measured over 200,000 rolls: 30.7 / 13.2 / 4.96 / 0.54 %). It is rolled once per player and mound, so a mound cannot be tried again. A "Lucky!" message says when it helped.

**Files changed (exact Studio source):** `ServerScriptService.Artifacts.ArtifactData`, `ServerScriptService.Artifacts.ArtifactServer`, `StarterPlayer.StarterPlayerScripts.Features.ArtifactClient`.

## Changed in V2 (2026-12-29)
- **The dig is checked:** the screen sends when the player pressed and let go, and the server plays the same game again with those presses (`played`).
  80% of the meter is enough, so small frame rate differences do not matter. Before, a script could win without playing.
- Tested in Studio: a faked win was refused, a dig won with real key presses was accepted.

**What it is:** twelve artifacts buried in the desert. The player finds a mound, digs with a small game, sees a reveal, and sells the find
at the Treasure Tent (TreasureTent_V1).

## The twelve
| Rarity | Chance | Dig time | Sells for | Artifacts |
|---|---|---|---|---|
| Common | 55% | 3 s | 150 | Clay Jar, Papyrus Scroll, Scarab Stone |
| Uncommon | 28% | 4 s | 400 | Bronze Ankh, Cat Idol, Eye Amulet |
| Rare | 12% | 5 s | 1,200 | Golden Scarab, Jackal Jar |
| Legendary | 4.5% | 7 s | 5,000 | Pharaoh Mask, Sun Disk |
| One of a Kind | 0.5% | 8 s | 25,000 | Tear of the Nile, First Seed (each player finds each once) |

One of each sells for 64,050 coins.

## How it works
- 26 dig spots plus 2 per player, at most 44, spread over the three desert zones and never on the Ever Oasis. The rarer the find, the
  harder the mound is to see.
- After a dig, a new spot comes 240 s later somewhere else. A spot nobody digs moves after 900 s.
- Digging: hold the mouse, the screen or Space to keep the arrow on the bar. Stopping never changes what the spot holds.
- The server picks the artifact, checks distance and time, gives, sells and pays. The screen only says "done" or "stop".
- The reveal gets longer and brighter with the rarity. Everyone is told when somebody finds a One of a Kind.

## Files
| File | What |
|---|---|
| `ReplicatedStorage.Assets.Models.Artifacts.rbxm` | The 12 artifacts on pedestals, 5 dig mounds, the shovel; native export |
| `ServerScriptService.Artifacts.ArtifactData.luau` | ModuleScript: every number, plus save and load |
| `ServerScriptService.Artifacts.ArtifactServer.luau` | ModuleScript: spots, digging, selling, the shelf |
| `ServerScriptService.Artifacts.Run.luau` | Script: starts the server module |
| `ServerScriptService.Artifacts.BuildGuide.luau` | ModuleScript: notes only |
| `ReplicatedStorage.Shared.Artifacts.ArtifactLook.luau` | ModuleScript: colours, sounds, effects |
| `StarterPlayer.StarterPlayerScripts.Features.ArtifactClient.luau` | LocalScript: glints, the digging game, the reveal, messages |
| `EDITS_TO_GAME_SCRIPTS.md` | The lines added to the player save |
| `Previews/` | The rarity concept sheet and its message |

## Names other systems can use
- Player attributes: `Art_<id>` (how many are carried), `Shelf_<id>` (true once one was sold). Ids are the names without spaces.
- Remotes in `ReplicatedStorage.ArtifactEvents`: Dig, Found, Sold. Spots stand in `Workspace.DigSpots`, tag `DigSpot`.
- In Studio only: `ServerStorage.ArtifactDebug` (hold, nearest, pick, list, make).

## Uploaded assets
Mesh and texture ids are inside the `.rbxm`; sound and picture ids are in `ArtifactLook`.

## Depends on
- TreasureTent_V1: the counter where they are sold, and the shelf.
- ScarabPets_V1: `ArtifactServer` asks `ScarabData` for the golden scarab's share when selling. The two systems need each other.
- The water system, Analytics, the hotbar's look (`HotbarTheme`) and the player save.

## Verified (Studio Play, PC, 2026-12-28)
Selling all twelve pays the right total (64,050, or 80,063 with the golden scarab); the shelf; saving and a simulated rejoin; adding and
removing them with the DEV panel.

## Not verified for this save
The digging game and the reveals were not played again. A second player, a phone, a gamepad and a published server were not tried.

**Fidelity:** scripts and `.rbxm` match Studio exactly. The Blender files and texture pictures of the models were not available, so they
are not here; the models still use the uploaded assets.
