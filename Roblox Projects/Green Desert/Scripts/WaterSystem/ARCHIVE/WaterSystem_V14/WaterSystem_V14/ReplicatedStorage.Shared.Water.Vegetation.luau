-- Vegetation: the wildflower meadow that grows on restored ground (2026-12-06, owner's "Advanced grass & wildflower
-- growth" brief). Built in Blender (GrassGrowthProject.blend): 8 grass clumps, 8 flowers, 4 leaf plants and 12 meadow
-- patches (2 per preset), all on one colour palette texture, imported into ReplicatedStorage.VegetationLibrary
-- (MeshParts named like the Blender objects; each carries the attribute BaseSize, its size in studs here).
-- Every restored 4x4 cell gets one of the six presets (smooth noise over the map, so presets meet in natural drifts,
-- weighted by the area's style): one meadow patch (a dense mix baked into one mesh, so a cell costs 1 to 4 parts),
-- turned and placed at random, plus a few separate flowers and leaves on top, so no two cells look the same. Every
-- choice comes from the cell's seed: a cell looks the same each time it is built, on every screen.
-- The separate flowers carry the attribute VegKind = "flower" so GrowthJuice can bloom them last; the patch is
-- "patch" and leaves "leaf". Until the library is imported, Vegetation.ready() is false and Decor builds its old
-- part grass instead.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Vegetation = {}

local CELL = 4
local TAU = math.pi * 2
local SINK = 0.06 -- studs the plants' base sits below the ground

-- The six presets. patches: the two meadow patches baked for it. extra: separate plants on top, as
-- { kind, pool, min, max }. weight: how often it is chosen (before the area's style).
local GRASS_FLOWERS = { "Flower_Daisy", "Flower_Buttercup", "Flower_Cosmos", "Flower_Aster", "Flower_ForgetMeNot" }
local ALL_FLOWERS = { "Flower_Daisy", "Flower_Buttercup", "Flower_Poppy", "Flower_Aster", "Flower_ForgetMeNot", "Flower_Cosmos", "Flower_Yarrow", "Flower_LupineSpike" }
local LEAVES = { "Leaf_Plantain", "Leaf_Clover", "Leaf_Strap", "Leaf_Fern" }
Vegetation.Presets = {
	{ id = "GrassOnly", weight = 22, patches = { "Patch_A_GrassOnly_1", "Patch_A_GrassOnly_2" },
		extra = { { "grass", { "Grass_TallWild", "Grass_Wispy", "Grass_ShortDense" }, 0, 1 } } },
	{ id = "GrassFlowers", weight = 24, patches = { "Patch_B_GrassFlowers_1", "Patch_B_GrassFlowers_2" },
		extra = { { "flower", GRASS_FLOWERS, 0, 2 } } },
	{ id = "FlowerVariety", weight = 16, patches = { "Patch_C_FlowerVariety_1", "Patch_C_FlowerVariety_2" },
		extra = { { "flower", ALL_FLOWERS, 1, 2 } } },
	{ id = "TallGrass", weight = 14, patches = { "Patch_D_TallGrass_1", "Patch_D_TallGrass_2" },
		extra = { { "flower", { "Flower_LupineSpike", "Flower_Aster", "Flower_Yarrow" }, 0, 1 } } },
	{ id = "MostlyFlowers", weight = 12, patches = { "Patch_E_MostlyFlowers_1", "Patch_E_MostlyFlowers_2" },
		extra = { { "flower", ALL_FLOWERS, 1, 3 } } },
	{ id = "LeafFlowerMix", weight = 12, patches = { "Patch_F_LeafFlowerMix_1", "Patch_F_LeafFlowerMix_2" },
		extra = { { "leaf", LEAVES, 1, 1 }, { "flower", { "Flower_ForgetMeNot", "Flower_Buttercup", "Flower_Poppy" }, 0, 1 } } },
}
local byId = {}
for index, preset in Vegetation.Presets do
	byId[preset.id] = index
end

-- An area's style can lean the mix: style.decor lavender -> more tall grass and lupines, sunflower -> more flowers,
-- fern -> more leafy patches; style.presets = { [presetId] = weight } overrides any weight outright.
local LEAN = {
	lavender = { TallGrass = 2, FlowerVariety = 1.3 },
	sunflower = { GrassFlowers = 1.6, MostlyFlowers = 1.6 },
	fern = { LeafFlowerMix = 2.2, GrassOnly = 1.3 },
}
local weightCache = setmetatable({}, { __mode = "k" })
local function weightsFor(style)
	local cached = weightCache[style]
	if cached then
		return cached
	end
	local list, total = {}, 0
	for index, preset in Vegetation.Presets do
		local w = preset.weight
		for name, amount in style.decor or {} do
			local lean = LEAN[name]
			if lean and lean[preset.id] and amount > 0 then
				w *= lean[preset.id]
			end
		end
		if style.presets and style.presets[preset.id] then
			w = style.presets[preset.id]
		end
		list[index] = w
		total += w
	end
	cached = { list = list, total = total }
	weightCache[style] = cached
	return cached
end

-- Sizes: the Blender models are in metres-like units; here the plants stand GROW times their Blender height, and the
-- patches spread PATCH_SPREAD times across (so a patch covers its 4x4 cell and a little of the neighbours). Parts
-- without a BaseSize (a fresh import) get one from their mesh size, measured against Grass_Medium (REF_HEIGHT tall
-- in Blender), so it does not matter what scale the importer used.
local GROW, PATCH_SPREAD, REF_HEIGHT = 1.45, 1.05, 0.864
local function meshSize(part)
	local ok, size = pcall(function()
		return part.MeshSize
	end)
	return if ok and size and size.Magnitude > 0 then size else part.Size
end
local function sizeUp(lib)
	local ref = lib:FindFirstChild("Grass_Medium")
	if not ref then
		return
	end
	local k = REF_HEIGHT / meshSize(ref).Y
	for _, part in lib:GetChildren() do
		if part:IsA("BasePart") and part:GetAttribute("BaseSize") == nil then
			local native = meshSize(part) * k
			local across = if part.Name:sub(1, 6) == "Patch_" then PATCH_SPREAD else GROW
			part:SetAttribute("BaseSize", Vector3.new(native.X * across, native.Y * GROW, native.Z * across))
		end
	end
end

local library
function Vegetation.library()
	if library and library.Parent then
		return library
	end
	library = ReplicatedStorage:FindFirstChild("VegetationLibrary")
	if library then
		sizeUp(library)
	end
	return library
end

function Vegetation.ready()
	local lib = Vegetation.library()
	return lib ~= nil and lib:FindFirstChild("Patch_A_GrassOnly_1") ~= nil
end

-- The preset of a cell: drifts of smooth noise over the map, weighted, with a little per-cell jitter at the edges.
function Vegetation.presetAt(cx, cz, zoneIndex, style, rng)
	local weights = weightsFor(style or {})
	local n = math.noise(cx / 38, cz / 38, zoneIndex * 3.1 + 0.5) * 0.5 + 0.5 -- 0..1, slow drift
	local pick = (math.clamp(n, 0, 0.999) + (rng:NextNumber() - 0.5) * 0.12) % 1 * weights.total
	for index, w in weights.list do
		pick -= w
		if pick <= 0 then
			return Vegetation.Presets[index]
		end
	end
	return Vegetation.Presets[1]
end

local function place(parent, name, kind, x, y, z, yaw, scale)
	local source = library:FindFirstChild(name)
	if not source then
		return nil
	end
	local p = source:Clone()
	local size = (source:GetAttribute("BaseSize") or source.Size) * scale
	p.Size = size
	p.CFrame = CFrame.new(x, y + size.Y / 2 - SINK, z) * CFrame.Angles(0, yaw, 0)
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p:SetAttribute("VegKind", kind)
	p.Parent = parent
	return p
end

-- Builds a cell's meadow into `parent` (the cell's centre cx, cz, ground height y). Returns the preset.
function Vegetation.build(parent, seed, zoneIndex, cx, cz, y, style)
	Vegetation.library()
	local rng = Random.new(seed + 17)
	local preset = Vegetation.presetAt(cx, cz, zoneIndex, style, rng)
	-- the patch: a little off centre and turned, so the grid of cells never shows
	local patch = preset.patches[rng:NextInteger(1, #preset.patches)]
	place(parent, patch, "patch", cx + (rng:NextNumber() - 0.5) * 0.8, y, cz + (rng:NextNumber() - 0.5) * 0.8, rng:NextNumber() * TAU, rng:NextNumber(0.92, 1.1))
	for _, extra in preset.extra do
		local kind, pool = extra[1], extra[2]
		for _ = 1, rng:NextInteger(extra[3], extra[4]) do
			place(parent, pool[rng:NextInteger(1, #pool)], kind, cx + (rng:NextNumber() - 0.5) * (CELL - 0.8), y, cz + (rng:NextNumber() - 0.5) * (CELL - 0.8), rng:NextNumber() * TAU, rng:NextNumber(0.85, 1.2))
		end
	end
	return preset
end

Vegetation.presetIndex = byId
return Vegetation
