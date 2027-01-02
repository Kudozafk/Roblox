# DevPanel — SPEC (V11, CURRENT)

## Changed in V11 (2027-01-02)
- On touch the ADMIN tab stands beside the Shop button; it lay on the goggles button. Nothing else changed: same two accounts, same server checks.

**Files changed (exact Studio source):** `ServerScriptService.DevPanel.Client`.

## Changed in V10 (2027-01-02)
- It is now the private admin system, and **stays in the released game**. This replaces every older line here that says to delete it before release. The folder must keep the name DevPanel (`Lobby.Run` looks for it).
- Exactly two accounts may use it, by UserId: 1376127518 (owner) and 4196286786 (co-developer), listed in `Admins`. Being in Studio, group rank or the creator rule no longer let anyone in.
- Only those two are sent the panel. The server checks every request again: who, command, values, target, speed, and a confirm for saved or server-wide actions.
- Opens with F4 or the ADMIN tab. New: fly, endless water, set water, take coins, boost minutes, restore ground, announcement, activity log.
- Tested in Studio: nearly all commands, refused requests, and a normal player (no panel, everything refused). Not tested: two real players, the co-developer's account, a live server, a phone.

**Files changed (exact Studio source):** `ServerScriptService.DevPanel.Main`, `ServerScriptService.DevPanel.Client`.
**Files added:** `ServerScriptService.DevPanel.Admins`, `ServerScriptService.DevPanel.Rules`, `ServerScriptService.DevPanel.Log`, `StarterPlayer.StarterPlayerScripts.Features.AdminNotice`.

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

(Until V9 this panel had to be deleted before release. Since V10 it stays.)

## Files
| File | What |
|---|---|
| `ServerScriptService.DevPanel.Main.luau` | Script: who may use it, every action |
| `ServerScriptService.DevPanel.Client.luau` | LocalScript kept under the panel folder; Main gives it to allowed players only |
| `Previews/InGame_Artifacts.jpg` | The artifact section in the game |

## Who can use it
Since V10: only UserIds 1376127518 and 4196286786 (`ServerScriptService.DevPanel.Admins`). The server checks this again for every action.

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
