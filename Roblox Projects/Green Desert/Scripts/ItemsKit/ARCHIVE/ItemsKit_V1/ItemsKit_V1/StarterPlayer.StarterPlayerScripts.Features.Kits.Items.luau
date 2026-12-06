if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Kits.Items.Config)
local Hotbar = require(ReplicatedStorage.Shared.Kits.Items.Hotbar)
local Pose = require(ReplicatedStorage.Shared.Kits.Items.Pose)
local events = ReplicatedStorage:WaitForChild("GameEvents")
local player = Players.LocalPlayer

local DEFAULT_SWING = 0.5

local itemOfKey = {}
local wired = setmetatable({}, { __mode = "k" })
local nextSwingAt = 0

local function swing(id)
	local now = os.clock()
	if now < nextSwingAt or not player.Character then
		return
	end
	nextSwingAt = now + (Config.Items[id].swing or DEFAULT_SWING)
	Pose.chop(player.Character, id)
end

local function wire(tool)
	local id = tool:IsA("Tool") and tool:GetAttribute("Item")
	if not id or not Pose.swings(id) or wired[tool] then
		return
	end
	wired[tool] = true
	tool.Activated:Connect(function()
		swing(id)
	end)
end

local function onCharacter(character)
	character.ChildAdded:Connect(wire)
	for _, child in character:GetChildren() do
		wire(child)
	end
end

local function dropHeld()
	local tool = player.Character and player.Character:FindFirstChildOfClass("Tool")
	local id = tool and tool:GetAttribute("Item")
	if id then
		events:WaitForChild("ItemsDrop"):FireServer(id, 1)
	end
end

local function watchLoot(container)
	local settings = Config.Loot[container:GetAttribute("Table")]
	if not settings or settings.once ~= "player" then
		return
	end
	local attribute = "Opened_" .. container.Name
	local function update()
		local prompt = container:FindFirstChildWhichIsA("ProximityPrompt", true)
		if prompt then
			prompt.Enabled = not player:GetAttribute(attribute)
		end
	end
	player:GetAttributeChangedSignal(attribute):Connect(update)
	update()
end

for id, item in Config.Items do
	if item.key then
		itemOfKey[Enum.KeyCode[item.key]] = id
	end
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or input.UserInputType ~= Enum.UserInputType.Keyboard then
		return
	end
	local id = itemOfKey[input.KeyCode]
	if id then
		events:WaitForChild("ItemsUse"):FireServer(id)
	elseif Config.DropKey and input.KeyCode == Enum.KeyCode[Config.DropKey] then
		dropHeld()
	end
end)

player.CharacterAdded:Connect(onCharacter)
if player.Character then
	onCharacter(player.Character)
end
CollectionService:GetInstanceAddedSignal("Loot"):Connect(watchLoot)
for _, container in CollectionService:GetTagged("Loot") do
	watchLoot(container)
end
Pose.start()
Hotbar.start()

local function nodeOf(prompt)
	local thing = prompt.Parent and prompt.Parent.Name == "ItemsPrompt" and prompt.HoldDuration > 0 and prompt.Parent.Parent
	while thing and thing ~= workspace do
		if CollectionService:HasTag(thing, "Node") then
			return thing
		end
		thing = thing.Parent
	end
	return nil
end

local function gatherClip(character, node)
	local kind = Config.Nodes[node:GetAttribute("Kind")]
	local tool = character:FindFirstChildOfClass("Tool")
	local id = tool and tool:GetAttribute("Item")
	return if kind and kind.tools and id and kind.tools[id] and Pose.swings(id) then "Chop" else "Gather"
end

local function gathering(character, node, on)
	if on then
		Pose.loop(character, gatherClip(character, node), nil)
	else
		Pose.stop(character, "Gather")
		Pose.stop(character, "Chop")
	end
end

local function useClip(character, id)
	local item = Config.Items[id]
	local tool = character:FindFirstChildOfClass("Tool")
	local inHand = if tool and tool:GetAttribute("Item") == id then tool else nil
	Pose.play(character, if item and item.use and item.use.drink then "Drink" else "Eat", 1, inHand)
end

local function others(handler)
	return function(who, ...)
		if who ~= player and typeof(who) == "Instance" and who.Character then
			handler(who.Character, ...)
		end
	end
end

local function everyone(handler)
	return function(who, ...)
		if typeof(who) == "Instance" and who.Character then
			handler(who.Character, ...)
		end
	end
end

for _, signal in { ProximityPromptService.PromptButtonHoldBegan, ProximityPromptService.PromptButtonHoldEnded } do
	local on = signal == ProximityPromptService.PromptButtonHoldBegan
	signal:Connect(function(prompt)
		local node = nodeOf(prompt)
		if node and player.Character then
			gathering(player.Character, node, on)
		end
	end)
end
events:WaitForChild("ItemsSwung").OnClientEvent:Connect(others(Pose.chop))
events:WaitForChild("ItemsGathering").OnClientEvent:Connect(others(gathering))
events:WaitForChild("ItemsOpened").OnClientEvent:Connect(everyone(function(character)
	Pose.play(character, "Open", 1, nil)
end))
events:WaitForChild("ItemsCraftStarted").OnClientEvent:Connect(everyone(function(character, _, seconds)
	Pose.loop(character, "Craft", seconds)
end))
events:WaitForChild("ItemsCrafted").OnClientEvent:Connect(everyone(function(character, recipeId)
	local recipe = Config.Recipes[recipeId]
	if recipe and (recipe.time or 0) == 0 then
		Pose.play(character, "Craft", 1, nil)
	end
end))
events:WaitForChild("ItemsUsed").OnClientEvent:Connect(everyone(useClip))
