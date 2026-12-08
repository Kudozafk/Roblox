local Players = game:GetService("Players")

local Config = require(script.Parent.Config)
local Look = require(script.Parent.Look)
local Picture = require(script.Parent.Picture)

-- (2026-12-06) wider, and it lists every tool too (in the hotbar or in the bag): tap to move it in or out
local PANEL_SIZE = UDim2.fromOffset(420, 340)
local PANEL_AT = UDim2.fromScale(0.5, 0.45)
local CELL = 72
local CELL_GAP = 8
local HEAD = 36
local PAD = 10
local CORNER_TEXT = UDim2.fromOffset(30, 14)

local BagPanel = {}
local player = Players.LocalPlayer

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

local function titleText()
	local max = player:GetAttribute("InventoryMax")
	return if max then `Backpack  {player:GetAttribute("InventoryUsed") or 0} / {max}` else "Backpack"
end

local function drawTool(look, grid, entry, order, tools)
	local tool = entry.tool
	local button = Look.card(look, "TextButton", { Name = "Tool_" .. tool.Name, Text = "", AutoButtonColor = false, LayoutOrder = order }, grid)
	Picture.draw(look, button, tool.Name, tool:GetAttribute("Item"), tool)
	Look.text(look, { Name = "Label", Text = tool.ToolTip ~= "" and tool.ToolTip or tool.Name, TextSize = 10, TextColor3 = look.muted, Size = UDim2.new(1, -8, 0, 12), Position = UDim2.fromOffset(4, 3), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, button)
	Look.text(look, { Name = "Where", Text = if entry.inBar then "Hotbar" else "Bag", TextSize = 11, TextColor3 = if entry.inBar then look.accent else look.text, Size = UDim2.new(1, -8, 0, 14), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, -3), TextXAlignment = Enum.TextXAlignment.Left }, button)
	Look.setHeld(look, button, entry.held)
	button.Activated:Connect(function()
		tools.move(tool)
	end)
end

local function drawCell(look, grid, id, onPick)
	local button = Look.card(look, "TextButton", { Name = id, Text = "", AutoButtonColor = false, LayoutOrder = 1000 }, grid)
	Picture.draw(look, button, id, id, nil)
	Look.text(look, { Name = "Label", Text = id, TextSize = 11, TextColor3 = look.muted, Size = UDim2.new(1, -8, 0, 12), Position = UDim2.fromOffset(4, 3), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, button)
	Look.text(look, { Name = "Count", Text = "x" .. player:GetAttribute("Item_" .. id), TextSize = 12, Size = CORNER_TEXT, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4, 1, -3), TextXAlignment = Enum.TextXAlignment.Right }, button)
	button.Activated:Connect(function()
		onPick(id)
	end)
end

function BagPanel.new(look, screen, onPick, onToggle, tools)
	local frame = Look.card(look, "Frame", { Name = "Panel", Visible = false, Size = PANEL_SIZE, AnchorPoint = Vector2.new(0.5, 0.5), Position = PANEL_AT }, screen)
	local title = Look.text(look, { Name = "Title", TextSize = 18, Size = UDim2.new(1, -2 * PAD - HEAD, 0, HEAD), Position = UDim2.fromOffset(PAD, 0), TextXAlignment = Enum.TextXAlignment.Left }, frame)
	local empty = Look.text(look, { Name = "Empty", Text = "Nothing yet: pick something up", TextSize = 14, TextColor3 = look.muted, Size = UDim2.new(1, 0, 1, -HEAD), Position = UDim2.fromOffset(0, HEAD) }, frame)
	local close = Look.card(look, "TextButton", { Name = "Close", Text = "X", TextColor3 = look.text, TextSize = 16, Size = UDim2.fromOffset(HEAD - 8, HEAD - 8), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4) }, frame)
	local grid = Look.new("ScrollingFrame", { Name = "Grid", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, -2 * PAD, 1, -HEAD - PAD), Position = UDim2.fromOffset(PAD, HEAD), AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollBarThickness = 4 }, frame)
	Look.new("UIGridLayout", { CellSize = UDim2.fromOffset(CELL, CELL), CellPadding = UDim2.fromOffset(CELL_GAP, CELL_GAP), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	local panel = {}

	function panel.isOpen()
		return frame.Visible
	end

	function panel.refresh()
		local ids = heldIds()
		local list = if tools then tools.list() else {}
		title.Text = titleText() .. (if #list > 0 then "  (tap a tool: hotbar / bag)" else "")
		empty.Visible = #ids == 0 and #list == 0
		for _, child in grid:GetChildren() do
			if child:IsA("GuiButton") then
				child:Destroy()
			end
		end
		local shownTool = {}
		for index, entry in list do
			shownTool[entry.tool:GetAttribute("Item") or ""] = true
			drawTool(look, grid, entry, index, tools)
		end
		for _, id in ids do
			if not shownTool[id] then -- an item that is a tool is shown once, as the tool
				drawCell(look, grid, id, onPick)
			end
		end
	end

	function panel.toggle()
		frame.Visible = not frame.Visible
		if frame.Visible then
			panel.refresh()
		end
		onToggle()
	end

	close.Activated:Connect(panel.toggle)
	return panel
end

return BagPanel
