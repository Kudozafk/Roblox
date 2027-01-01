-- ScarabHoverFx (2027-01-01): what the hovering Prism Scarab does to the world under it, on this screen: a violet glow under its
-- belly, sand blown outward in a ring (spray over water), and its crystals' light raining down.
--   local fx = HoverFx.new(def, parent)      fx:step(amount 0-1, frame, ground position, over water, moving studs/s)      fx:destroy()
local HoverFx = {}
HoverFx.__index = HoverFx
local player = game:GetService("Players").LocalPlayer
local SMOKE, SPARKLE = "rbxasset://textures/particles/smoke_main.dds", "rbxasset://textures/particles/sparkles_main.dds"
local SAND, SPRAY = ColorSequence.new(Color3.fromRGB(226, 176, 112), Color3.fromRGB(206, 154, 94)), ColorSequence.new(Color3.fromRGB(235, 248, 255), Color3.fromRGB(150, 210, 245))

local function keys(...)
	local t, a = {}, { ... }
	for i = 1, #a, 2 do
		table.insert(t, NumberSequenceKeypoint.new(a[i], a[i + 1]))
	end
	return NumberSequence.new(t)
end
local function new(class, props, parent)
	local inst = Instance.new(class)
	for key, value in props do
		inst[key] = value
	end
	inst.Parent = parent
	return inst
end

function HoverFx.new(def, parent)
	local S = def.scale
	local part = { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1 }
	local self = setmetatable({}, HoverFx)
	self.ground = new("Part", part, parent)
	self.ground.Name, self.ground.Size = "HoverGround", Vector3.new(S * 0.9, 0.2, S * 0.9)
	self.belly = new("Part", part, parent)
	self.belly.Name, self.belly.Size = "HoverBelly", Vector3.new(S * 0.7, 0.2, S * 0.9)
	-- sand pushed out along the ground, all round
	self.dust = new("ParticleEmitter", {
		Texture = SMOKE, Color = SAND, Rate = 0, Lifetime = NumberRange.new(0.5, 0.95), Speed = NumberRange.new(9, 15), Drag = 3.2, SpreadAngle = Vector2.new(0, 180), EmissionDirection = Enum.NormalId.Front,
		Size = keys(0, 1, 0.4, 2.3, 1, 3.6), Transparency = keys(0, 1, 0.12, 0.3, 0.55, 0.6, 1, 1), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60), LightInfluence = 1, Acceleration = Vector3.new(0, 1.6, 0),
	}, self.ground)
	-- light falling from its belly
	self.motes = new("ParticleEmitter", {
		Texture = SPARKLE, Color = ColorSequence.new(def.line, def.neon), Rate = 0, Lifetime = NumberRange.new(0.35, 0.6), Speed = NumberRange.new(5, 8), SpreadAngle = Vector2.new(14, 14), EmissionDirection = Enum.NormalId.Bottom,
		Size = keys(0, 0.5, 1, 0), Transparency = keys(0, 0.1, 1, 1), LightEmission = 1, LightInfluence = 0,
	}, self.belly)
	self.light = new("PointLight", { Color = def.neon, Range = 13, Brightness = 0, Shadows = false }, self.belly)
	return self
end

function HoverFx:step(amount, frame, ground, wet, speed)
	self.belly.CFrame = frame
	if ground then
		self.ground.CFrame = CFrame.new(ground + Vector3.new(0, 0.3, 0))
	end
	local less = if player:GetAttribute("ReducedEffects") == true then 0.3 else 1
	local color = if wet then SPRAY else SAND
	if self.wet ~= wet then
		self.wet, self.dust.Color = wet, color
	end
	self.dust.Rate = if ground then amount * less * (30 + math.min(speed, 34) * 0.8) else 0
	self.motes.Rate = amount * less * 26
	self.light.Brightness = amount * 0.8
end

function HoverFx:destroy()
	self.dust.Rate, self.motes.Rate = 0, 0
	task.delay(1, function()
		self.ground:Destroy()
		self.belly:Destroy()
	end)
	self.light:Destroy()
end

return HoverFx
