-- StaffAnim: the Magic Water Staff's animations as numbers, the same ones as the actions in MagicWaterStaff.blend
-- (Staff_Idle, Staff_Charging, Staff_FullCharge, Staff_Casting, Staff_QuickCast, Staff_Recovery).
-- A clip mixes whole poses over time. A pose holds one row of three numbers for each name in NAMES:
--   joints     degrees: x+ swings a limb forward or leans the body back, y+ turns left, z+ moves the right arm outwards
--   Staff      the staff's own lean against the player's facing: x+ leans its top back, z+ to the left
--   Lift       the body's height, studs
--   View       first person only: where the hand holds the staff, studs from the camera (right, up, back); ViewTilt its lean
-- Features.StaffControl plays them on every screen; StaffAnim.play says which clip a player is in.
local StaffAnim = {}

local NAMES = { "RightShoulder", "RightElbow", "LeftShoulder", "LeftElbow", "Waist", "Neck", "Root", "RightHip", "LeftHip", "RightKnee", "LeftKnee", "RightAnkle", "LeftAnkle", "Staff", "Lift", "View", "ViewTilt" }
StaffAnim.NAMES = NAMES

local POSES = {
	{ {20,0,9}, {18,0,0}, {-3,0,-6}, {9,0,0}, {0,0,0}, {0,0,0}, {0,0,0}, {0,0,0}, {0,0,0}, {0,0,0}, {0,0,0}, {0,0,0}, {0,0,0}, {-7,0,-3}, {0,0.001,0}, {1.2,-2.62,-2.45}, {-6,0,5} },
	{ {48,-4,6}, {30,0,0}, {22,14,-10}, {44,0,0}, {-3,-8,0}, {5,6,0}, {0,0,0}, {7,0,4}, {-9,0,-4}, {-14,0,0}, {-8,0,0}, {7,0,-4}, {17,0,4}, {-3,0,0}, {0,-0.022,0}, {1,-2.5,-2.5}, {-3,0,4} },
	{ {66,-6,4}, {34,0,0}, {58,26,-6}, {62,0,0}, {-5,-14,0}, {13,10,0}, {0,0,0}, {15,0,6}, {-15,0,-6}, {-27,0,0}, {-18,0,0}, {12,0,-6}, {33,0,6}, {1,0,0}, {0,-0.076,0}, {0.88,-2.36,-2.6}, {0,0,3} },
	{ {66,-6,4}, {34,0,0}, {58,26,-6}, {62,0,0}, {-5,-14,0}, {13,10,0}, {0,0,0}, {15,0,6}, {-15,0,-6}, {-27,0,0}, {-18,0,0}, {12,0,-6}, {33,0,6}, {-1,0,0}, {0,-0.076,0}, {0.88,-2.36,-2.6}, {0,0,3} },
	{ {76,-6,4}, {30,0,0}, {70,24,-4}, {56,0,0}, {3,-12,0}, {17,9,0}, {0,0,0}, {12,0,6}, {-13,0,-6}, {-22,0,0}, {-14,0,0}, {10,0,-6}, {27,0,6}, {3,0,0}, {0,-0.054,0}, {0.84,-2.28,-2.6}, {1,0,3} },
	{ {48,-8,8}, {62,0,0}, {34,30,-10}, {80,0,0}, {-15,-20,0}, {20,14,0}, {0,0,0}, {30,0,6}, {-14,0,-6}, {-52,0,0}, {-38,0,0}, {22,0,-6}, {52,0,6}, {-9,0,0}, {0,-0.249,0}, {0.9,-2.95,-2.15}, {-10,0,5} },
	{ {163,4,5}, {7,0,0}, {-34,0,-40}, {26,0,0}, {10,12,0}, {24,-6,0}, {0,0,0}, {-8,0,5}, {10,0,-5}, {-4,0,0}, {-6,0,0}, {-20,0,-5}, {-24,0,5}, {8,0,-2}, {0,0.194,0}, {0.7,-1.55,-2.75}, {7,0,2} },
	{ {154,3,6}, {21,0,0}, {-24,0,-32}, {30,0,0}, {7,8,0}, {26,-4,0}, {0,0,0}, {-4,0,5}, {6,0,-5}, {-6,0,0}, {-8,0,0}, {10,0,-5}, {2,0,5}, {9.2,0,-2}, {0,-0.015,0}, {0.74,-1.89,-2.65}, {4,0,2} },
	{ {154,3,6}, {14,0,0}, {-24,0,-32}, {30,0,0}, {7,8,0}, {26,-4,0}, {0,0,0}, {-4,0,5}, {6,0,-5}, {-6,0,0}, {-8,0,0}, {10,0,-5}, {2,0,5}, {6,0,-2}, {0,-0.015,0}, {0.74,-1.8,-2.7}, {4,0,2} },
	{ {58,-4,4}, {26,0,0}, {-14,0,-14}, {18,0,0}, {-4,10,0}, {3,-6,0}, {0,0,0}, {6,0,3}, {-8,0,-3}, {-12,0,0}, {-6,0,0}, {6,0,-3}, {14,0,3}, {-30,0,0}, {0,-0.015,0}, {1.02,-2.4,-2.75}, {-24,0,4} },
	{ {62,0,10}, {34,0,0}, {-4,0,-16}, {20,0,0}, {-5,0,0}, {12,0,0}, {0,0,0}, {6,0,3}, {-4,0,-3}, {-14,0,0}, {-10,0,0}, {8,0,-3}, {14,0,3}, {-11,0,-2}, {0,-0.02,0}, {1.05,-2.5,-2.5}, {-9,0,4} },
}

