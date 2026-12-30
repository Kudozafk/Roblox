-- GamepadMenus (2026-12-29, full game test): the game's menus with a controller.
--   On the title screen and in every open panel the cursor starts on the first button; the stick or D-pad moves it and A
--   presses it. B closes the panel. D-pad left opens the Menu (map, statistics, settings, shop), shown on its button.
-- GameUI tags its open panel "OpenPanel" and listens to PlayerGui.UIEvents (Open, Close). The backpack does all this itself.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local MENU = Enum.KeyCode.DPadLeft
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local mine = nil -- the button this script put the cursor on

local function onGamepad()
	return UserInputService:GetLastInputType().Name:find("Gamepad", 1, true) ~= nil
end
local function shown(object, top)
	while object and object ~= top do
		if object:IsA("GuiObject") and not object.Visible then
			return false
		end
		object = object.Parent
	end
	return true
end
-- the panel a controller works in now: an open panel, the scarab menu or the title screen
local function place()
	for _, wrap in CollectionService:GetTagged("OpenPanel") do
		if wrap.Visible and wrap:IsDescendantOf(playerGui) then
			return wrap, true
		end
	end
	local scarabs = playerGui:FindFirstChild("ScarabMenu")
	if scarabs and scarabs:IsA("ScreenGui") and scarabs.Enabled then
		return scarabs, false
	end
	local title = playerGui:FindFirstChild("TitleScreen")
	if title and title.Enabled then
		return title:FindFirstChild("Buttons", true) or title, false
	end
	return nil, false
end
local function words(button)
	local label = if button:IsA("TextButton") and button.Text ~= "" then button else button:FindFirstChildWhichIsA("TextLabel", true)
	return if label then label.Text else ""
end
-- the top left button; the red X only when there is nothing else
local function firstButton(where)
	local best, bestAt, cross = nil, math.huge, nil
	for _, button in where:GetDescendants() do
		if button:IsA("GuiButton") and button.Selectable and button.AbsoluteSize.X > 20 and button.AbsoluteSize.Y > 20 and shown(button, where) and button.AbsoluteSize.Y < 400 then
			if words(button):upper() == "X" then
				cross = cross or button
			else
				local at = math.floor(button.AbsolutePosition.Y / 20) * 10000 + button.AbsolutePosition.X
				if at < bestAt then
					best, bestAt = button, at
				end
			end
		end
	end
	return best or cross
end

local hint = nil
local function showHint(on)
	local button = playerGui:FindFirstChild("MenuButton", true)
	if on and button and (not hint or hint.Parent ~= button) then
		hint = Instance.new("ImageLabel")
		hint.Name = "PadHint"
		hint.BackgroundTransparency = 1
		hint.Image = UserInputService:GetImageForKeyCode(MENU)
		hint.AnchorPoint = Vector2.new(0.5, 0)
		hint.Position = UDim2.new(0.5, 0, 1, 4)
		hint.Size = UDim2.fromScale(0.62, 0.62)
		hint.ZIndex = 10
		hint.Parent = button
	end
	if hint then
		hint.Visible = on
	end
end

local function look()
	local pad = onGamepad()
	showHint(pad)
	local selected = GuiService.SelectedObject
	local where = place()
	if pad and where then
		if not selected or not selected:IsDescendantOf(where) or not shown(selected, where) then
			mine = firstButton(where)
			GuiService.SelectedObject = mine
		else
			mine = selected
		end
	elseif mine then
		if selected == mine then
			GuiService.SelectedObject = nil
		end
		mine = nil
	end
end

UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode ~= Enum.KeyCode.ButtonB and input.KeyCode ~= MENU then
		return
	end
	local events = playerGui:FindFirstChild("UIEvents")
	local where, panel = place()
	if input.KeyCode == Enum.KeyCode.ButtonB then
		local close = events and events:FindFirstChild("Close")
		if panel and close then
			close:Fire()
			task.defer(look)
		end
	elseif not where and not GuiService.SelectedObject and player:GetAttribute("InIntro") ~= true and player:GetAttribute("OnTitle") ~= true then
		local open = events and events:FindFirstChild("Open")
		if open then
			open:Fire("Menu")
			task.defer(look)
		end
	end
end)
UserInputService.LastInputTypeChanged:Connect(look)
CollectionService:GetInstanceAddedSignal("OpenPanel"):Connect(function()
	task.wait(0.1) -- its lists are laid out
	look()
end)
CollectionService:GetInstanceRemovedSignal("OpenPanel"):Connect(function()
	task.defer(look)
end)
while true do
	look()
	task.wait(0.4)
end
