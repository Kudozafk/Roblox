# RefillIndicator — Version History

## RefillIndicator_V3 — 2026-12-06 (CURRENT)
- A bit smaller (was 230 x 76, 24 px text, 64 px arrow); never shown on the title screen (`OnTitle`).
- Approved: "approved" (2026-12-06), scope chosen as "Everything in Studio" (streaming plus all other unsaved work). Each file matches Studio by byte length and checksum. Not verified: a real phone, two players at once.
- Previous version preserved in `ARCHIVE/RefillIndicator_V2/`.

## RefillIndicator_V2 — 2026-11-29 (archived)
- The marker and arrow lead to the nearest `RefillPoint` of a source (the oasis shore) instead of the source part's centre; one-line lobby guard added.
- Owner request: the refill prompt should work from any part of the oasis. Approved: "approved". Verified: the Studio source matches this file by length and checksum; the refill itself was tested from the far shore (0 to 3 water). The marker position on screen was not re-checked for this save.
- Previous version preserved in `ARCHIVE/RefillIndicator_V1/`.

## RefillIndicator_V1 — 2026-11-27 (archived)
- First approved version: marker over the nearest usable water source and a screen-edge arrow when the tool in hand is at a quarter or less.
- Approved: "approved". Verified: with an empty can the marker sat on the pond ("Out of water! Refill here: 388 studs") and the arrow pointed to it; both hid after refilling. Source matches Studio byte for byte.
