-- HotbarLayout: how big the hotbar is on this screen. Only sums, no instances: give it a screen, get the sizes.
--   fit(width, height, { slots, touch, size })  width/height: the safe area in pixels (notches already left out)
--   touch: thumbs play here (keeps clear of Roblox's jump button)   size: the player's own HUD size (1 = normal)
-- The bag button counts as one more square. One row, or two on a phone held upright, so every square stays easy to tap.
local HotbarLayout = {}

HotbarLayout.MIN_TAP = 44 -- the smallest square a thumb hits reliably
HotbarLayout.HELD_GROW = 1.16 -- the slot in hand is this much bigger

function HotbarLayout.fit(width, height, options)
	local n = options.slots + 1
	local size = options.size or 1
	local short = math.min(width, height)
	local upright = height > width * 1.05
	-- Roblox's jump button (70 px wide on a phone, 120 px on a tablet) bottom right, its thumbstick bottom left
	local jumpWide, jumpTop = 0, 0
	if options.touch then
		jumpWide, jumpTop = if short <= 500 then 97 else 212, if short <= 500 then 94 else 144
	end
	-- (a phone stops at 52: any taller and the bar would touch the POUR / FIRE / CAST button above it)
	local want = if options.touch then math.clamp(short * 0.135, 46, if short <= 500 then 52 else 74) else math.clamp(height * 0.08, 52, 100)
	local side = if options.touch and not upright then jumpWide else 14
	local function trims(s)
		return math.max(4, math.floor(s * 0.09 + 0.5)), math.max(7, math.floor(s * 0.2 + 0.5))
	end
	-- the biggest square, up to the wish, whose row of `columns` fits in `room`
	local function square(columns, room)
		local s = math.floor(want)
		while s > 30 do
			local gap, pad = trims(s)
			if (columns * s + (columns - 1) * gap + 2 * pad) * size <= room then
				break
			end
			s -= 1
		end
		return s
	end
	local columns, rows, rise = n, 1, if options.touch then 8 else 12
	local s = square(columns, width - 2 * side)
	-- upright there is room above the jump button, so two rows of big squares beat one row of small ones; on its side a phone
	-- has no height to spare, so it always keeps one row
	if s * size < HotbarLayout.MIN_TAP - 1 and upright then
		columns, rows = math.ceil(n / 2), 2
		s = square(columns, width - 28)
		if options.touch then
			rise = jumpTop + 10
		end
	end
	local gap, pad = trims(s)
	return {
		slot = s, gap = gap, pad = pad, columns = columns, rows = rows, rise = rise,
		width = columns * s + (columns - 1) * gap + 2 * pad, height = rows * s + (rows - 1) * gap + 2 * pad,
	}
end

-- the middle of the bottom edge of square `index` (0 = the bag, 1.. = the slots), inside the bar
function HotbarLayout.place(plan, index, total)
	local row = math.floor(index / plan.columns)
	local column = index % plan.columns
	local inRow = math.min(plan.columns, total - row * plan.columns)
	local left = (plan.width - (inRow * plan.slot + (inRow - 1) * plan.gap)) / 2
	return left + column * (plan.slot + plan.gap) + plan.slot / 2, plan.pad + row * (plan.slot + plan.gap) + plan.slot
end

return HotbarLayout
