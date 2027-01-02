# DevPanel — SPEC (V9, CURRENT)

## Changed in V9 (2027-01-02)
- A button for the Restoration Boost.
- Source: place version 562. The newer admin panel in the place is not in this version.

## Changed in V8 (2027-01-01)
- The goggles commands fit the new scan.

## Changed in V7 (2027-01-01)
- Milestone rewards: a button for each (a show and the timers, nothing is saved), stop the timers, water cloak on and off.
- The Aqua Exo-Suit among the passes and the shop offers.

## Changed in V6 (2027-01-01)
- Discovery scenes: play any rarity or all five, only a show.
- Scout Goggles: tier buttons and Ping now. Show a shop offer.

## Changed in V5 (2027-01-01)
- New button **FreshStartRun**: replaces your own save with a brand-new one and kicks you, so the next join starts from nothing. It asks for a second press within 3 seconds, and works only on yourself. The old save is copied to `freshstartbackup_<UserId>` first (only the latest copy is kept); Robux purchase receipts are kept (`PlayerData.freshStart`, WaterSystem_V21).
- The God ON and OFF buttons do what they say; both used to toggle.
- It still has to be deleted before the game is released.

Tested in Studio with memory-only saves. Not tested: wiping a real save and joining again, God OFF.

**Files changed (exact Studio source):** `ServerScriptService.DevPanel.Main`, `ServerScriptService.DevPanel.Client`.

## Changed in V4 (2026-12-30)
- New buttons for the person who presses them: "Play Outro" and "Reset This World's Ending" (OutroCutscene_V1).

**Files changed (exact Studio source):** `ServerScriptService.DevPanel.Client`, `ServerScriptService.DevPanel.Main`.

## Changed in V3 (2026-12-30)
- New buttons: "+1 Thunder Cloud" and "Skip Its Wait". The Thunder Cloud pass button is gone.

**Files changed (exact Studio source):** `ServerScriptService.DevPanel.Client`, `ServerScriptService.DevPanel.Main`.

## Changed in V2 (2026-12-30)
- New: play the 100% fireworks for any area; replay the intro; lend or take any pass (also Auto Refill, the jetpack and the staff); start or stop any boost.
- Taking a pass away here also takes its tool, so the shop can be seen as a player without it. A pass really owned is back at the next join.
- It still has to be deleted before the game is released.

**Files changed (exact Studio source):** `ServerScriptService.DevPanel.Client`, `ServerScriptService.DevPanel.Main`.

**What it is:** the owner's test panel, opened with the DEV tab on the left edge of the screen. This version adds the artifact section
(owner, 2026-12-28); the rest of the panel was already in the game and is saved here for the first time.

**Delete `ServerScriptService.DevPanel` before the game is released.**

## Files
| File | What |
|---|---|
| `ServerScriptService.DevPanel.Main.luau` | Script: who may use it, every action |
| `ServerScriptService.DevPanel.Client.luau` | LocalScript kept under the panel folder; Main gives it to allowed players only |
| `Previews/InGame_Artifacts.jpg` | The artifact section in the game |

## Who can use it
The creator (user 4196286786), rank 255 if the game is ever group-owned, and everyone in Studio. The server checks this again for every action.

## What it does
- Target: yourself or another player.
- Player: heal, kill, respawn, god mode, speed, jump.
- Coins, water tools, refill, upgrades to the most or back to none.
- Teleport to an area, the sky lobby and back, bring or go to the target.
- Time of day, freeze the clock, weather.
- **Artifacts:** Add and Remove for each of the 12, with how many are carried ("x2"), "sold" when it is on the tent's shelf, or "-".
  "Add one of each", "Remove all", and "Reset artifacts, shelf and scarabs" (press twice within 3 seconds).

## Artifact rules
- Remove takes one that is carried; with none carried, it takes a sold one off the shelf.
- At most 1 of a one of a kind and 99 of the others.
- It refuses until the target's save has loaded. Changes are kept in that player's save.
- Removing an artifact does not lock its scarab again. Only the reset does.

## Depends on
ScarabPets_V1 (the reset), Artifacts_V1, TreasureTent_V1, the water system, ItemsKit, PreLobby and WorldAtmosphere.

## Verified (Studio Play, fresh save, PC)
Every artifact action, also with wrong names; Add and Remove by clicking; the counts; the shelf emptying; the first press on the reset.

## Not verified
The second press on the reset by clicking (its action was run directly), another player as target, a phone. The older buttons were not
tested again for this version.
