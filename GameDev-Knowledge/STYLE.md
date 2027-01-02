# Style and working rules (owner)

Source for all lines: owner handoff file and owner rules (2027-01-02), plus the approval history in the repo. UNCONFIRMED marks items not yet confirmed by the owner.

## Approval
- Approval phrases: "I approve this.", "Approved.", "I like this change.", "Save this version.", "Make this the current version." [roblox-approval skill]
- Owner also used "approved", "yes approved", "yes should be linked do everything you haveto", "approve everything". These were recorded as approval. [repo approval history]
- Owner ruling (2027-01-02): "approved" mixed with a question is NOT approval. Ask the question first, then wait for a clear "approved". Older history entries that mixed them stay as recorded.
- Not approval: finishing a build, "looks good so far", "nice", a tweak request. Ask one short question first. [roblox-approval skill]
- Finishing work is never approval. Never replace approved work without explicit approval.
- Scope matters: if unclear which asset is approved, ask before saving. [roblox-approval skill]

## Saving and publishing
- Owner saves the place in Studio (Ctrl+S). Claude never saves or publishes a place. [owner rules]
- Claude never changes live data, publishes, or puts items on sale. Owner sets prices; Claude proposes numbers only. [owner rules]
- On approval: save to GitHub as CURRENT/ARCHIVE with a new version number, SPEC.md, VERSION.txt, history and index, one commit, then verify from a fresh clone. [owner handoff file]

## Communication
- Caveman talk mode for replies to the owner (short, blunt sentences) until the owner says "stop caveman", "normal mode", "talk normal" or "drop caveman". Code, docs and tool calls stay normal. [owner request, 2027-01-02]
- Result first, what changed, what's left. No recap of the steps. [owner questionnaire, 2027-01-02]
- Be plain and honest about what was and wasn't tested. [owner handoff file]
- Several requests in one message are fine. Group them. [owner handoff file]

## Concept art and documents
- Concept art: designed board style like the "Artifact System" example: gold title banner with leaves and subtitle; item cards with rarity colour headers; numbered panels (mechanic, difficulty, reward, VFX & SFX, implementation notes); a "Game purpose" box; dark painted fantasy style. Made by Claude, not in Figma. [owner request, 2027-01-02]
- Ask for the look before building. [owner questionnaire, 2027-01-02]
- Written docs: short, bullet points, every lesson with a source. Change no other files. [owner rules]

## Testing
- Test in Roblox Studio with the device simulator. Owner's devices were tested in Studio, not on real phones. [owner questionnaire, 2027-01-02]
- Green Desert: tick Workspace attribute FreshTestRun before Play, untick after. [owner rules]
- Never change the owner's real save in a test. Never fire HudLayoutSave in a test. [owner rules]
- Test with several testers per player type. Only 4 of 16 testers ran (handoff file). [owner handoff file]
- Never tell the owner a permanent reward worked until the save result is known. Never claim a test passed unless it ran. [owner rules]

## Money and trust
- Server decides money, items and rewards. Never trust the client. [owner handoff file]
- Never assume a real purchase works. Studio cannot test real purchases. [repo history]

## Efficiency
- Do only the steps the task needs. No empty padding. [owner request, 2027-01-02]
- Group related fixes into one pass and one test run. Compare hashes before exporting. [owner questionnaire, 2027-01-02]
- Ask only when the answer is missing and work can't continue. Otherwise choose the default, state it in one line, and go ahead. [owner rules]
