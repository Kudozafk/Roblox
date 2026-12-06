local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Kits.Items.Config)
local Shared = require(script.Parent.Shared)
local Tools = require(script.Parent.Tools)
local Wear = require(script.Parent.Wear)

local BOOSTED = { "WalkSpeed", "JumpPower", "JumpHeight", "MaxHealth" }
local PROMPT_KEY = "E"
local MOST_SLOTS = 9
local SETTINGS = {
	Config = { "Items", "Limit", "Start", "SellStat", "DropKey", "DropSeconds", "Death", "Nodes", "Loot", "Recipes", "Hotbar" },
	item = { "stack", "rarity", "sell", "weight", "template", "icon", "take", "use", "key", "tool", "swing", "grip", "flip", "upright", "replaces", "held", "wear" },
	hotbar = { "slots", "emptySlots", "bagKey" },
	ticket = { "gun", "melee", "rarity", "template" },
	use = { "heal", "boost", "time", "stat", "amount", "drink" },
	node = { "gives", "amount", "hits", "respawn", "hold", "verb", "tools", "hide", "template", "size", "pays", "pieces" },
	loot = { "list", "rolls", "once", "respawn", "key", "price", "template" },
	entry = { "item", "amount", "weight" },
	recipe = { "inputs", "gives", "amount", "time", "station" },
}

local Check = {}
local stats = {}

local function need(condition, message)
	if not condition then
		Shared.fail(message)
	end
end

local function checkSettings(what, settings, kind)
	need(type(settings) == "table", `{what} must be a table`)
	for name in settings do
		need(table.find(SETTINGS[kind], name), `{what}.{name} is not a setting of the kit`)
	end
end

local function isNumber(value, least)
	return type(value) == "number" and value >= least
end

local function isOptionalNumber(value, least)
	return value == nil or isNumber(value, least)
end

local function isKey(name)
	for _, key in Enum.KeyCode:GetEnumItems() do
		if key.Name == name then
			return true
		end
	end
	return false
end

local function checkKey(what, key)
	need(type(key) == "string" and isKey(key), `{what} must be a KeyCode name such as "G"`)
	need(key ~= PROMPT_KEY, `{what} "{key}" is the key of every prompt: give it another key`)
end

local function checkStat(what, stat)
	need(type(stat) == "string", `{what} must name a stat`)
	local _, economy = Shared.kit("Economy")
	need(not economy or economy.Stats[stat], `{what} uses stat "{stat}", which is not in the Economy kit's Stats`)
	stats[stat] = true
end

local function checkHeld(what, id)
	local item = Config.Items[id]
	need(item, `{what} names "{id}", which is not in Items`)
	need(not Tools.isTicket(item), `{what} names "{id}", which is handed to another kit and never held`)
end

local function checkUse(what, use)
	checkSettings(what, use, "use")
	need(use.heal or use.boost or use.stat, `{what} needs one of heal, boost or stat`)
	need(isOptionalNumber(use.heal, 0), `{what}.heal must be a number`)
	need(use.drink == nil or use.drink == true, `{what}.drink must be true (it is drunk, not eaten) or left out`)
	if use.boost then
		need(type(use.boost) == "table" and isNumber(use.time, 0), `{what}.boost needs a table of values and a time in seconds`)
		for name, amount in use.boost do
			need(table.find(BOOSTED, name) and type(amount) == "number", `{what}.boost.{name} must be a number for one of {table.concat(BOOSTED, ", ")}`)
		end
	end
	if use.stat then
		checkStat(`{what}.stat`, use.stat)
		need(type(use.amount) == "number", `{what}.amount must be a number`)
	end
end

local function checkTicket(what, item)
	need(not (item.gun and item.melee), `{what} has both gun and melee: it is one or the other`)
	for name in item do
		need(table.find(SETTINGS.ticket, name), `{what} is handed to another kit (gun or melee), so it takes no {name}`)
	end
	if item.gun then
		local _, guns = Shared.kit("Guns")
		need(guns, `{what}.gun needs the Guns kit, which is not in this game`)
		need(guns.Kinds[item.gun], `{what}.gun "{item.gun}" is not in the Guns kit's Kinds`)
		return
	end
	local _, melee = Shared.kit("Melee")
	need(melee, `{what}.melee needs the Melee kit, which is not in this game`)
	local weapon = melee.Weapons[item.melee]
	need(weapon and not weapon.always, `{what}.melee "{item.melee}" is not a weapon of the Melee kit that is a Tool`)
end

