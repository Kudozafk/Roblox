local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local PROMPT_REACH = 5
local PROMPT_GAP = 8

local Shared = {
	Events = {},
	folder = nil,
}
local spaced = {}
local placeholders = { count = 0, missing = {} }

function Shared.fail(message)
	error("Items Config: " .. message, 0)
end

local function holderAbove(thing, name, kind)
	local above = thing.Parent
	while above and above ~= workspace do
		if type(above:GetAttribute(name)) == kind then
			return above
		end
		above = above.Parent
	end
	return nil
end

function Shared.attributeOf(thing, tag, name, kind)
	local value = thing:GetAttribute(name)
	if type(value) == kind then
		return value
	end
	local holder = holderAbove(thing, name, kind)
	if holder then
		local where = if holder == thing.Parent then "its parent" else "its ancestor"
		error(`Items: {thing:GetFullName()} has the tag {tag} but no {kind} attribute "{name}"; {where} {holder:GetFullName()} has it: put the tag and the attributes on the same instance`, 0)
	end
	error(`Items: {thing:GetFullName()} needs a {kind} attribute "{name}" (look at its parent too: the tag and the attributes go on the same instance)`, 0)
end

function Shared.kit(name)
	local kits = ServerScriptService:FindFirstChild("Kits")
	local folder = kits and kits:FindFirstChild(name)
	if not folder then
		return nil, nil
	end
	return require(folder[name]), require(ReplicatedStorage.Shared.Kits[name].Config)
end

function Shared.pay(player, stat, amount, from)
	local economy = Shared.kit("Economy")
	if economy then
		economy.earn(player, stat, amount, from)
		return
	end
	player:SetAttribute(stat, player:GetAttribute(stat) + amount)
end

function Shared.tryCharge(player, price)
	local economy = Shared.kit("Economy")
	if economy then
		return economy.trySpend(player, price.stat, price.amount)
	end
	local held = player:GetAttribute(price.stat)
	if held < price.amount then
		return false
	end
	player:SetAttribute(price.stat, held - price.amount)
	return true
end

function Shared.mayUse(player, thing)
	local bases = Shared.kit("Bases")
	return not bases or bases.mayUse(player, thing)
end

function Shared.bodyOf(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 then
		return nil, nil
	end
	return humanoid, root
end

function Shared.placeOf(player)
	local character = player.Character or player.CharacterAdded:Wait()
	return character:GetPivot().Position
end

function Shared.templateNamed(name)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local shown = assets and assets:FindFirstChild("Models")
	local kept = ServerStorage:FindFirstChild("Models")
	return (shown and shown:FindFirstChild(name)) or (kept and kept:FindFirstChild(name))
end

function Shared.showPlaceholders()
	workspace:SetAttribute("ItemsPlaceholders", placeholders.count)
	workspace:SetAttribute("ItemsMissing", table.concat(placeholders.missing, ", "))
end

function Shared.placeholder(thing, setting, templateName)
	thing:SetAttribute("Placeholder", true)
	local wanted = if templateName then `{setting} "{templateName}" (no such model in ReplicatedStorage/Assets/Models or ServerStorage/Models)` else setting
	if not table.find(placeholders.missing, wanted) then
		table.insert(placeholders.missing, wanted)
		table.sort(placeholders.missing)
	end
	placeholders.count += 1
	local counted = true
	thing.AncestryChanged:Connect(function()
		if counted and not thing:IsDescendantOf(game) then
			counted = false
			placeholders.count -= 1
			Shared.showPlaceholders()
		end
	end)
	Shared.showPlaceholders()
end

function Shared.paletteColor(name, otherwise)
	local palette = workspace:FindFirstChild("GP_Palette", true)
	local color = palette and palette:GetAttribute(name)
	return if typeof(color) == "Color3" then color else otherwise
end

function Shared.watch(tag, adopt)
	local function add(thing)
		if thing:IsDescendantOf(workspace) then
			adopt(thing)
		end
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	for _, thing in CollectionService:GetTagged(tag) do
		add(thing)
	end
end

function Shared.partsOf(thing)
	local parts = if thing:IsA("BasePart") then { thing } else {}
	for _, part in thing:GetDescendants() do
		if part:IsA("BasePart") then
			table.insert(parts, part)
		end
	end
	if #parts == 0 then
		error(`Items: {thing:GetFullName()} has no part`, 0)
	end
	return parts
end

function Shared.boundsOf(thing)
	if thing:IsA("BasePart") then
		return thing.CFrame, thing.Size
	end
	return thing:GetBoundingBox()
end

function Shared.standAt(thing, foot)
	local box, size = Shared.boundsOf(thing)
	thing:PivotTo(foot * CFrame.new(0, size.Y / 2, 0) * box:ToObjectSpace(thing:GetPivot()))
end

local function described(spot)
	return `{spot.thing:GetFullName()} ({spot.prompt.ActionText} {spot.prompt.ObjectText})`
end

local function keepApart(spot)
	for _, other in spaced do
		local sameDeed = other.prompt.ActionText == spot.prompt.ActionText and other.prompt.ObjectText == spot.prompt.ObjectText
		local gap = (other.attachment.WorldPosition - spot.attachment.WorldPosition).Magnitude
		if not sameDeed and gap < PROMPT_GAP and other.attachment:IsDescendantOf(workspace) then
			error(`Items: the prompts of {described(other)} and {described(spot)} stand {string.format("%.1f", gap)} studs apart: one E prompt shows at a time, the nearest, so stand them at least {PROMPT_GAP} studs apart`, 0)
		end
	end
	table.insert(spaced, spot)
end

function Shared.addPrompt(thing, action, object, onTriggered, scattered)
	local main = if thing:IsA("BasePart") then thing else thing.PrimaryPart or Shared.partsOf(thing)[1]
	local cframe, size = Shared.boundsOf(thing)
	local foot = cframe.Position.Y - size.Y / 2
	local top = Vector3.new(cframe.Position.X, math.min(foot + size.Y, foot + PROMPT_REACH), cframe.Position.Z)
	local attachment = Instance.new("Attachment")
	attachment.Name = "ItemsPrompt"
	attachment.Position = main.CFrame:PointToObjectSpace(top)
	attachment.Parent = main
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = attachment
	prompt.Triggered:Connect(onTriggered)
	if not scattered then
		keepApart({ thing = thing, attachment = attachment, prompt = prompt })
	end
	return prompt
end

function Shared.hider(thing)
	local parts = Shared.partsOf(thing)
	local shown = {}
	for _, part in parts do
		shown[part] = { transparency = part.Transparency, collide = part.CanCollide }
	end
	return function(hidden)
		for _, part in parts do
			part.Transparency = if hidden then 1 else shown[part].transparency
			part.CanCollide = not hidden and shown[part].collide
			part.CanTouch = not hidden
		end
	end
end

return Shared
