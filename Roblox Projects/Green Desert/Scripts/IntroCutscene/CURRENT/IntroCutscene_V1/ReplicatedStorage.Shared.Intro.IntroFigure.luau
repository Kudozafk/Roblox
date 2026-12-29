-- IntroFigure: a body that moves like something alive (2026-12-29, owner: "more expression and life ... not a stiff model and
-- make their fabrics move with real physics in the storm"). It drives bones by hand, no animation assets:
--   springs  every pose value (lean, head, hands, eyes) goes through a spring, so moves start late, overshoot and settle
--   arms     two-bone reach: a hand is told where to be, shoulder and elbow follow
--   face     lids, brows, eyes, jaw (bones), or a head's FaceControls
--   cloth    capes, robes, sleeves and braids are chains of points moved by gravity, wind and the body, step by step (Verlet)
-- Figure.skinned: a model whose bones hang under RootPart (Soalar, the Artifact Villager).   Figure.r15: a body of parts
-- joined by AnimationConstraints or Motor6Ds (the Desert Villager); wear() dresses it in a skinned cloth model.
-- In here every frame looks to -Z with its right hand at +X.
local Figure = {}
Figure.__index = Figure
local sin, cos, abs, max, min, clamp, noise, sqrt = math.sin, math.cos, math.abs, math.max, math.min, math.clamp, math.noise, math.sqrt
local ID, ZERO = CFrame.identity, Vector3.zero
local FLIP = CFrame.Angles(0, math.pi, 0) -- the imported bones look to +Z
local BACK = FLIP:Inverse()
local angles = CFrame.Angles

local R15 = { Root = "Hips", Waist = "Chest", Neck = "Head", RightShoulder = "UpperR", RightElbow = "LowerR", RightWrist = "HandR", LeftShoulder = "UpperL", LeftElbow = "LowerL", LeftWrist = "HandL", RightHip = "LegR", LeftHip = "LegL", RightKnee = "KneeR", LeftKnee = "KneeL", RightAnkle = "FootR", LeftAnkle = "FootL" }

-- how each kind of cloth behaves: hold = pull back to its cut shape at the top and at the hem, drag = how much wind it takes
local CLOTH = {
	Cape = { hold = { 0.10, 0.012 }, drag = 1.75, side = true, gravity = 46 },
	Sk = { hold = { 0.30, 0.085 }, drag = 1.35, side = true, ring = true, gravity = 34 },
	Lap = { hold = { 0.22, 0.06 }, drag = 1.0, gravity = 60 },
	Beard = { hold = { 0.5, 0.25 }, drag = 0.8, gravity = 20 },
}

local function newFigure(model, parent)
	model.Parent = parent
	return setmetatable({ model = model, index = {}, names = {}, parentOf = {}, rest = {}, T = {}, W = {}, home = {}, target = {}, chains = {}, springs = {}, extra = {}, size = 1, stretch = 0.25, blinkAt = 1.5, seed = #model:GetDescendants() * 0.37 % 10, calm = 0 }, Figure)
end
function Figure:add(name, parentIndex, rest, target)
	local i = #self.names + 1
	self.names[i], self.parentOf[i], self.rest[i], self.T[i], self.target[i] = name, parentIndex or 0, rest, ID, target or false
	self.index[name] = self.index[name] or i
	self.home[i] = if parentIndex then self.home[parentIndex] * rest else rest
	self.W[i] = self.home[i]
	return i
end
local function ghost(model)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide, d.CanTouch, d.CanQuery, d.Massless = false, false, false, true
		end
	end
end
local function split(name)
	return name:match("^(%a-)(%w*)_(%d+)$")
end
local KINDS = { "Cape", "Beard", "Lap", "Sk" }
local function kindOf(name)
	if not name:find("_%d") then
		return nil
	end
	for _, kind in KINDS do
		if name:sub(1, #kind) == kind then
			return kind, name:sub(#kind + 1):match("^(%w*)_"), tonumber(name:match("_(%d+)$"))
		end
	end
end

-- the bones of a skinned model, as nodes under parentIndex
function Figure:bones(root, skip)
	local function walk(bone, parentIndex)
		local p = bone.Position
		local rest = if bone == root then ID else CFrame.new(-p.X, p.Y, -p.Z)
		local i = self:add(bone.Name, parentIndex, rest, bone)
		local kids = {}
		for _, child in bone:GetChildren() do
			if child:IsA("Bone") then
				table.insert(kids, child)
			end
		end
		table.sort(kids, function(a, b)
			return a.Name < b.Name
		end)
		for _, child in kids do
			walk(child, i)
		end
	end
	walk(root, nil)
end

-- keep: drive this very model instead of a copy (the Artifact Villager in her tent)
function Figure.skinned(source, parent, scale, keep)
	local model = if keep then source else source:Clone()
	if scale and scale ~= 1 then
		model:ScaleTo(model:GetScale() * scale)
	end
	ghost(model)
	local self = newFigure(model, parent)
	self.root = model:FindFirstChild("RootPart", true)
	self.root.Anchored, self.root.Transparency = true, 1
	self:bones(self.root:FindFirstChildWhichIsA("Bone"))
	self.size = scale or 1
	self.feet = 0
	self:finish()
	return self
end

function Figure.r15(source, parent)
	local model = source:Clone()
	ghost(model)
	local self = newFigure(model, parent)
	self.root = model:WaitForChild("HumanoidRootPart")
	self.root.Anchored = true
	local lowest, joints, first = math.huge, {}, nil
	for _, d in model:GetDescendants() do
		if d:IsA("AnimationConstraint") or d:IsA("Motor6D") then
			local name = R15[d.Name]
			if name then
				local motor = d:IsA("Motor6D")
				local p0, p1 = if motor then d.Part0 else d.Attachment0.Parent, if motor then d.Part1 else d.Attachment1.Parent
				joints[p1] = { name = name, from = p0, c0 = if motor then d.C0 else d.Attachment0.CFrame, c1 = if motor then d.C1 else d.Attachment1.CFrame, joint = d }
			end
		elseif d:IsA("BasePart") and d.Name:find("Foot") then
			lowest = min(lowest, d.Position.Y - d.Size.Y / 2)
		elseif d:IsA("FaceControls") then
			self.face = d
		end
	end
	self.feet = self.root.Position.Y - lowest
	self.stretch = 1.3
	first = self:add("Root", nil, ID, nil)
	local function place(part)
		local j = joints[part]
		if j.index then
			return j.index
		end
		local up = joints[j.from]
		local parentIndex = if up then place(j.from) else first
		j.index = self:add(j.name, parentIndex, if up then up.c1:Inverse() * j.c0 else j.c0, j.joint)
		return j.index
	end
	for part in joints do
		place(part)
	end
	self:finish()
	return self
end

-- a skinned cloth model for a body that has none: its Chest and Hips bones follow the body's
function Figure:wear(source)
	local cloth = source:Clone()
	ghost(cloth)
	local root = cloth:FindFirstChild("RootPart", true)
	root.Anchored, root.Transparency = true, 1
	cloth.Parent = self.model
	table.insert(self.extra, root)
	for _, bone in root:FindFirstChildWhichIsA("Bone"):GetChildren() do
		local p = bone.Position
		local at = CFrame.new(-p.X, p.Y, -p.Z)
		local body = self.index[bone.Name]
		local anchor = self:add("Wear" .. bone.Name, body, self.home[body]:Inverse() * at, nil)
		self.follow = self.follow or {}
		table.insert(self.follow, { node = anchor, bone = bone, at = at })
		local function walk(b, parentIndex)
			local q = b.Position
			local i = self:add(b.Name, parentIndex, CFrame.new(-q.X, q.Y, -q.Z), b)
			for _, child in b:GetChildren() do
				if child:IsA("Bone") then
					walk(child, i)
				end
			end
		end
		for _, child in bone:GetChildren() do
			if child:IsA("Bone") then
				walk(child, anchor)
			end
		end
	end
	self:finish()
end

-- finds the chains of cloth and the order to work the nodes in
function Figure:finish()
	self.chains, self.body = {}, {}
	local found = {}
	for i, name in self.names do
		local kind, id, j = kindOf(name)
		if kind then
			local key = kind .. id
			local chain = found[key]
			if not chain then
				chain = { kind = kind, id = id, nodes = {}, set = CLOTH[kind] }
				found[key] = chain
				table.insert(self.chains, chain)
			end
			chain.nodes[j + 1] = i
		else
			table.insert(self.body, i)
		end
	end
	table.sort(self.chains, function(a, b)
		return a.kind .. a.id < b.kind .. b.id
	end)
	local lists = {}
	for _, chain in self.chains do
		local n = #chain.nodes
		chain.anchor = self.parentOf[chain.nodes[1]]
		chain.p, chain.old, chain.goal, chain.len = {}, {}, {}, {}
		local base = self.home[chain.anchor]
		for j = 1, n do
			chain.goal[j] = base:PointToObjectSpace(self.home[chain.nodes[j]].Position)
		end
		chain.goal[n + 1] = chain.goal[n] + (if n > 1 then chain.goal[n] - chain.goal[n - 1] else Vector3.new(0, -0.5, 0)) * 0.95
		for j = 1, n do
			chain.len[j] = (chain.goal[j + 1] - chain.goal[j]).Magnitude
		end
		lists[chain.kind] = lists[chain.kind] or {}
		table.insert(lists[chain.kind], chain)
	end
	for kind, list in lists do
		if CLOTH[kind].side then
			for k, chain in list do
				local other = list[k + 1] or (if CLOTH[kind].ring and #list > 7 then list[1] else nil)
				if kind == "Cape" and #list > 7 and k == #list then
					other = list[1]
				end
				chain.beside = other
				if other then
					chain.gap = {}
					for j = 1, #chain.goal do
						chain.gap[j] = (chain.goal[j] - (other.goal[j] or chain.goal[j])).Magnitude
					end
				end
			end
		end
	end
	self.fresh = true
end

-- ---------- springs ----------
-- f: how quick (turns a second), z: under 1 it swings past and back
function Figure:soft(key, target, f, z, dt)
	local s = self.springs[key]
	if not s or self.fresh then
		self.springs[key] = { x = target, v = target * 0 }
		return target
	end
	local w = 2 * math.pi * f
	local steps = if dt > 0.02 then 2 else 1
	local h = dt / steps
	for _ = 1, steps do
		s.v += ((target - s.x) * (w * w) - s.v * (2 * z * w)) * h
		s.x += s.v * h
	end
	return s.x
end

local function swing(from, to)
	if from.Magnitude < 1e-4 or to.Magnitude < 1e-4 then
		return ID
	end
	return CFrame.fromRotationBetweenVectors(from.Unit, to.Unit)
end

-- ---------- one frame ----------
-- at: where the feet are (looks along its -Z).  p: the pose, all optional:
--   walk 0..1, phase (radians), drop (studs the hips sink), lean (+ forward), roll, twist, pitch (+ up), yaw, tilt
--   handR, handL = { "Head" | "Chest" | "Body", Vector3 } where the hand goes in that frame (nil: it hangs and swings)
--   squint, shut, brow (-1..1), worry (-1 angry .. 1 afraid), open (mouth), smile, look = Vector2
--   quick: how fast it moves (1 is calm, 2 is startled)
-- wind: Vector3, studs a second, at this place.
local NONE = {}
function Figure:update(at, p, t, dt, wind)
	p = p or NONE
	if self.lastAt and (at.Position - self.lastAt.Position).Magnitude > 5 + 60 * dt then
		self.fresh = true
	end
	self.lastAt = at
	local T, W, rest, index, k = self.T, self.W, self.rest, self.index, self.size
	local q = p.quick or 1
	local w, ph = self:soft("walk", p.walk or 0, 1.6, 1, dt), p.phase or 0
	local s, c = sin(ph), cos(ph)
	local seed = self.seed
	local push = wind.Magnitude / 60
	-- the wind shoves the body in gusts
	local local_ = at:VectorToObjectSpace(wind) / 60
	local gust = push * (0.55 + 0.9 * noise(t * 1.7, seed) + 0.35 * noise(t * 6.1, seed + 3))
	local breath = sin(t * 1.55 + seed)
	local idle = 1 - w
	local lean = self:soft("lean", (p.lean or 0) - 0.13 * local_.Z * gust, 1.3 * q, 0.62, dt)
	local roll = self:soft("roll", (p.roll or 0) - 0.12 * local_.X * gust + 0.02 * sin(t * 0.55 + seed) * idle, 1.2 * q, 0.6, dt)
	local twist = self:soft("twist", (p.twist or 0) + 0.03 * sin(t * 0.43 + seed * 2) * idle, 1.3 * q, 0.7, dt)
	local drop = self:soft("drop", p.drop or 0, 1.4 * q, 0.72, dt)
	local pitch = self:soft("pitch", (p.pitch or 0) + 0.05 * noise(t * 0.5, seed) - 0.10 * push * noise(t * 3, seed + 1), 1.9 * q, 0.62, dt)
	local yaw = self:soft("yaw", (p.yaw or 0) + 0.10 * noise(t * 0.35, seed + 5) * (1 - push), 1.7 * q, 0.7, dt)
	local tilt = self:soft("tilt", (p.tilt or 0) + 0.06 * noise(t * 0.4, seed + 9), 1.5 * q, 0.7, dt)
	local function set(name, frame)
		local i = index[name]
		if i then
			T[i] = frame
		end
	end
	local spine = index.Spine ~= nil
	set("Hips", CFrame.new((0.10 * w * s + 0.05 * sin(t * 0.55 + seed) * idle) * k, (0.15 * w * abs(c) - 0.05 * w + 0.012 * breath) * k - drop, 0) * angles(-lean * 0.45, 0.10 * w * s + twist * 0.35, -0.045 * w * s + roll * 0.45))
	set("Spine", angles(-lean * 0.25 + 0.01 * breath, -0.09 * w * s + twist * 0.3, 0.03 * w * s + roll * 0.25))
	set("Chest", CFrame.new(0, 0.02 * breath * k, 0) * angles(-lean * (if spine then 0.3 else 0.55) + 0.02 * breath + 0.03 * w * sin(ph * 2 + 0.6), -0.10 * w * s + twist * 0.35, 0.03 * w * s + roll * 0.3))
	set("Neck", angles(pitch * 0.35 + lean * 0.25, yaw * 0.35 + 0.04 * w * s, tilt * 0.4))
	local headShare = if index.Neck then 0.65 else 1
	set("Head", angles(pitch * headShare + lean * (if index.Neck then 0.35 else 0.6) + 0.035 * w * sin(ph * 2 + 1.4), yaw * headShare + 0.04 * w * s, tilt * 0.6 - roll * 0.5))
	for _, side in { "R", "L" } do
		local m = if side == "R" then 1 else -1
		local lift = max(0, cos(ph) * m)
		set("Leg" .. side, CFrame.new(0, drop + 0.30 * lift * w * k, -drop * 0.10) * angles(0.42 * w * s * m, 0, 0))
		set("Knee" .. side, angles(-0.5 * w * lift, 0, 0))
		set("Foot" .. side, angles(-0.30 * w * s * m - 0.25 * lift * w, 0, 0))
	end
	-- ----- face -----
	local nowBlink = 0
	if t > self.blinkAt + 0.16 or t < self.blinkAt - 8 then
		self.blinkAt = t + 1.4 + 3.4 * (0.5 + 0.5 * noise(t * 3.3, seed + 20)) * (1 - 0.6 * push)
	elseif t > self.blinkAt then
		nowBlink = sin(math.pi * (t - self.blinkAt) / 0.16)
	end
	local squint = clamp(self:soft("squint", (p.squint or 0) + (if (p.squint or 0) > 0.05 then 0.22 * noise(t * 2.6, seed + 7) else 0), 3.2, 0.85, dt), 0, 1)
	local shut = max(clamp(self:soft("shut", p.shut or 0, 4.5, 1, dt), 0, 1), nowBlink)
	local brow = self:soft("brow", (p.brow or 0) + 0.12 * noise(t * 0.8, seed + 11), 3, 0.7, dt)
	local worry = self:soft("worry", p.worry or 0, 2.6, 0.8, dt)
	local open = clamp(self:soft("open", p.open or 0, 4, 0.8, dt), 0, 1)
	local smile = self:soft("smile", p.smile or 0, 2.5, 1, dt)
	local look = p.look or Vector2.zero
	local ex, ey = self:soft("ex", look.X + 0.35 * noise(math.floor(t * 0.9 + seed) * 3.7, seed), 7, 0.9, dt), self:soft("ey", look.Y, 7, 0.9, dt)
	if self.face then
		local f = self.face
		local lid = max(shut, squint * 0.72)
		f.LeftEyeClosed, f.RightEyeClosed = lid, lid
		f.LeftCheekRaiser, f.RightCheekRaiser = squint, squint
		f.JawDrop = open * 0.85
		f.LeftInnerBrowRaiser, f.RightInnerBrowRaiser = clamp(worry, 0, 1), clamp(worry, 0, 1)
		f.LeftOuterBrowRaiser, f.RightOuterBrowRaiser = clamp(brow, 0, 1), clamp(brow, 0, 1)
		local low = clamp(max(-brow, squint * 0.8), 0, 1)
		f.LeftBrowLowerer, f.RightBrowLowerer, f.Corrugator = low, low, clamp(squint, 0, 1)
		f.LeftLipCornerPuller, f.RightLipCornerPuller = clamp(smile, 0, 1), clamp(smile, 0, 1)
		f.LeftLipStretcher, f.RightLipStretcher = squint * 0.6, squint * 0.6
		f.EyesLookLeft, f.EyesLookRight = clamp(-ex, 0, 1), clamp(ex, 0, 1)
	else
		local up, down = (1 - 0.62 * squint) * (1 - shut), (1 - 0.80 * squint) * (1 - shut)
		for _, side in { "R", "L" } do
			local m = if side == "R" then 1 else -1
			set("LidU" .. side, angles(0.95 * up, 0, 0))
			set("LidD" .. side, angles(-0.92 * down, 0, 0))
			set("Eye" .. side, CFrame.new(ex * 0.05 * k, ey * 0.04 * k, 0))
			set("Brow" .. side, CFrame.new(0, (0.11 * brow - 0.09 * squint) * k, 0) * angles(0, 0, -m * (0.34 * worry - 0.18 * squint)))
		end
		set("Jaw", CFrame.new(0, -0.10 * open * k, 0) * angles(-0.20 * open + 0.05 * smile, 0, 0))
		local hidden = CFrame.new(0, 0, 0.6 * k)
		set("MouthA", if open > 0.3 then hidden else CFrame.new(0, -0.02 * k, 0.03 * k * max(0, -smile)))
		set("MouthB", if open > 0.3 then CFrame.new(0, 0, 0.05 * k * (1 - open)) else hidden)
	end
	set("HaloIn", angles(0, 0, t * 0.22))
	set("Halo", CFrame.new(0, 0.05 * sin(t * 0.9) * k, 0) * angles(0.03 * sin(t * 0.7), 0, 0))

	-- ----- the body, from the feet up; an arm is worked out when its shoulder is reached -----
	local base = at * CFrame.new(0, self.feet, 0)
	self.root.CFrame = base
	for _, r in self.extra do
		r.CFrame = base
	end
	for _, i in self.body do
		local up = self.parentOf[i]
		local frame = (if up == 0 then base else W[up]) * rest[i]
		local name = self.names[i]
		if name == "UpperR" or name == "UpperL" then
			local side = name:sub(6)
			local m = if side == "R" then 1 else -1
			local li, hi = index["Lower" .. side], index["Hand" .. side]
			local a, b = rest[li].Position, rest[hi].Position
			-- where the hand hangs by itself: swings against the legs, trails the turning chest
			local hang = W[up] * (self.home[up]:Inverse() * self.home[hi]).Position
			hang += at:VectorToWorldSpace(Vector3.new(m * 0.10 * push, 0.12 * w * abs(s) + 0.03 * breath, (0.75 * w * s * m) - 0.05) * k) + wind * 0.004 * k
			local want = p["hand" .. side]
			local goal = hang
			if want then
				local where = if want[1] == "Head" then W[index.Head] elseif want[1] == "Chest" then W[up] else at
				goal = where:PointToWorldSpace(want[2])
			end
			local held = self:soft("hand" .. side, at:PointToObjectSpace(goal), 1.9 * q, 0.62, dt)
			goal = at:PointToWorldSpace(held)
			local S = frame.Position
			local reach = goal - S
			local l1, l2 = a.Magnitude, b.Magnitude
			-- a short arm gets there with its shoulder: the sleeve slides out from under the shawl
			local short = clamp(reach.Magnitude - (l1 + l2) * 0.97, 0, self.stretch)
			local shift = if want and short > 0.01 then reach.Unit * short else ZERO
			S += shift
			reach -= shift
			local d = clamp(reach.Magnitude, abs(l1 - l2) + 0.05, l1 + l2 - 0.02)
			local dir = if reach.Magnitude > 0.01 then reach.Unit else Vector3.new(0, -1, 0)
			local along = (l1 * l1 - l2 * l2 + d * d) / (2 * d)
			local out = sqrt(max(0, l1 * l1 - along * along))
			local pole = at:VectorToWorldSpace(Vector3.new(m * 0.75, -0.9, 0.45))
			pole -= dir * pole:Dot(dir)
			local E = S + dir * along + (if pole.Magnitude > 0.01 then pole.Unit else ZERO) * out
			T[i] = CFrame.new(frame:VectorToObjectSpace(shift)) * swing(a, frame:VectorToObjectSpace(E - S))
			W[i] = frame * T[i]
			local lower = W[i] * rest[li]
			T[li] = swing(b, lower:VectorToObjectSpace(S + dir * d - lower.Position))
			local turn = p["wrist" .. side]
			T[hi] = if turn then turn else angles(0.10 * w * s, 0, 0)
			continue
		end
		W[i] = frame * T[i]
	end

	self:cloth(t, dt, wind, at)
	self:apply(base)
	self.fresh = false
end

-- ---------- cloth ----------
function Figure:cloth(t, dt, wind, at)
	local W, k = self.W, self.size
	local chains = self.chains
	if #chains == 0 then
		return
	end
	local runs, h = 2, clamp(dt, 1 / 240, 1 / 24) / 2
	if self.fresh then
		for _, chain in chains do
			local base = W[chain.anchor]
			for j, g in chain.goal do
				local q = base * g
				chain.p[j], chain.old[j] = q, q
			end
		end
		runs, h = 50, 1 / 100
	end
	local hips = W[self.index.WearHips or self.index.Hips or 1]
	local floor = at.Position.Y + 0.08
	local speed = wind.Magnitude
	local aside = if speed > 0.1 then wind.Unit:Cross(Vector3.yAxis) else Vector3.xAxis
	for run = 1, runs do
		local now = t + (if self.fresh then run * h else 0)
		for _, chain in chains do
			local base, set, p, old, goal, len = W[chain.anchor], chain.set, chain.p, chain.old, chain.goal, chain.len
			local n = #goal
			p[1] = base * goal[1]
			old[1] = p[1]
			for j = 2, n do
				local x = p[j]
				local v = (x - old[j]) / h
				-- rough air: gusts that roll along the cloth
				local gx = noise(x.X * 0.16 + now * 2.2, x.Y * 0.21, x.Z * 0.16)
				local gy = noise(x.X * 0.25 - now * 3.1, x.Z * 0.25, now * 0.9 + 7)
				local gz = noise(x.Z * 0.22 + now * 2.7, x.Y * 0.3, 3.3)
				local air = wind * (0.85 + 0.8 * gx) + (aside * gz * 0.8 + Vector3.yAxis * (gy * 0.65 + 0.12)) * speed
				local a = Vector3.new(0, -set.gravity, 0) + (air - v) * set.drag
				old[j] = x
				x += v * h * 0.985 + a * h * h
				local u = (j - 2) / max(n - 2, 1)
				local hold = 1 - (1 - (set.hold[1] + (set.hold[2] - set.hold[1]) * u)) ^ (h * 60)
				p[j] = x + (base * goal[j] - x) * hold
			end
		end
		for _ = 1, 2 do
			for _, chain in chains do
				local p, len = chain.p, chain.len
				local other = chain.beside
				if other then
					for j = 2, #p do
						local q = other.p[j]
						if q then
							local d = q - p[j]
							local m = d.Magnitude
							local want = clamp(m, chain.gap[j] * 0.72, chain.gap[j] * 1.12)
							if m > 1e-4 and want ~= m then
								local fix = d * ((m - want) / m * 0.5)
								p[j] += fix
								other.p[j] = q - fix
							end
						end
					end
				end
				for j = 2, #p do
					local d = p[j] - p[j - 1]
					local m = d.Magnitude
					if m > 1e-4 then
						local fix = d * ((m - len[j - 1]) / m)
						if j == 2 then
							p[j] -= fix
						else
							p[j] -= fix * 0.7
							p[j - 1] += fix * 0.3
						end
					end
				end
			end
			-- the body is in the way
			for _, chain in chains do
				local p, goal, base = chain.p, chain.goal, W[chain.anchor]
				if chain.kind == "Sk" then
					local o = hips.Position
					for j = 2, #p do
						local g = base * goal[j]
						local gx, gz = g.X - o.X, g.Z - o.Z
						local least = sqrt(gx * gx + gz * gz) * 0.80
						local x = p[j]
						local dx, dz = x.X - o.X, x.Z - o.Z
						local r = sqrt(dx * dx + dz * dz)
						if r < least and r > 1e-3 then
							x = Vector3.new(o.X + dx / r * least, x.Y, o.Z + dz / r * least)
						end
						p[j] = if x.Y < floor then Vector3.new(x.X, floor, x.Z) else x
					end
				elseif chain.kind == "Cape" and #chain.goal > 3 then
					local back = 0.72
					for j = 2, #p do
						local l = base:PointToObjectSpace(p[j])
						local least = goal[j].Z * back
						if l.Z < least and abs(l.X) < 2.2 * k then
							p[j] = base * Vector3.new(l.X, l.Y, least)
						end
						if p[j].Y < floor then
							p[j] = Vector3.new(p[j].X, floor, p[j].Z)
						end
					end
				end
			end
		end
	end
	-- the bones follow the points
	local T, rest, parentOf = self.T, self.rest, self.parentOf
	for _, chain in chains do
		local p, goal = chain.p, chain.goal
		for j, i in chain.nodes do
			local frame = W[parentOf[i]] * rest[i]
			T[i] = swing(goal[j + 1] - goal[j], frame:VectorToObjectSpace(p[j + 1] - p[j]))
			W[i] = frame * T[i]
		end
	end
end

function Figure:apply(base)
	local T, target = self.T, self.target
	for i, thing in target do
		if thing then
			thing.Transform = if thing:IsA("Bone") then FLIP * T[i] * BACK else T[i]
		end
	end
	if self.follow then
		for _, f in self.follow do
			f.bone.Transform = FLIP * (f.at:Inverse() * base:ToObjectSpace(self.W[f.node])) * BACK
		end
	end
end

-- where a node is now
function Figure:frame(name)
	return self.W[self.index[name]]
end
function Figure:tint(color, only)
	for _, d in self.model:GetDescendants() do
		if d:IsA("SurfaceAppearance") and (not only or d.Parent.Name:find(only)) then
			d.Color = color
		end
	end
end
function Figure:show(parent)
	if self.model.Parent ~= parent then
		self.model.Parent = parent
		self.fresh = true
	end
end
function Figure:destroy()
	self.model:Destroy()
end
return Figure
