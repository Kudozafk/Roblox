-- Hotbar: the row of tools at the bottom of the screen, and the backpack's button.
-- (2026-12-26, owner's handoff "Restoration Hotbar") eight slots with a picture for every tool, a leafy green frame, and sizes
-- worked out for each screen (HotbarLayout), so it fits a phone, a tablet, a PC and a TV. It only shows and asks: the server
-- puts tools in the hand (GameEvents.ItemsHold), exactly as before.
--   Pictures: Shared.ItemIcons   Look: HotbarTheme   Slots: Config.Hotbar.slots   The bag: BagPanel
--   Moving tools: open the backpack and drag (ItemDrag carries, moveTool decides). A click only takes a tool in the hand.
--   A slot shows: its number (keyboard), the tool, its water, a glow while it is in the hand, and a countdown while the tool
--   cools down (a tool says so itself: attributes ReadyAt, in server time, and ReadyFor, in seconds).
local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Config = require(script.Parent.Config)
local BagPanel = require(script.Parent.BagPanel)
local HotbarLayout = require(script.Parent.HotbarLayout)
local ItemDrag = require(script.Parent.ItemDrag)
local Theme = require(script.Parent.HotbarTheme)
local Look = require(script.Parent.Look)
local Picture = require(script.Parent.Picture)
local ItemIcons = require(ReplicatedStorage.Shared:WaitForChild("ItemIcons"))
local WaterConfig = require(ReplicatedStorage.Shared:WaitForChild("Water"):WaitForChild("Config"))
local new, C = Theme.new, Theme.Colors

local SLOT_KEYS = { "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine" }
local ITEM_PREFIX = "Item_"
local INVENTORY_PREFIX = "Inventory"

local Hotbar = {}
local player = Players.LocalPlayer
local events = ReplicatedStorage:WaitForChild("GameEvents")
local settings = Config.Hotbar
local look, screen, holder, holderScale, bar, back, vines, bagButton, bagScale, bagCount, useButton, plate, panel, padHints, drag
local plan -- the sizes for this screen (HotbarLayout.fit)
local slots = {} -- the squares, made once: { button, scale, tile, picture, ... }
local order = {} -- every tool the player has, in the order they came
local heldBefore = nil
local dirty, resized = true, true
local hudSize = 1
-- What lies where. (2026-12-26, owner: "pick it up and drag it into the backpack, not click and it switches") Every tool is in
-- one of the slots or in the bag, and stays where the player put it: a slot can be empty between two others, and a tool that is
-- gone for a while (a respawn, a ride's own tool) finds its place again. Places go by the tool's name, not by the Tool itself.
-- Until the player moves something, the tools lie in shop order and what does not fit waits in the bag.
local arranged = false
local keys = setmetatable({}, { __mode = "k" }) -- tool -> its name here
local barKeys, bagKeys = {}, {} -- once arranged: slot -> name (false: empty), and the names in the bag, in order
local slotTools, bagTools = {}, {} -- what is shown now: slot -> tool, and the tools in the bag
local fromPlace, overPlace = nil, nil -- a tool is being carried: where it came from, where it would land
local watched = setmetatable({}, { __mode = "k" })

local function heldTool()
	local character = player.Character
	return character and character:FindFirstChildOfClass("Tool")
end

local function waterDef(tool)
	local id = tool:GetAttribute("WaterTool")
	return id and WaterConfig.Tools[id]
end

local function labelOf(tool)
	local def = waterDef(tool)
	return if def then def.display elseif tool.ToolTip ~= "" then tool.ToolTip else tool.Name
end

-- (2026-12-27, owner: "remove camel skin item") the camel's own water is not an item: it never takes a slot or a bag square
local function rideOnly(tool)
	local def = waterDef(tool)
	return def ~= nil and def.rideOnly == true
end

local function present()
	local tools = {}
	local backpack = player:FindFirstChildOfClass("Backpack")
	for _, child in if backpack then backpack:GetChildren() else {} do
		if child:IsA("Tool") and not rideOnly(child) then
			table.insert(tools, child)
		end
	end
	local held = heldTool()
	if held and not rideOnly(held) then
		table.insert(tools, held)
	end
	return tools
end

-- the shop's order (bottle, can, bucket, ...), then the special tools, then everything else
local function rank(tool)
	local def = waterDef(tool)
	if not def then
		return 100
	end
	return def.order or (if def.wearable then 60 else 50)
end

local function settle()
	local now = present()
	local kept, used = {}, {}
	for _, tool in order do
		if table.find(now, tool) then
			table.insert(kept, tool)
			used[keys[tool]] = true
		end
	end
	for _, tool in now do
		if not table.find(kept, tool) then
			table.insert(kept, tool)
			local key, n = tool.Name, 1
			while used[key] do
				n += 1
				key = tool.Name .. "#" .. n
			end
			keys[tool], used[key] = key, true
		end
	end
	order = kept
	table.clear(slotTools)
	table.clear(bagTools)
	if not arranged then
		local came = {}
		for index, tool in order do
			came[tool] = index
		end
		local sorted = table.clone(order)
		table.sort(sorted, function(a, b)
			local x, y = rank(a), rank(b)
			if x ~= y then
				return x < y
			end
			return came[a] < came[b]
		end)
		for index, tool in sorted do
			if index <= settings.slots then
				slotTools[index] = tool
			else
				table.insert(bagTools, tool)
			end
		end
		return
	end
	local byKey = {}
	for _, tool in order do
		local key = keys[tool]
		byKey[key] = tool
		if not table.find(barKeys, key) and not table.find(bagKeys, key) then -- a new tool: the first empty slot, else the bag
			local free = table.find(barKeys, false)
			if free then
				barKeys[free] = key
			else
				table.insert(bagKeys, key)
			end
		end
	end
	for index, key in barKeys do
		slotTools[index] = if key then byKey[key] else nil
	end
	for _, key in bagKeys do
		if byKey[key] then
			table.insert(bagTools, byKey[key])
		end
	end
end

local function toolAt(place)
	if not place or not place.index then
		return nil
	end
	return if place.area == "Bar" then slotTools[place.index] else bagTools[place.index]
end

-- put the tool that lies at `from` at `to`. A tool that is already there trades places with it.
local function moveTool(from, to)
	local tool = toolAt(from)
	local key = tool and keys[tool]
	if not key then
		return
	end
	if not arranged then
		arranged = true
		for index = 1, settings.slots do
			barKeys[index] = if slotTools[index] then keys[slotTools[index]] else false
		end
		table.clear(bagKeys)
		for _, other in bagTools do
			table.insert(bagKeys, keys[other])
		end
	end
	local there = toolAt(to)
	local thereKey = there and keys[there]
	if thereKey == key then
		return
	end
	local fromSlot, fromBag = table.find(barKeys, key), table.find(bagKeys, key)
	if to.area == "Bar" then
		local before = barKeys[to.index]
		barKeys[to.index] = key
		if fromSlot then
			barKeys[fromSlot] = before
		elseif before then
			bagKeys[fromBag] = before
		else
			table.remove(bagKeys, fromBag)
		end
	elseif fromSlot then
		if thereKey then
			barKeys[fromSlot] = thereKey
			bagKeys[table.find(bagKeys, thereKey)] = key
		else
			barKeys[fromSlot] = false
			table.insert(bagKeys, key)
		end
	else -- inside the bag: it takes that place and the others make room
		local at = if thereKey then table.find(bagKeys, thereKey) else #bagKeys
		table.remove(bagKeys, fromBag)
		table.insert(bagKeys, at, key)
	end
	dirty = true
end

local function toggle(tool, wasHeld)
	events:WaitForChild("ItemsHold"):FireServer(tool, wasHeld ~= tool)
end

local function markDirty()
	dirty = true
end

-- a device played with thumbs, a tablet with a keyboard clipped on included until its keys are used (ForceMobileHud: the HUD's own Studio test switch)
local function thumbs()
	return (UserInputService.TouchEnabled and (not UserInputService.KeyboardEnabled or UserInputService.PreferredInput == Enum.PreferredInput.Touch))
		or player:GetAttribute("ForceMobileHud") == true
end
local function gamepadNow()
	return UserInputService:GetLastInputType().Name:sub(1, 7) == "Gamepad"
end

-- ---------- a slot ----------
local function isPlace(place, index)
	return place ~= nil and place.area == "Bar" and place.index == index
end
-- the slot in hand is bigger, and so is the one a carried tool would land in
local function restScale(slot)
	if isPlace(overPlace, slot.index) and not isPlace(fromPlace, slot.index) then
		return 1.14
	end
	return if slot.held then HotbarLayout.HELD_GROW else 1
end

local function makeSlot(index)
	local slot = { index = index }
	slot.button = new("TextButton", { Name = "Slot" .. index, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Selectable = true }, bar)
	slot.scale = new("UIScale", {}, slot.button)
	slot.tile = Theme.tile(slot.button)
	-- the water left in the tool
	slot.water = new("Frame", { Name = "Water", BackgroundColor3 = C.ink, BackgroundTransparency = 0.15, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.945), Size = UDim2.fromScale(0.74, 0.085), Visible = false, ZIndex = 5 }, slot.button)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, slot.water)
	slot.fill = new("Frame", { Name = "Fill", BackgroundColor3 = C.white, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 1, 0.5, 0), Size = UDim2.new(1, -2, 1, -2), ZIndex = 5 }, slot.water)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, slot.fill)
	slot.paint = new("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.water, C.waterDeep) }, slot.fill)
	-- the countdown: a shade that drains away, and the seconds
	slot.shade = new("Frame", { Name = "Cooldown", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.9, 0.9), ClipsDescendants = true, Visible = false, ZIndex = 7 }, slot.button)
	slot.drain = new("Frame", { Name = "Drain", BackgroundColor3 = C.ink, BackgroundTransparency = 0.35, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 1), ZIndex = 7 }, slot.shade)
	new("UICorner", { CornerRadius = UDim.new(0.14, 0) }, slot.drain)
	slot.seconds = Theme.text(slot.shade, { Name = "Seconds", Size = UDim2.fromScale(1, 1), ZIndex = 8 })
	slot.key = Theme.text(slot.button, { Name = "Key", Text = tostring(index), TextColor3 = C.pale, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 6 })
	slot.count = Theme.text(slot.button, { Name = "Count", TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Bottom, ZIndex = 6 })
	local place = { area = "Bar", index = index }
	slot.button.InputBegan:Connect(function(input)
		if slot.tool and panel.isOpen() then -- tools are moved while the backpack is open, so a fight never shuffles them
			drag.press(place, input)
		end
	end)
	slot.button.Activated:Connect(function(input)
		if panel.isOpen() and input.UserInputType.Name:sub(1, 7) == "Gamepad" then
			if drag.carrying() or slot.tool then
				drag.pad(place)
			end
		elseif slot.tool and not drag.busy() then
			toggle(slot.tool, heldTool())
		end
	end)
	slot.button.MouseEnter:Connect(function()
		if slot.tool and not slot.held and not thumbs() and not drag.carrying() then
			Theme.tween(slot.scale, 0.1, { Scale = 1.05 })
		end
	end)
	Theme.press(slot.button, slot.scale, function()
		return restScale(slot)
	end)
	return slot
