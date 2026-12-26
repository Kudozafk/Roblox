-- DroneClips: the drone's animation clips. These are the same curves as the actions on DroneRig in
-- FlyingWateringDrone.blend (IDLE_HOVER, FLY_FORWARD, ...), so the game moves exactly like the Blender previews and no
-- Animation asset or rig is needed.
--   Clips.sample(name, seconds) -> x, y, z (metres), pitch, roll, yaw (degrees)
--     pitch: nose down is positive;  roll: right side down is positive;  yaw: turning right is positive
local sin, pi = math.sin, math.pi
local tau = 2 * pi
local Clips = {}

local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function hover(a, pitch, roll)
	return function(u)
		return a * 0.012 * sin(tau * u + 0.6), a * 0.032 * sin(tau * u), -a * 0.010 * sin(tau * 2 * u),
			pitch + a * 0.8 * sin(tau * 2 * u + 1), roll + a * sin(tau * u + 2.1), a * 0.6 * sin(tau * u + 0.3)
	end
end

-- { seconds, loops, curve(u) with u from 0 to 1 }
Clips.List = {
	IDLE_HOVER = { 4, true, hover(1, 0, 0) },
	FLY_FORWARD = { 2, true, hover(0.45, 11, 0) },
	FLY_BACKWARD = { 2, true, hover(0.45, -7, 0) },
	BANK_LEFT = { 2, true, hover(0.4, 6, -15) },
	BANK_RIGHT = { 2, true, hover(0.4, 6, 15) },
	ASCEND = { 2, true, function(u)
		return 0, 0.012 * sin(tau * 2 * u), 0, -1.5 + 0.5 * sin(tau * u), 0.5 * sin(tau * 2 * u), 0
	end },
	DESCEND = { 2, true, function(u)
		return 0.006 * sin(tau * u), 0.018 * sin(tau * 2 * u), 0, 1.2 + 0.6 * sin(tau * 2 * u), 0.9 * sin(tau * u), 0.3 * sin(tau * u)
	end },
	WATERING_HOVER = { 3, true, function(u)
		return 0.008 * sin(tau * u), 0.016 * sin(tau * u + 0.4) + 0.004 * sin(tau * 7 * u), -0.010 * sin(tau * 2 * u + 0.8),
			0.5 * sin(tau * 2 * u), 0.6 * sin(tau * u + 1.2) + 0.12 * sin(tau * 9 * u), 0.3 * sin(tau * u)
	end },
	REFILL_HOVER = { 3, true, function(u)
		return 0.006 * sin(tau * u), 0.022 * sin(tau * u) - 0.012, -0.006 * sin(tau * u + 1.6),
			0.5 * sin(tau * u + 0.5), 0.6 * sin(tau * 2 * u), 0
	end },
	-- one-shots for a drone that starts from or settles on a pad
	TAKEOFF = { 1.6, false, function(u)
		local y = -0.05 * sin(pi * math.min(1, u * 3)) * (1 - smooth((u - 0.33) / 0.3)) + 0.05 * sin(pi * math.max(0, (u - 0.4) / 0.6))
		return 0, y, 0, -2.2 * sin(tau * u) * (1 - u), 1.4 * sin(tau * 1.5 * u) * (1 - u), 0
	end },
	LANDING = { 1.6, false, function(u)
		local y = -0.06 * sin(pi * math.max(0, (u - 0.55) / 0.45)) * (1 - u * 0.4)
		return 0, y, 0, 1.8 * sin(tau * 1.2 * u) * (1 - u), -1.2 * sin(tau * 1.6 * u) * (1 - u), 0
	end },
}

function Clips.sample(name, seconds)
	local clip = Clips.List[name]
	local u = seconds / clip[1]
	u = if clip[2] then u % 1 else math.clamp(u, 0, 1)
	return clip[3](u)
end

-- Blends clips by weight ({ [name] = weight }, adding up to about 1) into one offset, for a model of `scale` studs a metre.
function Clips.pose(weights, seconds, scale)
	local x, y, z, pitch, roll, yaw = 0, 0, 0, 0, 0, 0
	for name, w in weights do
		if w > 0.001 then
			local a, b, c, p, r, h = Clips.sample(name, seconds)
			x += a * w
			y += b * w
			z += c * w
			pitch += p * w
			roll += r * w
			yaw += h * w
		end
	end
	return CFrame.new(x * scale, y * scale, z * scale) * CFrame.Angles(math.rad(-pitch), math.rad(-yaw), math.rad(-roll))
end

return Clips
