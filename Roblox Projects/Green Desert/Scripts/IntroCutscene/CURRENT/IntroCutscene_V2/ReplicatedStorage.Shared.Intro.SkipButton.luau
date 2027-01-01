-- SkipButton: the Skip button of the intro and the outro (2027-01-01, owner: "add the skip buttons to both the intro and outro at
-- the 10 second mark"). IntroClient and OutroClient each make one on their own screen; when it appears: IntroConfig / OutroConfig
-- SkipAt. The server (IntroServer, OutroServer) counts a skip as seen. Click, tap, or B on a controller.
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local SkipButton = {}

function SkipButton.new(gui, at)
	local self = { asked = false, shown = false }

	-- right edge 64 px in: clear of a phone's notch (the films' screens ignore the safe area)
	local button = Instance.new("TextButton")
	button.Name = "Skip"
	button.AnchorPoint, button.Position, button.Size = Vector2.new(1, 0), UDim2.new(1, -64, 0, 10), UDim2.fromOffset(120, 46)
	button.BackgroundColor3, button.BackgroundTransparency = Color3.fromRGB(20, 26, 20), 0.25
	button.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json")
	button.Text, button.TextSize, button.TextColor3 = "Skip", 24, Color3.fromRGB(255, 244, 220)
	button.ZIndex, button.Visible = 6, false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = button
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode, edge.Color, edge.Thickness, edge.Transparency = Enum.ApplyStrokeMode.Border, Color3.fromRGB(255, 244, 220), 2, 0.4
	edge.Parent = button
	local pad = Instance.new("ImageLabel") -- the controller's own picture of B
	pad.Name, pad.BackgroundTransparency, pad.ZIndex, pad.Visible = "Pad", 1, 7, false
	pad.AnchorPoint, pad.Position, pad.Size = Vector2.new(0, 0.5), UDim2.new(0, 10, 0.5, 0), UDim2.fromOffset(28, 28)
	pad.Parent = button
	button.Parent = gui

	local function dress()
		local gamepad = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
		if gamepad then
			pad.Image = UserInputService:GetImageForKeyCode(Enum.KeyCode.ButtonB)
		end
		pad.Visible = gamepad
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(dress)
	dress()

	button.Activated:Connect(function()
		if self.shown then
			self.asked = true
		end
	end)

	-- every frame of the film: t seconds in
	function self.update(t)
		if t < at then
			return
		end
		if not self.shown then
			self.shown = true
			button.Visible = true
			button.BackgroundTransparency, button.TextTransparency, edge.Transparency = 1, 1, 1
			TweenService:Create(button, TweenInfo.new(0.5), { BackgroundTransparency = 0.25, TextTransparency = 0 }):Play()
			TweenService:Create(edge, TweenInfo.new(0.5), { Transparency = 0.4 }):Play()
		end
		-- a mouse must be free to reach it (first person locks it to the middle); the film's lock puts the icon back
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	end

	-- the films swallow every key, so their lock hands each one over first
	function self.key(state, input)
		if self.shown and state == Enum.UserInputState.Begin and input.KeyCode == Enum.KeyCode.ButtonB then
			self.asked = true
		end
	end

	function self.reset()
		self.asked, self.shown = false, false
		button.Visible = false
	end

	return self
end

return SkipButton