end

-- how the square looks: in the hand, with a tool, empty, taken from, or about to get the carried tool
local function paintSlot(slot, seconds)
	local taken, lit = isPlace(fromPlace, slot.index), isPlace(overPlace, slot.index) and not isPlace(fromPlace, slot.index)
	slot.tile.Image = if lit or (slot.held and not taken) then Theme.Images.Selected elseif slot.tool and not taken then Theme.Images.Slot else Theme.Images.Empty
	slot.button.ZIndex = if slot.held or lit then 4 else 2
	Theme.fade(slot.picture, if taken then 0.78 elseif lit then 0.6 else 0)
	Theme.tween(slot.scale, seconds or 0.12, { Scale = restScale(slot) }, if slot.held and seconds then Enum.EasingStyle.Back else nil)
end

local function showWater(slot)
	local tool = slot.tool
	local capacity = tool and tool:GetAttribute("Capacity")
	local left = tool and tool:GetAttribute("Water")
	slot.water.Visible = capacity ~= nil and left ~= nil and capacity > 0
	if not slot.water.Visible then
		if slot.picture and slot.picture:IsA("ImageLabel") then
			slot.picture.ImageColor3 = C.white
		end
		return
	end
	local share = math.clamp(left / capacity, 0, 1)
	local def = waterDef(tool)
	local dry = left < (def and def.cost or 1)
	slot.fill.Size = UDim2.new(share, if share > 0 then -2 else 0, 1, -2)
	slot.fill.Visible = share > 0.02
	slot.water.BackgroundColor3 = if dry then C.dry else C.ink
	slot.paint.Color = if share <= 0.25 then ColorSequence.new(C.low, C.dry) else ColorSequence.new(C.water, C.waterDeep)
	if slot.picture and slot.picture:IsA("ImageLabel") then
		slot.picture.ImageColor3 = if dry then Color3.fromRGB(150, 150, 150) else C.white -- nothing left to pour: greyed
	end
