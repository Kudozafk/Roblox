local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PLAIN = {
	font = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold),
	panel = Color3.fromRGB(24, 26, 32),
	panelTransparency = 0.25,
	text = Color3.fromRGB(240, 240, 245),
	muted = Color3.fromRGB(165, 170, 182),
	edge = Color3.fromRGB(255, 255, 255),
	edgeTransparency = 0.85,
	accent = Color3.fromRGB(255, 196, 70),
	corner = 10,
}
local HELD_EDGE = 3

local Look = {}

local function token(tokens, name)
	local value = tokens[name]
	if value == nil then
		return PLAIN[name]
	end
	local kind = typeof(value)
	local fits = kind == typeof(PLAIN[name]) or (name == "font" and kind == "EnumItem") or (name == "corner" and kind == "UDim")
	if not fits then
		error(`Items: ReplicatedStorage.Shared.UILook.{name} is a {kind}, and the hotbar needs a {typeof(PLAIN[name])}`, 0)
	end
	return value
end

local function setFont(look, thing)
	if typeof(look.font) == "EnumItem" then
		thing.Font = look.font
	else
		thing.FontFace = look.font
	end
end

function Look.read()
	local shared = ReplicatedStorage:FindFirstChild("Shared")
	local module = shared and shared:FindFirstChild("UILook")
	local tokens = if module then require(module) else {}
	local look = {}
	for name in PLAIN do
		look[name] = token(tokens, name)
	end
	return look
end

function Look.new(class, props, parent)
	local thing = Instance.new(class)
	for key, value in props do
		thing[key] = value
	end
	thing.Parent = parent
	return thing
end

function Look.card(look, class, props, parent)
	local card = Look.new(class, props, parent)
	card.BackgroundColor3 = look.panel
	card.BackgroundTransparency = look.panelTransparency
	card.BorderSizePixel = 0
	if card:IsA("TextButton") then
		setFont(look, card)
	end
	Look.new("UICorner", { CornerRadius = if typeof(look.corner) == "UDim" then look.corner else UDim.new(0, look.corner) }, card)
	Look.new("UIStroke", { Name = "Edge", ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = look.edge, Transparency = look.edgeTransparency }, card)
	return card
end

function Look.setHeld(look, card, held)
	local edge = card.Edge
	edge.Color = if held then look.accent else look.edge
	edge.Transparency = if held then 0 else look.edgeTransparency
	edge.Thickness = if held then HELD_EDGE else 1
end

function Look.text(look, props, parent)
	local label = Look.new("TextLabel", props, parent)
	label.BackgroundTransparency = 1
	label.TextColor3 = props.TextColor3 or look.text
	setFont(look, label)
	return label
end

return Look
