-- The aim ring (2026-11-30): while a water tool is held, a ring on the ground round everything its next use will water
-- (ToolStats.patches, the same list the server waters). The ground turns green in whole 4x4 cells (any cell the patch
-- touches), so each circle is drawn at the patch's radius plus half a cell, the size of the green it leaves.
-- (2026-12-27, owner: "fix custom circles showing on ground") Circles that touch are drawn as ONE shape: only the outer
-- edge is drawn (never a line through the middle) and the blue inside is one even sheet (it used to be a disc per circle,
-- darker wherever two overlapped). The rim lies on the ground piece by piece; the sheet is flat, so it fades out where the
-- ground is too uneven for it instead of cutting through the dunes.
local PIECE = 1.1 -- studs: about how long each piece of the rim is
local MAX_PIECES = 170
local TAU = math.pi * 2
local aimRing = Instance.new("Model")
aimRing.Name = "AimRing"
local function piece(name, color, material, transparency, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Color = color
	p.Material = material
	p.Transparency = transparency
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	return p
end
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { workspace.Terrain }

-- The ground under (x, z), searched from `fromY` down: its point lifted above the grass blades, and its normal.
local function groundAt(x, z, fromY)
	local hit = workspace:Raycast(Vector3.new(x, fromY + 20, z), Vector3.new(0, -80, 0), groundParams)
	if not hit then
		return Vector3.new(x, fromY, z), Vector3.yAxis
	end
	local lift = if hit.Material == Enum.Material.Grass or hit.Material == Enum.Material.LeafyGrass then 1.1 else 0.12
	return hit.Position + Vector3.new(0, lift, 0), hit.Normal
end

-- A flat cylinder (its axis is X) lying on a surface with this normal.
local function lying(at, normal)
	local side = normal:Cross(Vector3.zAxis)
	if side.Magnitude < 0.01 then
		side = normal:Cross(Vector3.xAxis)
	end
	return CFrame.fromMatrix(at, normal, side.Unit)
end

local aimDot = piece("Dot", Color3.new(1, 1, 1), Enum.Material.Neon, 0, Enum.PartType.Cylinder)
aimDot.Parent = aimRing

-- The parts of circle i's edge that no other circle covers: { { from, to }, ... } in radians (from < to).
local function openArcs(circles, i)
	local me = circles[i]
	local covered = {}
	for j, other in circles do
		if j ~= i then
			local dx, dz = other.x - me.x, other.z - me.z
			local d = math.sqrt(dx * dx + dz * dz)
			if d + me.r <= other.r + 0.01 and (other.r > me.r + 0.01 or j < i) then
				return {} -- all of it lies inside the other one
			elseif d < me.r + other.r and d > math.abs(me.r - other.r) then
				local middle = math.atan2(dz, dx) % TAU
				local half = math.acos(math.clamp((me.r * me.r + d * d - other.r * other.r) / (2 * me.r * d), -1, 1))
				local from, to = middle - half, middle + half
				if from < 0 then
					table.insert(covered, { from + TAU, TAU })
					from = 0
				end
				if to > TAU then
					table.insert(covered, { 0, to - TAU })
					to = TAU
				end
				table.insert(covered, { from, to })
			end
		end
	end
	table.sort(covered, function(p, q)
		return p[1] < q[1]
	end)
	local open, at = {}, 0
	for _, c in covered do
		if c[1] > at + 0.001 then
			table.insert(open, { at, c[1] })
		end
		at = math.max(at, c[2])
	end
	if at < TAU - 0.001 then
		table.insert(open, { at, TAU })
	end
	return open
end

-- The circles sorted into groups that touch each other.
local function groupsOf(circles)
	local group, groups = {}, {}
	for i = 1, #circles do
		if not group[i] then
			local mine, look = {}, { i }
			group[i] = mine
			while #look > 0 do
				local a = table.remove(look)
				table.insert(mine, a)
				for b = 1, #circles do
					if not group[b] and (circles[a].x - circles[b].x) ^ 2 + (circles[a].z - circles[b].z) ^ 2 < (circles[a].r + circles[b].r) ^ 2 then
						group[b] = mine
						table.insert(look, b)
					end
				end
			end
			table.insert(groups, mine)
		end
	end
	return groups
end

local rim = {}
local function rimPiece(index)
	local p = rim[index]
	if not p then
		p = piece("Rim" .. index, Color3.new(1, 1, 1), Enum.Material.Neon, 0.15)
		rim[index] = p
	end
	return p
end

-- One even blue sheet per group, on a flat see-through part: a lone circle is one round frame; circles that overlap are
-- filled row by row, so no spot is ever painted twice (a CanvasGroup's transparency does nothing on a part).
local SHEET_PIXELS = 24 -- a stud
local BLUE = Color3.fromRGB(90, 190, 255)
local ROW_PIXELS = 5
local sheets = {}
local function sheetAt(index)
	local sheet = sheets[index]
	if not sheet then
		local part = piece("Middle" .. index, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, 1)
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Top
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.LightInfluence = 1
		gui.Active = false
		local disc = Instance.new("Frame")
		disc.BorderSizePixel = 0
		disc.BackgroundColor3 = BLUE
		disc.Size = UDim2.fromScale(1, 1)
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = disc
		disc.Parent = gui
		gui.Parent = part
		sheet = { part = part, gui = gui, disc = disc, rows = {}, shape = nil, see = nil }
		sheets[index] = sheet
	end
	return sheet
end

-- Fills the shape of `spots` ({ along, across, radius } in pixels) with rows that never overlap.
local function fillRows(sheet, spots, width, height)
	local used = 0
	for top = 0, height - 1, ROW_PIXELS do
		local y = top + ROW_PIXELS / 2
		local spans = {}
		for _, s in spots do
			local half = s[3] * s[3] - (y - s[2]) ^ 2
			if half > 0 then
				half = math.sqrt(half)
				table.insert(spans, { s[1] - half, s[1] + half })
			end
		end
		table.sort(spans, function(a, b)
			return a[1] < b[1]
		end)
		local k = 1
		while k <= #spans do
			local from, to = spans[k][1], spans[k][2]
			while k < #spans and spans[k + 1][1] <= to do
				k += 1
				to = math.max(to, spans[k][2])
			end
			k += 1
			used += 1
			local row = sheet.rows[used]
			if not row then
				row = Instance.new("Frame")
				row.BorderSizePixel = 0
				row.BackgroundColor3 = BLUE
				row.Parent = sheet.gui
				sheet.rows[used] = row
			end
			row.Visible = true
			from, to = math.floor(from + 0.5), math.floor(to + 0.5)
			row.Position = UDim2.fromOffset(from, top)
			row.Size = UDim2.fromOffset(to - from, ROW_PIXELS)
		end
	end
	for index = used + 1, #sheet.rows do
		sheet.rows[index].Visible = false
	end
end

local function drawSheet(sheet, circles, group, points, direction)
	-- the plane through the rim's points
	local centre = Vector3.zero
	for _, p in points do
		centre += p
	end
	centre /= #points
	local normal = Vector3.zero
	for k, p in points do
		local across = (p - centre):Cross(points[k % #points + 1] - centre)
		normal += if across.Y < 0 then -across else across
	end
	normal = if normal.Magnitude > 0.01 then normal.Unit else Vector3.yAxis
	-- how far the ground leaves it
	local worst = 0
	for _, p in points do
		worst = math.max(worst, math.abs((p - centre):Dot(normal)))
	end
	local middle = groundAt(centre.X, centre.Z, centre.Y)
	worst = math.max(worst, (middle - centre):Dot(normal), (centre - middle):Dot(normal) * 0.6)
	local see = 0.62 + 0.38 * math.clamp((worst - 0.3) / 0.5, 0, 1)
	if see >= 0.99 then
		sheet.part.Parent = nil
		return
	end
	local right = direction:Cross(normal).Unit
	local ahead = normal:Cross(right)
	local halfX, halfZ, spots = 0, 0, {}
	for n, i in group do
		local c = circles[i]
		local flat = Vector3.new(c.x - centre.X, 0, c.z - centre.Z)
		local x, z = flat:Dot(right), flat:Dot(ahead)
		spots[n] = { x, z, c.r }
		halfX, halfZ = math.max(halfX, math.abs(x) + c.r), math.max(halfZ, math.abs(z) + c.r)
	end
	local pixels = math.min(SHEET_PIXELS, 1000 / (2 * math.max(halfX, halfZ)))
	sheet.part.Size = Vector3.new(halfX * 2, 0.05, halfZ * 2)
	sheet.part.CFrame = CFrame.fromMatrix(centre + normal * 0.08, right, normal, -ahead)
	-- a picture on a part's top face runs with its x along the part's -Z (here: ahead) and its y along +X (here: right)
	sheet.gui.CanvasSize = Vector2.new(math.ceil(halfZ * 2 * pixels), math.ceil(halfX * 2 * pixels))
	local lone = #spots == 1
	local shape = if lone then "disc" else ""
	if not lone then
		for n, spot in spots do
			spot[1], spot[2], spot[3] = math.floor((halfZ + spot[2]) * pixels + 0.5), math.floor((halfX + spot[1]) * pixels + 0.5), math.floor(spot[3] * pixels + 0.5)
			shape ..= `{spot[1]},{spot[2]},{spot[3]};`
		end
	end
	if sheet.shape ~= shape then -- the same tool on even ground keeps its shape: nothing to redraw
		sheet.shape = shape
		sheet.disc.Visible = lone
		if lone then
			for _, row in sheet.rows do
				row.Visible = false
			end
		else
			fillRows(sheet, spots, sheet.gui.CanvasSize.X, sheet.gui.CanvasSize.Y)
		end
		sheet.see = nil
	end
	see = math.floor(see * 50 + 0.5) / 50
	if sheet.see ~= see then
		sheet.see = see
		sheet.disc.BackgroundTransparency = see
		for _, row in sheet.rows do
			row.BackgroundTransparency = see
		end
	end
	sheet.part.Parent = aimRing
end

local function drawShape(patches, feet, direction)
	local circles = {}
	for index, p in patches do
		circles[index] = { x = p.pos.X, z = p.pos.Z, r = p.r + ToolStats.CELL / 2 }
	end
	local groups = groupsOf(circles)
	local used = 0
	local around = 0
	for _, c in circles do
		around += TAU * c.r
	end
	local length = math.max(PIECE, around / MAX_PIECES) -- the camel's huge circle gets longer pieces, not more of them
	for g, group in groups do
		local points = {}
		for _, i in group do
			local c = circles[i]
			local y = groundAt(c.x, c.z, feet.Y).Y
			for _, arc in openArcs(circles, i) do
				local count = math.max(1, math.ceil((arc[2] - arc[1]) * c.r / length))
				local before
				for k = 0, count do
					local angle = arc[1] + (arc[2] - arc[1]) * k / count
					local at = groundAt(c.x + math.cos(angle) * c.r, c.z + math.sin(angle) * c.r, y)
					if before and (at - before).Magnitude > 0.02 then
						used += 1
						local p = rimPiece(used)
						p.Size = Vector3.new(0.22, 0.06, (at - before).Magnitude + 0.08)
						p.CFrame = CFrame.lookAt((before + at) / 2, at)
						p.Parent = aimRing
					end
					if k > 0 or count == 1 or arc[2] - arc[1] < TAU - 0.01 then
						table.insert(points, at)
					end
					before = at
				end
			end
		end
		if #points >= 3 then
			drawSheet(sheetAt(g), circles, group, points, direction)
		end
	end
	for index = used + 1, #rim do
		rim[index].Parent = nil
	end
	for index = #groups + 1, #sheets do
		sheets[index].part.Parent = nil
	end
end

local lastBuild, shownKey = 0, nil
RunService.RenderStepped:Connect(function()
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	local id = tool and tool:GetAttribute("WaterTool")
	local def = id and Config.Tools[id]
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not def or def.wearable or StaffCharge.casting(def) or not humanoid or not root then
		aimRing.Parent = nil
		shownKey = nil
		return
	end
	local feet = root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	look = if look.Magnitude > 0.01 then look.Unit else Vector3.new(0, 0, -1)
	local spot, direction, distance = ToolStats.clampAim(def, feet, aimPoint(), look)
	-- redrawn at most 30 times a second (every rim piece asks where the ground is)
	local now = os.clock()
	if now - lastBuild > 1 / 30 or shownKey == nil then
		lastBuild = now
		shownKey = id
		local patches = ToolStats.patches(def, ToolStats.power(player, id), feet, spot, direction, distance)
		if def.charged then
			-- while the staff charges, the rings show where its orbs will come down
			local ahead = (spot - feet) * Vector3.new(1, 0, 1)
			patches = StaffCharge.patches(def, spot, if ahead.Magnitude > 1 then ahead.Unit else look) or patches
		end
		drawShape(patches, feet, direction)
		local at, normal = groundAt(spot.X, spot.Z, feet.Y)
		aimDot.Size = Vector3.new(0.05, 0.45, 0.45)
		aimDot.CFrame = lying(at + normal * 0.14, normal)
	end
	aimRing.Parent = workspace
end)
