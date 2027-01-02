-- OutroAnimals: the animals that come home in the outro (Blender models with bones: ServerStorage.OutroKit.Animals), copies on
-- this screen only. No animation assets: place() bends the bones every frame from a pose.
--   four legs  walk, trot, bound and hop (feet do not slide: phase = way / stride), graze, look about, ears and tail
--   wings      flap, glide, fold; the crane's neck and legs
--   fish       swims; butterfly: beats its wings
-- In here every animal looks to -Z with its right side at +X.
local Animals = {}
Animals.__index = Animals
local sin, cos, max, min, clamp, noise, pi = math.sin, math.cos, math.max, math.min, math.clamp, math.noise, math.pi
local angles = CFrame.Angles
local FLIP = CFrame.Angles(0, pi, 0) -- the bones look to +Z
local BACK = FLIP:Inverse()
local ID = CFrame.identity

-- how each is built: leg = its length in the model, swing = how far a leg swings (radians), graze = neck, neck2, head, body
local KIND = {
	Stag = { leg = 3.1, swing = 0.42, graze = { -1.25, -0.75, 0.55, 0.16 }, ears = 0.35 },
	Doe = { leg = 3.1, swing = 0.42, graze = { -1.25, -0.75, 0.55, 0.16 }, ears = 0.45 },
	Fawn = { leg = 3.1, swing = 0.46, graze = { -1.25, -0.75, 0.55, 0.16 }, ears = 0.5 },
	Fox = { leg = 2.0, swing = 0.50, graze = { -0.9, 0, 0.35, 0.12 }, ears = 0.3, tail = 0.22 },
	Bear = { leg = 2.9, swing = 0.34, graze = { -0.55, 0, 0.05, 0.10 }, ears = 0.2 },
	Rabbit = { leg = 1.1, swing = 0.5, graze = { -0.35, 0, 0.05, 0.10 }, ears = 0.25, hopper = true },
	Squirrel = { leg = 1, swing = 0.4, graze = { 0, 0, -0.35, 0.05 }, ears = 0.3, tail = 0.08 },
	Songbird = { wing = { 0.85, 0.55 }, legs = false },
	Crane = { wing = { 0.55, 0.42, 0.34 } },
	Duck = { wing = { 0.85, 0.5 } },
	Fish = {},
	Butterfly = {},
}
Animals.Kind = KIND
local GAITS = { -- when each leg swings: front left, front right, hind left, hind right (part of a turn)
	walk = { 0.25, 0.75, 0, 0.5 },
	trot = { 0, 0.5, 0.5, 0 },
	bound = { 0, 0.08, 0.46, 0.54 },
}
local LEGS = { "FL", "FR", "HL", "HR" }

function Animals.new(kit, kind, parent, scale, tint)
	local model = kit[kind]:Clone()
	model:ScaleTo(model:GetScale() * scale)
	local mesh = model:FindFirstChildWhichIsA("MeshPart", true)
	mesh.Anchored, mesh.CanCollide, mesh.CanTouch, mesh.CanQuery = true, false, false, false
	mesh.CastShadow = scale > 0.4
	local bones = {}
	for _, d in mesh:GetDescendants() do
		if d:IsA("Bone") then
			bones[d.Name] = d
		end
	end
	local skin = mesh:FindFirstChildOfClass("SurfaceAppearance")
	if tint and skin then
		skin.Color = tint
	end
	model.Parent = parent
	local spec = KIND[kind]
	return setmetatable({ kind = kind, spec = spec, model = model, mesh = mesh, bones = bones, size = scale, middle = CFrame.new(-bones.Root.Position), s = {}, seed = math.random() * 10 + #parent:GetChildren(), parent = parent,
		stride = if spec.leg then 2 * pi * spec.leg * scale * spec.swing else 1, twitch = 0 }, Animals)
end

function Animals:resize(scale)
	if self.size ~= scale then
		self.model:ScaleTo(self.model:GetScale() * scale / self.size)
		self.size, self.middle = scale, CFrame.new(-self.bones.Root.Position)
	end
end

function Animals:ease(key, target, rate, dt) -- a value that follows its target
	local now = self.s[key]
	if not now or self.fresh then
		now = target
	else
		now += (target - now) * min(1, rate * dt)
	end
	self.s[key] = now
	return now
end

