local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Kits.Items.Config)
local Pickups = require(script.Parent.Pickups)
local Shared = require(script.Parent.Shared)
local Spawns = require(script.Parent.Spawns)

local NODE_SIZE = Vector3.new(3, 5, 3)
local CHEST_SIZE = Vector3.new(3, 2.5, 2)
local BENCH_SIZE = Vector3.new(4, 3, 2)
local COUNTER_SIZE = Vector3.new(6, 3, 2)
local NODE_COLOR = Color3.fromRGB(230, 170, 60)
local CHEST_COLOR = Color3.fromRGB(230, 170, 60)
local BENCH_COLOR = Color3.fromRGB(200, 205, 215)
local NODE_GAP = 3
local NEAR = 4

local Anchors = {}

local function roleAttribute(anchor, name, kind)
	local value = anchor:GetAttribute(name)
	if type(value) ~= kind then
		error(`Items: anchor {anchor:GetFullName()} with Role "{anchor:GetAttribute("Role")}" needs a {kind} attribute "{name}"`, 0)
	end
	return value
end

local function entryOf(anchor, name, section)
	local id = roleAttribute(anchor, name, "string")
	if not Config[section][id] then
		error(`Items: anchor {anchor:GetFullName()} has {name} "{id}", which is not in Config.{section}`, 0)
	end
	return id
end

local function placedOn(anchor, tag, margin)
	local placed = {}
	for _, thing in CollectionService:GetTagged(tag) do
		local offset = anchor.CFrame:PointToObjectSpace(thing:GetPivot().Position)
		local over = math.abs(offset.X) <= anchor.Size.X / 2 + margin and math.abs(offset.Z) <= anchor.Size.Z / 2 + margin
		if over and thing:IsDescendantOf(workspace) then
			table.insert(placed, thing)
		end
	end
	return placed
end

local function newThing(templateName, size, color, setting)
	local template = templateName and Shared.templateNamed(templateName)
	if not template then
		local block = Instance.new("Part")
		block.Size = size
		block.Color = color
		block.Anchored = true
		Shared.placeholder(block, setting, templateName)
		return block
	end
	local copy = template:Clone()
	for _, part in Shared.partsOf(copy) do
		part.Anchored = true
	end
	return copy
end

local function standOn(anchor, thing, name, offset, tag)
	thing.Name = name
	Shared.standAt(thing, anchor.CFrame * CFrame.new(offset.X, anchor.Size.Y / 2, offset.Z))
	thing.Parent = anchor
	CollectionService:AddTag(thing, tag)
end

local function nameOf(anchor)
	return (string.gsub(anchor.Name, "^GP_", ""))
end

local function seedOf(name)
	local seed = 0
	for _, byte in { string.byte(name, 1, -1) } do
		seed += byte
	end
	return seed
end

local function spotsOn(anchor, count, width)
	local cell = width + NODE_GAP
	local columns, rows = math.floor(anchor.Size.X / cell), math.floor(anchor.Size.Z / cell)
	if columns * rows < count then
		error(`Items: anchor {anchor:GetFullName()} has room for {columns * rows} nodes, not for its Count of {count}: make it larger or lower Count`, 0)
	end
	local cells = {}
	for column = 1, columns do
		for row = 1, rows do
			table.insert(cells, Vector3.new((column - 0.5) / columns - 0.5, 0, (row - 0.5) / rows - 0.5) * anchor.Size)
		end
	end
	local random = Random.new(seedOf(anchor.Name))
	local spots = {}
	for _ = 1, count do
		table.insert(spots, table.remove(cells, random:NextInteger(1, #cells)))
	end
	return spots
end

local function bindNodes(anchor)
	local kindId = entryOf(anchor, "Kind", "Nodes")
	local count = roleAttribute(anchor, "Count", "number")
	local respawn = anchor:GetAttribute("Respawn")
	local placed = false
	for _, node in placedOn(anchor, "Node", 0) do
		if node:GetAttribute("Kind") == kindId then
			placed = true
			if node:GetAttribute("Respawn") == nil then
				node:SetAttribute("Respawn", respawn)
			end
		end
	end
	if placed then
		return
	end
	local kind = Config.Nodes[kindId]
	local size = kind.size or NODE_SIZE
	for index, spot in spotsOn(anchor, count, math.max(size.X, size.Z)) do
		local node = newThing(kind.template, size, Shared.paletteColor("Accent", NODE_COLOR), `Nodes.{kindId}.template`)
		node:SetAttribute("Kind", kindId)
		node:SetAttribute("Respawn", respawn)
		standOn(anchor, node, kindId .. index, spot, "Node")
	end
end

local function bindLoot(anchor)
	local tableId = entryOf(anchor, "Table", "Loot")
	if #placedOn(anchor, "Loot", NEAR) > 0 then
		return
	end
	local chest = newThing(Config.Loot[tableId].template, CHEST_SIZE, Shared.paletteColor("Accent", CHEST_COLOR), `Loot.{tableId}.template`)
	chest:SetAttribute("Table", tableId)
	standOn(anchor, chest, nameOf(anchor), Vector3.zero, "Loot")
end

local function bindStation(anchor)
	local makes = roleAttribute(anchor, "Makes", "string")
	if #placedOn(anchor, "Station", NEAR) > 0 then
		return
	end
	local bench = newThing(anchor:GetAttribute("Template"), BENCH_SIZE, Shared.paletteColor("Light", BENCH_COLOR), `Template on {anchor.Name}`)
	bench:SetAttribute("Makes", makes)
	standOn(anchor, bench, nameOf(anchor), Vector3.zero, "Station")
end

local function bindSell(anchor)
	if #placedOn(anchor, "ItemSell", NEAR) > 0 then
		return
	end
	local counter = newThing(anchor:GetAttribute("Template"), COUNTER_SIZE, Shared.paletteColor("Light", BENCH_COLOR), `Template on {anchor.Name}`)
	counter:SetAttribute("Item", anchor:GetAttribute("Item"))
	standOn(anchor, counter, nameOf(anchor), Vector3.zero, "ItemSell")
end

local function bindItem(anchor)
	local id = entryOf(anchor, "Item", "Items")
	local amount = roleAttribute(anchor, "Amount", "number")
	if #placedOn(anchor, "ItemPickup", NEAR) > 0 then
		return
	end
	local top = anchor.CFrame * Vector3.new(0, anchor.Size.Y / 2, 0)
	Pickups.lay(id, amount, top, anchor, anchor:GetAttribute("Respawn")).Name = nameOf(anchor)
end

local BIND = {
	nodes = bindNodes,
	loot = bindLoot,
	station = bindStation,
	item = bindItem,
	["item-spawn"] = function(anchor)
		local tableId = entryOf(anchor, "Table", "Loot")
		Spawns.bind(anchor, tableId, roleAttribute(anchor, "Every", "number"), roleAttribute(anchor, "Max", "number"))
	end,
	["item-sell"] = bindSell,
}

local function bindAnchor(anchor)
	local bind = anchor:IsA("BasePart") and string.sub(anchor.Name, 1, 3) == "GP_" and BIND[anchor:GetAttribute("Role")]
	if bind then
		bind(anchor)
	end
end

function Anchors.start()
	workspace.DescendantAdded:Connect(bindAnchor)
	for _, anchor in workspace:GetDescendants() do
		bindAnchor(anchor)
	end
end

return Anchors
