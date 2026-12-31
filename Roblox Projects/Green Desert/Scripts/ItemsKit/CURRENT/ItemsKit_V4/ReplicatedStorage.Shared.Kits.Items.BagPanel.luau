-- BagPanel: the backpack. It shows only what is IN the bag; the tools in the hotbar are in the hotbar. Drag a tool from one to
-- the other (ItemDrag does the carrying, Hotbar decides what moves). It sizes itself to the screen (panel.fit), so a phone gets
-- thumb-sized squares. (2026-12-26: restoration look; the same day, owner: "pick it up and drag it", not click to switch)
--   bag.list() -> { { key, tool, label, held }, ... }   bag.press(index, input)   bag.chosen(index) a gamepad's A on a square
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Config = require(script.Parent.Config)
local Theme = require(script.Parent.HotbarTheme)
local ItemIcons = require(script.Parent.Parent.Parent:WaitForChild("ItemIcons"))
local Picture = require(script.Parent.Picture)
local new, C = Theme.new, Theme.Colors

local BagPanel = {}
local player = Players.LocalPlayer
local HINT = "Drag tools between your backpack and the hotbar"
local HINT_PAD = "A: pick up, put down     B: back"

local function heldIds()
	local ids = {}
	for id in Config.Items do
		if (player:GetAttribute("Item_" .. id) or 0) > 0 then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	return ids
end

local function onPad()
	return UserInputService:GetLastInputType().Name:sub(1, 7) == "Gamepad"
end