end

local function watch(tool)
	if watched[tool] then
		return
	end
	watched[tool] = true
	for _, name in { "Water", "Capacity" } do
		tool:GetAttributeChangedSignal(name):Connect(function()
			for _, slot in slots do
				if slot.tool == tool then
					showWater(slot)
				end
			end
		end)
	end
	tool:GetAttributeChangedSignal("Count"):Connect(markDirty)
	for _, name in { "WaterTool", "Item" } do -- the server names a tool a moment after it hands it over
		tool:GetAttributeChangedSignal(name):Connect(function()
			for _, slot in slots do
				if slot.tool == tool then
					slot.tool = nil -- draw it again
				end
			end
			markDirty()
		end)
	end
end

local function fillSlot(slot, tool)
	local held = tool ~= nil and tool == heldTool()
	if slot.tool ~= tool then
		slot.tool = tool
		if slot.picture then
			slot.picture:Destroy()
			slot.picture = nil
		end
		if tool then
			watch(tool)
			slot.picture = Picture.draw(look, slot.button, labelOf(tool), tool:GetAttribute("Item"), tool)
			slot.picture.ZIndex = 3
			if slot.picture:IsA("ImageLabel") then
				slot.picture.Size = UDim2.fromScale(1.02, 1.02) -- the pictures bring their own margin
			end
		end
		showWater(slot)
	end
	slot.button.Active = tool ~= nil or panel.isOpen()
	slot.key.TextTransparency = if tool then 0 else 0.55
	local id = tool and tool:GetAttribute("Item")
	local count = if id then player:GetAttribute(ITEM_PREFIX .. id) else tool and tool:GetAttribute("Count") -- (2026-12-30) or the tool says so itself
	slot.count.Text = if count and count > 1 then "x" .. count else ""
	-- (2026-12-06, owner: "fix the hotbar when the item is not selected it still stays the same size") the slot in hand pops up
	-- bigger; the others stay at the normal size
	local pop = slot.held ~= held and held
	slot.held = held
	paintSlot(slot, if pop then 0.2 else nil)
