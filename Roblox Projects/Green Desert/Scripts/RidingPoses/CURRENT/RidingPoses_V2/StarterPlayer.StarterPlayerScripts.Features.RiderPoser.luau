-- RiderPoser (2027-01-01): seats every rider on this screen astride the camel or the Prism Scarab (Shared.Riding.RidePoses), over
-- Roblox's own chair-like sitting animation. The pose follows how the mount moves: the body leans into speed and turns, bounces
-- with the gait and floats while the scarab hovers. Looks only; nothing is sent over the network.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local RidePoses = require(ReplicatedStorage.Shared:WaitForChild("Riding"):WaitForChild("RidePoses"))

local SEATS = { RideSeat = RidePoses.Mounts.Camel, ScarabSeat = RidePoses.Mounts.Scarab }
local EMPTY = { CamelWater = true, WaterJetpack = true, AquaExoSuit = true } -- "tools" that leave the hands free: the camel sprays for its rider
local RANGE = 320
local FADE = 0.35 -- seconds from the sitting animation into the saddle
local riders = {} -- [character] = state

local function handsFree(character)
	for _, child in character:GetChildren() do
		if child:IsA("Tool") and not EMPTY[child:GetAttribute("WaterTool") or ""] then
			return false
		end
	end
	return true
end

local function letGo(character)
	local state = riders[character]
	riders[character] = nil
	if state and state.body then
		for _, j in state.body do
			if j.joint.Parent then
				j.joint.Transform = CFrame.identity -- the animations take over from here
			end
		end
	end
end

-- before physics and after the animations, like the jetpack's poses
RunService.PreSimulation:Connect(function(dt)
	local now = os.clock()
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local seat = humanoid and humanoid.Health > 0 and humanoid.SeatPart
		local mount = seat and SEATS[seat.Name]
		local root = mount and character:FindFirstChild("HumanoidRootPart")
		if not root then
			continue
		end
		local state = riders[character]
		if not state or state.seat ~= seat then
			state = { seat = seat, since = now, at = seat.CFrame, velocity = Vector3.zero, turn = 0, pace = 0, phase = 0, hover = 0, arms = 0, retry = 0, goals = {}, clock = math.random() * 9 }
			riders[character] = state
		end
		state.seen = now
		state.clock += dt
		-- how the mount moves (the camel's seat is moved by script, so its own velocity says nothing)
		local at = seat.CFrame
		local moved = (at.Position - state.at.Position) * Vector3.new(1, 0, 1) / math.max(dt, 1e-3)
		local spin = select(2, at.Rotation:ToObjectSpace(state.at.Rotation):ToOrientation()) / math.max(dt, 1e-3)
		state.at = at
		if moved.Magnitude < 120 then
			state.velocity = state.velocity:Lerp(moved, 1 - math.exp(-7 * dt))
		end
		state.turn += (math.clamp(spin / 1.6, -1, 1) - state.turn) * (1 - math.exp(-6 * dt))
		local speed = state.velocity.Magnitude
		state.pace += (math.clamp(speed / mount.speed, 0, 1) - state.pace) * (1 - math.exp(-5 * dt))
		state.phase = (state.phase + speed / mount.stride / 2 * dt) % 64
		state.hover += ((seat.Parent and seat.Parent:GetAttribute("HoverShown") or 0) - state.hover) * (1 - math.exp(-6 * dt))
		if (at.Position - eye).Magnitude > RANGE then
			continue
		end
		if (not state.body or not state.body.Root.joint.Parent) and now > state.retry then
			state.retry = now + 0.5
			state.body = RidePoses.body(character)
		end
		if not state.body then
			continue
		end
		local free = handsFree(character)
		state.arms = math.clamp(state.arms + (if free then dt else -dt) / 0.25, 0, 1)
		local weld = seat:FindFirstChild("SeatWeld")
		RidePoses.solve(mount, state.body, {
			root = if weld then weld.C0 * weld.C1:Inverse() else at:ToObjectSpace(root.CFrame), pace = state.pace, turn = state.turn, phase = state.phase, clock = state.clock,
			hover = state.hover, hands = state.arms > 0,
		}, state.goals)
		local k = math.clamp((now - state.since) / FADE, 0, 1)
		k = k * k * (3 - 2 * k)
		for name, j in state.body do
			local arm = name:find("Shoulder") or name:find("Elbow") or name:find("Wrist")
			local weight = if arm then k * state.arms else k
			local goal = state.goals[name]
			if weight > 0 and goal then
				j.joint.Transform = if weight >= 1 then goal else j.joint.Transform:Lerp(goal, weight)
			end
		end
	end
	for character, state in riders do
		if state.seen ~= now then
			letGo(character)
		end
	end
end)
