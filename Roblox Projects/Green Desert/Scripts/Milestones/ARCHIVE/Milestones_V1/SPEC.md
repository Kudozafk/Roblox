# Milestones — SPEC (V1, archived)

- Rewards when the desert reaches 15% (all water refilled), 25% (60 s infinite water), 35% (3 min 2x watering speed), 50% (5 min 2x restoration coins, fireworks), 75% (5 min 3x watering power, green aura) and 100% (10 min 2x rewards, a minute of fireworks, the Legendary Water Cloak).
- Each once per world; timers are saved and run only while playing. A banner, a burst and clocks beside the coins show them. Every number and word is in `ReplicatedStorage.Shared.Milestones`.
- In someone else's world the cloak is for those who restored at least 5% of its land themselves.
- Tested in Studio: every milestone crossed once each, queued when several came at once, save and rejoin. Not tested: two players (the 5% rule).

## Files in `Milestones_V1/` (scripts: exact Studio source, checked by length and checksum)
| File |
|---|
| `ReplicatedStorage.Shared.Milestones.luau` |
| `ServerScriptService.Milestones.luau` |
| `StarterPlayer.StarterPlayerScripts.Features.MilestoneShow.luau` |
| `Previews/Milestones_1_finale_night.jpg` |
| `Previews/Milestones_2_banner_100.jpg` |