end

-- ---------- what is where ----------
-- the tools in the hotbar, left to right, without the gaps
local function barTools()
	local list = {}
	for index = 1, settings.slots do
		if slotTools[index] then
			table.insert(list, slotTools[index])
		end
	end
	return list
end

local function shownSlots()
	local names = {}
	for index = 1, settings.slots do
		names[index] = if slotTools[index] then slotTools[index].Name else ""
	end
	return (table.concat(names, ","):gsub(",+$", ""))
end

-- for the bag panel: the tools in the bag, and the ids of every tool that is also an item
local bag = {}
function bag.list()
	local list = {}
	for index, tool in bagTools do
		list[index] = { key = keys[tool], tool = tool, label = labelOf(tool), held = tool == heldTool() }
	end
	return list
end
function bag.toolItems()
	local ids = {}
	for _, tool in order do
		table.insert(ids, tool:GetAttribute("Item"))
	end
	return ids
end
function bag.press(index, input)
	drag.press({ area = "Bag", index = index }, input)
end
function bag.chosen(index)
	local place = { area = "Bag", index = if bagTools[index] then index else nil }
	if drag.carrying() or place.index then
		drag.pad(place)
	end
end

-- ---------- carrying a tool (ItemDrag) ----------
local carry = {}
function carry.draw(place, parent)
	local tool = toolAt(place)
	if tool then
		local picture = Picture.draw(look, parent, labelOf(tool), tool:GetAttribute("Item"), tool)
		if picture:IsA("ImageLabel") then
			picture.Size = UDim2.fromScale(1.02, 1.02)
		end
	end
end

