# Artifacts — Version History

## Artifacts_V7 — 2027-01-02 (CURRENT)
- New: a sign by the Treasure Tent shows each rarity's chance per dig (55 / 28 / 12 / 4.5 / 0.5 %). `ArtifactServer` writes the real numbers on it, so it follows `ArtifactData`.
- While the player's Luck Boost runs it shows their boosted chances. Once both One of a Kind artifacts are found that row says "Found!" and Legendary shows 5%.
- The chances themselves did not change.
- Tested in Studio: normal, boost on and ended, both found, day and night; 200,000 simulated picks match the sign. Not tested: a phone, a live server.
- Approved: "approve everything" and "approved" (2027-01-02), to the save slots, the artifact chances sign, the Thunder Cloud turns, the Luck Boost odds and the admin panel.
- Changed scripts match Studio by checksum.
- Previous version: Artifacts_V6, kept in `ARCHIVE/Artifacts_V6/`.

## Artifacts_V6 — 2027-01-01 (archived)
- The goggles find the nearest artifacts (`ArtifactServer.near`).
- No digging from a saddle. Long digs (Legendary, One of a Kind) are judged a little more kindly. The gear buttons stay away during a dig.
- Approved: "yes should be linked do everything you haveto" (2027-01-01), to the list that asked about the pass icons, the Luck Boost, the unfinished bundles and saving everything to GitHub.
- Changed scripts match Studio by length and checksum.
- Previous version: Artifacts_V5, kept in `ARCHIVE/Artifacts_V5/`.

## Artifacts_V5 — 2027-01-01 (archived)
- The discovery scenes (ArtifactFinds_V1) play when one is dug up.
- `ArtifactServer.around`: one of the mounds near a place, by chance, for the goggles' ping.
- Approved: "approved everything, if i make the items available for sale does the game need to be published?" (2027-01-01), to the report on the goggles, lighting, sandstorm, heat wave, bridge and shop pop-ups, and the earlier reports still waiting (drone, Hydro Beam and Water Dash; artifact discovery scenes; the dev tool for them).
- Changed scripts match Studio by length and checksum.
- Previous version: Artifacts_V4, kept in `ARCHIVE/Artifacts_V4/`.

## Artifacts_V4 — 2026-12-31 (archived)
- Owner: "each player has their own individual money ... Artifacts are shared and scarabs can be shared upon finding the artifacts".
- Approved: "approved" (2026-12-31), to the sky view, shared artifacts and scarab bonuses with friends.
- Previous version: Artifacts_V3, kept in `ARCHIVE/Artifacts_V3/`.

## Artifacts_V3 — 2026-12-30
- The Luck Boost. Owner: "10 percent luck", "don't make it overpowered".
- Approved: "approve, we'll work on pricing later" (2026-12-30), to the question whether all of this work is approved.
- Previous version: Artifacts_V2, kept in `ARCHIVE/Artifacts_V2/`.

## Artifacts_V2 — 2026-12-29
- The server checks that a dig was really played.
- Changed `ArtifactServer` and `ArtifactClient`.
- Approved: "yes approved" (2026-12-29), to the question whether the no-grass areas and these fixes are approved.
- Previous version: Artifacts_V1, kept in `ARCHIVE/Artifacts_V1/`.

## Artifacts_V1 — 2026-12-28
- Twelve artifacts in five rarities, buried all over the desert, with a digging game, a reveal for each rarity, selling and saving.
- Approved: "yes approved" (2026-12-28), to the question whether the artifacts and the Treasure Tent are approved too.
- First approved version (no previous version).