local function checkItem(id, item)
	local what = `Items.{id}`
	need(type(item) == "table", `{what} must be a table`)
	if Tools.isTicket(item) then
		checkTicket(what, item)
		return
	end
	checkSettings(what, item, "item")
	need(isOptionalNumber(item.stack, 1), `{what}.stack must be a number of 1 or more`)
	need(isOptionalNumber(item.weight, 0), `{what}.weight must be a number`)
	need(isOptionalNumber(item.swing, 0.05), `{what}.swing must be a number of seconds`)
	need(item.rarity == nil or type(item.rarity) == "string", `{what}.rarity must be a word`)
	need(item.take == nil or item.take == "touch" or item.take == "prompt", `{what}.take must be "touch" or "prompt"`)
	need(item.tool == nil or item.tool == true, `{what}.tool must be true`)
	need(item.icon == nil or type(item.icon) == "string", `{what}.icon must be an image id such as "rbxassetid://123"`)
	if item.sell ~= nil then
		need(isNumber(item.sell, 0), `{what}.sell must be a number`)
		need(Config.SellStat, `{what}.sell needs SellStat: the stat a sale pays (SellStat = "Coins")`)
	end
	if item.use ~= nil then
		checkUse(`{what}.use`, item.use)
	end
	if item.key ~= nil then
		checkKey(`{what}.key`, item.key)
		need(item.use, `{what}.key uses the item, so the item needs a use`)
	end
	for _, other in if type(item.replaces) == "table" then item.replaces else { item.replaces } do
		need(Config.Items[other] and other ~= id, `{what}.replaces names "{other}", which is not in Items`)
	end
	for name, amount in item.held or {} do
		need(item.tool and table.find(BOOSTED, name) and type(amount) == "number", `{what}.held.{name} must be a number for one of {table.concat(BOOSTED, ", ")}, on an item with tool = true`)
	end
	if item.wear ~= nil then
		Wear.check(what, item)
	end
	if item.grip ~= nil or item.flip ~= nil then
		need(item.tool and item.template, `{what}.grip and flip say how a template is held: they need tool = true and a template`)
		local needsModule = item.grip and Shared.templateNamed(item.template) and not Tools.gripModule()
		need(not needsModule, `{what}.grip needs the module ReplicatedStorage/Shared/GripUtil: run rbx grip, or take the grip setting out`)
	end
end

local function isWorkTool(name)
	local item = Config.Items[name]
	if item then
		return item.tool == true and item.use == nil
	end
	local _, melee = Shared.kit("Melee")
	return melee ~= nil and melee.Weapons[name] ~= nil and not melee.Weapons[name].always
end

local function checkNode(id, kind)
	local what = `Nodes.{id}`
	checkSettings(what, kind, "node")
	need(Config.Items[kind.gives] or (kind.gives == nil and kind.pays), `{what}.gives "{kind.gives}" is not in Items (a node that only pays leaves gives out and has pays)`)
	if kind.pays ~= nil then
		need(type(kind.pays) == "table" and type(kind.pays.amount) == "number", `{what}.pays must be \{ stat = ..., amount = ... }`)
		checkStat(`{what}.pays.stat`, kind.pays.stat)
	end
	need(kind.pieces == nil or kind.pieces == true, `{what}.pieces must be true or left out`)
	need(isNumber(kind.hits, 1) and kind.hits % 1 == 0, `{what}.hits must be a whole number of 1 or more`)
	need(isOptionalNumber(kind.amount, 1), `{what}.amount must be a number of 1 or more`)
	need(isOptionalNumber(kind.respawn, 0), `{what}.respawn must be a number of seconds`)
	need(isOptionalNumber(kind.hold, 0), `{what}.hold must be a number of seconds`)
	need(kind.hold or kind.tools, `{what} needs hold (the seconds its prompt is held) or tools (the Tools that work it)`)
	need(kind.size == nil or typeof(kind.size) == "Vector3", `{what}.size must be a Vector3`)
	for name, strength in kind.tools or {} do
		need(isWorkTool(name), `{what}.tools names "{name}", which is neither an item with tool = true and no use, nor a Tool weapon of the Melee kit`)
		need(isNumber(strength, 1), `{what}.tools.{name} must be a number of 1 or more`)
	end
end

local function checkEntry(what, entry)
	checkSettings(what, entry, "entry")
	need(entry.item == nil or Config.Items[entry.item], `{what}.item "{entry.item}" is not in Items`)
	need(entry.weight == nil or (type(entry.weight) == "number" and entry.weight > 0), `{what}.weight must be a number above 0`)
	local amount = entry.amount
	local isRange = type(amount) == "table" and isNumber(amount[1], 1) and isNumber(amount[2], amount[1])
	need(isOptionalNumber(amount, 1) or isRange, `{what}.amount must be a number of 1 or more, or a range such as \{ 2, 5 }`)
end

