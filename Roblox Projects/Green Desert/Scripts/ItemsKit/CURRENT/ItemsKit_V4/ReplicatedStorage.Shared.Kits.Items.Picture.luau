local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(script.Parent.Config)
local Look = require(script.Parent.Look)
local ItemIcons = require(ReplicatedStorage.Shared:WaitForChild("ItemIcons")) -- (2026-12-26) the drawn picture of each tool

local VIEW_FIELD = 30
local VIEW_FROM = Vector3.new(1, 0.7, 1).Unit
local VIEW_ROOM = 1.15
local INSET = UDim2.fromScale(0.8, 0.8)
local ICON_INSET = UDim2.fromScale(0.9, 0.9)
local MIDDLE = UDim2.fromScale(0.5, 0.5)
local CENTRED = Vector2.new(0.5, 0.5)

local Picture = {}

local function templateOf(id)
	local item = Config.Items[id]
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local models = assets and assets:FindFirstChild("Models")
	return item and item.template and models and models:FindFirstChild(item.template)
end

local function modelOf(source)
	local copy = source:Clone()
	if copy:IsA("Model") then
		return copy
	end
	local model = Instance.new("Model")
	for _, child in copy:GetChildren() do
		child.Parent = model
	end
	return model
end

local function hasPart(thing)
	return thing:IsA("BasePart") or thing:FindFirstChildWhichIsA("BasePart", true) ~= nil
end

local function view(source, parent)
	local viewport = Look.new("ViewportFrame", { Name = "Picture", BackgroundTransparency = 1, Size = INSET, Position = MIDDLE, AnchorPoint = CENTRED }, parent)
	local model = modelOf(source)
	model.Parent = viewport
	local box, size = model:GetBoundingBox()
	local away = size.Magnitude / 2 * VIEW_ROOM / math.tan(math.rad(VIEW_FIELD / 2))
	local camera = Look.new("Camera", { FieldOfView = VIEW_FIELD, CFrame = CFrame.lookAt(box.Position + VIEW_FROM * away, box.Position) }, viewport)
	viewport.CurrentCamera = camera
	return viewport
end

function Picture.draw(look, parent, name, id, tool)
	local item = id and Config.Items[id]
	local icon = if tool then ItemIcons.of(tool) else ItemIcons.image(id)
	if icon then
		return Look.new("ImageLabel", { Name = "Picture", BackgroundTransparency = 1, Image = icon, Size = ICON_INSET, Position = MIDDLE, AnchorPoint = CENTRED, ScaleType = Enum.ScaleType.Fit }, parent)
	end
	local image = (item and item.icon) or (tool and tool.TextureId ~= "" and tool.TextureId)
	if image then
		return Look.new("ImageLabel", { Name = "Picture", BackgroundTransparency = 1, Image = image, Size = INSET, Position = MIDDLE, AnchorPoint = CENTRED, ScaleType = Enum.ScaleType.Fit }, parent)
	end
	local source = if tool and hasPart(tool) then tool else id and templateOf(id)
	if source then
		return view(source, parent)
	end
	return Look.text(look, { Name = "Picture", Text = name, TextScaled = true, Size = INSET, Position = MIDDLE, AnchorPoint = CENTRED }, parent)
end

return Picture
