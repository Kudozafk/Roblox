local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Kits.Items.Config)
local Bag = require(script.Parent.Bag)
local Pickups = require(script.Parent.Pickups)
local Shared = require(script.Parent.Shared)
local Use = require(script.Parent.Use)

local TICK = 0.1
local LAY_OUT = 7
local WAYS = 8
local FLOOR_REACH = 12
local CHEST = Vector3.new(0, 1, 0)
local SHOWN_WAIT = 3
local HURT = 10
local MARK = "ItemsPlaytestMark"
local EXAMPLE = 'Potion = { stack = 5, tool = true, template = "Potion", use = { heal = 30, drink = true } }'

local Playtest = {}
local started = false
local seen = { slots = "", bagOpen = false }
local usedId = nil

local function setStage(stage)
	workspace:SetAttribute("ItemsPlaytestStage", stage)
end

local function setProblem(problem)
	workspace:SetAttribute("ItemsPlaytestProblem", problem or "")
end

local function await(find)
	while true do
		local found, problem = find()
		if found then
			setProblem(nil)
			return found
		end
		setProblem(problem)
		task.wait(TICK)
	end
end

local function playerParts()
	local player = Players:GetPlayers()[1]
	if not player then
		return nil
	end
	local humanoid, root = Shared.bodyOf(player)
	if humanoid and root and player:GetAttribute("InventoryUsed") ~= nil then
		return { player = player, humanoid = humanoid, root = root }
	end
	return nil
end

local function setupProblem(id)
	local item = type(id) == "string" and Config.Items[id]
	if not item then
		return `ItemsPlaytest is "{tostring(id)}", which is not an id in Config.Items: set it to an item the player holds and eats or drinks, like {EXAMPLE}`
	end
	if not item.tool or not item.use then
		return `Items.{id} needs tool = true and use = \{ ... \} for this playtest (it is held from its hotbar slot, then eaten or drunk): add them, or send the id of an item like {EXAMPLE}`
	end
	if item.take == "prompt" then
		return `Items.{id} has take = "prompt" and this playtest walks into the item: send it with an item taken by touch (take left out)`
	end
	if not Config.Hotbar then
		return 'Config.Hotbar is nil, so the kit draws no hotbar and no backpack button: set Hotbar = { slots = 5, emptySlots = true, bagKey = "Backquote" }'
	end
	return nil
end

local function seeing()
	local skip = { Shared.folder }
	for _, player in Players:GetPlayers() do
		table.insert(skip, player.Character)
	end
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	ray.FilterDescendantsInstances = skip
	ray.RespectCanCollide = true
	return ray
end

local function laySpot(root)
	local ray = seeing()
	local ahead = (root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
	for way = 0, WAYS - 1 do
		local reach = CFrame.Angles(0, way * 2 * math.pi / WAYS, 0):VectorToWorldSpace(ahead) * LAY_OUT
		local floor = workspace:Raycast(root.Position + reach + Vector3.new(0, FLOOR_REACH / 2, 0), Vector3.new(0, -FLOOR_REACH, 0), ray)
		if floor and math.abs(floor.Position.Y - (root.Position.Y - 3)) < 2 and not workspace:Raycast(root.Position + CHEST, reach, ray) then
			return floor.Position
		end
	end
	return nil
end

local function mark(position)
	local part = Instance.new("Part")
	part.Name = MARK
	part.Anchored = true
	part.Size = Vector3.one
	part.Transparency = 1
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Position = position
	part.Parent = workspace
end

local function inSlot(id)
	return table.find(string.split(seen.slots, ","), id) ~= nil
end

local function holding(who, id)
	local tool = who.player.Character and who.player.Character:FindFirstChildOfClass("Tool")
	return tool ~= nil and tool:GetAttribute("Item") == id
end

local function pickUp(who, id)
	local before = Bag.count(who.player, id)
	await(function()
		if Bag.count(who.player, id) > before then
			return true
		end
		return nil, if Bag.room(who.player, id) == 0 then `the player has no room for {id} (Limit, or its stack is full): raise the limit or the stack` else nil
	end)
	who.humanoid:UnequipTools()
	local since = os.clock()
	await(function()
		if inSlot(id) and not holding(who, id) then
			return true
		end
		return nil, if os.clock() - since > SHOWN_WAIT then `the player holds {id}, but the kit's hotbar (PlayerGui.ItemsHotbar) does not show it in a slot: a script hid or removed the hotbar, or its client script stopped (read the output)` else nil
	end)
end

local function play(id)
	setStage("start")
	local problem = setupProblem(id)
	if problem then
		setProblem(problem)
		return
	end
	local who = await(playerParts)
	local spot = await(function()
		return laySpot(who.root), `no clear floor {LAY_OUT} studs from the player to lay the item on: stand the spawn on open floor`
	end)
	local pickup = Pickups.lay(id, if Config.Items[id].stack == 1 then 1 else 2, spot, nil, nil)
	mark(spot)
	await(function()
		return Pickups.ready(pickup)
	end)
	setStage("ready")
	pickUp(who, id)
	setStage("picked")
	await(function()
		return holding(who, id)
	end)
	who.humanoid.Health = math.max(who.humanoid.Health - HURT, 1)
	setStage("held")
	await(function()
		return usedId == id
	end)
	setStage("used")
	await(function()
		return seen.bagOpen
	end)
	setStage("bag")
end

function Playtest.shown(player, slots, bagOpen)
	if player == Players:GetPlayers()[1] and type(slots) == "string" and type(bagOpen) == "boolean" then
		seen = { slots = slots, bagOpen = bagOpen }
	end
end

local function begin()
	local id = workspace:GetAttribute("ItemsPlaytest")
	if started or id == nil then
		return
	end
	started = true
	Use.Used:Connect(function(_, itemId)
		usedId = itemId
	end)
	task.spawn(play, id)
end

function Playtest.start()
	if not game:GetService("RunService"):IsStudio() then
		return
	end
	workspace:GetAttributeChangedSignal("ItemsPlaytest"):Connect(begin)
	begin()
end

return Playtest