local function checkLoot(id, settings)
	local what = `Loot.{id}`
	checkSettings(what, settings, "loot")
	need(type(settings.list) == "table" and #settings.list > 0, `{what}.list must be a list of entries`)
	for index, entry in settings.list do
		checkEntry(`{what}.list[{index}]`, entry)
	end
	need(isOptionalNumber(settings.rolls, 1), `{what}.rolls must be a number of 1 or more`)
	need(settings.once == nil or settings.once == "player" or settings.once == "all", `{what}.once must be "player" or "all"`)
	need(isOptionalNumber(settings.respawn, 0), `{what}.respawn must be a number of seconds`)
	need(settings.respawn == nil or settings.once, `{what}.respawn needs once: a container that opens every time has nothing to come back from. Add once = "all" (or "player"), or take respawn out`)
	if settings.key ~= nil then
		checkHeld(`{what}.key`, settings.key)
	end
	if settings.price ~= nil then
		need(type(settings.price) == "table" and isNumber(settings.price.amount, 0), `{what}.price must be \{ stat = ..., amount = ... }`)
		checkStat(`{what}.price.stat`, settings.price.stat)
	end
end

local function checkRecipe(id, recipe)
	local what = `Recipes.{id}`
	checkSettings(what, recipe, "recipe")
	need(type(recipe.inputs) == "table" and next(recipe.inputs), `{what}.inputs must name at least one item`)
	for input, amount in recipe.inputs do
		checkHeld(`{what}.inputs`, input)
		need(isNumber(amount, 1), `{what}.inputs.{input} must be a number of 1 or more`)
	end
	need(Config.Items[recipe.gives], `{what}.gives "{recipe.gives}" is not in Items`)
	need(isOptionalNumber(recipe.amount, 1), `{what}.amount must be a number of 1 or more`)
	need(isOptionalNumber(recipe.time, 0), `{what}.time must be a number of seconds`)
	need(recipe.station == nil or type(recipe.station) == "boolean", `{what}.station must be true or left out`)
end

local function checkHotbar(hotbar)
	checkSettings("Hotbar", hotbar, "hotbar")
	local slots = hotbar.slots
	need(isNumber(slots, 1) and slots <= MOST_SLOTS and slots % 1 == 0, `Hotbar.slots must be a whole number from 1 to {MOST_SLOTS} (the number keys)`)
	need(type(hotbar.emptySlots) == "boolean", "Hotbar.emptySlots must be true (every slot is drawn) or false (a slot appears only when an item takes it)")
	if hotbar.bagKey ~= nil then
		checkKey("Hotbar.bagKey", hotbar.bagKey)
	end
end

local function checkSections()
	for name in Config do
		need(table.find(SETTINGS.Config, name), `"{name}" is not a setting of the kit`)
	end
	for _, name in { "Items", "Start", "Nodes", "Loot", "Recipes" } do
		need(type(Config[name]) == "table", `{name} must be a table (\{} for none)`)
	end
	local limit = Config.Limit
	if limit ~= nil then
		local one = type(limit) == "table" and (limit.slots == nil) ~= (limit.weight == nil)
		need(one and isNumber(limit.slots or limit.weight, 1), `Limit must be \{ slots = n } or \{ weight = n }, and may add plus = "<stat>"`)
		if limit.plus ~= nil then
			checkStat("Limit.plus", limit.plus)
		end
	end
	local death = Config.Death
	if death ~= nil then
		local how = type(death) == "table" and (if death.drop ~= nil then death.drop else death.lose)
		local isOne = how ~= nil and (death.drop == nil) ~= (death.lose == nil)
		need(isOne, "Death must be { drop = ... } or { lose = ... }, not both")
		local isShare = type(how) == "number" and how > 0 and how <= 1
		need(how == "all" or isShare or type(how) == "table", `Death: drop or lose is "all", a share from 0 to 1, or a list of item ids`)
		for _, id in if type(how) == "table" then how else {} do
			checkHeld("Death", id)
		end
	end
	need(isOptionalNumber(Config.DropSeconds, 0), `DropSeconds must be a number of seconds`)
	if Config.DropKey ~= nil then
		checkKey("DropKey", Config.DropKey)
	end
	if Config.SellStat ~= nil then
		checkStat("SellStat", Config.SellStat)
	end
	if Config.Hotbar ~= nil then
		checkHotbar(Config.Hotbar)
	end
end

function Check.config()
	checkSections()
	for id, item in Config.Items do
		checkItem(id, item)
	end
	for id, amount in Config.Start do
		checkHeld("Start", id)
		need(isNumber(amount, 1), `Start.{id} must be a number of 1 or more`)
	end
	for id, kind in Config.Nodes do
		checkNode(id, kind)
	end
	for id, settings in Config.Loot do
		checkLoot(id, settings)
	end
	for id, recipe in Config.Recipes do
		checkRecipe(id, recipe)
	end
	return stats
end

return Check
