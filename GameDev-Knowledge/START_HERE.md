# Start here: game dev for all Roblox games

Read this first. Then open only the file your task needs.

## Must follow
1. Nothing is official until the owner approves it. Approval phrases are in STYLE.md. "Looks good", "nice" and tweak requests are not approval.
2. Never save or publish a place. The owner saves in Studio (Ctrl+S) and publishes. Never change live data or put items on sale. The owner sets prices: propose numbers only.
3. Never replace, overwrite or delete an approved version. Keep it in ARCHIVE. Version numbers only go up.
4. Never say a test passed unless you ran it. Label results: Implemented, Verified, Tested, Simulated or Unverified.
5. Never change the owner's real save in a test. In Green Desert, tick Workspace attribute FreshTestRun before Play and untick after. Never fire the HUD layout save in a test.
6. The server decides money, items and rewards. Never trust the client.
7. Every tool must work on phones, and no HUD element may cover another.
8. Group related fixes into one pass and one test run. Ask only when the work can't continue.
9. Say plainly what was tested, what wasn't, and what failed.

## If the task is...
- **A new item or feature:** PROJECT_TEMPLATE.md (brief), then CONCEPTS.md (check every concept), then LEARNINGS.md (matching topic).
- **A bug fix:** LEARNINGS.md (matching topic). Find the root cause first. Don't apply a temporary fix.
- **An approval or save:** STYLE.md (approval rules), then the roblox-approval-version-control skill. Check VERSION_INDEX.md in the repo first.
- **Concept art:** STYLE.md (concept art section).
- **Testing:** LEARNINGS.md (testing section) and rule 5 above.
- **A new game:** PROJECT_TEMPLATE.md.
- **Big multi-part work:** the devteam skill. Recommend Opus for heavy Roblox, Blender and architecture work. The owner chooses the model.
- **Game ideas or the concept checklist:** the game-core-concepts skill. CONCEPTS.md is the copy in the repo.
- **A rule that conflicts or is unknown:** say so, mark it UNCONFIRMED, and ask the owner.

## Repo layout
- Approved assets: `Roblox Projects/<Game>/<Category>/<Asset>/` with CURRENT, ARCHIVE, SPEC.md and VERSION_HISTORY.md.
- Index of all assets: `VERSION_INDEX.md` (repo root).
- Naming rules: `ROBLOX_VERSIONING.md` (repo root).

## How the owner works
- Related requests come in one message. Group them.
- "Use your default, don't ask" means pick the default, state it in one line, go on.
- "Approved" or "not approved" is a clear answer. Never mixed with a question.
- The test plan is named before work starts. Run one full test pass after the last change.
- Don't retest work already tested. The owner says what was tested.
- Devices to test are given up front. If not, use the list in PROJECT_TEMPLATE.md.
