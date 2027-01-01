-- JetpackPoses: the flying animations, as numbers (the same ones as the actions in WaterJetpack.blend). Each state is a
-- pose for the body plus a small living sway; JetpackVisuals mixes the states by how the player is really moving, so one
-- flows into the next and nothing snaps.
--   joint = { x, y, z } degrees (x+: arm or leg swings forward, body leans back; z+: tips to its left)
--   sway  = { { joint, axis, degrees, cycles a second, phase 0-1 }, ... }     bob = { studs, cycles a second }
--   jet   = { left output, right output, pitch } (1 = hover output; pitch+ turns the jets forward)
local Poses = {}

Poses.States = {
	TAKEOFF = {
		pose = { Root = { -7, 0, 0 }, Waist = { -4, 0, 0 }, Neck = { 15, 0, 0 }, RightShoulder = { 2, 0, 32 }, LeftShoulder = { 2, 0, -32 }, RightElbow = { 14, 0, 0 }, LeftElbow = { 14, 0, 0 },
			RightHip = { 22, 0, 2 }, LeftHip = { 12, 0, -2 }, RightKnee = { -40, 0, 0 }, LeftKnee = { -26, 0, 0 }, RightAnkle = { -16, 0, 0 }, LeftAnkle = { -20, 0, 0 } },
		sway = { { "Root", 1, 1.2, 9, 0 }, { "RightShoulder", 3, 2, 7, 0 }, { "LeftShoulder", 3, 2, 7, 0.4 } },
		jet = { 1.7, 1.7, 0 },
	},
	HOVER = {
		pose = { Root = { -4, 0, 0 }, Waist = { -2, 0, 0 }, Neck = { 5, 0, 0 }, RightShoulder = { 5, 0, 26 }, LeftShoulder = { 5, 0, -26 }, RightElbow = { 24, 0, 0 }, LeftElbow = { 24, 0, 0 },
			RightHip = { 17, 0, 3 }, LeftHip = { 3, 0, -3 }, RightKnee = { -34, 0, 0 }, LeftKnee = { -20, 0, 0 }, RightAnkle = { -16, 0, 0 }, LeftAnkle = { -24, 0, 0 } },
		sway = { { "Root", 1, 1.6, 0.42, 0 }, { "Root", 3, 2, 0.31, 0.2 }, { "RightShoulder", 3, 5, 0.42, 0.1 }, { "LeftShoulder", 3, 5, 0.42, 0.55 }, { "RightHip", 1, 4, 0.36, 0 }, { "LeftHip", 1, 4, 0.36, 0.5 },
			{ "RightKnee", 1, 5, 0.36, 0.1 }, { "LeftKnee", 1, 5, 0.36, 0.6 }, { "Neck", 2, 3, 0.17, 0 } },
		bob = { 0.16, 0.5 },
		jet = { 1, 1, 0 },
	},
	FLY_FORWARD = {
		pose = { Root = { -50, 0, 0 }, Waist = { -5, 0, 0 }, Neck = { 38, 0, 0 }, RightShoulder = { 6, 0, 13 }, LeftShoulder = { 6, 0, -13 }, RightElbow = { 12, 0, 0 }, LeftElbow = { 12, 0, 0 },
			RightHip = { -3, 0, 2 }, LeftHip = { 5, 0, -2 }, RightKnee = { -14, 0, 0 }, LeftKnee = { -26, 0, 0 }, RightAnkle = { -32, 0, 0 }, LeftAnkle = { -32, 0, 0 } },
		sway = { { "Root", 3, 1.6, 0.6, 0 }, { "Root", 1, 1.2, 0.8, 0.3 }, { "RightHip", 1, 4, 1.1, 0 }, { "LeftHip", 1, 4, 1.1, 0.5 }, { "RightKnee", 1, 4, 1.1, 0.15 }, { "LeftKnee", 1, 4, 1.1, 0.65 },
			{ "RightShoulder", 3, 3, 1.3, 0 }, { "LeftShoulder", 3, 3, 1.3, 0.3 } },
		bob = { 0.08, 0.8 },
		jet = { 1.15, 1.15, 16 },
	},
	FLY_BACKWARD = {
		pose = { Root = { 18, 0, 0 }, Waist = { 5, 0, 0 }, Neck = { -14, 0, 0 }, RightShoulder = { 34, 0, 24 }, LeftShoulder = { 34, 0, -24 }, RightElbow = { 30, 0, 0 }, LeftElbow = { 30, 0, 0 },
			RightHip = { 26, 0, 4 }, LeftHip = { 16, 0, -4 }, RightKnee = { -32, 0, 0 }, LeftKnee = { -24, 0, 0 }, RightAnkle = { 4, 0, 0 }, LeftAnkle = { 0, 0, 0 } },
		sway = { { "Root", 3, 1.6, 0.4, 0 }, { "RightHip", 1, 3, 0.5, 0 }, { "LeftHip", 1, 3, 0.5, 0.5 } },
		bob = { 0.1, 0.5 },
		jet = { 1.05, 1.05, -4 },
	},
	STRAFE_RIGHT = {
		pose = { Root = { -5, 0, -20 }, Waist = { 0, 0, 6 }, Neck = { 4, 0, 12 }, RightShoulder = { 6, 0, 12 }, LeftShoulder = { 4, 0, -44 }, RightElbow = { 26, 0, 0 }, LeftElbow = { 16, 0, 0 },
			RightHip = { 14, 0, -4 }, LeftHip = { 2, 0, -9 }, RightKnee = { -30, 0, 0 }, LeftKnee = { -16, 0, 0 }, RightAnkle = { -16, 0, 0 }, LeftAnkle = { -22, 0, 0 } },
		sway = { { "Root", 1, 1.4, 0.45, 0 }, { "RightHip", 1, 3, 0.5, 0 }, { "LeftHip", 1, 3, 0.5, 0.5 } },
		bob = { 0.1, 0.5 },
		jet = { 1.18, 0.95, 0 },
	},
	ASCEND = {
		pose = { Root = { -9, 0, 0 }, Waist = { 0, 0, 0 }, Neck = { 16, 0, 0 }, RightShoulder = { 4, 0, 11 }, LeftShoulder = { 4, 0, -11 }, RightElbow = { 8, 0, 0 }, LeftElbow = { 8, 0, 0 },
			RightHip = { -3, 0, 1 }, LeftHip = { 1, 0, -1 }, RightKnee = { -10, 0, 0 }, LeftKnee = { -16, 0, 0 }, RightAnkle = { -38, 0, 0 }, LeftAnkle = { -38, 0, 0 } },
		sway = { { "Root", 3, 1.2, 0.7, 0 }, { "RightHip", 1, 2.5, 0.9, 0 }, { "LeftHip", 1, 2.5, 0.9, 0.5 } },
		jet = { 1.4, 1.4, 4 },
	},
	DESCEND = {
		pose = { Root = { 3, 0, 0 }, Waist = { -3, 0, 0 }, Neck = { -14, 0, 0 }, RightShoulder = { 2, 0, 44 }, LeftShoulder = { 2, 0, -44 }, RightElbow = { 28, 0, 0 }, LeftElbow = { 28, 0, 0 },
			RightHip = { 26, 0, 5 }, LeftHip = { 14, 0, -5 }, RightKnee = { -42, 0, 0 }, LeftKnee = { -30, 0, 0 }, RightAnkle = { 4, 0, 0 }, LeftAnkle = { -2, 0, 0 } },
		sway = { { "Root", 3, 2, 0.4, 0 }, { "RightShoulder", 3, 5, 0.6, 0 }, { "LeftShoulder", 3, 5, 0.6, 0.4 } },
		jet = { 0.62, 0.62, 0 },
	},
	SHARP_TURN_RIGHT = {
		pose = { Root = { -22, -6, -34 }, Waist = { -2, -8, 5 }, Neck = { 16, -14, 18 }, RightShoulder = { 8, 0, 9 }, LeftShoulder = { 4, 0, -56 }, RightElbow = { 34, 0, 0 }, LeftElbow = { 12, 0, 0 },
			RightHip = { 16, 0, -4 }, LeftHip = { -2, 0, -10 }, RightKnee = { -36, 0, 0 }, LeftKnee = { -14, 0, 0 }, RightAnkle = { -18, 0, 0 }, LeftAnkle = { -28, 0, 0 } },
		sway = { { "Root", 1, 1.2, 0.8, 0 } },
		jet = { 1.5, 0.8, 8 },
	},
	LANDING = {
		pose = { Root = { 3, 0, 0 }, Waist = { -8, 0, 0 }, Neck = { -6, 0, 0 }, RightShoulder = { 8, 0, 32 }, LeftShoulder = { 8, 0, -32 }, RightElbow = { 26, 0, 0 }, LeftElbow = { 26, 0, 0 },
			RightHip = { 30, 0, 3 }, LeftHip = { 24, 0, -3 }, RightKnee = { -48, 0, 0 }, LeftKnee = { -42, 0, 0 }, RightAnkle = { 14, 0, 0 }, LeftAnkle = { 12, 0, 0 } },
		sway = {},
		jet = { 0.5, 0.5, 0 },
	},
	EMERGENCY_DESCENT = {
		pose = { Root = { 6, 0, 0 }, Waist = { -8, 0, 0 }, Neck = { -18, 0, 0 }, RightShoulder = { 6, 0, 62 }, LeftShoulder = { 6, 0, -62 }, RightElbow = { 20, 0, 0 }, LeftElbow = { 20, 0, 0 },
			RightHip = { 22, 0, 6 }, LeftHip = { 2, 0, -6 }, RightKnee = { -44, 0, 0 }, LeftKnee = { -26, 0, 0 }, RightAnkle = { 2, 0, 0 }, LeftAnkle = { -8, 0, 0 } },
		sway = { { "RightShoulder", 3, 11, 1.5, 0 }, { "LeftShoulder", 3, 11, 1.5, 0.45 }, { "RightHip", 1, 9, 1.1, 0 }, { "LeftHip", 1, 9, 1.1, 0.5 }, { "Root", 3, 3, 0.7, 0 } },
		jet = { 0.38, 0.38, 0 },
	},
}

