# Learnings

## What worked
- Shared touch button grid (Thumbs module): measures the real jump button and hotbar, so pads never sit on top of HUD elements.
- Approval flow: one GitHub commit per approved change, with a version table, then a fresh-clone check.
- Hash comparison between Studio scripts and the repo, so only changed scripts are exported.
- Studio device simulator for phone checks (iPhone, Galaxy, iPad, Fire tablet sizes), with an overlap scan at each size.
- Fresh-test flag (FreshTestRun attribute) so tests never touch the owner's real save.

## What did not work, and the fix
- Flight buttons hidden on phones. Cause: flight disables the Jumping state, which hides Roblox's jump button. Fix: a FLY/UP pad placed where the jump button sits.
- HUD covering other HUD. Cause: fixed-position pads and cards. Fix: measure the real HUD and place pads relative to it.
- Coin counter grew over the water card after the first coins. Cause: pop effect ended at scale 1, not the phone fit scale. Fix: store a Rest attribute and return to it.
- Long test scripts reset the camera to Scriptable, so flight looked broken. Not a game bug. Fix: reset CameraType to Custom, and wait for the intro from the server side.
- Large Studio exports returned too big to read. Fix: split exports into parts, save to files, unpack with a script, and check checksums.
- Staff hold ignored during cooldown. Fix: wait for cooldown to end before charging.

## Testing rules that save time and prevent mistakes
- Never change the owner's real save during tests.
- Never fire the HUD layout save inside a Studio test. It writes the live DataStore.
- Never claim a test passed unless it was actually run. Say what was not tested (real phones, two players, real purchases, live servers).
- Run one full test pass after the final change, not after each small edit.
- Restore Studio settings after testing (StudioMode, StudioParty, device simulation, camera).

## Costly habits to avoid
- Re-exporting every script to find changes. Compare hashes first, then export only what changed.
- Rebuilding tools that already exist. Keep reusable scripts in the repo.
- Screen checks at many sizes when one or two sizes cover it.
