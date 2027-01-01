# NoGrowGround_V1: edits to shared scripts

The full files are not saved here: in Studio they also hold work saved with other assets or not approved yet (the repo's newest whole copy is WaterSystem_V16). Lines with `-` were there before, lines with `+` are new.

## ServerScriptService.Water.Restore
```diff
@@ -6,4 +6,6 @@
 -- (Config.Areas): the area's style decides what grows there, and Areas gets each area's progress. The main pond, the
 -- springs' basins and the market tent (Config.Restore.NoGrow) are not land: nothing grows there and they do not count.
+-- (2026-12-29, owner's marked map) Nor are the mountains, the rocks, the colosseum and the east ruins (NoGrowMap): water
+-- leaves them as they are, they pay nothing and the restoration percentage does not wait for them.
 -- The server paints the terrain and plants the bushes and trees; the grass, flowers, ferns, lavender and sunflowers are
 -- built by each screen near its camera (GroundDecor, from Decor), so no cell's look is ever lost and the server holds
@@ -11,4 +13,5 @@
 -- screen to server: ("sync") once, answered with every restored cell in batches.
 local CollectionService = game:GetService("CollectionService")
+local EncodingService = game:GetService("EncodingService")
 local Players = game:GetService("Players")
 local ReplicatedStorage = game:GetService("ReplicatedStorage")
@@ -19,4 +22,5 @@
 local Decor = require(ReplicatedStorage.Shared.Water.Decor)
 local Areas = require(script.Parent.Areas)
+local NoGrowMap = require(script.Parent.NoGrowMap)
 local Progress = require(script.Parent.Progress)
 local Analytics = require(script.Parent.Parent.Analytics)
@@ -834,6 +838,32 @@
 end
 
+-- The cells of the owner's no-grow map (NoGrowMap: rock, colosseum, east ruins), as [column * KEY + row] = true, for the
+-- layers switched on in Config.Restore.NoGrowLayers. A map made for another zone or size is not used (with a warning).
+local function mappedRock(zone)
+	local rock = {}
+	if NoGrowMap.zone ~= zone.def.id then
+		return rock
+	end
+	local ok, cells = pcall(function()
+		return EncodingService:DecompressBuffer(EncodingService:Base64Decode(buffer.fromstring(NoGrowMap.data)), Enum.CompressionAlgorithm.Zstd)
+	end)
+	if not ok or NoGrowMap.cols ~= zone.cols or NoGrowMap.rows ~= zone.rows or buffer.len(cells) ~= zone.cols * zone.rows then
+		warn("Restore: NoGrowMap does not fit the map (run ServerStorage.ModelBuilders.NoGrowMap again), so grass can grow on the rocks")
+		return rock
+	end
+	local layers = settings.NoGrowLayers or {}
+	for row = 0, zone.rows - 1 do
+		for column = 0, zone.cols - 1 do
+			local layer = NoGrowMap.layers[buffer.readu8(cells, row * zone.cols + column)]
+			if layer and layers[layer] then
+				rock[column * KEY + row] = true
+			end
+		end
+	end
+	return rock
+end
+
 -- Finds the bare ground of a zone: every cell whose ground is not water, not already grass, not bare rock (the
--- mountains round the map and the ridges) and not a no-grow spot.
+-- mountains round the map and the ridges), not a no-grow spot and not on the no-grow map.
 local NOT_LAND = {
 	[Enum.Material.Water] = true, [Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true,
@@ -850,4 +880,5 @@
 	zone.bare = bareCells(zone)
 	local shapes = noGrowShapes()
+	local rock = mappedRock(zone)
 	local land, count, areaLand, grassy, starter = {}, 0, {}, {}, {}
 	for row = 0, zone.rows - 1 do
@@ -863,4 +894,7 @@
 			local inStarter = STARTER ~= nil and (x - STARTER.centre.X) ^ 2 + (z - STARTER.centre.Y) ^ 2 <= STARTER.radius ^ 2
 			local isStarter = inStarter and hit ~= nil and hit.Material == Enum.Material.Sand
+			if rock[column * KEY + row] then
+				continue -- (2026-12-29) the no-grow map: never land
+			end
 			if isStarter or (hit and not NOT_LAND[hit.Material] and not (CLIFF_ONLY[hit.Material] and hit.Normal.Y < settings.MinFlat) and not noGrow(shapes, x, z) and not AreaMap.at(x, z).noRestore) then
 				land[column * KEY + row] = true
```

## ReplicatedStorage.Shared.Water.Config
```diff
@@ -195,4 +195,11 @@
 		-- the walls; the cells right under their walls and floors grow no grass parts (Restore bareCells).
 	},
+	-- (2026-12-29, owner's marked map: "whatever is highlighted in PINK should be changed to not grow grass, it's more
+	-- rocks, mountains, and the colosseum") Ground that stays rock for good: it never turns green, pays no coins and does
+	-- not count toward any percentage. The cells are in ServerScriptService.Water.NoGrowMap (made from the map itself by
+	-- ServerStorage.ModelBuilders.NoGrowMap). false: that layer grows grass again.
+	--   Rocks: the border mountains, the mesas and every rock. Colosseum: the building and its arena floor.
+	--   EastRuins: the stone of the ruins in the north-east (the sand between them still grows).
+	NoGrowLayers = { Rocks = true, Colosseum = true, EastRuins = true },
 	-- Shore cells (water within ShoreReach studs of the cell's centre) turn green and count, but grow no grass parts or
 	-- plants, so nothing stands in the water; the terrain's own grass stops at the waterline.
```