-- what lies under this point. Close to the hotbar counts: the nearest square gets it.
function carry.at(point)
	local overBag, index = panel.hit(point)
	if overBag then
		return { area = "Bag", index = index }
	end
	local corner, size = bar.AbsolutePosition, bar.AbsoluteSize
	local reach = plan.slot * 0.4
	if point.X < corner.X - reach or point.X > corner.X + size.X + reach or point.Y < corner.Y - reach or point.Y > corner.Y + size.Y + reach then
		return nil
	end
	local best, nearest = { area = "Bag" }, (point - (bagButton.AbsolutePosition + bagButton.AbsoluteSize / 2)).Magnitude
	for slotIndex, slot in slots do
		local away = (point - (slot.button.AbsolutePosition + slot.button.AbsoluteSize / 2)).Magnitude
		if away < nearest then
			best, nearest = { area = "Bar", index = slotIndex }, away
		end
	end
	return best
end

function carry.square(place)
	if place.area == "Bar" then
		return slots[place.index].button
	end
	return if panel.isOpen() then panel.square(place.index) else bagButton
end

function carry.show(from, over)
	fromPlace, overPlace = from, over
	for _, slot in slots do
		paintSlot(slot)
	end
	panel.show(if from and from.area == "Bag" then from.index else nil, if over and over.area == "Bag" then over.index or true else nil)
end

function carry.drop(from, to)
	moveTool(from, to)
end

function carry.tapped(place)
	if place.area == "Bag" then
		panel.nudge(place.index)
	end
end

local function fitUse()
	local tool = heldTool()
	local id = tool and tool:GetAttribute("Item")
	local use = (id and Config.Items[id] and Config.Items[id].use) or nil
	useButton.Visible = use ~= nil
	useButton.Label.Text = if use and use.drink then "Drink" else "Eat"
	useButton:SetAttribute("Item", id)
end

-- the tool's name, for a moment, when another one is taken in hand
local plateTurn = 0
local function showPlate(tool)
	plateTurn += 1
	local turn = plateTurn
	if not tool or useButton.Visible then
		plate.Visible = false
		return
	end
	plate.Label.Text = labelOf(tool)
	plate.Size = UDim2.fromOffset(plate.Label.TextBounds.X + math.floor(plan.slot * 0.7), math.floor(plan.slot * 0.5))
	plate.Visible = true
	plate.GroupTransparency = 1
	Theme.tween(plate, 0.12, { GroupTransparency = 0 })
	task.delay(1.4, function()
		if plateTurn == turn then
			Theme.tween(plate, 0.35, { GroupTransparency = 1 })
			task.wait(0.36)
			if plateTurn == turn then
				plate.Visible = false
			end
		end
	end)
end

local function publish()
	local held = heldTool()
	local list = shownSlots()
	screen:SetAttribute("Slots", list)
	screen:SetAttribute("Held", if held then held.Name else "")
	screen:SetAttribute("BagOpen", panel.isOpen())
	if workspace:GetAttribute("ItemsPlaytest") ~= nil then
		events:WaitForChild("ItemsShown"):FireServer(list, panel.isOpen())
	end
end

-- number keys show their number, a gamepad shows its shoulder buttons, thumbs need neither
local function showHints()
	local pad = gamepadNow()
	local keys = not pad and not thumbs()
	for _, slot in slots do
		slot.key.Visible = keys
	end
	for _, hint in padHints do
		hint.Visible = pad
	end
	bagButton.Key.Visible = keys
end