-- at: where the feet are (looks along -Z). p, all optional:
--   way (studs walked so far), go 0..1 (how much it moves), gait, graze 0..1, pitch, yaw (head), wag, sit
--   hop 0..1 (where in a hop), flap (radians of the beat), glide 0..1, fold 0..1, stretch (crane: neck and legs as in flight)
function Animals:place(at, p, t, dt)
	if self.model.Parent == nil then
		self.model.Parent = self.parent
		self.fresh = true
	end
	if self.last and math.abs(t - self.last) > 0.6 then
		self.fresh = true
	end
	self.last = t
	local spec, bones, k, seed = self.spec, self.bones, self.size, self.seed
	local function set(name, frame)
		local bone = bones[name]
		if bone then
			bone.Transform = FLIP * frame * BACK
		end
	end
	local pitch, yaw = self:ease("pitch", p.pitch or 0, p.quick or 5, dt), self:ease("yaw", p.yaw or 0, p.quick or 5, dt)
	local breath = sin(t * 2.1 + seed)
	-- ears and tail answer to little sounds
	if t > self.twitch or t < self.twitch - 6 then
		self.twitch = t + 0.9 + 2.4 * (0.5 + 0.5 * noise(t * 5, seed))
		self.ear = if noise(t * 9, seed + 3) > 0 then "R" else "L"
	end
	local flick = sin(pi * clamp((self.twitch - t) / 0.22, 0, 1))
	for _, side in { "R", "L" } do
		local m = if side == "R" then 1 else -1
		local own = (if self.ear == side then flick else 0) * (spec.ears or 0)
		set("Ear" .. side, angles(0.05 * breath - own * 0.6, -m * own, m * own * 0.4))
		set("EarT" .. side, angles(-0.12 - own * 0.8 + (p.earBack or 0), 0, 0))
	end
	local bob, tip = 0, 0
	if spec.leg then
		local go = self:ease("go", p.go or 0, 6, dt)
		local graze = self:ease("graze", p.graze or 0, 2.4, dt)
		local g = spec.graze
		if spec.hopper then
			local u = p.hop or 0
			local air = sin(pi * clamp(u / 0.62, 0, 1)) * go
			local push = sin(pi * clamp((u - 0.62) / 0.38, 0, 1)) * go
			bob = 1.15 * k * air - 0.16 * k * push
			tip = (0.30 * cos(pi * clamp(u / 0.62, 0, 1))) * go * (if u < 0.62 then 1 else 0)
			set("Hips", angles(-0.10 * air + 0.16 * push, 0, 0))
			set("Spine", angles(0.10 * air - 0.12 * push, 0, 0))
			for _, side in { "R", "L" } do
				set("UpH" .. side, angles(-0.95 * air + 0.25 * push, 0, 0))
				set("LoH" .. side, angles(0.75 * air, 0, 0))
				set("FtH" .. side, angles(-0.75 * air, 0, 0))
				set("UpF" .. side, angles(0.75 * air * cos(pi * clamp(u / 0.62, 0, 1)) - 0.2 * push, 0, 0))
				set("LoF" .. side, angles(-0.35 * air, 0, 0))
			end
		else
			local turn = (p.way or 0) / self.stride * 2 * pi
			local gait = GAITS[p.gait or "walk"]
			local bound = p.gait == "bound"
			local swing = spec.swing * (if bound then 1.55 else 1) * go
			for i, leg in LEGS do
				local ph = turn - gait[i] * 2 * pi
				local s, lift = sin(ph), max(0, cos(ph)) * go
				local stand = -tip
				if i <= 2 then
					set("Up" .. leg, angles(swing * s + g[4] * graze + stand + 0.14 * lift, 0, 0))
					set("Lo" .. leg, angles(-1.05 * lift, 0, 0))
					set("Ft" .. leg, angles(-0.45 * lift + 0.12 * go * max(0, s), 0, 0))
				else
					set("Up" .. leg, angles(swing * s + 0.34 * lift + g[4] * graze, 0, 0))
					set("Lo" .. leg, angles(-0.85 * lift, 0, 0))
					set("Ft" .. leg, angles(0.62 * lift, 0, 0))
				end
			end
			bob = (if bound then 0.55 * max(0, sin(turn + 0.6)) else 0.07 * sin(turn * 2)) * go * k * spec.leg * 0.5
			tip = (if bound then 0.16 * sin(turn + 1.4) else 0) * go - g[4] * graze
			set("Hips", CFrame.new(0, 0, 0) * angles(0, 0.05 * go * sin(turn), 0.045 * go * cos(turn)))
			set("Spine", angles(0.012 * breath, -0.05 * go * sin(turn), 0))
			set("Chest", angles(0.012 * breath, -0.05 * go * sin(turn), -0.04 * go * cos(turn)))
		end
		local nod = 0.06 * go * sin((p.way or 0) / self.stride * 4 * pi + 0.8)
		local idle = (1 - go) * (1 - graze)
		local sniff = graze * 0.06 * sin(t * 7 + seed)
		yaw += 0.10 * idle * noise(t * 0.4, seed)
		if bones.Neck2 then
			set("Neck", angles(g[1] * graze + pitch * 0.35 + nod, yaw * 0.35, 0))
			set("Neck2", angles(g[2] * graze + pitch * 0.25, yaw * 0.25, 0))
			set("Head", angles(g[3] * graze + pitch * 0.40 - nod * 1.2 + sniff + 0.05 * idle * noise(t * 0.6, seed + 4), yaw * 0.40, 0.10 * noise(t * 0.3, seed + 8) * idle))
		else
			set("Neck", angles(g[1] * graze + pitch * 0.45 + nod, yaw * 0.45, 0))
			set("Head", angles(g[3] * graze + pitch * 0.55 - nod + sniff, yaw * 0.55, (p.roll or 0) + 0.08 * noise(t * 0.3, seed + 8) * idle))
		end
		local wag = (p.wag or 0) * sin(t * 9 + seed)
		local sway = (spec.tail or 0.1) * sin(t * 1.7 + seed)
		set("Tail1", angles((p.tail or 0) + flick * (if spec.tail then 0 else 0.8), sway + wag, 0))
		set("Tail2", angles(0.10 + 0.04 * breath, sway * 1.2 + wag * 0.6, 0))
		set("Tail3", angles(0.14, sway * 1.4, 0))
		if self.kind == "Squirrel" then -- it turns its acorn and nibbles
			local nib = sin(t * 15) * (p.nibble or 0)
			set("ArmR", angles(0.16 + 0.10 * nib, 0, 0))
			set("ArmL", angles(0.16 - 0.10 * nib, 0, 0))
			set("Chest", angles(-0.05 + 0.03 * breath, 0, 0))
		end
	elseif spec.wing then
		local fold = self:ease("fold", p.fold or 0, 6, dt)
		local glide = p.glide or 0
		local beat = p.flap or 0
		local open = 1 - fold
		for _, side in { "R", "L" } do
			local m = if side == "R" then 1 else -1
			for i, name in { "WingA", "WingB", "WingC" } do
				local a = spec.wing[i]
				if a then
					-- the tip follows the shoulder a little later; gliding wings are held out, bent up a little
					local up = (1 - glide) * a * sin(beat - (i - 1) * 0.85) + glide * (if i == 1 then 0.16 else -0.05) + (if i == 1 then 0.10 else 0)
					local sweep = if i == 1 then -1.42 elseif #spec.wing == 2 then -0.05 elseif i == 2 then 2.75 else -2.7
					set(name .. side, angles(0, m * sweep * fold, 0) * angles(0, 0, m * (up * open + (if i == 1 then -0.10 * fold else 0))))
				end
			end
		end
		bob = -0.10 * k * sin(beat) * open * (1 - glide) * (if self.kind == "Crane" then 4 else 1)
		local stretch = self:ease("stretch", p.stretch or 0, 4, dt)
		if self.kind == "Crane" then
			set("Neck", angles(-0.85 * stretch + pitch * 0.3, yaw * 0.3, 0))
			set("Neck2", angles(-0.42 * stretch + pitch * 0.2 + 0.04 * breath, yaw * 0.2, 0))
			set("Neck3", angles(-0.10 * stretch, 0, 0))
			set("Head", angles(1.30 * stretch + pitch * 0.4, yaw * 0.5, 0))
			for _, side in { "R", "L" } do
				local m = if side == "R" then 1 else -1
				local s = (p.go or 0) * sin((p.way or 0) * 1.1 / k + (if m > 0 then 0 else pi))
				local lift = max(0, (p.go or 0) * cos((p.way or 0) * 1.1 / k + (if m > 0 then 0 else pi)))
				set("Leg" .. side, angles(-1.42 * stretch + 0.4 * s + 0.5 * lift, 0, 0))
				set("Shin" .. side, angles(0.06 * stretch - 0.9 * lift, 0, 0))
			end
			set("Tail1", angles(0.05 * breath, 0, 0))
		else
			set("Neck", angles(-0.55 * stretch + pitch * 0.4, yaw * 0.4, 0))
			set("Head", angles(0.55 * stretch + pitch * 0.6, yaw * 0.6, 0))
			set("Tail1", angles((p.tail or 0) + 0.05 * breath, 0.10 * sin(t * 6 + seed) * (p.wag or 0), 0))
		end
	elseif self.kind == "Fish" then
		local w = sin(t * 16 + seed)
		set("Mid", angles(0, 0.28 * w, 0))
		set("Tail1", angles(0, 0.45 * sin(t * 16 + seed - 0.9), 0))
	else -- butterfly
		local w = 0.25 + 0.95 * (0.5 + 0.5 * sin(p.flap or 0))
		set("WingAR", angles(0, 0, w))
		set("WingAL", angles(0, 0, -w))
	end
	self.mesh.CFrame = at * CFrame.new(0, bob, 0) * (if tip ~= 0 then CFrame.new(0, (spec.leg or 1) * k, 0) * angles(tip, 0, 0) * CFrame.new(0, -(spec.leg or 1) * k, 0) else ID) * self.middle
	self.fresh = false
end
function Animals:hide()
	self.model.Parent = nil
end
function Animals:destroy()
	self.model:Destroy()
end
return Animals
