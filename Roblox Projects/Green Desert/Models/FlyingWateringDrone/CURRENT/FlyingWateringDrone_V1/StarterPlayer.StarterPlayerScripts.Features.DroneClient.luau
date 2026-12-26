-- DroneClient: draws every flying watering drone on this screen. The server moves only an invisible Root
-- (Workspace.Drones.Drone_<n>, 20 times a second); here each one gets a copy of the model, flown smoothly between those
-- positions, posed with the Blender clips (DroneClips), its rotors spun, and its effects run (DroneEffects).
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local shared = ReplicatedStorage.Shared:WaitForChild("Drone")
local Config = require(shared:WaitForChild("DroneConfig"))
local Clips = require(shared:WaitForChild("DroneClips"))
local Effects = require(shared:WaitForChild("DroneEffects"))
local template = shared:WaitForChild("FlyingWateringDrone")
local folder = workspace:WaitForChild("Drones")

local DELAY = 0.13 -- seconds behind the server, so there is always a next position to move toward
local holder = Instance.new("Folder")
holder.Name = "DroneVisuals"
holder.Parent = workspace

local views = {} -- [server model] = view

local function add(model)
	local root = model:WaitForChild("Root", 20)
	if not root or views[model] or not model.Parent then
		return
	end
	local body = template:Clone()
	body.Name = model.Name
	body.PrimaryPart.CFrame = root.CFrame
	body.Parent = holder
	local view = {
		model = model, root = root, body = body, samples = { { os.clock(), root.CFrame } }, at = root.CFrame, velocity = Vector3.zero, turn = 0,
		weights = { IDLE_HOVER = 1 }, clock = math.random() * 10, angle = 0, props = {}, level = 1, connections = {},
	}
	for i = 1, 4 do
		local prop = body:FindFirstChild(string.format("Propeller_%02d", i))
		local blur = body:FindFirstChild(string.format("RotorBlur_%02d", i))
		view.props[i] = { weld = prop.Mount, rest = prop.Mount.C0, blur = blur.Mount, blurRest = blur.Mount.C0, way = if i % 2 == 1 then 1 else -1 }
	end
	view.effects = Effects.new(body, holder)
	view.effects:setLevel((model:GetAttribute("Water") or 0) / (model:GetAttribute("MaxWater") or 1))
	local function on(attribute, run)
		table.insert(view.connections, model:GetAttributeChangedSignal(attribute):Connect(run))
	end
	on("RefillsDone", function()
		if view.near then
			view.effects:refillDone()
		end
	end)
	on("State", function()
		if model:GetAttribute("State") == "RESUMING_MISSION" and view.near then
			task.delay(0.9, function()
				if views[model] then
					view.effects:status()
				end
			end)
		end
	end)
	views[model] = view
end

local function remove(model)
	local view = views[model]
	views[model] = nil
	if view then
		for _, connection in view.connections do
			connection:Disconnect()
		end
		view.effects:destroy()
		view.body:Destroy()
		if view.sign then
			view.sign:Destroy()
		end
	end
end