-- ---------- sizes ----------
local function layout()
	local area = screen.AbsoluteSize
	if area.X < 2 or area.Y < 2 then
		return
	end
	plan = HotbarLayout.fit(area.X, area.Y, { slots = settings.slots, touch = thumbs(), size = hudSize })
	local s = plan.slot
	bar.Size = UDim2.fromOffset(plan.width, plan.height)
	bar.Position = UDim2.new(0.5, 0, 1, -plan.rise)
	Theme.fitPanel(back, math.clamp(s / 120, 0.34, 0.8))
	local total = settings.slots + 1
	local key = math.max(12, math.floor(s * 0.22 + 0.5))
	for index, slot in slots do
		local x, y = HotbarLayout.place(plan, index, total)
		slot.button.Position, slot.button.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(s, s)
		slot.key.TextSize, slot.count.TextSize, slot.seconds.TextSize = key, key, math.floor(s * 0.4)
		slot.key.Position, slot.key.Size = UDim2.fromScale(0.11, 0.07), UDim2.fromScale(0.5, 0.4)
		slot.count.Position, slot.count.Size = UDim2.fromScale(0.4, 0.42), UDim2.fromScale(0.52, 0.42)
	end
	local x, y = HotbarLayout.place(plan, 0, total)
	bagButton.Position, bagButton.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(s, s)
	bagCount.TextSize = key
	bagButton.Key.TextSize = key
	-- the vines hug both ends, a little taller than the frame
	local tall = plan.height * (if plan.rows == 2 then 1.06 else 1.34)
	local wide = tall / 2
	for index, vine in vines do
		vine.Size = UDim2.fromOffset(wide, tall)
		vine.Position = UDim2.new(if index == 1 then 0 else 1, (if index == 1 then 1 else -1) * wide * 0.2, 0.5, 0)
	end
	local top = plan.rise + plan.height
	useButton.Size = UDim2.fromOffset(math.max(110, s * 2), math.max(44, s * 0.75))
	useButton.Position = UDim2.new(0.5, 0, 1, -(top + s * 0.2 + 6))
	useButton.Label.TextSize = math.max(18, math.floor(s * 0.34))
	plate.Label.TextSize = math.max(14, math.floor(s * 0.28))
	plate.Position = UDim2.new(0.5, 0, 1, -(top + s * 0.2 + 4))
	for index, hint in padHints do
		hint.TextSize = key
		hint.Size = UDim2.fromOffset(key * 2.2, key * 1.5)
		hint.Position = UDim2.new(if index == 1 then 0 else 1, 0, 0, -key * 0.4)
	end
	panel.fit(area.X, area.Y, s, (top + s * 0.2) * hudSize)
end

local function redraw()
	settle()
	local heldNow = heldTool()
	for index, slot in slots do
		fillSlot(slot, slotTools[index])
		slot.button.Visible = settings.emptySlots or slotTools[index] ~= nil
	end
	local max = player:GetAttribute("InventoryMax")
	bagCount.Text = if max then `{player:GetAttribute("InventoryUsed") or 0}/{max}` elseif #bagTools > 0 then "+" .. #bagTools else ""
	fitUse()
	if heldNow ~= Hotbar.shownHeld then
		Hotbar.shownHeld = heldNow
		showPlate(heldNow)
	end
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

-- ---------- making it ----------
local function drawBar()
	bar = new("Frame", { Name = "Bar", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1) }, holder)
	back = Theme.panel(bar)
	vines = {}
	for side = 1, 2 do
		vines[side] = new("ImageLabel", {
			Name = "Vine" .. side, BackgroundTransparency = 1, Image = Theme.Images.Vine, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 1,
			-- the right end is the same picture, mirrored
			ImageRectOffset = Vector2.new(if side == 1 then 0 else 256, 0), ImageRectSize = Vector2.new(if side == 1 then 256 else -256, 512),
		}, bar)
	end
	for index = 1, settings.slots do
		slots[index] = makeSlot(index)
	end
	bagButton = new("TextButton", { Name = "Bag", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), ZIndex = 2 }, bar)
	bagScale = new("UIScale", {}, bagButton)
	Theme.tile(bagButton)
	new("ImageLabel", { Name = "Picture", BackgroundTransparency = 1, Image = ItemIcons.image("Backpack"), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.98, 0.98), ZIndex = 3 }, bagButton)
	Theme.text(bagButton, { Name = "Key", Text = "B", TextColor3 = C.pale, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromScale(0.11, 0.07), Size = UDim2.fromScale(0.5, 0.4), ZIndex = 6 })
	bagCount = Theme.text(bagButton, { Name = "Count", TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Bottom, Position = UDim2.fromScale(0.3, 0.5), Size = UDim2.fromScale(0.6, 0.44), ZIndex = 6 })
	bagButton.Activated:Connect(function(input)
		if drag.carrying() and input.UserInputType.Name:sub(1, 7) == "Gamepad" then
			drag.pad({ area = "Bag" })
		elseif not drag.busy() then
			panel.toggle()
		end
	end)
	Theme.press(bagButton, bagScale, function()
		return 1
	end)
	padHints = {}
	for index, name in { "L1", "R1" } do
		local chip = Theme.text(bar, { Name = "Hint" .. name, Text = name, BackgroundTransparency = 0, BackgroundColor3 = C.panel, TextColor3 = C.pale, AnchorPoint = Vector2.new(0.5, 1), Visible = false, ZIndex = 8 })
		new("UICorner", { CornerRadius = UDim.new(0.35, 0) }, chip)
		padHints[index] = chip
	end
