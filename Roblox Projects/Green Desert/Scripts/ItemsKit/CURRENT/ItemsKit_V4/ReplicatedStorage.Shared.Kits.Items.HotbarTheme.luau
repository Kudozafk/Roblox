-- HotbarTheme: the hotbar's and the backpack's look (owner's handoff "Restoration Hotbar", 2026-12-26): deep forest green,
-- glowing leaf-green edges, vines at the ends. Pictures and colours live here; Hotbar and BagPanel only place them.
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local function id(n)
	return "rbxassetid://" .. n
end
local rgb = Color3.fromRGB
local Theme = {}

Theme.Images = {
	Panel = id("108651411793737"), Slot = id("92549291514426"), Selected = id("117990608168225"), Empty = id("92907475151166"), Vine = id("81379236121116"),
}
Theme.Sounds = { Lift = id("70723157812146"), Drop = id("83914963838304") }
Theme.Colors = {
	ink = rgb(4, 26, 14), panel = rgb(8, 40, 24), edge = rgb(72, 184, 62), leaf = rgb(134, 232, 74), pale = rgb(232, 255, 214),
	white = rgb(255, 255, 255), water = rgb(38, 186, 255), waterDeep = rgb(10, 118, 230), low = rgb(255, 178, 60), dry = rgb(255, 92, 72),
}
Theme.Font = Font.new("rbxasset://fonts/families/FredokaOne.json")
local C = Theme.Colors
-- the slot pictures have room for their glow around the square: 320 px drawn, 256 px of it the square
local TILE = 320 / 256

function Theme.new(class, props, parent)
	local thing = Instance.new(class)
	for key, value in props do
		thing[key] = value
	end
	thing.Parent = parent
	return thing
end
local new = Theme.new

function Theme.text(parent, props)
	local label = new("TextLabel", {
		BackgroundTransparency = 1, FontFace = Theme.Font, TextColor3 = C.white, Text = "", TextSize = 14, BorderSizePixel = 0,
	}, nil)
	for key, value in props do
		label[key] = value
	end
	new("UIStroke", { Color = C.ink, Thickness = 1.6, Transparency = 0.1 }, label)
	label.Parent = parent
	return label
end

-- a green panel that keeps its corners at any size. The picture's own soft edge hangs 28 px outside the frame.
function Theme.panel(parent, props)
	local back = new("ImageLabel", {
		Name = "Back", BackgroundTransparency = 1, Image = Theme.Images.Panel, ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(96, 96, 160, 160),
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 0,
	}, parent)
	for key, value in props or {} do
		back[key] = value
	end
	return back
end
function Theme.fitPanel(back, scale)
	back.SliceScale = scale
	local hang = math.floor(2 * 28 * scale + 0.5)
	back.Size = UDim2.new(1, hang, 1, hang)
end

function Theme.tile(parent)
	return new("ImageLabel", {
		Name = "Tile", BackgroundTransparency = 1, Image = Theme.Images.Slot, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(TILE, TILE), ZIndex = 1,
	}, parent)
end

function Theme.tween(thing, seconds, goal, style, direction)
	local t = TweenService:Create(thing, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end

-- how see-through a picture is, whatever kind it is (drawn icon, 3D view or a name)
function Theme.fade(picture, amount)
	if not picture then
		return
	elseif picture:IsA("TextLabel") then
		picture.TextTransparency = amount
	else
		picture.ImageTransparency = amount
	end
end

-- the hotbar's own little sounds; they follow the player's Effects volume (the SoundGroup of GameUI)
function Theme.sound(name)
	local sound = SoundService:FindFirstChild("Hotbar" .. name)
	if not sound then
		sound = new("Sound", { Name = "Hotbar" .. name, SoundId = Theme.Sounds[name], Volume = 0.45 }, SoundService)
	end
	sound.SoundGroup = SoundService:FindFirstChild("Effects")
	sound:Play()
end

-- a small push when it is pressed, on any device; rest() is the size it goes back to
function Theme.press(button, scale, rest)
	button.MouseButton1Down:Connect(function()
		Theme.tween(scale, 0.07, { Scale = rest() * 0.92 })
	end)
	local function back()
		Theme.tween(scale, 0.12, { Scale = rest() })
	end
	button.MouseButton1Up:Connect(back)
	button.MouseLeave:Connect(back)
end

return Theme
