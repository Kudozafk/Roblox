-- GroundDecor: this screen's grass, flowers, ferns, lavender and sunflowers on restored ground, built only near the
-- camera (the server paints the terrain and plants the bushes and trees; Restore). Every cell's look comes from its seed
-- (Decor), so a cell looks the same each time it streams back in. The map is split into chunks of
-- Config.Restore.Decor.ChunkCells x ChunkCells cells: chunks within LoadRadius studs of the camera are built nearest
-- first, a few milliseconds a frame; chunks beyond UnloadRadius are taken down. At most MaxCells cells are standing at
-- once (the farthest go first). With the Settings switch ReducedEffects the radius is ReducedRadius.
-- Cells arrive on WaterEvents.Cells: ("sync", packed) once when this screen starts, ("add", packed) as they are
-- restored; cells built from "add" fire the BindableEvent DecorPop (under this script) so GrowthJuice can pop them up.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Water.Config)
local AreaMap = require(ReplicatedStorage.Shared.Water.AreaMap)
local Decor = require(ReplicatedStorage.Shared.Water.Decor)

local player = Players.LocalPlayer
local settings = Config.Restore.Decor
local zones = Config.Restore.Zones
local CHUNK = settings.ChunkCells
local CHUNK_STUDS = CHUNK * Decor.CELL
local HALF_DIAGONAL = CHUNK_STUDS * 0.7072
local KEY = Decor.KEY

local root = Instance.new("Folder")
root.Name = "GroundDecor"
root.Parent = workspace
local pop = Instance.new("BindableEvent")
pop.Name = "DecorPop"
pop.Parent = script

local chunks = {} -- [id] = { x, z, cells = { { zoneIndex, key, y } }, seen = {}, folder = Folder?, built = 0 }
local standing = 0 -- cells built and in the world
local queue = {} -- { chunk, distance }, nearest first

-- (2026-12-30) once the canyon's river runs again (Outro), nothing grows under it
local Lake = require(ReplicatedStorage.Shared:WaitForChild("Outro"):WaitForChild("OutroLake"))
local glades = {} -- { x, z, radius }: spots the outro keeps free of tall flowers (player attribute DecorClear)
local function buildCell(parent, zoneIndex, key, y)
	local cx, cz = Decor.centre(zones[zoneIndex], key)
	if workspace:GetAttribute("CanyonFlows") == true and Lake.drowns(cx, y, cz) then
		return
	end
	for _, g in glades do
		if (cx - g[1]) ^ 2 + (cz - g[2]) ^ 2 < (g[3] + 1) ^ 2 then
			return
		end
	end
	Decor.build(parent, zoneIndex, key, cx, cz, y, AreaMap.at(cx, cz).style)
end

local function unload(chunk)
	if chunk.folder then
		chunk.folder:Destroy()
		chunk.folder = nil
		standing -= chunk.built
		chunk.built = 0
	end
end

local function load(chunk)
	local folder = Instance.new("Folder")
	folder.Name = "Chunk"
	for _, cell in chunk.cells do
		local cellFolder = Instance.new("Folder")
		buildCell(cellFolder, cell[1], cell[2], cell[3])
		cellFolder.Parent = folder
	end
	folder.Parent = root
	chunk.folder = folder
	chunk.built = #chunk.cells
	standing += chunk.built
end

local function here()
	-- (2026-12-30) the outro says where its pictures are taken, so a cut finds the meadow standing
	return player:GetAttribute("DecorCentre") or workspace.CurrentCamera.CFrame.Position
end

local function distance(chunk, position)
	local dx, dz = chunk.x - position.X, chunk.z - position.Z
	return math.max(math.sqrt(dx * dx + dz * dz) - HALF_DIAGONAL, 0)
end

-- (2026-12-06) phones and tablets (touch, no keyboard) build the meadow to the reduced radius too: the Blender plants
-- are richer meshes than the old part grass
local UserInputService = game:GetService("UserInputService")
local handheld = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local function radius()
	return if player:GetAttribute("ReducedEffects") or handheld then settings.ReducedRadius else settings.LoadRadius
end

-- Takes down far chunks and lists the near ones still to build, nearest first.
local function plan()
	local position = here()
	local near, keep = radius(), radius() + (settings.UnloadRadius - settings.LoadRadius)
	local wanted = {}
	for _, chunk in chunks do
		local d = distance(chunk, position)
		if chunk.folder then
			if d > keep then
				unload(chunk)
			end
		elseif d <= near and #chunk.cells > 0 then
			table.insert(wanted, { chunk, d })
		end
	end
	table.sort(wanted, function(a, b)
		return a[2] < b[2]
	end)
	queue = wanted
end

-- Makes room for `count` more cells by taking down chunks farther than `d`. False if there is no room.
local function room(count, d)
	local position = here()
	while standing + count > settings.MaxCells do
		local farthest, far = nil, d
		for _, chunk in chunks do
			if chunk.folder then
				local cd = distance(chunk, position)
				if cd > far then
					farthest, far = chunk, cd
				end
			end
		end
		if not farthest then
			return false
		end
		unload(farthest)
	end
	return true
end

