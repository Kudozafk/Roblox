local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Config = require(script.Parent.Config)
local BagPanel = require(script.Parent.BagPanel)
local Look = require(script.Parent.Look)
local Picture = require(script.Parent.Picture)

local SLOT_KEYS = { "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine" }
local SLOT_PX = 60
local SLOT_PX_TOUCH = 52
local GAP = 6
local RISE = 12
local USE_SIZE = UDim2.fromOffset(110, 40)
local CORNER_TEXT = UDim2.fromOffset(30, 14)
local ITEM_PREFIX = "Item_"
local INVENTORY_PREFIX = "Inventory"

local Hotbar = {}
local player = Players.LocalPlayer
local events = ReplicatedStorage:WaitForChild("GameEvents")
local settings = Config.Hotbar
local look, screen, bar, bagButton, useButton, panel
local order = {}
local heldBefore = nil
local dirty = true

local function heldTool()
	local character = player.Character
	return character and character:FindFirstChildOfClass("Tool")
end

local function present()
	local tools = {}
	local backpack = player:FindFirstChildOfClass("Backpack")
	for _, child in if backpack then backpack:GetChildren() else {} do
		if child:IsA("Tool") then
			table.insert(tools, child)
		end
	end
	local held = heldTool()
	if held then
		table.insert(tools, held)
	end
	return tools
end

local function reorder()
	local now = present()
	local kept = {}
	for _, tool in order do
		if table.find(now, tool) then
			table.insert(kept, tool)
		end
	end
	for _, tool in now do
		if not table.find(kept, tool) then
			table.insert(kept, tool)
		end
	end
	order = kept
end

local function toggle(tool, wasHeld)
	events:WaitForChild("ItemsHold"):FireServer(tool, wasHeld ~= tool)
end

local function markDirty()
	dirty = true
end

local function slotSize()
	return if UserInputService.TouchEnabled then SLOT_PX_TOUCH else SLOT_PX
end

local function drawSlot(index, tool, size)
	local slot = Look.card(look, "TextButton", { Name = tool.Name, Text = "", AutoButtonColor = false, LayoutOrder = index, Size = UDim2.fromOffset(size, size) }, bar)
	local id = tool:GetAttribute("Item")
	local count = id and player:GetAttribute(ITEM_PREFIX .. id)
	Picture.draw(look, slot, tool.Name, id, tool)
	Look.text(look, { Name = "Key", Text = tostring(index), TextSize = 12, TextColor3 = look.muted, Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(4, 3) }, slot)
	if count and count > 1 then
		Look.text(look, { Name = "Count", Text = "x" .. count, TextSize = 12, Size = CORNER_TEXT, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4, 1, -3), TextXAlignment = Enum.TextXAlignment.Right }, slot)
	end
	Look.setHeld(look, slot, tool == heldTool())
	slot.Activated:Connect(function()
		toggle(tool, heldTool())
	end)
end

local function fitUse()
	local tool = heldTool()
	local id = tool and tool:GetAttribute("Item")
	local use = (id and Config.Items[id] and Config.Items[id].use) or nil
	useButton.Visible = use ~= nil
	useButton.Text = if use and use.drink then "Drink" else "Eat"
	useButton:SetAttribute("Item", id)
end

local function bagText()
	local used = player:GetAttribute("InventoryUsed") or 0
	local max = player:GetAttribute("InventoryMax")
	return if max then `{used}/{max}` else tostring(used)
end

