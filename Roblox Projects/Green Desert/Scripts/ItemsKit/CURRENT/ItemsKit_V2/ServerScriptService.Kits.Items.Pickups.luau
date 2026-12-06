local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Kits.Items.Config)
local Bag = require(script.Parent.Bag)
local Shared = require(script.Parent.Shared)

local PLAIN_SIZE = Vector3.new(1.5, 1.5, 1.5)
local PLAIN_COLOR = Color3.fromRGB(255, 200, 40)
local FLOOR_REACH = 50
local LAID_WAIT = 1
local GONE_AFTER = 1

local Pickups = {}
local readyAt = setmetatable({}, { __mode = "k" })
local scattered = setmetatable({}, { __mode = "k" })

local function itemOf(thing)
	local id = Shared.attributeOf(thing, "ItemPickup", "Item", "string")
	if not Config.Items[id] then
		error(`Items: {thing:GetFullName()} has Item "{id}", which is not in Config.Items`, 0)
	end
	return id
end

local function setTaken(record, taken)
	record.pickup:SetAttribute("Taken", taken)
	record.setHidden(taken)
	if record.prompt then
		record.prompt.Enabled = not taken
	end
end

local function comeBack(record)
	local pickup = record.pickup
	if pickup:GetAttribute("Dropped") then
		task.delay(GONE_AFTER, pickup.Destroy, pickup)
		return
	end
	local respawn = pickup:GetAttribute("Respawn")
	if not respawn then
		return
	end
	task.delay(respawn, function()
		if pickup.Parent then
			pickup:SetAttribute("Amount", record.full)
			setTaken(record, false)
		end
	end)
end

local function take(record, player)
	local pickup = record.pickup
	if pickup:GetAttribute("Taken") or os.clock() < (readyAt[pickup] or 0) or not Shared.bodyOf(player) or not Shared.mayUse(player, pickup) then
		return
	end
	local left = pickup:GetAttribute("Amount")
	local given = Bag.give(player, record.id, left, "pickup", pickup)
	if given < left then
		pickup:SetAttribute("Amount", left - given)
		return
	end
	setTaken(record, true)
	comeBack(record)
end

local function adopt(pickup)
	local id = itemOf(pickup)
	local record = { pickup = pickup, id = id, full = Shared.attributeOf(pickup, "ItemPickup", "Amount", "number"), setHidden = Shared.hider(pickup), prompt = nil }
	pickup:SetAttribute("Taken", false)
	if Config.Items[id].take == "prompt" then
		record.prompt = Shared.addPrompt(pickup, "Take", id, function(player)
			take(record, player)
		end, scattered[pickup])
		return
	end
	for _, part in Shared.partsOf(pickup) do
		part.Touched:Connect(function(hit)
			local player = Players:GetPlayerFromCharacter(hit.Parent)
			if player then
				take(record, player)
			end
		end)
	end
end

local function newBody(id)
	local item = Config.Items[id]
	local template = item.template and Shared.templateNamed(item.template)
	if not template then
		local ball = Instance.new("Part")
		ball.Shape = Enum.PartType.Ball
		ball.Size = PLAIN_SIZE
		ball.Color = Shared.paletteColor("Accent", PLAIN_COLOR)
		ball.Anchored = true
		ball.CanCollide = false
		Shared.placeholder(ball, `Items.{id}.template`, item.template)
		return ball
	end
	local body = template:Clone()
	if body:IsA("Tool") then
		local model = Instance.new("Model")
		for _, child in body:GetChildren() do
			child.Parent = model
		end
		body = model
	end
	for _, part in Shared.partsOf(body) do
		part.Anchored = true
		part.CanCollide = false
	end
	return body
end

local function floorUnder(position)
	local ignored = { Shared.folder }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignored, player.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignored
	params.RespectCanCollide = true
	local hit = workspace:Raycast(position + Vector3.new(0, 2, 0), Vector3.new(0, -FLOOR_REACH, 0), params)
	return if hit then hit.Position else position
end

function Pickups.lay(id, amount, position, parent, respawn)
	local pickup = newBody(id)
	pickup.Name = id
	pickup:SetAttribute("Item", id)
	pickup:SetAttribute("Amount", amount)
	pickup:SetAttribute("Respawn", respawn)
	pickup:SetAttribute("Dropped", parent == nil)
	Shared.standAt(pickup, CFrame.new(floorUnder(position)))
	pickup.Parent = parent or Shared.folder
	readyAt[pickup] = os.clock() + LAID_WAIT
	scattered[pickup] = not (parent and parent:IsA("BasePart"))
	CollectionService:AddTag(pickup, "ItemPickup")
	if not parent and Config.DropSeconds then
		task.delay(Config.DropSeconds, pickup.Destroy, pickup)
	end
	return pickup
end

function Pickups.ready(pickup)
	return os.clock() >= (readyAt[pickup] or 0)
end

function Pickups.giveOrLay(player, id, amount, source, from, position)
	local given = Bag.give(player, id, amount, source, from)
	if given < amount then
		Pickups.lay(id, amount - given, position, nil, nil)
	end
end

function Pickups.start()
	Shared.watch("ItemPickup", adopt)
end

return Pickups
