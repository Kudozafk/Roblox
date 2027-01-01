# Edits this version makes to one existing script

Only these edits belong to the artifacts. The full file is not saved here: in Studio it also holds work that the owner has not
approved yet. There was no saved copy from before the artifacts, so the added lines were picked out of the live script.

## ServerScriptService.Water.PlayerData
```diff
+local ArtifactData = require(game:GetService("ServerScriptService"):WaitForChild("Artifacts"):WaitForChild("ArtifactData")) -- (2026-12-28)
```
In `fresh()`, in the table: `artifacts = {}`.

In save:
```diff
+	data.artifacts = ArtifactData.save(player) -- (2026-12-28) artifacts carried, and those on the player's shelf
```
In load, after the wells and drones:
```diff
+	ArtifactData.load(player, data.artifacts) -- (2026-12-28)
```
In the Studio "rejoin" test, where the player is wiped:
```diff
+			for id in ArtifactData.byId do
+				player:SetAttribute("Art_" .. id, nil)
+				player:SetAttribute("Shelf_" .. id, nil)
+			end
```
