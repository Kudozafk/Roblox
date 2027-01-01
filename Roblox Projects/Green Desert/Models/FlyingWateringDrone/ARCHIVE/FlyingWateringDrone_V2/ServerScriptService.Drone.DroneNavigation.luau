-- DroneNavigation: safe flight over the map. A trip is a straight line on the map with a height profile: the ground and
-- everything standing on it is measured along the line (a box as wide as the drone swept down at every step, so not
-- even a palm frond slips between two measurements), and the drone keeps
-- ObstacleClearance above the tallest thing near it. So any spot open to the sky can be reached and nothing is flown
-- through. Movement has a top speed, acceleration, climb speed and turn speed; it never teleports.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Drone.DroneConfig)

local Nav = {}
local STEP = 12 -- studs between two measurements
local WIDTH = 22 -- the boom is 14.6 across; the rest is room for turning
local TOP, DEPTH = 450, 700

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.IgnoreWater = false
local filteredAt = -math.huge
local function filter()
	if os.clock() - filteredAt < 1 then
		return
	end
	filteredAt = os.clock()
	local list = { workspace:FindFirstChild("Drones") }
	local map = workspace:FindFirstChild("Map")
	local clouds = map and map:FindFirstChild("CloudWall")
	if clouds then
		table.insert(list, clouds)
	end
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	params.FilterDescendantsInstances = list
end

-- The first thing under the sky at (x, z), or nil past the map's edge.
function Nav.surface(x, z)
	filter()
	return workspace:Raycast(Vector3.new(x, TOP, z), Vector3.new(0, -DEPTH, 0), params)
end

-- The height of the tallest thing inside a box `wide` by `long` studs round `at`, turned to face `direction`.
local function sweep(at, direction, wide, long)
	filter()
	local from = Vector3.new(at.X, TOP, at.Z)
	local hit = workspace:Blockcast(CFrame.lookAt(from, from + direction), Vector3.new(wide, 2, long), Vector3.new(0, -DEPTH, 0), params)
	return if hit then hit.Position.Y else -math.huge
end

-- The tallest thing under the drone's outline when it hovers at (x, z).
function Nav.tallest(x, z, radius)
	return sweep(Vector3.new(x, 0, z), Vector3.new(0, 0, -1), radius * 2, radius * 2)
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

-- A trip from one point to a hover point `to`.
function Nav.plan(from, to)
	local line = flat(to - from)
	local length = line.Magnitude
	local direction = if length > 0.1 then line.Unit else Vector3.new(0, 0, -1)
	local count = math.max(math.ceil(length / STEP), 1)
	local top = {}
	for i = 0, count do
		local at = from + direction * (length * i / count)
		local highest = sweep(at, direction, WIDTH, STEP + 4)
		top[i] = if highest > -math.huge then highest else to.Y
	end
	local cruise = Config.HopHeight + (Config.FlightHeight - Config.HopHeight) * math.clamp(length / Config.LongTrip, 0, 1)
	local floor, height = {}, {}
	for i = 0, count do
		local near, sum, n = -math.huge, 0, 0
		for j = math.max(i - 6, 0), math.min(i + 6, count) do
			if math.abs(j - i) <= 2 then
				near = math.max(near, top[j])
			end
			sum += top[j]
			n += 1
		end
		floor[i] = near + Config.ObstacleClearance * 0.7 -- never lower than this
		-- the last stretch comes down to the hover point
		local glide = to.Y + (length - length * i / count) * 0.75
		height[i] = math.max(math.min(math.max(near + Config.ObstacleClearance, sum / n + cruise), glide), floor[i])
	end
	height[count] = to.Y
	floor[count] = math.min(floor[count], to.Y)
	return { from = from, to = to, direction = direction, length = length, count = count, floor = floor, height = height,
		limit = 25 + length / Config.FlightSpeed * 2.5 + math.abs(to.Y - from.Y) / Config.ClimbSpeed * 2 }
end

local function read(route, list, s)
	local f = math.clamp(s / math.max(route.length, 0.1), 0, 1) * route.count
	local i = math.min(math.floor(f), route.count - 1)
	return list[i] + (list[i + 1] - list[i]) * (f - i)
end

local function limited(v, most)
	return if v.Magnitude > most then v.Unit * most else v
end

-- Turns the drone toward `yaw` (radians), at most TurnSpeed.
function Nav.turn(body, yaw, dt)
	local gap = (yaw - body.yaw + math.pi) % (2 * math.pi) - math.pi
	local most = math.rad(Config.TurnSpeed)
	local want = math.clamp(gap * 2.6, -most, most)
	body.yawSpeed += math.clamp(want - body.yawSpeed, -most * 3 * dt, most * 3 * dt)
	body.yaw += body.yawSpeed * dt
end

-- One step along a route. body = { position, velocity, yaw, yawSpeed }. Returns true on arrival.
function Nav.step(body, route, dt)
	local to = flat(route.to - body.position)
	local distance = to.Magnitude
	local along = math.clamp(flat(body.position - route.from):Dot(route.direction), 0, route.length)
	local flying = flat(body.velocity)
	-- height: look a little ahead, so it climbs before a ridge
	local lead = math.min(along + flying.Magnitude * 0.7, route.length)
	-- (`need` is the lowest safe height here and just ahead: it climbs to it even while standing still)
	local need = math.max(read(route, route.floor, along), read(route, route.floor, math.min(along + 18, route.length)))
	local want = math.max(read(route, route.height, along), read(route, route.height, lead), need + 0.5)
	if distance < 2 then
		want = route.to.Y
	end
	local climb = math.clamp((want - body.position.Y) * 1.5, -Config.ClimbSpeed * 0.8, Config.ClimbSpeed)
	-- speed: brakes for the arrival, and waits for height when something tall is just ahead
	local speed = math.min(body.topSpeed or Config.FlightSpeed, math.sqrt(2 * Config.Acceleration * 0.55 * distance), distance * 1.8)
	if body.position.Y < need and distance > 3 then
		speed *= math.clamp(1 - (need - body.position.Y) / 5, 0, 1)
	end
	local desired = if distance > 0.05 then to.Unit * speed else Vector3.zero
	flying += limited(desired - flying, Config.Acceleration * dt)
	local vy = body.velocity.Y + math.clamp(climb - body.velocity.Y, -Config.Acceleration * dt, Config.Acceleration * dt)
	body.velocity = Vector3.new(flying.X, vy, flying.Z)
	body.position += body.velocity * dt
	if flying.Magnitude > 3 and distance > 5 then
		Nav.turn(body, math.atan2(-flying.X, -flying.Z), dt)
	else
		Nav.turn(body, body.yaw, dt)
	end
	return distance < 0.8 and math.abs(route.to.Y - body.position.Y) < 0.8 and body.velocity.Magnitude < 2.5
end

-- Holds position (hovering): bleeds off the last speed and settles on `at`.
function Nav.hold(body, at, dt)
	local want = limited((at - body.position) * 1.6, 5)
	body.velocity += limited(want - body.velocity, Config.Acceleration * dt)
	body.position += body.velocity * dt
end

return Nav
