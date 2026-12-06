local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Kits.Items.Config)
local Shared = require(script.Parent.Shared)

local BAR_SIZE = Vector3.new(0.4, 0.4, 3.5)
local BAR_HOLD = 0.5
local BLOCK_SIZE = Vector3.new(0.9, 0.9, 0.9)
local BAR_COLOR = Color3.fromRGB(190, 195, 205)
local BLOCK_COLOR = Color3.fromRGB(240, 140, 60)
local HOLD_SHARE = 0.3
local OFF_LINE = 0.05

local Tools = {}

function Tools.isTicket(item)
	return item.gun ~= nil or item.melee ~= nil
end

function Tools.giveTicket(player, item)
	if item.gun then
		Shared.kit("Guns").give(player, item.gun)
	else
		Shared.kit("Melee").give(player, item.melee)
	end
end

function Tools.gripModule()
	local shared = ReplicatedStorage:FindFirstChild("Shared")
	return shared and shared:FindFirstChild("GripUtil")
end

local function longest(part)
	return math.max(part.Size.X, part.Size.Y, part.Size.Z)
end

local function lineOf(part)
	local size = part.Size
	if size.Y >= size.X and size.Y >= size.Z then
		return part.CFrame.UpVector
	end
	return if size.X >= size.Z then part.CFrame.RightVector else part.CFrame.LookVector
end

local function reachAlong(part, line)
	local half = part.Size / 2
	local frame = part.CFrame
	return math.abs(frame.RightVector:Dot(line)) * half.X + math.abs(frame.UpVector:Dot(line)) * half.Y + math.abs(frame.LookVector:Dot(line)) * half.Z
end

local function across(up)
	local guess = if math.abs(up.Y) < 0.9 then Vector3.yAxis else Vector3.zAxis
	return (guess - up * guess:Dot(up)).Unit
end

local function holdOf(handle, parts)
	local shaft = parts[1]
	for _, part in parts do
		shaft = if longest(part) > longest(shaft) then part else shaft
	end
	local up, origin = lineOf(shaft), shaft.Position
	local lean, low, high, out = 0, math.huge, -math.huge, Vector3.zero
	for _, part in parts do
		local away = part.Position - origin
		local along = away:Dot(up)
		local side = away - up * along
		lean += if part == shaft then 0 else along * part.Size.X * part.Size.Y * part.Size.Z
		out = if side.Magnitude > out.Magnitude then side else out
		low = math.min(low, along - reachAlong(part, up))
		high = math.max(high, along + reachAlong(part, up))
	end
	if lean < 0 then
		up, low, high = -up, -high, -low
	end
	local back = -(if out.Magnitude > OFF_LINE then out.Unit else across(up))
	local at = origin + up * (low + HOLD_SHARE * (high - low))
	return handle.CFrame:ToObjectSpace(CFrame.fromMatrix(at, up:Cross(back), up, back))
end

local function fromTemplate(template, item)
	local copy = template:Clone()
	local tool = copy
	if not copy:IsA("Tool") then
		tool = Instance.new("Tool")
		for name, value in template:GetAttributes() do
			tool:SetAttribute(name, value)
		end
		copy.Parent = tool
	end
	local parts = Shared.partsOf(tool)
	local handle = tool:FindFirstChild("Handle", true) or (copy:IsA("Model") and copy.PrimaryPart) or parts[1]
	handle.Name = "Handle"
	for _, part in parts do
		part.Anchored = false
		part.CanCollide = false
		part.Massless = part ~= handle
		if part ~= handle then
			local joint = Instance.new("WeldConstraint")
			joint.Part0 = handle
			joint.Part1 = part
			joint.Parent = part
		end
	end
	handle.Parent = tool
	if item.grip then
		tool.Grip = require(Tools.gripModule()).buildGrip(handle, item.grip, item.flip == true)
	elseif item.upright then
		local at = handle.Position - Vector3.yAxis * (handle.Size.Y * 0.15)
		tool.Grip = handle.CFrame:ToObjectSpace(CFrame.fromMatrix(at, Vector3.xAxis, Vector3.yAxis, Vector3.zAxis))
	elseif not copy:IsA("Tool") then
		tool.Grip = holdOf(handle, parts)
	end
	return tool
end

local function plainTool(item)
	local tool = Instance.new("Tool")
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.CanCollide = false
	handle.Parent = tool
	if item.use then
		handle.Size = BLOCK_SIZE
		handle.Color = Shared.paletteColor("Accent", BLOCK_COLOR)
		return tool
	end
	handle.Size = BAR_SIZE
	handle.Color = Shared.paletteColor("Light", BAR_COLOR)
	local tip = Instance.new("Attachment")
	tip.Name = "Tip"
	tip.Position = Vector3.new(0, 0, -BAR_SIZE.Z / 2)
	tip.Parent = handle
	tool.Grip = CFrame.new(0, 0, BAR_SIZE.Z / 2 - BAR_HOLD)
	return tool
end

function Tools.build(id)
	local item = Config.Items[id]
	local template = item.template and Shared.templateNamed(item.template)
	local tool = if template then fromTemplate(template, item) else plainTool(item)
	if not template then
		Shared.placeholder(tool, `Items.{id}.template`, item.template)
	end
	tool.Name = id
	tool.CanBeDropped = false
	tool:SetAttribute("Item", id)
	return tool
end

local function toolIn(place, id)
	for _, tool in if place then place:GetChildren() else {} do
		if tool:IsA("Tool") and tool:GetAttribute("Item") == id then
			return tool
		end
	end
	return nil
end

function Tools.find(player, id)
	return toolIn(player.Character, id) or toolIn(player:FindFirstChildOfClass("Backpack"), id)
end

function Tools.sync(player, id, count)
	if not Config.Items[id].tool then
		return
	end
	local tool = Tools.find(player, id)
	if count <= 0 then
		if tool then
			tool:Destroy()
		end
		return
	end
	local humanoid = Shared.bodyOf(player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if tool or not humanoid or not backpack then
		return
	end
	tool = Tools.build(id)
	tool.Parent = backpack
	if not player.Character:FindFirstChildOfClass("Tool") then
		humanoid:EquipTool(tool)
	end
end

return Tools