local function addCell(zoneIndex, key, y, live)
	local zone = zones[zoneIndex]
	if not zone then
		return
	end
	local column, row = key // KEY, key % KEY
	local id = zoneIndex * 1000000 + (column // CHUNK) * 1000 + row // CHUNK
	local chunk = chunks[id]
	if not chunk then
		chunk = {
			x = zone.min.X + ((column // CHUNK) + 0.5) * CHUNK_STUDS,
			z = zone.min.Y + ((row // CHUNK) + 0.5) * CHUNK_STUDS,
			cells = {},
			seen = {},
			built = 0,
		}
		chunks[id] = chunk
	end
	if chunk.seen[key] then
		return
	end
	-- A cell restored in sight in a chunk that is not standing yet (often its first cell): stand the chunk up now, so
	-- this cell can pop up like the rest.
	if live and not chunk.folder then
		local d = distance(chunk, here())
		if d <= radius() and room(#chunk.cells + 1, d) then
			load(chunk)
		end
	end
	chunk.seen[key] = true
	table.insert(chunk.cells, { zoneIndex, key, y })
	if chunk.folder then
		local folder = Instance.new("Folder")
		buildCell(folder, zoneIndex, key, y)
		folder.Parent = chunk.folder
		chunk.built += 1
		standing += 1
		if live then
			pop:Fire(folder)
		end
	end
end

local nextPlan = 0
RunService.Heartbeat:Connect(function()
	local now = os.clock()
	if now >= nextPlan then
		nextPlan = now + settings.PlanSeconds
		plan()
	end
	local started = os.clock()
	while #queue > 0 and os.clock() - started < settings.FrameBudget do
		local item = table.remove(queue, 1)
		local chunk = item[1]
		if not chunk.folder then
			if not room(#chunk.cells, item[2]) then
				table.clear(queue)
				break
			end
			load(chunk)
		end
	end
end)

-- (2026-12-16) ("remove", packed): cells that dried back to sand (the tutorial's starter patch); their chunks are rebuilt.
local function removeCells(packed)
	local touched = {}
	Decor.unpack(packed, function(zoneIndex, key)
		local column, row = key // KEY, key % KEY
		local chunk = chunks[zoneIndex * 1000000 + (column // CHUNK) * 1000 + row // CHUNK]
		if chunk and chunk.seen[key] then
			chunk.seen[key] = nil
			for index, cell in chunk.cells do
				if cell[1] == zoneIndex and cell[2] == key then
					table.remove(chunk.cells, index)
					break
				end
			end
			touched[chunk] = true
		end
	end)
	for chunk in touched do
		if chunk.folder then
			unload(chunk)
			if #chunk.cells > 0 then
				load(chunk)
			end
		end
	end
end

local cellsRemote = ReplicatedStorage:WaitForChild("WaterEvents"):WaitForChild("Cells")
cellsRemote.OnClientEvent:Connect(function(action, packed)
	if typeof(packed) ~= "buffer" then
		return
	end
	if action == "remove" then
		removeCells(packed)
		return
	end
	local live = action == "add"
	Decor.unpack(packed, function(zoneIndex, key, y)
		addCell(zoneIndex, key, y, live)
	end)
end)
cellsRemote:FireServer("sync")

-- (2026-12-30) the river comes back: the chunks round it are built again without what stood there
workspace:GetAttributeChangedSignal("CanyonFlows"):Connect(function()
	for _, chunk in chunks do
		if chunk.folder and Lake.over(chunk.x, chunk.z) then
			unload(chunk)
		end
	end
end)
player:GetAttributeChangedSignal("DecorClear"):Connect(function()
	local function refresh()
		for _, g in glades do
			for _, chunk in chunks do
				if chunk.folder and math.abs(chunk.x - g[1]) < CHUNK_STUDS and math.abs(chunk.z - g[2]) < CHUNK_STUDS then
					unload(chunk)
				end
			end
		end
	end
	refresh()
	table.clear(glades)
	for x, z, r in (player:GetAttribute("DecorClear") or ""):gmatch("([%-%d%.]+),([%-%d%.]+),([%-%d%.]+)") do
		table.insert(glades, { tonumber(x), tonumber(z), tonumber(r) })
	end
	refresh()
end)
-- the outro's DEV replay in an unfinished world: ("add", packed cells) shows them as if they were restored, ("clear") takes
-- them away again (Shared.Outro.OutroDress)
local preview = Instance.new("BindableEvent")
preview.Name = "DecorPreview"
preview.Parent = script
local previewed = {}
preview.Event:Connect(function(action, packed)
	if action == "add" then
		local cells = {}
		Decor.unpack(packed, function(zoneIndex, key, y)
			local column, row = key // KEY, key % KEY
			local chunk = chunks[zoneIndex * 1000000 + (column // CHUNK) * 1000 + row // CHUNK]
			if not (chunk and chunk.seen[key]) then
				table.insert(cells, { zoneIndex, key, y })
				addCell(zoneIndex, key, y, false)
			end
		end)
		table.insert(previewed, Decor.pack(cells))
	else
		for _, buf in previewed do
			removeCells(buf)
		end
		table.clear(previewed)
	end
end)
