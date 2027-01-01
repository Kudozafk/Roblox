-- HudLayout (2026-12-09, owner: "I'll allow resize or move of the HUD, but only on mobile")
-- Touch-only HUD editor. Menu > "Edit HUD" fires PlayerGui.UIEvents.EditHud. Each HUD group gets a drag handle; the toolbar
-- has Smaller / Bigger / Reset / Done. The layout is the player attribute HudLayout (JSON), read by GameUI and the Items
-- hotbar; Done sends it to ServerScriptService.HudLayoutStore (DataStore) so it is kept between visits.
--   { sz = 0.8..1.25, o = { Top|Nav|Coins|Progress|Water = { dx, dy } (design px), Hotbar = { dx, dy } (screen px) } }
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local function mobileHud()
	return (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) or player:GetAttribute("ForceMobileHud") == true
end

local GROUPS = {
	{ id = "Top", label = "Buttons", gui = "GameHUD", members = { "SettingsButton", "StatsButton", "MapButton", "MenuButton", "CameraButton" } },
	{ id = "Nav", label = "Shop", gui = "GameHUD", members = { "ShopButton", "CollectionButton", "AchievementsButton", "NavArrow" } },
	{ id = "Coins", label = "Coins", gui = "GameHUD", members = { "CoinPill" } },
	{ id = "Progress", label = "Progress", gui = "GameHUD", members = { "DesertGreenBar" } },
	{ id = "Water", label = "Water", gui = "GameHUD", members = { "WaterCard" } },
	{ id = "Hotbar", label = "Hotbar", gui = "ItemsHotbar", members = { "Bar", "Bag", "Use" } },
}
local LIMIT = 2500

local layout = { sz = 1, o = {} }
local function loadLayout()
	layout = { sz = 1, o = {} }
	local raw = player:GetAttribute("HudLayout")
	if type(raw) == "string" and raw ~= "" then
		local ok, data = pcall(function()
			return HttpService:JSONDecode(raw)
		end)
		if ok and type(data) == "table" then
			layout.sz = math.clamp(tonumber(data.sz) or 1, 0.8, 1.25)
			if type(data.o) == "table" then
				for key, v in data.o do
					if type(v) == "table" then
						layout.o[key] = { tonumber(v[1]) or 0, tonumber(v[2]) or 0 }
					end
				end
			end
		end
	end
end

local function publish()
	player:SetAttribute("HudLayout", HttpService:JSONEncode(layout))
end

local editor -- the open editor's state

local function memberObjects(group)
	local gui = playerGui:FindFirstChild(group.gui)
	if not gui then
		return {}
	end
	local base = if group.gui == "GameHUD" then gui:FindFirstChild("Root") else gui:FindFirstChild("Holder")
	local list = {}
	for _, name in group.members do
		local obj = base and base:FindFirstChild(name)
		if obj and obj:IsA("GuiObject") and obj.Visible then
			table.insert(list, obj)
		end
	end
	return list
end

local function designScale()
	local gui = playerGui:FindFirstChild("GameHUD")
	local root = gui and gui:FindFirstChild("Root")
	local ui = root and root:FindFirstChildOfClass("UIScale")
	return if ui then ui.Scale else 1
end

local function close()
	if not editor then
		return
	end
	editor.connection:Disconnect()
	editor.gui:Destroy()
	editor = nil
	local remote = ReplicatedStorage:FindFirstChild("HudLayoutSave")
	if remote then
		remote:FireServer(HttpService:JSONEncode(layout))
	end
end

