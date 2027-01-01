-- IntroActors: the animals of the intro cutscene, clones on this screen only, posed every frame (IntroScene calls place()).
--   Camel   the camel's own clips (Shared.CamelAnim)
--   Scarab  the scarab pets' own body (Shared.Scarabs.ScarabBody); Soalar's is the Prism Scarab (owner, 2026-12-29)
-- The people are IntroFigure's.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Actors = {}

-- ---------- Camel ----------
local Camel = {}
Camel.__index = Camel
function Actors.camel(source, parent, scale)
	local Anim = require(Shared:WaitForChild("CamelAnim"))
	local model = source:Clone()
	model:ScaleTo(model:GetScale() * scale)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide, d.CanTouch, d.CanQuery, d.Anchored = false, false, false, d == model.PrimaryPart
		end
	end
	model.Parent = parent
	return setmetatable({ model = model, anim = Anim, bones = Anim.rig(model), a = {}, b = {} }, Camel)
end
-- clip at `time`, mixed by `mix` with clip2 at time2; rear 0..1 lifts the front legs
function Camel:place(at, clip, time, clip2, time2, mix, rear)
	local Anim = self.anim
	local pose = Anim.sample(Anim.Clips[clip], time, self.a)
	if clip2 and mix > 0 then
		Anim.mix(pose, Anim.sample(Anim.Clips[clip2], time2, self.b), mix)
	end
	rear = rear or 0
	if rear > 0 then
		Anim.add(pose, "Neck1", CFrame.Angles(0.35 * rear, 0, 0))
		local hind = CFrame.new(0, 0, 0.75 * self.bones.k)
		at = at * hind * CFrame.Angles(0.42 * rear, 0, 0) * hind:Inverse()
	end
	self.model:PivotTo(at)
	Anim.apply(self.bones, pose, 0.8)
end
function Camel:stride(clip) -- studs a second at 1x
	return self.anim.Clips[clip].speed * self.bones.k
end

-- ---------- Scarab ----------
local Scarab = {}
Scarab.__index = Scarab
function Actors.scarab(id, parent)
	local Body = require(Shared:WaitForChild("Scarabs"):WaitForChild("ScarabBody"))
	local Config = require(Shared.Scarabs.ScarabConfig)
	return setmetatable({ body = Body.new(id, parent), rise = Config.Rise, S = Config.List[id].scale }, Scarab)
end
function Scarab:place(at, now)
	self.body:pose(at * CFrame.new(0, self.rise * self.S, 0), now)
end
function Scarab:show(on)
	self.body.model.Parent = on
end
function Scarab:destroy()
	self.body:destroy()
end
return Actors
