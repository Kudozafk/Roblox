# ScarabPets — SPEC (V9, CURRENT)

## Changed in V9 (2027-01-02)
- HOVER / LAND on touch uses TouchButtons_V1. The ride card stands beside the water card on touch; it lay under the hotbar and the thumbstick.
- Tested in the simulator (Galaxy S25): hover, land, pour while riding; no overlap on four screen sizes. Not tested: a real phone, two fingers at once.

**Files changed (exact Studio source):** `ReplicatedStorage.Shared.Scarabs.ScarabRidePanel`, `StarterPlayer.StarterPlayerScripts.Features.ScarabRider`.

## Changed in V8 (2027-01-01)
- The One of a Kind scarab is called "Nubi The Harald Of The Sun" (the owner's spelling).
- New: a card while riding Nubi that shows Hover (Q), Run (Shift) and Get off (Space), with a pulsing hint until the first hover. Touch and controller have their own words.
- Tested in Studio: computer and phone layout, hovering, getting off.

## Changed in V7 (2027-01-01)
- `ScarabData.coins(player, amount, ground)`: the milestones' 2x counts; `ground` is for coins from restored ground.

## Changed in V6 (2027-01-01)
- News and the menu button wait while a discovery scene plays. The shells glow softly (EmissiveLook_V1).

## Changed in V5 (2027-01-01)
**The Prism Scarab can hover** (`ScarabConfig.Hover`). Q (gamepad Y, or the round HOVER / LAND button on touch screens) lifts it about 4.5 studs off the ground or the water; the same again sets it down.
- It cannot climb, and it waters nothing: that stays the jetpack's. Off a ledge it floats down, faster the higher it is.
- The shells part, the wings beat from behind the saddle, a violet light and sparks fall from its belly, and it blows up sand (spray over water).
- Every screen reads the hover from the scarab's height over the ground, so it is not sent over the network.

**Speeds** (studs/s; it is never faster than the camel, 24 / 40, nor the jetpack, 34 / 54):
| | Normal | Boost |
|---|---|---|
| On the ground | 20 (was 17) | 31 (was 34) |
| Hovering | 22 | 33 |

- On the ground, water still slows it to 60%. Hovering, it does not.
- A sandstorm slows both by the same share as a walker (WorldAtmosphere_V9).
- The seat moved a little forward (`Config.Ride.Seat`), and the rider sits astride (RidingPoses_V1).

Measured in Studio Play: 20.0, 31.3, 22.2, 33.3; in a storm 11.7 running and 12.4 hovering. Crossing the lake, landing, the touch button by mouse, and a wall were tried. Not tested: a real phone, a controller, a second player watching, the sound by ear.

**Files changed (exact Studio source):** `ReplicatedStorage.Shared.Scarabs.ScarabConfig`, `ReplicatedStorage.Shared.Scarabs.ScarabBody`, `ServerScriptService.Scarabs.ScarabServer`, `StarterPlayer.StarterPlayerScripts.Features.ScarabClient`, `StarterPlayer.StarterPlayerScripts.Features.ScarabRider`.
**Files added:** `ReplicatedStorage.Shared.Scarabs.ScarabHoverFx`, `Previews/Hover_Front.jpg`, `Previews/Hover_Running.jpg`, `Previews/Hover_Side.jpg`.

## Changed in V4 (2026-12-31)
**With friends each scarab gives a little less** (`ScarabConfig.Share`): 100% alone, 80% with 2 players, 65% with 3, 55% with 4, 50% from 5 on. Golden Scarab: +25%, +20%, +16%, +14% coins. Everyone can have the same scarab out.
- The server counts the players (Workspace attribute `ScarabPlayers`) and refreshes everyone's speed and tanks when somebody comes or goes.
- The Scarabs menu shows the numbers of now and says why.
- A friend's find counts for your scarabs too (Artifacts_V4).
- `ScarabClient`: scarabs near the player stay in sight in the sky view (SkyView_V1).

Tested alone and with pretended head counts of 2 to 5 (speed and tanks followed); not with real friends.

**Files changed (exact Studio source):** `ReplicatedStorage.Shared.Scarabs.ScarabConfig`, `ServerScriptService.Scarabs.ScarabServer`, `StarterPlayer.StarterPlayerScripts.Features.ScarabClient`, `StarterPlayer.StarterPlayerScripts.Features.ScarabMenu`.

## Changed in V3 (2026-12-30)
- The wings sound like real wings fluttering instead of a hum (new `Audio/ScarabWings_Flutter.ogg`, id 99923226225105; the old file stays beside it).
- The Sprint Boost pass (15% faster) and 2x Gold work together with the scarabs' bonuses (`ScarabServer`, `ScarabData`).

**Files changed (exact Studio source):** `ReplicatedStorage.Shared.Scarabs.ScarabConfig`, `ServerScriptService.Scarabs.ScarabData`, `ServerScriptService.Scarabs.ScarabServer`, `StarterPlayer.StarterPlayerScripts.Features.ScarabClient`.
**Files added:** `Audio/ScarabWings_Flutter.ogg`, `Audio/wings.py`.

## Changed in V2 (2026-12-29)
- The button sits under the water card on touch screens (`Shared.Gear.GearRow`, WornGear_V2). Nothing else changed. Not tested on a real phone.

**What it is:** five scarab pets that follow the player and give a bonus, and the stone shrine at the market that shows which ones are
unlocked. From the owner's two briefs and pictures (2026-12-28).

## The five scarabs
| Scarab | Unlocked by | Bonus | Scale | Triangles |
|---|---|---|---|---|
| Common (green) | 2 different common artifacts | watered patches 20% wider | 1.9 | 32,408 |
| Uncommon (red) | 2 different uncommon | walk 25% faster | 2.2 | 37,948 |
| Rare (blue) | 2 different rare | tools hold 30% more water | 2.5 | 40,012 |
| Legendary (gold) | 2 different legendary | 25% more coins, also when selling artifacts | 2.9 | 47,900 |
| One of a kind (prism) | 2 different one of a kind | all four, and it can be ridden | 5.6 | 70,804 |

Two of the same artifact do not count. An unlock stays, also after the artifact is sold. One scarab is out at a time. Every mesh is under
20,000 triangles.

## Keys
K menu (also at the shrine, and the button on the left), P pet, H ride or get off, Shift run, Space get off.
Gamepad: D-pad up and right. Ride speed 17, running 34.

## Files
| File | What |
|---|---|
| `ReplicatedStorage.Assets.Models.Scarabs.rbxm` | The five live models, native export |
| `Workspace.Map.Market.ScarabShrine.rbxm` | The live shrine, native export, at (-22, 7.84, 75) |
| `ServerScriptService.Scarabs.ScarabData.luau` | ModuleScript: save, load, wipe, the coin bonus in whole coins |
| `ServerScriptService.Scarabs.ScarabServer.luau` | ModuleScript: unlocks, choosing, speed, petting, riding |
| `ServerScriptService.Scarabs.Run.luau` | Script: starts the server module |
| `ReplicatedStorage.Shared.Scarabs.ScarabConfig.luau` | ModuleScript: every number, colour and asset id |
| `ReplicatedStorage.Shared.Scarabs.ScarabBody.luau` | ModuleScript: puts a scarab together, legs and wings |
| `StarterPlayer.StarterPlayerScripts.Features.ScarabClient.luau` | LocalScript: following, walking, flying, petting |
| `...Features.ScarabRider.luau` | LocalScript: riding |
| `...Features.ScarabMenu.luau` | LocalScript: menu, button, news banner |
| `...Features.ScarabShrine.luau` | LocalScript: the shrine lights up per player |
| `EDITS_TO_GAME_SCRIPTS.md` | The lines changed in nine existing scripts |
| `Blender/`, `Textures/`, `Audio/`, `Previews/` | Sources, maps and icons, three sounds, pictures and the owner's briefs |

## Names other systems can use
- Player attributes: `Scarab` (the one that is out), `ScarabRest`, `ScarabOpen_<id>`, `ScarabFound_<id>`. Humanoid: `ScarabSpeed`.
- Ids: Common, Uncommon, Rare, Legendary, OneOfAKind. `ScarabConfig.times(player, "Radius" | "Speed" | "Water" | "Coins")`.
- Remotes in `ReplicatedStorage.ScarabEvents`: Choose, Pet, Ride, News. Mounts stand in `Workspace.ScarabMounts`.

## Uploaded assets (user 4196286786)
| | Model | Colour | Normal | Roughness | Metalness | Icon |
|---|---|---|---|---|---|---|
| Common | 111166217235640 | 89319158420342 | 98425908405411 | 93220025181605 | 103589626742005 | 104158331318345 |
| Uncommon | 136795274338435 | 83399154263390 | 136910754091673 | 103395327058190 | 100099684007307 | 83397971374953 |
| Rare | 137517970941475 | 136619063357204 | 131782266979832 | 74043979918774 | 123262997372813 | 115657615707287 |
| Legendary | 86904106800131 | 118881487024258 | 77535669631516 | 116053460817593 | 122937135975667 | 86163980486817 |
| OneOfAKind | 123083635800405 | 139612249048072 | 113638316847302 | 76475119598950 | 140231288674456 | 74762544793340 |
| Shrine | 87117181880853 | 138432725829521 | 126602862227884 | 103822967463971 | | |

Heart 113823433597890, chirp 77697098444691, purr 128022189272307, wings 92208006784724.

## Depends on
- **Artifacts_V1 and TreasureTent_V1.** Without them no scarab can be unlocked and the server scripts do not start.
- The water system, WaterJetpack, FlyingWateringDrone, WellsAndDrones, WorldAtmosphere and the player save, through the edits above.

## Verified (Studio Play, fresh save, PC)
Unlock rules, every bonus against the numbers, a sandstorm, selling, a simulated rejoin, petting, menu, shrine, riding on land and water,
death and respawn, first person, beside the jetpack. No script errors.

## Not verified
A second player, a phone, a gamepad, the sounds by ear, a published server, frame rate with many scarabs. The `.rbxm` files were checked
byte for byte against Studio's export, but not opened again in an empty place.