StaffAnim.Clips = {
	Idle = { seconds = 4, loop = true,
		keys = { { 0, 1 }, { 4, 1 } },
		sway = { { "View", 2, 0.025, 0.25, 0 }, { "Waist", 1, 1.2, 0.25, 0 }, { "Neck", 1, 1.4, 0.25, 0.35 }, { "RightShoulder", 1, 1.6, 0.25, 0.1 }, { "LeftShoulder", 3, 1.8, 0.25, 0.2 }, { "Staff", 1, 1.1, 0.25, 0.45 }, { "Staff", 3, 0.9, 0.5, 0.1 } } },
	Charging = { seconds = 1.3, loop = false,
		keys = { { 0, 1 }, { 0.5, 2 }, { 1, 3 }, { 1.18, 4 }, { 1.3, 5 } },
		sway = {  } },
	FullCharge = { seconds = 1.2, loop = true,
		keys = { { 0, 5 }, { 1.2, 5 } },
		sway = { { "View", 2, 0.018, 1.667, 0 }, { "RightShoulder", 1, 1.7, 1.667, 0 }, { "LeftShoulder", 2, 3, 1.667, 0.3 }, { "LeftElbow", 1, 4, 1.667, 0.15 }, { "Waist", 1, 1, 0.833, 0 }, { "Staff", 1, 0.8, 5, 0 }, { "Staff", 3, 0.8, 5, 0.25 }, { "Lift", 2, 0.02, 1.667, 0 } } },
	Casting = { seconds = 0.95, loop = false,
		keys = { { 0, 5 }, { 0.11, 6 }, { 0.24, 7 }, { 0.31, 8 }, { 0.36, 9 }, { 0.4, 8 }, { 0.45, 9 }, { 0.49, 8 }, { 0.54, 9 }, { 0.58, 8 }, { 0.95, 9 } },
		sway = {  } },
	QuickCast = { seconds = 0.7, loop = false,
		keys = { { 0, 1 }, { 0.13, 10 }, { 0.38, 10 }, { 0.7, 1 } },
		sway = {  } },
	Recovery = { seconds = 0.75, loop = false,
		keys = { { 0, 9 }, { 0.34, 11 }, { 0.75, 1 } },
		sway = {  } },
}

local playing = {} -- [UserId] = { clip, started }

-- puts a player into a clip; a clip that does not loop is followed by `nextOf` below
function StaffAnim.play(userId, clip)
	local now = os.clock()
	local old = playing[userId]
	playing[userId] = { clip = clip, started = now, from = old and old.clip }
end

local NEXT = { Charging = "FullCharge", Casting = "Recovery", QuickCast = "Idle", Recovery = "Idle" }
-- the clip a player is in now and how long they have been in it
function StaffAnim.now(userId)
	local p = playing[userId]
	if not p then
		p = { clip = "Idle", started = os.clock() }
		playing[userId] = p
	end
	local clip = StaffAnim.Clips[p.clip]
	local t = os.clock() - p.started
	if not clip.loop and t >= clip.seconds then
		p.clip, p.started = NEXT[p.clip] or "Idle", p.started + clip.seconds
		return StaffAnim.now(userId)
	end
	return p.clip, t
end

function StaffAnim.forget(userId)
	playing[userId] = nil
end

local TAU = math.pi * 2
-- fills `out` with { [name] = Vector3 } for a clip at time t
function StaffAnim.sample(name, t, out)
	local clip = StaffAnim.Clips[name]
	t = if clip.loop then t % clip.seconds else math.min(t, clip.seconds)
	local keys = clip.keys
	local i = 1
	while keys[i + 1] and keys[i + 1][1] <= t do
		i += 1
	end
	local a, b = keys[i], keys[math.min(i + 1, #keys)]
	local u = if b[1] > a[1] then (t - a[1]) / (b[1] - a[1]) else 0
	u = u * u * (3 - 2 * u)
	local pa, pb = POSES[a[2]], POSES[b[2]]
	for index, joint in NAMES do
		local x, y = pa[index], pb[index]
		out[joint] = Vector3.new(x[1] + (y[1] - x[1]) * u, x[2] + (y[2] - x[2]) * u, x[3] + (y[3] - x[3]) * u)
	end
	for _, s in clip.sway do
		local d = math.sin((t * s[4] + s[5]) * TAU) * s[3]
		out[s[1]] += Vector3.new(if s[2] == 1 then d else 0, if s[2] == 2 then d else 0, if s[2] == 3 then d else 0)
	end
	return out
end

return StaffAnim
