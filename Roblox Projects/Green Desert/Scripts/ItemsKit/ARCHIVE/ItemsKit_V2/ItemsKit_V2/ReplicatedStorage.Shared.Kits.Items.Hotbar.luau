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
-- (2026-12-06, owner: "fix the backpack so it can be accessed and players can move things in and out") every tool
-- is in the hotbar or in the bag. The bag panel lists them all: tap one in the bag to move it into the hotbar (the
-- first free slot, else the last slot, whose tool goes to the bag); tap one in the hotbar to put it in the bag.
-- Tools that do not fit in the hotbar wait in the bag. B or ` (or the bag button) opens it.
local bagged = setmetatable({}, { __mode = "k" })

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

-- (2026-12-06, owner: "fix the hotbar when the item is not selected it still stays the same size") the slot in hand
-- is HELD_GROW times bigger and pops up to it; the others stay at the normal size
local HELD_GROW = 1.2
local TweenService = game:GetService("TweenService")
local function drawSlot(index, tool, size)
	local held = tool == heldTool()
	local px = if held then math.floor(size * HELD_GROW + 0.5) else size
	local slot = Look.card(look, "TextButton", { Name = tool.Name, Text = "", AutoButtonColor = false, LayoutOrder = index, Size = UDim2.fromOffset(px, px) }, bar)
	if held then
		local pop = Look.new("UIScale", { Scale = 1 / HELD_GROW }, slot)
		TweenService:Create(pop, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	local id = tool:GetAttribute("Item")
	local count = id and player:GetAttribute(ITEM_PREFIX .. id)
	Picture.draw(look, slot, tool.Name, id, tool)
	Look.text(look, { Name = "Key", Text = tostring(index), TextSize = 12, TextColor3 = look.muted, Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(4, 3) }, slot)
	if count and count > 1 then
		Look.text(look, { Name = "Count", Text = "x" .. count, TextSize = 12, Size = CORNER_TEXT, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4, 1, -3), TextXAlignment = Enum.TextXAlignment.Right }, slot)
	end
	Look.setHeld(look, slot, held)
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

-- the tools in the hotbar, in slot order
local function barTools()
	local list = {}
	for _, tool in order do
		if not bagged[tool] and #list < settings.slots then
			table.insert(list, tool)
		end
	end
	return list
end

local function shownSlots()
	local names = {}
	for index, tool in barTools() do
		names[index] = tool.Name
	end
	return table.concat(names, ",")
end

-- every tool, and whether it is in the hotbar (for the bag panel)
local function allTools()
	local bar = barTools()
	local list = {}
	for _, tool in order do
		table.insert(list, { tool = tool, inBar = table.find(bar, tool) ~= nil, held = tool == heldTool() })
	end
	return list
end

local function moveTool(tool)
	local bar = barTools()
	if table.find(bar, tool) then
		bagged[tool] = true -- out to the bag
	else
		bagged[tool] = nil
		if #bar >= settings.slots then
			bagged[bar[#bar]] = true -- the last slot's tool makes room
		end
		-- it takes the place right after the hotbar's last tool
		local at = table.find(order, tool)
		table.remove(order, at)
		local last = bar[math.min(#bar, settings.slots - 1)]
		local index = if last then (table.find(order, last) or 0) + 1 else 1
		table.insert(order, index, tool)
	end
	dirty = true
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
	local inBar = barTools()
	local drawn = if settings.emptySlots then settings.slots else #inBar
	for index = 1, drawn do
		if inBar[index] then
			drawSlot(index, inBar[index], size)
		else
			Look.card(look, "Frame", { Name = "Empty" .. index, LayoutOrder = index, Size = UDim2.fromOffset(size, size) }, bar)
		end
	end
	local heldNow = heldTool()
	local grow = if heldNow and table.find(inBar, heldNow) then math.floor(size * HELD_GROW + 0.5) - size else 0
	local width = drawn * size + grow + math.max(drawn - 1, 0) * GAP
	bar.Size = UDim2.fromOffset(width, size + grow)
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
	-- (2026-12-06, owner: "fix UI for phone, console, tablet") a gamepad steps through the hotbar with L1 / R1 and
	-- opens the bag with DPad down
	if not processed and input.UserInputType.Name:sub(1, 7) == "Gamepad" then
		local bar = barTools()
		if input.KeyCode == Enum.KeyCode.ButtonL1 or input.KeyCode == Enum.KeyCode.ButtonR1 then
			if #bar > 0 then
				local at = table.find(bar, heldTool()) or 0
				local step = if input.KeyCode == Enum.KeyCode.ButtonR1 then 1 else -1
				local nextIndex = (at - 1 + step) % #bar + 1
				if at == 0 then
					nextIndex = if step == 1 then 1 else #bar
				end
				toggle(bar[nextIndex], heldTool())
			end
		elseif input.KeyCode == Enum.KeyCode.DPadDown then
			panel.toggle()
		end
		return
	end
	if processed or input.UserInputType ~= Enum.UserInputType.Keyboard then
		return
	end
	local index = table.find(SLOT_KEYS, input.KeyCode.Name)
	local bar = barTools()
	if index and index <= settings.slots and bar[index] then
		toggle(bar[index], heldBefore)
	elseif (settings.bagKey and input.KeyCode == Enum.KeyCode[settings.bagKey]) or input.KeyCode == Enum.KeyCode.B then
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
	screen = Look.new("ScreenGui", { Name = "ItemsHotbar", ResetOnSpawn = false, DisplayOrder = 5, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets }, nil)
	bar = Look.new("Frame", { Name = "Bar", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -RISE) }, screen)
	Look.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Bottom }, bar)
	drawBag()
	drawUse()
	panel = BagPanel.new(look, screen, pick, markDirty, {
		list = allTools,
		move = moveTool,
		hold = function(tool)
			toggle(tool, heldTool())
		end,
	})
	watch()
	screen.Parent = player:WaitForChild("PlayerGui")
end

return Hotbar
