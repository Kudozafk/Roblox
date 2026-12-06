local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Kits.Items.Config)
local Bag = require(script.Parent.Bag)
local Shared = require(script.Parent.Shared)

local DEFAULT_VERB = "Gather"
local DEFAULT_SWING = 0.5
local TOOL_REACH = 7
local AT_HAND = 2
local TOLERANCE = 0.15

local Nodes = {}
local nodes = {}
local nextSwingAt = setmetatable({}, { __mode = "k" })

local function piecer(node)
	local parts = Shared.partsOf(node)
	local main = if node:IsA("Model") then node.PrimaryPart else nil
	table.sort(parts, function(a, b)
		if a == main or b == main then
			return b == main
		end
		return a.Name < b.Name
	end)
	local hiders = {}
	for index, part in parts do
		hiders[index] = Shared.hider(part)
	end
	return function(share)
		local hidden = math.floor(share * #hiders + 1e-6)
		for index, hide in hiders do
			hide(index <= hidden)
		end
	end
end

local function showDamage(record)
	if record.setBroken then
		record.setBroken(1 - record.node:GetAttribute("Left") / record.kind.hits)
	end
end

local function setEmpty(record, empty)
	record.node:SetAttribute("Empty", empty)
	if record.prompt then
		record.prompt.Enabled = not empty
	end
	if record.setHidden then
		record.setHidden(empty)
	end
end

local function refill(record)
	if not record.node.Parent then
		return
	end
	record.node:SetAttribute("Left", record.kind.hits)
	setEmpty(record, false)
	showDamage(record)
end

local function hit(player, record, strength)
	local node, kind = record.node, record.kind
	local left = node:GetAttribute("Left")
	if left <= 0 or not Shared.bodyOf(player) then
		return
	end
	if not Shared.mayUse(player, node) then
		return
	end
	local perHit = kind.amount or 1
	local hits = math.min(strength, left)
	if kind.gives then
		hits = math.ceil(Bag.give(player, kind.gives, hits * perHit, "node", node) / perHit)
	end
	if hits == 0 then
		return
	end
	if kind.pays then
		Shared.pay(player, kind.pays.stat, kind.pays.amount * hits, node)
	end
	left -= hits
	node:SetAttribute("Left", left)
	showDamage(record)
	Shared.Events.ItemsNodeHit:FireAllClients(player, node, record.kindId, left)
	if left > 0 then
		return
	end
	setEmpty(record, true)
	Shared.Events.ItemsNodeEmptied:FireAllClients(player, node, record.kindId)
	local respawn = node:GetAttribute("Respawn") or kind.respawn
	if respawn then
		task.delay(respawn, refill, record)
	end
end

local function adopt(node)
	local kindId = Shared.attributeOf(node, "Node", "Kind", "string")
	local kind = Config.Nodes[kindId]
	if not kind then
		error(`Items: {node:GetFullName()} has Kind "{kindId}", which is not in Config.Nodes`, 0)
	end
	local record = { node = node, kindId = kindId, kind = kind, prompt = nil, setHidden = nil, setBroken = nil }
	record.cframe, record.size = Shared.boundsOf(node)
	if kind.hide then
		record.setHidden = Shared.hider(node)
	end
	if kind.pieces then
		record.setBroken = piecer(node)
	end
	if kind.hold then
		record.prompt = Shared.addPrompt(node, kind.verb or DEFAULT_VERB, kindId, function(player)
			hit(player, record, 1)
		end)
		record.prompt.HoldDuration = kind.hold
		record.prompt.PromptButtonHoldBegan:Connect(function(player)
			Shared.Events.ItemsGathering:FireAllClients(player, node, true)
		end)
		record.prompt.PromptButtonHoldEnded:Connect(function(player)
			Shared.Events.ItemsGathering:FireAllClients(player, node, false)
		end)
	end
	nodes[node] = record
	node:SetAttribute("Left", kind.hits)
	node:SetAttribute("Empty", false)
end

local function nearestPoint(record, position)
	local half = record.size / 2
	local inBox = record.cframe:PointToObjectSpace(position)
	return record.cframe:PointToWorldSpace(Vector3.new(math.clamp(inBox.X, -half.X, half.X), math.clamp(inBox.Y, -half.Y, half.Y), math.clamp(inBox.Z, -half.Z, half.Z)))
end

local function inArc(from, direction, point, arc)
	local toward = (point - from) * Vector3.new(1, 0, 1)
	if toward.Magnitude <= AT_HAND then
		return true
	end
	return math.deg(math.acos(math.clamp(toward.Unit:Dot(direction), -1, 1))) <= arc / 2
end

local function nodeFor(name, position, reach, direction, arc)
	local best, bestDistance = nil, reach
	for _, record in nodes do
		local strength = record.kind.tools and record.kind.tools[name]
		if strength and record.node:GetAttribute("Left") > 0 then
			local nearest = nearestPoint(record, position)
			local distance = (nearest - position).Magnitude
			if distance <= bestDistance and (not direction or inArc(position, direction, nearest, arc)) then
				best, bestDistance = record, distance
			end
		end
	end
	return best
end

function Nodes.worksWith(id)
	for _, kind in Config.Nodes do
		if kind.tools and kind.tools[id] then
			return true
		end
	end
	return false
end

function Nodes.swing(player, id)
	local _, root = Shared.bodyOf(player)
	local now = os.clock()
	if not root or now < (nextSwingAt[player] or 0) - TOLERANCE then
		return
	end
	nextSwingAt[player] = now + (Config.Items[id].swing or DEFAULT_SWING)
	Shared.Events.ItemsSwung:FireAllClients(player, id)
	local record = nodeFor(id, root.Position, TOOL_REACH)
	if record then
		hit(player, record, record.kind.tools[id])
	end
end

local function meleeSwing(weapons, player, kind, direction)
	local _, root = Shared.bodyOf(player)
	local weapon = weapons[kind]
	local record = root and nodeFor(kind, root.Position, weapon.reach, direction, weapon.arc)
	if record then
		hit(player, record, record.kind.tools[kind])
	end
end

function Nodes.start()
	Shared.watch("Node", adopt)
	local melee, meleeConfig = Shared.kit("Melee")
	if melee then
		melee.Swung:Connect(function(player, kind, direction)
			meleeSwing(meleeConfig.Weapons, player, kind, direction)
		end)
	end
	CollectionService:GetInstanceRemovedSignal("Node"):Connect(function(node)
		nodes[node] = nil
	end)
end

return Nodes
