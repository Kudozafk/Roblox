-- IntroRuins: what the ruins on the map were before the storm (owner, 2026-12-29: "some of the structures from the game are
-- there but not destroyed and then after the storm they look like the current version ruins"). whole(ruin) takes one of the
-- map's own ruins (copies in the kit) and builds it up again on the same feet: every column to its full height, the beams,
-- the roof, the walls. Same sizes, same places, so the two can stand on the same spot before and after the storm.
-- Returns { still = Model, falls = { Model } }: the parts that stay and those that come down one by one.
local Ruins = {}
local rgb = Color3.fromRGB
local MARBLE, CREAM, GOLD, RUST, TEAL, SAND, DARK = rgb(255, 250, 236), rgb(250, 234, 204), rgb(246, 188, 70), rgb(196, 92, 48), rgb(34, 146, 154), rgb(240, 208, 156), rgb(92, 62, 42)
local BLOCK, CYLINDER = Enum.PartType.Block, Enum.PartType.Cylinder
-- new stone has no cracks: the plain material, not the map's old-stone variants
local LIME, SMOOTH = Enum.Material.Limestone, Enum.Material.SmoothPlastic

local function part(parent, name, size, frame, color, variant, shape)
	local p = Instance.new(if shape == "Wedge" then "WedgePart" else "Part")
	if shape and shape ~= "Wedge" then
		p.Shape = shape
	end
	p.Name, p.Size, p.CFrame, p.Color = name, size, frame, color
	p.Material = if variant then LIME else SMOOTH
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.Parent = parent
	return p
end
local function model(name, pivot)
	local m = Instance.new("Model")
	m.Name = name
	m.WorldPivot = pivot
	return m
end
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2)

-- one column from the foot at `frame` to `height`
local function column(frame, height, width)
	local m = model("Column", frame)
	local s = width / 5.8
	part(m, "Plinth", Vector3.new(5.8 * s, 1.2, 5.8 * s), frame * CFrame.new(0, 0.6, 0), CREAM, "GD_AncientStone")
	part(m, "Base", Vector3.new(2.2, 4.7 * s, 4.7 * s), frame * CFrame.new(0, 2.3, 0) * UPRIGHT, MARBLE, "GD_AncientStone", CYLINDER)
	local shaft = height - 3.4 - 3
	part(m, "Drum", Vector3.new(shaft, 3.2 * s, 3.2 * s), frame * CFrame.new(0, 3.4 + shaft / 2, 0) * UPRIGHT, MARBLE, "GD_AncientStone", CYLINDER)
	part(m, "Ring", Vector3.new(0.6, 3.5 * s, 3.5 * s), frame * CFrame.new(0, height - 3.2, 0) * UPRIGHT, GOLD, nil, CYLINDER)
	part(m, "Echinus", Vector3.new(1.4, 4.2 * s, 4.2 * s), frame * CFrame.new(0, height - 2.1, 0) * UPRIGHT, MARBLE, "GD_AncientStone", CYLINDER)
	part(m, "Abacus", Vector3.new(5.1 * s, 1.4, 5.1 * s), frame * CFrame.new(0, height - 0.7, 0), CREAM, "GD_AncientStone")
	return m
end
-- the three layers a row of columns carries
local function beam(m, frame, length, deep)
	part(m, "Architrave", Vector3.new(length, 2.4, deep), frame * CFrame.new(0, 1.2, 0), MARBLE, "GD_AncientStone")
	part(m, "Frieze", Vector3.new(length, 2, deep - 0.4), frame * CFrame.new(0, 3.4, 0), TEAL)
	part(m, "Line", Vector3.new(length + 0.1, 0.35, deep), frame * CFrame.new(0, 2.55, 0), GOLD)
	part(m, "Cornice", Vector3.new(length + 1.4, 0.9, deep + 1.4), frame * CFrame.new(0, 4.85, 0), CREAM, "GD_AncientStone")