end

local function drawUse()
	useButton = new("TextButton", { Name = "Use", Text = "", BackgroundColor3 = C.edge, AutoButtonColor = true, Visible = false, AnchorPoint = Vector2.new(0.5, 1) }, holder)
	new("UICorner", { CornerRadius = UDim.new(0.25, 0) }, useButton)
	new("UIStroke", { Color = C.ink, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, useButton)
	Theme.text(useButton, { Name = "Label", Size = UDim2.fromScale(1, 1) })
	useButton.Activated:Connect(function()
		events:WaitForChild("ItemsUse"):FireServer(useButton:GetAttribute("Item"))
	end)
	plate = new("CanvasGroup", { Name = "NamePlate", BackgroundColor3 = C.panel, BackgroundTransparency = 0.12, AnchorPoint = Vector2.new(0.5, 1), Visible = false }, holder)
	new("UICorner", { CornerRadius = UDim.new(0.4, 0) }, plate)
	new("UIStroke", { Color = C.edge, Thickness = 2 }, plate)
	Theme.text(plate, { Name = "Label", Size = UDim2.fromScale(1, 1) })
end

local function onKey(input, processed)
	-- (2026-12-06, owner: "fix UI for phone, console, tablet") a gamepad steps through the hotbar with L1 / R1 and
	-- opens the bag with DPad down
	if input.UserInputType.Name:sub(1, 7) == "Gamepad" then
		if panel.isOpen() and input.KeyCode == Enum.KeyCode.ButtonB then
			if drag.carrying() then
				drag.cancel() -- back to where it was
			else
				panel.toggle()
			end
			return
		end
		if processed then
			return
		end
		local list = barTools()
		if input.KeyCode == Enum.KeyCode.ButtonL1 or input.KeyCode == Enum.KeyCode.ButtonR1 then
			if #list > 0 then
				local at = table.find(list, heldTool()) or 0
				local step = if input.KeyCode == Enum.KeyCode.ButtonR1 then 1 else -1
				local nextIndex = (at - 1 + step) % #list + 1
				if at == 0 then
					nextIndex = if step == 1 then 1 else #list
				end
				toggle(list[nextIndex], heldTool())
			end
		elseif input.KeyCode == Enum.KeyCode.DPadDown and not panel.isOpen() then
			panel.toggle()
		end
		return
	end
	if processed or input.UserInputType ~= Enum.UserInputType.Keyboard then
		return
	end
	local index = table.find(SLOT_KEYS, input.KeyCode.Name)
	if index and index <= settings.slots and slotTools[index] then
		toggle(slotTools[index], heldBefore)
	elseif (settings.bagKey and input.KeyCode == Enum.KeyCode[settings.bagKey]) or input.KeyCode == Enum.KeyCode.B then
		panel.toggle()
	end
end

-- the countdowns of tools that are cooling down
local function tick()
	local now = workspace:GetServerTimeNow()
	for _, slot in slots do
		local tool = slot.tool
		local at = tool and tool:GetAttribute("ReadyAt")
		local left = if at then at - now else 0
		if left > 0.05 then
			local span = math.max(tool:GetAttribute("ReadyFor") or left, 0.1)
			slot.shade.Visible = true
			slot.drain.Size = UDim2.fromScale(1, math.clamp(left / span, 0, 1))
			-- (2026-12-30) a long wait (the Thunder Cloud's 15 minutes) in minutes and seconds
			slot.seconds.Text = if left > 99 then string.format("%d:%02d", math.ceil(left) // 60, math.ceil(left) % 60) elseif left > 1 then tostring(math.ceil(left)) else string.format("%.1f", left)
		elseif slot.shade.Visible then
			slot.shade.Visible = false
		end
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

local function applyLayout()
	local dx, dy, sz = 0, 0, 1
	local raw = player:GetAttribute("HudLayout")
	if type(raw) == "string" and raw ~= "" and thumbs() then
		local ok, data = pcall(function()
			return HttpService:JSONDecode(raw)
		end)
		if ok and type(data) == "table" then
			sz = math.clamp(tonumber(data.sz) or 1, 0.8, 1.25)
			local o = type(data.o) == "table" and data.o.Hotbar
			if type(o) == "table" then
				dx, dy = tonumber(o[1]) or 0, tonumber(o[2]) or 0
			end
		end
	end
	holder.Position = UDim2.new(0.5, dx, 1, dy)
	holderScale.Scale = sz
	hudSize = sz
	resized = true
end

-- the crosshair steps behind the backpack while it is open
local crossOrder = nil
local function bagToggled()
	local cross = player.PlayerGui:FindFirstChild("Crosshair")
	if cross and panel.isOpen() then
		crossOrder = crossOrder or cross.DisplayOrder
		cross.DisplayOrder = screen.DisplayOrder - 1
	elseif cross and crossOrder then
		cross.DisplayOrder = crossOrder
	end
	if not panel.isOpen() then
		drag.cancel()
	end
	player:SetAttribute("BagOpen", panel.isOpen() or nil) -- (2027-01-01) the Aqua Exo-Suit lets the mouse go
	markDirty()
end

-- first person holds the mouse in the middle of the screen: while the backpack is open it is free, to pick things up.
-- Another panel (the shop, the merchant's book) hides the hotbar: then the backpack closes.
local function freeMouse()
	if not panel.isOpen() then
		return
	elseif not screen.Enabled then
		panel.toggle()
	elseif player.CameraMode == Enum.CameraMode.LockFirstPerson and UserInputService.MouseEnabled and not thumbs() and not gamepadNow() then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	end
end

-- a gamepad's tool floats from square to square
local function padChose()
	local chosen = GuiService.SelectedObject
	if not chosen or not drag.carrying() then
		return
	end
	for index, slot in slots do
		if slot.button == chosen then
			drag.padOver({ area = "Bar", index = index })
			return
		end
	end
	local index, filled = panel.indexOf(chosen)
	drag.padOver(if index or chosen == bagButton then { area = "Bag", index = if filled then index else nil } else nil)
end

local function start()
	RunService:BindToRenderStep("BackpackMouse", Enum.RenderPriority.Camera.Value + 2, freeMouse)
	GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(padChose)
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
	UserInputService.LastInputTypeChanged:Connect(showHints)
	local function again()
		resized = true
	end
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(again)
	UserInputService:GetPropertyChangedSignal("KeyboardEnabled"):Connect(again)
	UserInputService:GetPropertyChangedSignal("TouchEnabled"):Connect(again)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(applyLayout)
	RunService.Heartbeat:Connect(function()
		if resized then
			resized = false
			layout()
			showHints()
			dirty = true
		end
		if dirty and plan then
			dirty = false
			redraw()
		end
		tick()
		heldBefore = heldTool()
	end)
end

function Hotbar.start()
	if not settings then
		return
	end
	look = Look.read()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	screen = new("ScreenGui", { Name = "ItemsHotbar", ResetOnSpawn = false, DisplayOrder = 5, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, nil)
	-- (2026-12-09, owner: phone HUD move/resize) the bar, bag and use button live in one holder so a touch player can move
	-- and resize them (HudLayout attribute, group "Hotbar", offsets in screen pixels). Without a saved layout it is a no-op.
	holder = new("Frame", { Name = "Holder", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(1, 1) }, screen)
	holderScale = new("UIScale", { Name = "HudSize" }, holder)
	drawBar()
	drawUse()
	panel = BagPanel.new(look, screen, pick, bagToggled, bag)
	drag = ItemDrag.new(player:WaitForChild("PlayerGui"), carry)
	screen.Parent = player:WaitForChild("PlayerGui")
	applyLayout()
	player:GetAttributeChangedSignal("HudLayout"):Connect(applyLayout)
	player:GetAttributeChangedSignal("ForceMobileHud"):Connect(applyLayout)
	start()
	task.spawn(function()
		local pictures = {}
		for _, list in { ItemIcons.Images, Theme.Images } do
			for _, picture in list do
				table.insert(pictures, picture)
			end
		end
		pcall(ContentProvider.PreloadAsync, ContentProvider, pictures)
	end)
end

return Hotbar
