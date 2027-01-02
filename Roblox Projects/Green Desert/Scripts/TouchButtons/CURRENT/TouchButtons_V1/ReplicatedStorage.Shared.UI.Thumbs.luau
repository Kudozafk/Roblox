-- Thumbs (2027-01-02, owner: "make sure huds are visible not cluttered ... and every tool works on mobile"): every round button a phone or
-- tablet player uses a tool with. They all live in one ScreenGui (ThumbPads) and stand on one grid, measured from Roblox's jump button and
-- the hotbar as they really are on this screen, so none of them hides behind the hotbar or lies on another button.
--   Thumbs.on()        true when this screen is played with thumbs
--   Thumbs.pad(spec)   makes a button. spec: { name, text, color, col, row, scale, down = function(), up = function(lifted) }
--                      col 0 = on the jump button's own place (for what switches jumping off); col 1 = above it, 2 and 3 to its left;
--                      row 1 = the lowest row, 2 = over it; scale 1 = the grid's square
--                      up(true): the finger was lifted. up(false): the button went away under the finger
--   pad.wanted         set it: show the button or not    pad.held   a finger is on it
--   pad:say(text, dim, color)
-- A finger that slides while it holds a button turns the view, so one thumb can hold and aim.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Look = require(script.Parent.Parent:WaitForChild("UILook"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local GAP, VINE = 10, 14 -- between buttons; what the hotbar's leaves stick out over it
local TURN = Vector2.new(math.rad(0.55), math.rad(0.4)) -- the view turns this much for a pixel
local Touch, Click = Enum.UserInputType.Touch, Enum.UserInputType.MouseButton1

local Thumbs = {}
local pads = {}
local slid = Vector2.zero

-- a tablet with a keyboard clipped on counts until its keys are used (ForceMobileHud: the HUD's own Studio test switch)
function Thumbs.on()
	return (UserInputService.TouchEnabled and (not UserInputService.KeyboardEnabled or UserInputService.PreferredInput == Enum.PreferredInput.Touch))
		or player:GetAttribute("ForceMobileHud") == true
end

local gui = Instance.new("ScreenGui")
gui.Name = "ThumbPads"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 6 -- over the hotbar (5)
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Enabled = false
gui.Parent = playerGui

-- something else has the screen: a menu, the backpack, the story, a dig
local function free()
	if player:GetAttribute("PanelOpen") == true or player:GetAttribute("BagOpen") == true or player:GetAttribute("OnTitle") == true or player:GetAttribute("InIntro") == true then
		return false
	elseif playerGui:GetAttribute("ArtifactReveal") == true or playerGui:GetAttribute("Digging") == true or not GuiService.TouchControlsEnabled then
		return false
	end
	local title = playerGui:FindFirstChild("TitleScreen")
	return not (title and title:IsA("ScreenGui") and title.Enabled)
end

local function boxOf(thing)
	local at, size = thing.AbsolutePosition - gui.AbsolutePosition, thing.AbsoluteSize
	return at.X, at.Y, size.X, size.Y
end
local function layout()
	local view = gui.AbsoluteSize
	if view.X < 2 then
		return
	end
	local side = math.clamp(view.Y * 0.18, 56, 92)
	-- Roblox's jump button where it is (it keeps its place while it is hidden), or where it would be
	local touchGui = playerGui:FindFirstChild("TouchGui")
	local jump = touchGui and touchGui:FindFirstChild("JumpButton", true)
	local jx, jy, js
	if jump and jump.AbsoluteSize.X > 1 then
		jx, jy, js = boxOf(jump)
	else
		local small = math.min(view.X, view.Y) <= 500
		js = if small then 70 else 120
		jx, jy = view.X - (js * 1.5 - 10), view.Y - (if small then js + 20 else js * 1.75)
	end
	local middle, floor = jx + js / 2, jy - GAP
	-- the hotbar, where the player has put it and as big as it is drawn
	local hotbar = playerGui:FindFirstChild("ItemsHotbar")
	local bar = hotbar and hotbar:FindFirstChild("Bar", true)
	if bar and bar.AbsoluteSize.X > 1 then
		local bx, by, bw = boxOf(bar)
		if bx + bw + VINE > middle - 3 * (side + GAP) and by > view.Y * 0.45 then
			floor = math.min(floor, by - VINE)
		end
	end
	for _, pad in pads do
		local size = side * pad.scale
		if pad.col == 0 then
			pad.button.Size = UDim2.fromOffset(js, js)
			pad.button.Position = UDim2.fromOffset(middle, jy + js / 2)
		else
			pad.button.Size = UDim2.fromOffset(size, size)
			pad.button.Position = UDim2.fromOffset(middle - (pad.col - 1) * (side + GAP), floor - (pad.row - 1) * (side + GAP) - size / 2)
		end
		pad.label.TextSize = math.floor((if pad.col == 0 then js else size) * 0.25)
	end
end

local function release(pad, lifted)
	if pad.finger then
		pad.finger, pad.held = nil, false
		if pad.up then
			pad.up(lifted)
		end
	end
end

function Thumbs.pad(spec)
	local pad = { col = spec.col, row = spec.row or 1, scale = spec.scale or 1, color = spec.color, down = spec.down, up = spec.up, wanted = false, held = false }
	local button = Instance.new("TextButton")
	button.Name = spec.name
	button.Text = ""
	button.AutoButtonColor = false
	button.Selectable = false
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Size = UDim2.fromOffset(70, 70)
	button.BackgroundColor3 = spec.color
	button.BackgroundTransparency = 0.3
	button.Visible = false
	Instance.new("UICorner", button).CornerRadius = UDim.new(1, 0)
	local edge = Instance.new("UIStroke")
	edge.Color, edge.Thickness, edge.Transparency, edge.ApplyStrokeMode = Color3.new(1, 1, 1), 2, 0.2, Enum.ApplyStrokeMode.Border
	edge.Parent = button
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.FontFace = Look.font
	label.TextColor3 = Look.text
	label.Text = spec.text
	label.Size = UDim2.fromScale(1, 1)
	label.Parent = button
	local ink = Instance.new("UIStroke")
	ink.Color, ink.Thickness = Look.stroke, 1.6
	ink.Parent = label
	pad.button, pad.label, pad.edge = button, label, edge
	function pad:say(text, dim, color)
		label.Text = text
		pad.dim = dim == true
		pad.color = color or spec.color
	end
	button.InputBegan:Connect(function(input)
		-- (a finger that only slides onto the button also comes here, with another state)
		if pad.finger or input.UserInputState ~= Enum.UserInputState.Begin or (input.UserInputType ~= Touch and input.UserInputType ~= Click) then
			return
		end
		pad.finger, pad.held, pad.at = input, true, Vector2.new(input.Position.X, input.Position.Y)
		if pad.down then
			pad.down()
		end
	end)
	button.Parent = gui
	table.insert(pads, pad)
	layout()
	return pad
end

UserInputService.InputEnded:Connect(function(input)
	for _, pad in pads do
		if pad.finger == input then
			release(pad, input.UserInputState ~= Enum.UserInputState.Cancel)
		end
	end
end)
UserInputService.InputChanged:Connect(function(input)
	for _, pad in pads do
		if pad.finger and (pad.finger == input or (pad.finger.UserInputType == Click and input.UserInputType == Enum.UserInputType.MouseMovement)) then
			local at = Vector2.new(input.Position.X, input.Position.Y)
			slid += at - pad.at
			pad.at = at
		end
	end
end)

-- Roblox's own camera starts from where the camera looks, so it is turned just before it
RunService:BindToRenderStep("ThumbsTurn", Enum.RenderPriority.Camera.Value - 1, function()
	if slid == Vector2.zero then
		return
	end
	local by = slid * TURN
	slid = Vector2.zero
	local camera = workspace.CurrentCamera
	if camera.CameraType ~= Enum.CameraType.Custom then
		return
	end
	local look = camera.CFrame.LookVector
	local yaw, pitch = math.atan2(-look.X, -look.Z) - by.X, math.asin(math.clamp(look.Y, -1, 1)) - by.Y
	camera.CFrame = CFrame.new(camera.CFrame.Position) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(math.clamp(pitch, math.rad(-78), math.rad(78)), 0, 0)
end)

local clock = 1
RunService.RenderStepped:Connect(function(dt)
	local shown = Thumbs.on() and free()
	if gui.Enabled ~= shown then
		gui.Enabled = shown
		clock = 1
	end
	for _, pad in pads do
		local seen = shown and pad.wanted
		if not seen then
			release(pad, false)
		end
		if pad.button.Visible ~= pad.wanted then
			pad.button.Visible = pad.wanted
			clock = 1
		end
		if seen then
			pad.button.BackgroundColor3 = if pad.dim then Color3.fromRGB(70, 78, 88) else pad.color
			pad.button.BackgroundTransparency = if pad.held then 0.05 else 0.3
			pad.edge.Transparency = if pad.pulse then 0.3 + 0.3 * math.sin(os.clock() * 5) elseif pad.dim then 0.55 else 0.2
			pad.edge.Thickness = if pad.pulse then 4 else 2
		end
	end
	clock += dt
	if shown and clock > 0.15 then
		clock = 0
		layout()
	end
end)

return Thumbs