end

local function feet(ruin, pivot)
	local list, top, width = {}, 0, 5.8
	for _, p in ruin:GetChildren() do
		local q = pivot:PointToObjectSpace(p.Position)
		if p.Name == "Plinth" then
			table.insert(list, Vector3.new(q.X, q.Y - p.Size.Y / 2, q.Z))
			width = p.Size.X
		elseif p.Name == "Abacus" then
			top = math.max(top, q.Y + p.Size.Y / 2)
		end
	end
	return list, top, width
end

local function temple(ruin)
	local pivot = ruin.WorldPivot
	local still, falls = model("Still", pivot), {}
	local spots, top, width = feet(ruin, pivot)
	local lo, hi = Vector3.one * 1e9, Vector3.one * -1e9
	for _, p in ruin:GetChildren() do
		if p.Name == "Podium" then
			part(still, "Podium", p.Size, p.CFrame, CREAM, "GD_AncientStone")
		end
	end
	for _, spot in spots do
		lo, hi = lo:Min(spot), hi:Max(spot)
		table.insert(falls, column(pivot * CFrame.new(spot), top - spot.Y, width))
	end
	local mid, span = (lo + hi) / 2, hi - lo
	local floor = lo.Y
	-- the room inside
	local room = Vector3.new(math.max(span.X - 13, 6), top - floor - 1, math.max(span.Z - 15, 8))
	part(still, "Room", room, pivot * CFrame.new(mid.X, floor + room.Y / 2, mid.Z), SAND, "GD_AncientStone")
	for _, z in { -1, 1 } do
		part(still, "Door", Vector3.new(4.6, 11, 0.4), pivot * CFrame.new(mid.X, floor + 5.5, mid.Z + z * (room.Z / 2 + 0.05)), DARK)
		part(still, "Frame", Vector3.new(6, 1, 0.7), pivot * CFrame.new(mid.X, floor + 11.4, mid.Z + z * (room.Z / 2 + 0.1)), GOLD)
	end
	-- beams and a low roof, longer than wide
	local crown = model("Crown", pivot * CFrame.new(mid.X, top, mid.Z))
	local at = crown.WorldPivot
	for _, side in { -1, 1 } do
		beam(crown, at * CFrame.new(side * span.X / 2, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), span.Z + 3.6, 3.6)
		beam(crown, at * CFrame.new(0, 0, side * span.Z / 2), span.X + 3.6, 3.6)
	end
	part(crown, "Ceiling", Vector3.new(span.X, 1, span.Z), at * CFrame.new(0, 1, 0), SAND, "GD_AncientStone")
	local half, rise, long = span.X / 2 + 3, span.X * 0.24, span.Z + 6
	for _, side in { -1, 1 } do
		-- a wedge climbs along its -Z..+Z, so it is turned to climb towards the ridge
		part(crown, "Roof", Vector3.new(long, rise, half), at * CFrame.new(side * half / 2, 5.3 + rise / 2, 0) * CFrame.Angles(0, -side * math.pi / 2, 0), RUST, nil, "Wedge")
	end
	part(crown, "Ridge", Vector3.new(1, 0.9, long + 1), at * CFrame.new(0, 5.3 + rise, 0), GOLD)
	for _, side in { -1, 1 } do
		part(crown, "Sun", Vector3.new(0.5, rise * 0.62, rise * 0.62), at * CFrame.new(0, 5.3 + rise * 0.40, side * (long / 2 + 0.1)) * CFrame.Angles(0, math.pi / 2, 0), GOLD, nil, CYLINDER)
	end
	table.insert(falls, 1, crown)
	return { still = still, falls = falls }
end

