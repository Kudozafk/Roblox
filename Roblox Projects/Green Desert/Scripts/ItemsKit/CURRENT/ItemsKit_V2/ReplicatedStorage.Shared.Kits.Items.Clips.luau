local function turn(x, y, z)
	return CFrame.Angles(0, math.rad(y or 0), 0) * CFrame.Angles(math.rad(x), 0, math.rad(z or 0))
end

local REST = CFrame.identity
local HOLD = { RightArm = turn(50, 20), RightElbow = turn(15) }
local CARRY = { RightArm = turn(30, 10), RightElbow = turn(60) }
local CARRY_R6 = { RightArm = turn(72, 5) }

local function with(base, more)
	local joints = table.clone(base)
	for name, value in more do
		joints[name] = value
	end
	return joints
end

return {
	Hold = {
		length = 1,
		keys = {
			{ time = 0, joints = HOLD },
		},
	},
	Carry = {
		length = 1,
		keys = {
			{ time = 0, joints = CARRY, r6 = CARRY_R6 },
		},
	},
	Chop = {
		length = 0.44,
		keys = {
			{ time = 0, ease = "Quad", direction = "Out", joints = with(HOLD, { Waist = REST, Neck = REST }) },
			{ time = 0.1, ease = "Quad", direction = "In", joints = { RightArm = turn(160, -10), RightElbow = turn(25), Waist = turn(6), Neck = turn(5) } },
			{ time = 0.18, joints = { RightArm = turn(20, 15), RightElbow = turn(5), Waist = turn(-10), Neck = turn(-8) } },
			{ time = 0.24, ease = "Quad", direction = "Out", joints = { RightArm = turn(20, 15), RightElbow = turn(5), Waist = turn(-10), Neck = turn(-8) } },
			{ time = 0.44, joints = with(HOLD, { Waist = REST, Neck = REST }) },
		},
	},
	Gather = {
		length = 0.9,
		loop = true,
		keys = {
			{ time = 0, ease = "Sine", direction = "InOut", joints = { Waist = turn(-22), Neck = turn(-18), RightArm = turn(62, 15), RightElbow = turn(35), LeftArm = turn(38, -15), LeftElbow = turn(20) } },
			{ time = 0.45, ease = "Sine", direction = "InOut", joints = { Waist = turn(-25), Neck = turn(-20), RightArm = turn(36, 15), RightElbow = turn(20), LeftArm = turn(62, -15), LeftElbow = turn(35) } },
			{ time = 0.9, joints = { Waist = turn(-22), Neck = turn(-18), RightArm = turn(62, 15), RightElbow = turn(35), LeftArm = turn(38, -15), LeftElbow = turn(20) } },
		},
	},
	Open = {
		length = 1,
		keys = {
			{ time = 0, ease = "Quad", direction = "Out", joints = { Waist = REST, Neck = REST, RightArm = REST, LeftArm = REST, RightElbow = REST, LeftElbow = REST } },
			{ time = 0.25, ease = "Quad", direction = "InOut", joints = { Waist = turn(-15), Neck = turn(-10), RightArm = turn(68, 10), LeftArm = turn(68, -10), RightElbow = turn(25), LeftElbow = turn(25) } },
			{ time = 0.4, ease = "Quad", direction = "InOut", joints = { Waist = turn(-17), Neck = turn(-12), RightArm = turn(62, 10), LeftArm = turn(62, -10), RightElbow = turn(30), LeftElbow = turn(30) } },
			{ time = 0.7, ease = "Quad", direction = "InOut", joints = { Waist = turn(4), Neck = turn(8), RightArm = turn(128, 5), LeftArm = turn(128, -5), RightElbow = turn(15), LeftElbow = turn(15) } },
			{ time = 1, joints = { Waist = REST, Neck = REST, RightArm = REST, LeftArm = REST, RightElbow = REST, LeftElbow = REST } },
		},
	},
	Craft = {
		length = 0.6,
		loop = true,
		keys = {
			{ time = 0, ease = "Quad", direction = "In", joints = { Waist = turn(-10), Neck = turn(-15), RightArm = turn(100, 10), RightElbow = turn(45), LeftArm = turn(50, -25), LeftElbow = turn(45) } },
			{ time = 0.22, ease = "Quad", direction = "Out", joints = { Waist = turn(-13), Neck = turn(-17), RightArm = turn(42, 10), RightElbow = turn(15), LeftArm = turn(48, -25), LeftElbow = turn(45) } },
			{ time = 0.6, joints = { Waist = turn(-10), Neck = turn(-15), RightArm = turn(100, 10), RightElbow = turn(45), LeftArm = turn(50, -25), LeftElbow = turn(45) } },
		},
	},
	Eat = {
		length = 0.9,
		keys = {
			{ time = 0, ease = "Quad", direction = "Out", joints = with(CARRY, { Neck = REST }) },
			{ time = 0.2, ease = "Sine", direction = "InOut", joints = { RightArm = turn(55, 40), RightElbow = turn(105), Neck = turn(-4) } },
			{ time = 0.35, ease = "Sine", direction = "InOut", joints = { RightArm = turn(55, 40), RightElbow = turn(95), Neck = turn(-8) } },
			{ time = 0.5, ease = "Sine", direction = "InOut", joints = { RightArm = turn(55, 40), RightElbow = turn(108), Neck = turn(-3) } },
			{ time = 0.65, ease = "Quad", direction = "InOut", joints = { RightArm = turn(55, 40), RightElbow = turn(95), Neck = turn(-8) } },
			{ time = 0.9, joints = with(CARRY, { Neck = REST }) },
		},
	},
	Drink = {
		length = 1,
		keys = {
			{ time = 0, ease = "Quad", direction = "Out", joints = with(CARRY, { Neck = REST, Waist = REST }) },
			{ time = 0.25, ease = "Sine", direction = "InOut", joints = { RightArm = turn(80, 35), RightElbow = turn(110), Neck = turn(18), Waist = turn(4) } },
			{ time = 0.65, ease = "Quad", direction = "InOut", joints = { RightArm = turn(95, 30), RightElbow = turn(115), Neck = turn(28), Waist = turn(6) } },
			{ time = 1, joints = with(CARRY, { Neck = REST, Waist = REST }) },
		},
	},
}
