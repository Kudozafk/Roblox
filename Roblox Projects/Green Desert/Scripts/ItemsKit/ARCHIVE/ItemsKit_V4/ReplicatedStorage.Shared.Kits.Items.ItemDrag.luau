-- ItemDrag: pick a tool up, carry it, drop it (owner, 2026-12-26: "click, pick it up and drag it into the backpack").
-- One finger, one mouse button or a gamepad. It knows nothing about tools: the hotbar tells it what lies where.
--   A place is { area = "Bar" | "Bag", index = n }; a Bag place without an index means "anywhere in the bag".
--   drag.press(place, input)  a finger or the mouse button went down on a filled square: it lifts once it moves
--   drag.pad(place)           a gamepad's A on a square: picks up, and the next A puts down
--   drag.busy()               something is being carried (or was let go a moment ago: that release is not a click)
--   hooks: draw(place, parent)  the picture to carry      at(position) -> place or nil      square(place) -> GuiObject
--          show(from, over)     paint the squares: from = where the tool came from, over = where it would land
--          drop(from, to)       the tool lands            tapped(place)  pressed and let go without moving
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent.HotbarTheme)
local new = Theme.new

local ItemDrag = {}
local LIFT = { [Enum.UserInputType.MouseButton1] = 6, [Enum.UserInputType.Touch] = 9 } -- pixels of movement that lift a tool
local GROWN = 1.22 -- the carried picture, next to a square
local AFTER = 0.12 -- seconds after letting go in which a click does not count

local function same(a, b)
	return a == b or (a ~= nil and b ~= nil and a.area == b.area and a.index == b.index)
end

function ItemDrag.new(parentGui, hooks)
	local drag = {}
	local pressed = nil -- { place, input, start }
	local carried = nil -- { from, over, ghost, scale, at, goal, pad }
	local quiet = 0
	local screen = new("ScreenGui", { Name = "ItemsCarried", ResetOnSpawn = false, DisplayOrder = 60, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, parentGui)

	local function middle(thing)
		return thing.AbsolutePosition + thing.AbsoluteSize / 2
	end

	local function follow(delta)
		local c = carried
		if not c then
			return
		end
		if c.pad then -- a gamepad's tool floats over the chosen square
			local chosen = GuiService.SelectedObject
			if chosen then
				c.goal = middle(chosen) - Vector2.new(0, chosen.AbsoluteSize.Y * 0.28)
			end
		end
		local before = c.at
		c.at = before:Lerp(c.goal, 1 - math.exp(-delta * (if c.pad then 16 else 34)))
		local corner = screen.AbsolutePosition
		c.ghost.Position = UDim2.fromOffset(c.at.X - corner.X, c.at.Y - corner.Y)
		-- it swings a little with the hand
		local speed = (c.at.X - before.X) / math.max(delta, 1 / 240)
		c.ghost.Rotation += (math.clamp(speed * 0.014, -16, 16) - c.ghost.Rotation) * (1 - math.exp(-delta * 14))
	end

	local function aim(place)
		if carried and not same(carried.over, place) then
			carried.over = place
			hooks.show(carried.from, place)
		end
	end

	local function lift(place, position, pad)
		local source = hooks.square(place)
		if not source then
			return
		end
		local size = source.AbsoluteSize.X
		local ghost = new("Frame", { Name = "Carried", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size, size) }, screen)
		-- a soft shadow under it, so it looks picked up
		local shadow = new("Frame", { Name = "Shadow", BackgroundColor3 = Theme.Colors.ink, BackgroundTransparency = 0.62, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.86), Size = UDim2.fromScale(0.62, 0.16) }, ghost)
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, shadow)
		local scale = new("UIScale", {}, ghost)
		hooks.draw(place, ghost)
		local at = middle(source)
		carried = { from = place, ghost = ghost, scale = scale, at = at, goal = position or at, pad = pad }
		follow(0)
		Theme.tween(scale, 0.16, { Scale = GROWN }, Enum.EasingStyle.Back)
		Theme.sound("Lift")
		hooks.show(place, nil)
	end

	-- let go: it glides into its square (or back home) and only then changes place
	local function land(to)
		local c = carried
		carried, pressed = nil, nil
		quiet = os.clock() + AFTER
		if not c then
			return
		end
		local home = to == nil or same(to, c.from)
		local target = hooks.square(if home then c.from else to)
		local seconds = if home then 0.16 else 0.09
		if target then
			local spot = middle(target) - screen.AbsolutePosition
			Theme.tween(c.ghost, seconds, { Position = UDim2.fromOffset(spot.X, spot.Y), Rotation = 0 })
			Theme.tween(c.scale, seconds, { Scale = target.AbsoluteSize.X / math.max(c.ghost.Size.X.Offset, 1) })
		end
		hooks.show(c.from, if home then nil else to)
		task.delay(seconds, function()
			c.ghost:Destroy()
			if not carried then
				hooks.show(nil, nil)
			end
			if not home then
				hooks.drop(c.from, to)
				Theme.sound("Drop")
			end
		end)
	end

	function drag.busy()
		return carried ~= nil or os.clock() < quiet
	end
	function drag.carrying()
		return carried ~= nil
	end
	function drag.cancel()
		if carried then
			land(nil)
		end
		pressed = nil
	end

	function drag.press(place, input)
		if LIFT[input.UserInputType] and not carried then
			pressed = { place = place, input = input, start = Vector2.new(input.Position.X, input.Position.Y) }
		end
	end

	function drag.pad(place)
		if carried then
			land(place)
		else
			lift(place, nil, true)
		end
	end
	function drag.padOver(place)
		if carried and carried.pad then
			aim(place)
		end
	end

	-- a touch is its own input object from start to end; the mouse moves as a separate one
	local function mine(input)
		if not pressed then
			return false
		end
		if pressed.input.UserInputType == Enum.UserInputType.Touch then
			return input == pressed.input
		end
		return input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.MouseButton1
	end

	UserInputService.InputChanged:Connect(function(input)
		if not mine(input) then
			return
		end
		local position = Vector2.new(input.Position.X, input.Position.Y)
		if not carried then
			if (position - pressed.start).Magnitude < LIFT[pressed.input.UserInputType] then
				return
			end
			lift(pressed.place, position, false)
		end
		if carried then
			-- a finger hides what is under it: there the tool floats a little higher
			local rise = if input.UserInputType == Enum.UserInputType.Touch then carried.ghost.Size.Y.Offset * 0.45 else 0
			carried.goal = position - Vector2.new(0, rise)
			aim(hooks.at(position))
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if not mine(input) or input.UserInputType == Enum.UserInputType.MouseMovement then
			return
		end
		if carried then
			land(if input.UserInputState == Enum.UserInputState.Cancel then nil else hooks.at(Vector2.new(input.Position.X, input.Position.Y)))
		else
			local place = pressed.place
			pressed = nil
			hooks.tapped(place)
		end
	end)
	UserInputService.WindowFocusReleased:Connect(drag.cancel)
	RunService.RenderStepped:Connect(follow)
	return drag
end

return ItemDrag