-- the left versions are the right ones seen in a mirror
local function other(name)
	return if name:sub(1, 5) == "Right" then "Left" .. name:sub(6) elseif name:sub(1, 4) == "Left" then "Right" .. name:sub(5) else name
end
for _, name in { "STRAFE", "SHARP_TURN" } do
	local from = Poses.States[name .. "_RIGHT"]
	local to = { pose = {}, sway = {}, bob = from.bob, jet = { from.jet[2], from.jet[1], from.jet[3] } }
	for joint, a in from.pose do
		to.pose[other(joint)] = { a[1], -a[2], -a[3] }
	end
	for index, s in from.sway do
		to.sway[index] = { other(s[1]), s[2], if s[2] == 1 then s[3] else -s[3], s[4], s[5] }
	end
	Poses.States[name .. "_LEFT"] = to
end

-- The mix of the states in `weights` ({ [state] = 0-1 }, adding up to about 1) at time `clock`:
-- joints ({ [joint] = Vector3 degrees }), the body's bob in studs, and the jets (left, right, pitch).
function Poses.mix(weights, clock)
	local joints, bob, left, right, pitch = {}, 0, 0, 0, 0
	for name, weight in weights do
		local state = Poses.States[name]
		if state and weight > 0.001 then
			for joint, a in state.pose do
				joints[joint] = (joints[joint] or Vector3.zero) + Vector3.new(a[1], a[2], a[3]) * weight
			end
			for _, s in state.sway do
				local turn = math.sin((clock * s[4] + s[5]) * math.pi * 2) * s[3] * weight
				joints[s[1]] = (joints[s[1]] or Vector3.zero) + Vector3.new(if s[2] == 1 then turn else 0, if s[2] == 2 then turn else 0, if s[2] == 3 then turn else 0)
			end
			if state.bob then
				bob += math.sin(clock * state.bob[2] * math.pi * 2) * state.bob[1] * weight
			end
			left += state.jet[1] * weight
			right += state.jet[2] * weight
			pitch += state.jet[3] * weight
		end
	end
	return joints, bob, left, right, pitch
end

return Poses