-- the server's path, DELAY seconds ago
local function follow(view, now)
	local samples = view.samples
	local latest = view.root.CFrame
	if latest ~= samples[#samples][2] then
		table.insert(samples, { now, latest })
	end
	local want = now - DELAY
	while #samples > 2 and samples[2][1] <= want do
		table.remove(samples, 1)
	end
	local a, b = samples[1], samples[2]
	if not b then
		return a[2]
	end
	return a[2]:Lerp(b[2], math.clamp((want - a[1]) / math.max(b[1] - a[1], 0.001), 0, 1))
end

-- Eases `from` toward `target` with a velocity of its own (a critically damped spring), so positions that arrive unevenly
-- never show as a jerk. Returns the new position and velocity.
local EASE = 0.14
local function glide(from, target, velocity, dt)
	local omega = 2 / EASE
	local x = omega * dt
	local decay = 1 / (1 + x + 0.48 * x * x + 0.235 * x * x * x)
	local gap = from - target
	local pull = (velocity + gap * omega) * dt
	return target + (gap + pull) * decay, (velocity - pull * omega) * decay
end

-- how much of each clip, from how it is moving
local function blend(view, state, dt)
	local moving = view.at:VectorToObjectSpace(view.velocity)
	local top = Config.FlightSpeed
	local ahead, side = -moving.Z / top, moving.X / top
	local lean = side - view.turn * math.max(ahead, 0) * 0.55 -- turning right leans right
	local want = {
		FLY_FORWARD = math.clamp(ahead * 1.15, 0, 1), FLY_BACKWARD = math.clamp(-ahead * 1.6, 0, 1),
		BANK_RIGHT = math.clamp(lean * 1.3, 0, 1), BANK_LEFT = math.clamp(-lean * 1.3, 0, 1),
	}
	local busy = want.FLY_FORWARD + want.FLY_BACKWARD + want.BANK_RIGHT + want.BANK_LEFT
	if busy > 1 then
		for name, w in want do
			want[name] = w / busy
		end
		busy = 1
	end
	local vertical = math.clamp(math.abs(view.velocity.Y) / Config.ClimbSpeed * 1.4, 0, 1) * (1 - busy)
	want[if view.velocity.Y > 0 then "ASCEND" else "DESCEND"] = vertical
	want[if state == "WATERING" then "WATERING_HOVER" elseif state == "REFILLING" then "REFILL_HOVER" else "IDLE_HOVER"] = 1 - busy - vertical
	local weights, rate = view.weights, math.min(dt * 3.2, 1)
	for name in Clips.List do
		local old = weights[name] or 0
		local new = old + ((want[name] or 0) - old) * rate
		weights[name] = if new > 0.001 then new else nil
	end
end

local function sign(view, state)
	local on = Config.DebugMode or workspace:GetAttribute("DroneDebug") == true
	if not on then
		if view.sign then
			view.sign:Destroy()
			view.sign = nil
		end
		return
	end
	if not view.sign then
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromOffset(260, 44)
		gui.StudsOffsetWorldSpace = Vector3.new(0, 5, 0)
		gui.AlwaysOnTop = true
		local text = Instance.new("TextLabel")
		text.Size = UDim2.fromScale(1, 1)
		text.BackgroundTransparency = 0.35
		text.BackgroundColor3 = Color3.new()
		text.TextColor3 = Color3.new(1, 1, 1)
		text.TextSize = 16
		text.Font = Enum.Font.Code
		text.Parent = gui
		gui.Parent = view.body.PrimaryPart
		view.sign, view.text = gui, text
	end
	view.text.Text = string.format("%s\nwater %d / %d", state, view.model:GetAttribute("Water") or 0, view.model:GetAttribute("MaxWater") or 0)
end

RunService.PreRender:Connect(function(dt)
	local now = os.clock()
	local eye = workspace.CurrentCamera.CFrame.Position
	for model, view in views do
		local goal = follow(view, now)
		local position
		if (goal.Position - view.at.Position).Magnitude > 80 then
			position, view.velocity = goal.Position, Vector3.zero -- far off (a long freeze): catch up at once
		else
			position, view.velocity = glide(view.at.Position, goal.Position, view.velocity, dt)
		end
		local at = CFrame.new(position) * view.at.Rotation:Lerp(goal.Rotation, 1 - math.exp(-dt * 9))
		local _, before = view.at:ToOrientation()
		local _, after = at:ToOrientation()
		local spin = ((after - before + math.pi) % (2 * math.pi) - math.pi) / math.max(dt, 0.001)
		view.turn += (spin - view.turn) * math.min(dt * 5, 1)
		view.at = at
		local distance = (at.Position - eye).Magnitude
		view.near = distance < Config.EffectRange
		local state = model:GetAttribute("State") or "IDLE"
		if distance < Config.DrawRange then
			view.clock += dt
			blend(view, state, dt)
			view.body.PrimaryPart.CFrame = at * Clips.pose(view.weights, view.clock, template:GetAttribute("StudsPerMetre"))
			if distance < Config.EffectRange then
				local effort = 1 + math.clamp(view.velocity.Magnitude / Config.FlightSpeed, 0, 1) * 0.15
				view.angle = (view.angle + math.rad(Config.PropSpeed) * effort * dt) % (2 * math.pi)
				for index, prop in view.props do
					prop.weld.C0 = prop.rest * CFrame.Angles(0, view.angle * prop.way + index, 0)
					prop.blur.C0 = prop.blurRest * CFrame.Angles(0, view.angle * prop.way * 0.31 + index, 0)
				end
			end
		end
		local water = (model:GetAttribute("Water") or 0) / (model:GetAttribute("MaxWater") or 1)
		view.level += (water - view.level) * math.min(dt * 4, 1)
		view.effects:setLevel(view.level)
		view.effects:step(dt, now, {
			spraying = model:GetAttribute("Spraying") == true, refilling = model:GetAttribute("Refilling") == true,
			refillPoint = model:GetAttribute("RefillPoint"), speed = view.velocity.Magnitude, near = view.near, distance = distance,
		})
		sign(view, state)
	end
end)

folder.ChildAdded:Connect(add)
folder.ChildRemoved:Connect(remove)
for _, model in folder:GetChildren() do
	task.spawn(add, model)
end
