local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Kits.Items.Config)
local Nodes = require(script.Parent.Nodes)
local Shared = require(script.Parent.Shared)
local Use = require(script.Parent.Use)

local Hands = {}
local wired = setmetatable({}, { __mode = "k" })

local function wire(player, tool)
	if not tool:IsA("Tool") or wired[tool] then
		return
	end
	wired[tool] = true
	local id = tool:GetAttribute("Item")
	if id ~= nil and not Config.Items[id] then
		error(`Items: {tool:GetFullName()} has Item "{id}", which is not in Config.Items`, 0)
	end
	if id ~= nil and Config.Items[id].use then
		tool.Activated:Connect(function()
			Use.use(player, id)
		end)
	elseif id ~= nil and Nodes.worksWith(id) then
		tool.Activated:Connect(function()
			Nodes.swing(player, id)
		end)
	end
end

local function holding(character, child, starts)
	local id = child:IsA("Tool") and child:GetAttribute("Item")
	local held = id and Config.Items[id] and Config.Items[id].held
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if held and humanoid then
		Use.hold(humanoid, held, starts)
	end
end

local function onCharacter(player, character)
	character.ChildAdded:Connect(function(child)
		wire(player, child)
		holding(character, child, true)
	end)
	character.ChildRemoved:Connect(function(child)
		holding(character, child, false)
	end)
	for _, child in character:GetChildren() do
		wire(player, child)
		holding(character, child, true)
	end
end

local function addPlayer(player)
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	if player.Character then
		onCharacter(player, player.Character)
	end
end

function Hands.hold(player, tool, held)
	local humanoid = Shared.bodyOf(player)
	local isTool = typeof(tool) == "Instance" and tool:IsA("Tool")
	if not humanoid or not isTool or type(held) ~= "boolean" then
		return
	end
	local inHand = tool.Parent == player.Character
	if held and tool.Parent == player:FindFirstChildOfClass("Backpack") then
		humanoid:EquipTool(tool)
	elseif not held and inHand then
		humanoid:UnequipTools()
	end
end

function Hands.start()
	Players.PlayerAdded:Connect(addPlayer)
	for _, player in Players:GetPlayers() do
		addPlayer(player)
	end
end

return Hands