local function columns(ruin)
	local pivot = ruin.WorldPivot
	local spots, top, width = feet(ruin, pivot)
	local still, falls = model("Still", pivot), {}
	table.sort(spots, function(a, b)
		return a.X < b.X
	end)
	for _, spot in spots do
		table.insert(falls, column(pivot * CFrame.new(spot.X, 0, spot.Z), top, width))
	end
	for i = 1, #spots - 1 do
		local m = model("Beam", pivot * CFrame.new((spots[i].X + spots[i + 1].X) / 2, top, spots[i].Z))
		beam(m, m.WorldPivot, spots[i + 1].X - spots[i].X, 3.4)
		table.insert(falls, i * 2, m)
	end
	return { still = still, falls = falls }
end

local function house(ruin)
	local pivot = ruin.WorldPivot
	local floor = ruin:FindFirstChild("Floor")
	local at = pivot:ToWorldSpace(CFrame.new(pivot:PointToObjectSpace(floor.Position) + Vector3.new(0, floor.Size.Y / 2, 0)))
	local m = model("House", pivot)
	local x, z, y = floor.Size.X + 1.8, floor.Size.Z + 1.8, 11.5
	part(m, "Foot", Vector3.new(x + 1.6, floor.Size.Y + 1, z + 1.6), at * CFrame.new(0, -floor.Size.Y / 2, 0), CREAM, "GD_AncientStone")
	part(m, "Walls", Vector3.new(x, y, z), at * CFrame.new(0, y / 2, 0), SAND, "GD_AncientStone")
	for _, side in { -1, 1 } do
		part(m, "Edge", Vector3.new(x + 1, 1.6, 1.4), at * CFrame.new(0, y + 0.5, side * z / 2), MARBLE, "GD_AncientStone")
		part(m, "Edge", Vector3.new(1.4, 1.6, z + 1), at * CFrame.new(side * x / 2, y + 0.5, 0), MARBLE, "GD_AncientStone")
		part(m, "Band", Vector3.new(x + 0.2, 0.7, z + 0.2), at * CFrame.new(0, y - 1, 0), if side < 0 then TEAL else RUST).CFrame *= CFrame.new(0, side * 0.35, 0)
		part(m, "Door", Vector3.new(3.6, 6.6, 0.3), at * CFrame.new(-x * 0.18, 3.3, side * (z / 2 + 0.05)), DARK)
		part(m, "Window", Vector3.new(2.2, 2.6, 0.3), at * CFrame.new(x * 0.24, 6.2, side * (z / 2 + 0.05)), DARK)
		part(m, "Awning", Vector3.new(5.4, 0.3, 3.4), at * CFrame.new(-x * 0.18, 7.6, side * (z / 2 + 1.5)) * CFrame.Angles(side * 0.32, 0, 0), RUST)
	end
	return { still = model("Still", pivot), falls = { m } }
end

local function arch(ruin)
	local pivot = ruin.WorldPivot
	local m = model("Still", pivot)
	for _, p in ruin:GetChildren() do
		local c = p:Clone()
		c.Color = if p.Name == "Impost" or p.Name == "Cornice" then GOLD elseif p.Name == "Voussoir" then MARBLE else CREAM
		c.MaterialVariant = ""
		if p.Name == "Impost" or p.Name == "Cornice" then
			c.Material, c.MaterialVariant = SMOOTH, ""
		end
		if p.Name == "Attic" then
			part(m, "Band", p.Size * Vector3.new(0.9, 0.34, 1.04), p.CFrame, TEAL)
			part(m, "Sun", Vector3.new(p.Size.Z * 1.08, 3.4, 3.4), p.CFrame * CFrame.Angles(0, math.pi / 2, 0), GOLD, nil, CYLINDER)
		end
		c.Parent = m
	end
	return { still = m, falls = {} }
end

function Ruins.whole(ruin)
	if ruin.Name:find("Temple") then
		return temple(ruin)
	elseif ruin.Name == "Columns" then
		return columns(ruin)
	elseif ruin.Name == "Arch" then
		return arch(ruin)
	end
	return house(ruin)
end
return Ruins
