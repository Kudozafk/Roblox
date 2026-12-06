local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Kits.Items.Config)
local Bag = require(script.Parent.Bag)
local Pickups = require(script.Parent.Pickups)
local Shared = require(script.Parent.Shared)

local DROP_AHEAD = 4

local Use = {}
local used = Instance.new("BindableEvent")
Use.Used = used.Event

local boosted = setmetatable({}, { __mode = "k" })
local runs = setmetatable({}, { __mode = "k" })

local function addTo(humanoid, name, amount, starts)
	local values = boosted[humanoid]
	local value = values[name] or { base = humanoid[name], added = 0, count = 0 }
	value.added += amount
	value.count += if starts then 1 else -1
	values[name] = if value.count > 0 then value else nil
	humanoid[name] = if value.count > 0 then value.base + value.added else value.base
end

function Use.hold(humanoid, held, starts)
	boosted[humanoid] = boosted[humanoid] or {}
	for name, amount in held do
		addTo(humanoid, name, if starts then amount else -amount, starts)
	end
end

local function boost(humanoid, id, effect)
	boosted[humanoid] = boosted[humanoid] or {}
	runs[humanoid] = runs[humanoid] or {}
	local running = runs[humanoid][id] ~= nil
	local run = (runs[humanoid][id] or 0) + 1
	runs[humanoid][id] = run
	if not running then
		for name, amount in effect.boost do
			addTo(humanoid, name, amount, true)
		end
	end
	task.delay(effect.time, function()
		if runs[humanoid][id] ~= run then
			return
		end
		runs[humanoid][id] = nil
		for name, amount in effect.boost do
			addTo(humanoid, name, -amount, false)
		end
	end)
end

local function apply(player, humanoid, id, effect)
	if effect.heal then
		humanoid.Health = math.min(humanoid.Health + effect.heal, humanoid.MaxHealth)
	end
	if effect.boost then
		boost(humanoid, id, effect)
	end
	if effect.stat then
		Shared.pay(player, effect.stat, effect.amount, nil)
	end
end

local function deny(player, id, reason)
	Shared.Events.ItemsDenied:FireClient(player, id, reason, nil)
end

local function known(player, id)
	if type(id) == "string" and Config.Items[id] then
		return true
	end
	deny(player, id, "unknown")
	return false
end

function Use.use(player, id)
	local humanoid = Shared.bodyOf(player)
	if not known(player, id) or not humanoid then
		return
	end
	local effect = Config.Items[id].use
	if not effect then
		deny(player, id, "unusable")
		return
	end
	if not Bag.take(player, id, 1) then
		deny(player, id, "none")
		return
	end
	apply(player, humanoid, id, effect)
	Shared.Events.ItemsUsed:FireAllClients(player, id, effect.time)
	used:Fire(player, id)
end

function Use.drop(player, id, amount)
	local _, root = Shared.bodyOf(player)
	if not known(player, id) or not root then
		return
	end
	local wanted = if amount == nil then 1 else amount
	if type(wanted) ~= "number" or wanted < 1 or wanted % 1 ~= 0 then
		deny(player, id, "amount")
		return
	end
	local dropped = math.min(wanted, Bag.count(player, id))
	if dropped == 0 or not Bag.take(player, id, dropped) then
		deny(player, id, "none")
		return
	end
	Pickups.lay(id, dropped, root.Position + root.CFrame.LookVector * DROP_AHEAD, nil, nil)
end

return Use