local function open()
	if editor or not mobileHud() then
		return
	end
	loadLayout()
	local gui = Instance.new("ScreenGui")
	gui.Name = "HudEdit"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 100
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.Parent = playerGui

	local root = Instance.new("Frame")
	root.Name = "Root"
	root.BackgroundColor3 = Color3.new(0, 0, 0)
	root.BackgroundTransparency = 0.7
	root.BorderSizePixel = 0
	root.Size = UDim2.fromScale(1, 1)
	root.Parent = gui

	local handles = {}
	for _, group in GROUPS do
		local h = Instance.new("TextButton")
		h.Name = group.id
		h.AutoButtonColor = false
		h.Text = group.label
		h.TextSize = 16
		h.Font = Enum.Font.GothamBold
		h.TextColor3 = Color3.new(1, 1, 1)
		h.TextStrokeTransparency = 0.4
		h.BackgroundColor3 = Color3.fromRGB(70, 160, 255)
		h.BackgroundTransparency = 0.6
		h.BorderSizePixel = 0
		h.Parent = root
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(120, 200, 255)
		stroke.Thickness = 2
		stroke.Parent = h
		handles[group.id] = h

		h.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
				return
			end
			local startPos = input.Position
			local start = layout.o[group.id] or { 0, 0 }
			local sx, sy = start[1], start[2]
			local k = if group.id == "Hotbar" then 1 else designScale()
			-- keep the whole group on screen: limit how far it may move from where it is now
			local rootSize = root.AbsoluteSize
			local hp, hs = h.AbsolutePosition - root.AbsolutePosition, h.AbsoluteSize
			local minDx, maxDx = -hp.X, rootSize.X - (hp.X + hs.X)
			local minDy, maxDy = -hp.Y, rootSize.Y - (hp.Y + hs.Y)
			local move
			move = UserInputService.InputChanged:Connect(function(change)
				if change.UserInputType == Enum.UserInputType.Touch or change.UserInputType == Enum.UserInputType.MouseMovement then
					local dx = math.clamp(change.Position.X - startPos.X, minDx, maxDx) / k
					local dy = math.clamp(change.Position.Y - startPos.Y, minDy, maxDy) / k
					layout.o[group.id] = { math.clamp(math.floor(sx + dx), -LIMIT, LIMIT), math.clamp(math.floor(sy + dy), -LIMIT, LIMIT) }
					publish()
				end
			end)
			local finish
			finish = UserInputService.InputEnded:Connect(function(ended)
				if ended.UserInputType == input.UserInputType then
					move:Disconnect()
					finish:Disconnect()
				end
			end)
		end)
	end

	-- toolbar
	local bar = Instance.new("Frame")
	bar.Name = "Toolbar"
	bar.AnchorPoint = Vector2.new(0.5, 0.5)
	bar.Position = UDim2.fromScale(0.5, 0.45)
	bar.Size = UDim2.fromOffset(360, 56)
	bar.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
	bar.BorderSizePixel = 0
	bar.ZIndex = 10
	bar.Parent = root
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = bar
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.Padding = UDim.new(0, 6)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Parent = bar

	local function button(text, onTap)
		local b = Instance.new("TextButton")
		b.Text = text
		b.TextSize = 16
		b.Font = Enum.Font.GothamBold
		b.TextColor3 = Color3.new(1, 1, 1)
		b.BackgroundColor3 = Color3.fromRGB(60, 120, 200)
		b.Size = UDim2.fromOffset(80, 44)
		b.ZIndex = 11
		b.Parent = bar
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 8)
		c.Parent = b
		b.Activated:Connect(onTap)
		return b
	end
	button("Smaller", function()
		layout.sz = math.clamp(math.floor((layout.sz - 0.1) * 100 + 0.5) / 100, 0.8, 1.25)
		publish()
	end)
	button("Bigger", function()
		layout.sz = math.clamp(math.floor((layout.sz + 0.1) * 100 + 0.5) / 100, 0.8, 1.25)
		publish()
	end)
	button("Reset", function()
		layout = { sz = 1, o = {} }
		publish()
	end)
	button("Done", close)

	-- keep the handles on top of their groups (the groups move while dragging)
	local connection = RunService.RenderStepped:Connect(function()
		for _, group in GROUPS do
			local h = handles[group.id]
			local objs = memberObjects(group)
			if #objs == 0 then
				h.Visible = false
			else
				local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
				for _, o in objs do
					local p, s = o.AbsolutePosition, o.AbsoluteSize
					minX, minY = math.min(minX, p.X), math.min(minY, p.Y)
					maxX, maxY = math.max(maxX, p.X + s.X), math.max(maxY, p.Y + s.Y)
				end
				local origin = root.AbsolutePosition
				h.Visible = true
				h.Position = UDim2.fromOffset(minX - origin.X, minY - origin.Y)
				h.Size = UDim2.fromOffset(math.max(maxX - minX, 44), math.max(maxY - minY, 44))
			end
		end
	end)

	editor = { gui = gui, connection = connection }
end

player:GetAttributeChangedSignal("ForceMobileHud"):Connect(function()
	if not mobileHud() then
		close()
	end
end)

local events = playerGui:WaitForChild("UIEvents")
local editHud = events:WaitForChild("EditHud", 30)
if editHud then
	editHud.Event:Connect(open)
end
