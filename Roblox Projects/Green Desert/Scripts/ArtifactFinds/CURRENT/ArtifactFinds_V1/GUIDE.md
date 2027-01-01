# Artifact discovery scenes (V1, 2027-01-01)

Every number sits in one module: `ReplicatedStorage.Shared.Artifacts.FindConfig`, one block per rarity.

## Event flow
1. The player wins the dig. The server (`ServerScriptService.Artifacts.ArtifactServer`) replays the presses, checks distance and time, and only then adds the artifact to the bag (`Art_<id>`).
2. Server to the finder: `ArtifactEvents.Found "mine"` with name, model, rarity, price and place. The reward is already saved at this point; the scene only shows it.
3. Server to others within 300 studs: `"burst"` with place, rarity and model. They see the real artifact rise over its hole with one small burst. They never see the hops, flips or camera.
4. Finder's screen: `ArtifactClient` takes the camera and controls, `FindStage` plays the scene, `FindFx` draws it, `FindCard` shows the nameplate. `FindStage.stop()` puts everything back however the scene ends (finished, skipped, died, left, error).

## Keyframes, effects, sound, camera
Body animations were made in Blender for this game (`FindAnims.blend`, 30 fps). No Roblox emotes are used.

| Rarity | Seconds | Artifact | Body | Effects | Sound | Camera |
|---|---|---|---|---|---|---|
| Common | 1.5 | pushes up 2 studs, gentle turn | looks down, small nod | hole, dust, 6 clods, one glint at 0.55 | earth, one soft bell | half circle, stays close |
| Uncommon | 2.5 | up through a green spiral by 0.9, hovers | surprise, fist pump, bounce at 1.76 | spiral, flashes at 0.88 and 1.10, sparkle burst at 1.76 | swirl, two bells, cheerful turn | rises with it |
| Rare | 3.5 | springs up at 0.28, one turn, moves aside at 1.15 | two steps, whole turn with raised arms, lands at 2.34 | blue light column, broken ring of light, pulse and some confetti at 2.34 | whoosh, arpeggio over a drum | low start, turns to face the finder |
| Legendary | 5 | bursts out at 0.46, two orbits to 2.06, freezes in a spotlight | follows it, footwork from 2.4, hops at 3.28 and 3.60, flip at 3.92, power pose | gold cracks, tipped plates, shockwaves at 2.15 and 4.56, gold confetti; dusk falls | rumble, fanfare, beat to dance to | close on the cracks, wide for the orbits, low for the flip |
| One of a Kind | 11.4 | 1.03 bursts free as a dark shape, orbits 2.0-4.0, spirals up 4.0-5.5, clears under a beam, reveal at 7.05, settles beside the finder 8.5 | hops 7.34 and 7.66, flip 7.98, 2 hops, flip, hop 9.86, high twisting flip to 10.94, prestige stance | trembling ground with light leaks, clods hanging in the air, three-colour ribbons, three rings of glyphs, beam, shockwaves, heavy confetti; night falls | rumble, silence, heartbeat, choir, celebration | follows the orbits, looks up for the beam, pulls back for the reveal |

The nameplates are modelled in Blender, one shape per rarity, and always say the rarity in words, so nothing depends on colour alone.

## Options
- **Skip**: any press once the reveal has begun (0.7 / 1.1 / 1.2 / 2.15 / 7.1 s). Presses before that do nothing.
- **Reduced effects** (Settings): no hops, flips, orbits, shake, flashes or night; a still camera; 1.5 to 5 s.
- **Discovery scenes** (Settings): how much light and confetti, 25-100%.
- **Weak devices**: fewer particles (60% or 35%), fewer ribbons and lights.

## Looking at it in Studio
Player attributes, Studio only: `FindSpeed` 0.25 plays four times slower, `FindHold` 7.3 stops the scene at that second.
`ServerStorage.ArtifactDebug:Invoke("hold", player, "TearOfTheNile")` puts that artifact in the nearest mound.

## Test checklist
| Test | Result |
|---|---|
| All 12 artifacts shown in their scene | passed |
| A real dig, won through the mini game (Rare) | passed |
| Lengths on the clock: 1.50, 2.49, 3.50, 5.00 | passed |
| Skip after the reveal; a press before it is ignored | passed |
| Dying in the middle of a scene | passed, everything restored |
| Camera, speed, HUD, music, daylight and leftovers after each scene | passed |
| Reduced effects, Discovery scenes 25%, low quality | passed |
| First and third person; phone layout on a PC-sized window | passed |
| What others see | seen by sending that event to one player |
| Scarab stays out of the picture; its news and achievements wait | passed (the achievement wait was not seen live) |
| Two real players, a real phone, a controller, an R6 avatar | **not tested** |