function BagPanel.new(look, screen, onPick, onToggle, bag)
	local frame = new("Frame", { Name = "Panel", Visible = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Active = true }, screen)
	local back = Theme.panel(frame)
	local pop = new("UIScale", {}, frame)
	local badge = new("ImageLabel", { Name = "Badge", BackgroundTransparency = 1, Image = ItemIcons.image("Backpack") }, frame)
	local title = Theme.text(frame, { Name = "Title", Text = "Backpack", TextXAlignment = Enum.TextXAlignment.Left })
	local hint = Theme.text(frame, { Name = "Hint", Text = HINT, TextColor3 = C.pale, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true })
	local close = new("TextButton", { Name = "Close", Text = "X", FontFace = Theme.Font, TextColor3 = C.white, BackgroundColor3 = Color3.fromRGB(196, 58, 44), AutoButtonColor = true, AnchorPoint = Vector2.new(1, 0) }, frame)
	new("UICorner", { CornerRadius = UDim.new(0.28, 0) }, close)
	new("UIStroke", { Color = C.ink, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, close)
	local grid = new("ScrollingFrame", {
		Name = "Grid", BackgroundTransparency = 1, BorderSizePixel = 0, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
		ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 5, ScrollBarImageColor3 = C.leaf, Selectable = false,
	}, frame)
	local layout = new("UIGridLayout", { SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, grid)
	new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, grid)
	local small, cell, columns, rows = 12, 80, 5, 2
	local space = nil -- the last sizes: { width, height, slot, bottom }
	local cells = {} -- { button, spot, scale, tile, picture, label, tool = true/false, filled, held }
	local drawn, tools = "", 0 -- what the squares show now, and how many of them are tools
	local from, over = nil, nil -- square numbers: the one a tool was taken from, the one it would land in
	local panel = {}

	local function paint(index)
		local c = cells[index]
		local taken, lit = index == from, index == over and index ~= from
		c.tile.Image = if lit or (c.held and not taken) then Theme.Images.Selected elseif c.filled and not taken then Theme.Images.Slot else Theme.Images.Empty
		Theme.fade(c.picture, if taken then 0.78 elseif lit then 0.6 else 0)
		c.label.TextTransparency = if taken then 0.6 else 0
		Theme.tween(c.scale, 0.12, { Scale = if lit then 1.12 else 1 })
	end

	local function makeCell(index)
		local c = {}
		c.button = new("TextButton", { Name = "Square" .. index, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, LayoutOrder = index }, grid)
		c.spot = new("Frame", { Name = "Spot", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 2 + cell / 2), Size = UDim2.fromOffset(cell, cell) }, c.button)
		c.scale = new("UIScale", {}, c.spot)
		c.tile = Theme.tile(c.spot)
		-- the whole name, under the picture
		c.label = Theme.text(c.button, { Name = "Label", TextSize = small, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(0, cell + 6), Size = UDim2.new(1, 0, 0, 2 * small + 6), ZIndex = 6 })
		c.count = Theme.text(c.spot, { Name = "Count", TextSize = small, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(0, 7, 1, -small - 8), Size = UDim2.new(1, -14, 0, small + 2), ZIndex = 6 })
		cells[index] = c
		return c
	end

	function panel.isOpen()
		return frame.Visible
	end

	-- width, height: the safe area; bottom: the top edge of the hotbar, from the bottom of the screen
	function panel.fit(width, height, slot, bottom)
		local k = math.clamp(slot / 56, 0.85, 1.6)
		space = { width, height, slot, bottom }
		small = math.max(12, math.floor(12 * k + 0.5))
		cell = math.floor(math.max(66, slot * 1.3))
		local wide, tall = cell + 18, cell + 2 * small + 12
		local head, pad = math.floor(46 * math.max(k, 0.95)), math.floor(14 * k)
		-- as many columns as fit (5 at most). Two rows where there is room, more as the bag fills up (3 at most, then it scrolls)
		columns = math.clamp(math.floor((width - 24 - 2 * pad - 20) / (wide + 6)), 2, 5)
		local room = height - bottom - 16
		local fits = math.floor((room - head - pad - 28) / (tall + 6))
		local needed = math.ceil(((panel.shown or 0) + 1) / columns) -- there is always a free square to drop into
		rows = math.max(needed, math.clamp(fits, 1, 2))
		local w = columns * (wide + 6) + 2 * pad + 20
		local h = math.min(room, math.min(rows, 3) * (tall + 6) + head + pad + 28)
		frame.Size = UDim2.fromOffset(w, h)
		frame.Position = UDim2.new(0.5, 0, 1, -(bottom + math.max(8, (height - bottom - h) * 0.35)))
		Theme.fitPanel(back, 0.42 * k)
		badge.Position, badge.Size = UDim2.fromOffset(pad - 2, 5), UDim2.fromOffset(head - 4, head - 4)
		title.TextSize, title.Position, title.Size = math.floor(20 * k), UDim2.fromOffset(pad + head + 2, 6), UDim2.new(1, -(2 * head + 2 * pad), 0, math.floor(22 * k))
		hint.TextSize, hint.Position, hint.Size = small, UDim2.fromOffset(pad + head + 2, 6 + math.floor(22 * k)), UDim2.new(1, -(2 * head + 2 * pad + 6), 0, small + 4)
		close.TextSize, close.Position, close.Size = math.floor(20 * k), UDim2.new(1, -8, 0, 8), UDim2.fromOffset(math.max(44, head - 6), math.max(40, head - 10))
		grid.Position, grid.Size = UDim2.fromOffset(pad, head + 8), UDim2.new(1, -2 * pad, 1, -(head + 8 + pad))
		layout.CellSize, layout.CellPadding = UDim2.fromOffset(wide, tall), UDim2.fromOffset(6, 6)
	end

	function panel.refresh()
		local list = bag.list()
		local shown = {}
		for _, id in bag.toolItems() do
			shown[id] = true -- an item that is a tool is shown once, as the tool
		end
		local wares = {}
		for _, entry in list do
			table.insert(wares, entry)
		end
		for _, id in heldIds() do
			if not shown[id] then
				table.insert(wares, { key = "item:" .. id, id = id, label = id, count = player:GetAttribute("Item_" .. id) })
			end
		end
		local max = player:GetAttribute("InventoryMax")
		title.Text = if max then `Backpack  {player:GetAttribute("InventoryUsed") or 0} / {max}` else "Backpack"
		hint.Text = if onPad() then HINT_PAD else HINT
		if #wares ~= panel.shown and space then
			panel.shown = #wares
			panel.fit(table.unpack(space))
		end
		-- draw the squares again only when something in them changed
		local names = { `{columns}x{rows}@{cell}` }
		for _, ware in wares do
			table.insert(names, `{ware.key}|{ware.label}|{ware.held}|{ware.count}`)
		end
		local now = table.concat(names, "/")
		if now == drawn then
			return
		end
		drawn = now
		local chosen = GuiService.SelectedObject
		local chosenName = if chosen and chosen:IsDescendantOf(grid) then chosen.Name else nil
		for _, c in cells do
			c.button:Destroy()
		end
		table.clear(cells)
		tools = #list
		for index = 1, columns * rows do
			local c, ware = makeCell(index), wares[index]
			if ware then
				c.filled, c.held = true, ware.held
				c.label.Text = ware.label
				c.count.Text = if ware.count then "x" .. ware.count else ""
				c.picture = Picture.draw(look, c.spot, ware.label, if ware.tool then ware.tool:GetAttribute("Item") else ware.id, ware.tool)
				c.picture.ZIndex = 3
				if c.picture:IsA("ImageLabel") then
					c.picture.Size = UDim2.fromScale(1.02, 1.02)
				end
			end
			if ware and ware.tool then
				c.button.InputBegan:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.Touch then
						grid.ScrollingEnabled = false -- this finger carries the tool, it does not scroll the bag
					end
					bag.press(index, input)
				end)
				c.button.MouseEnter:Connect(function()
					if not from and not onPad() then
						Theme.tween(c.scale, 0.1, { Scale = 1.05 })
					end
				end)
				c.button.MouseLeave:Connect(function()
					if cells[index] == c then
						paint(index)
					end
				end)
			end
			c.button.Activated:Connect(function(input)
				if ware and ware.id then
					onPick(ware.id)
				elseif input.UserInputType.Name:sub(1, 7) == "Gamepad" then
					bag.chosen(index)
				end
			end)
			paint(index)
		end
		if chosenName then
			GuiService.SelectedObject = grid:FindFirstChild(chosenName) or grid:FindFirstChild("Square1")
		end
	end

	-- is this point over the bag, and over which of its tools (nil: just the bag)
	function panel.hit(point)
		if not frame.Visible then
			return false
		end
		local at = point - frame.AbsolutePosition
		if at.X < 0 or at.Y < 0 or at.X > frame.AbsoluteSize.X or at.Y > frame.AbsoluteSize.Y then
			return false
		end
		for index = 1, tools do
			local button = cells[index].button
			local inside = point - button.AbsolutePosition
			if inside.X >= 0 and inside.Y >= 0 and inside.X <= button.AbsoluteSize.X and inside.Y <= button.AbsoluteSize.Y then
				return true, index
			end
		end
		return true, nil
	end

	-- the square with this number; without a number, the one a tool put away would land in
	function panel.square(index)
		local c = cells[index or math.min(tools + (if from then 0 else 1), #cells)]
		return c and c.spot
	end
	function panel.indexOf(button)
		for index, c in cells do
			if c.button == button then
				return index, index <= tools
			end
		end
		return nil
	end

	-- show what a carried tool is doing: taken from square a, landing in square b (true: in the next free one)
	function panel.show(a, b)
		from = a
		over = if b == true then math.min(tools + (if a then 0 else 1), #cells) else b
		for index in cells do
			paint(index)
		end
	end

	-- a click without a drag: the tool wiggles and the line above says what to do
	function panel.nudge(index)
		local c = cells[index]
		if not c then
			return
		end
		hint.TextColor3 = C.leaf
		task.spawn(function()
			for _, turn in { 9, -9, 6, -4, 0 } do
				Theme.tween(c.spot, 0.06, { Rotation = turn })
				task.wait(0.06)
			end
			task.wait(0.7)
			Theme.tween(hint, 0.3, { TextColor3 = C.pale })
		end)
	end

	function panel.toggle()
		frame.Visible = not frame.Visible
		if frame.Visible then
			drawn = ""
			panel.refresh()
			pop.Scale = 0.9
			Theme.tween(pop, 0.16, { Scale = 1 }, Enum.EasingStyle.Back)
			-- a gamepad starts on the first square, so it can move around with the stick or the D-pad
			if onPad() then
				GuiService.SelectedObject = grid:FindFirstChild("Square1")
			end
		else
			GuiService.SelectedObject = nil
		end
		onToggle()
	end

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			grid.ScrollingEnabled = true
		end
	end)
	close.Activated:Connect(panel.toggle)
	return panel
end

return BagPanel