local function shownSlots()
	local names = {}
	for index = 1, math.min(#order, settings.slots) do
		names[index] = order[index].Name
	end
	return table.concat(names, ",")
end

local function publish()
	local held = heldTool()
	local slots = shownSlots()
	screen:SetAttribute("Slots", slots)
	screen:SetAttribute("Held", if held then held.Name else "")
	screen:SetAttribute("BagOpen", panel.isOpen())
	if workspace:GetAttribute("ItemsPlaytest") ~= nil then
		events:WaitForChild("ItemsShown"):FireServer(slots, panel.isOpen())
	end
end

local function redraw()
	reorder()
	for _, child in bar:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local size = slotSize()
	local drawn = if settings.emptySlots then settings.slots else math.min(#order, settings.slots)
	for index = 1, drawn do
		if order[index] then
			drawSlot(index, order[index], size)
		else
			Look.card(look, "Frame", { Name = "Empty" .. index, LayoutOrder = index, Size = UDim2.fromOffset(size, size) }, bar)
		end
	end
	local width = drawn * size + math.max(drawn - 1, 0) * GAP
	bar.Size = UDim2.fromOffset(width, size)
	bagButton.Size = UDim2.fromOffset(size, size)
	bagButton.Position = UDim2.new(0.5, -(width / 2 + GAP), 1, -RISE)
	bagButton.Count.Text = bagText()
	useButton.Position = UDim2.new(0.5, 0, 1, -(RISE + size + GAP))
	fitUse()
	if panel.isOpen() then
		panel.refresh()
	end
	publish()
end

local function pick(id)
	local item = Config.Items[id]
	if item.tool then
		for _, tool in order do
			if tool:GetAttribute("Item") == id then
				toggle(tool, heldTool())
				return
			end
		end
	elseif item.use then
		events:WaitForChild("ItemsUse"):FireServer(id)
	end
end

local function drawBag()
	bagButton = Look.card(look, "TextButton", { Name = "Bag", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 1) }, screen)
	local handle = Look.new("Frame", { Name = "Handle", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.1), Size = UDim2.fromScale(0.3, 0.24) }, bagButton)
	Look.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, handle)
	Look.new("UIStroke", { Color = look.text, Thickness = 2 }, handle)
	local body = Look.new("Frame", { Name = "Body", BorderSizePixel = 0, BackgroundColor3 = look.accent, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.24), Size = UDim2.fromScale(0.6, 0.46) }, bagButton)
	Look.new("UICorner", { CornerRadius = UDim.new(0.2, 0) }, body)
	local flap = Look.new("Frame", { Name = "Flap", BorderSizePixel = 0, BackgroundColor3 = look.text, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.24), Size = UDim2.fromScale(0.6, 0.16) }, bagButton)
	Look.new("UICorner", { CornerRadius = UDim.new(0.4, 0) }, flap)
	Look.text(look, { Name = "Count", TextSize = 12, Size = UDim2.fromScale(1, 0.24), Position = UDim2.fromScale(0, 0.74) }, bagButton)
	bagButton.Activated:Connect(function()
		panel.toggle()
	end)
end

local function drawUse()
	useButton = Look.card(look, "TextButton", { Name = "Use", TextColor3 = look.text, TextSize = 18, Visible = false, Size = USE_SIZE, AnchorPoint = Vector2.new(0.5, 1) }, screen)
	useButton.Activated:Connect(function()
		events:WaitForChild("ItemsUse"):FireServer(useButton:GetAttribute("Item"))
	end)
end

local function onKey(input, processed)
	if processed or input.UserInputType ~= Enum.UserInputType.Keyboard then
		return
	end
	local index = table.find(SLOT_KEYS, input.KeyCode.Name)
	if index and index <= settings.slots and order[index] then
		toggle(order[index], heldBefore)
	elseif settings.bagKey and input.KeyCode == Enum.KeyCode[settings.bagKey] then
		panel.toggle()
	end
end

local function hook(container)
	container.ChildAdded:Connect(markDirty)
	container.ChildRemoved:Connect(markDirty)
end

local function onCharacter(character)
	hook(character)
	hook(player:WaitForChild("Backpack"))
	markDirty()
end

local function watch()
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		onCharacter(player.Character)
	end
	player.AttributeChanged:Connect(function(name)
		if string.sub(name, 1, #ITEM_PREFIX) == ITEM_PREFIX or string.sub(name, 1, #INVENTORY_PREFIX) == INVENTORY_PREFIX then
			markDirty()
		end
	end)
	workspace:GetAttributeChangedSignal("ItemsPlaytest"):Connect(markDirty)
	UserInputService.InputBegan:Connect(onKey)
	RunService.Heartbeat:Connect(function()
		if dirty then
			dirty = false
			redraw()
		end
		heldBefore = heldTool()
	end)
end

function Hotbar.start()
	if not settings then
		return
	end
	look = Look.read()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	screen = Look.new("ScreenGui", { Name = "ItemsHotbar", ResetOnSpawn = false, DisplayOrder = 5 }, nil)
	bar = Look.new("Frame", { Name = "Bar", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -RISE) }, screen)
	Look.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder }, bar)
	drawBag()
	drawUse()
	panel = BagPanel.new(look, screen, pick, markDirty)
	watch()
	screen.Parent = player:WaitForChild("PlayerGui")
end

return Hotbar
