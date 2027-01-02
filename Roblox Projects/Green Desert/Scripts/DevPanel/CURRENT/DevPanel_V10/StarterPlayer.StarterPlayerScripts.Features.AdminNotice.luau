-- Admin announcement banner (2027-01-02). The words come filtered from the server (ServerScriptService.DevPanel).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local remote = RS:WaitForChild("AdminNotice", 60)
if not remote then
	return
end

local showing
remote.OnClientEvent:Connect(function(text)
	if showing then showing:Destroy() end
	local gui = Instance.new("ScreenGui")
	gui.Name = "AdminNoticeGui"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 900
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.new(0.5, 0, 0.14, 0)
	label.Size = UDim2.new(0.6, 0, 0, 0)
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
	label.BackgroundTransparency = 0.15
	label.BorderSizePixel = 0
	label.Font = Enum.Font.GothamBold
	label.TextSize = 18
	label.TextColor3 = Color3.fromRGB(255, 232, 150)
	label.TextWrapped = true
	label.Text = tostring(text)
	local corner = Instance.new("UICorner")
	corner.Parent = label
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 10), UDim.new(0, 10)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
	pad.Parent = label
	label.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	showing = gui
	task.delay(7, function()
		gui:Destroy()
	end)
end)
