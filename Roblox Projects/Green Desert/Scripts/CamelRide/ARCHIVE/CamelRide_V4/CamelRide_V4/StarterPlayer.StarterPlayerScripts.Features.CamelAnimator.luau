-- CamelAnimator (2026-12-01): animates every rigged camel on this client with the Blender clips (Shared.CamelAnim).
-- Standing: Idle (breathing, chewing, looking round). Moving: Walk / Trot / Gallop from the server's Gait attribute,
-- played faster as the camel speeds up and backwards when it backs up. Getting on or off: the kneel (Sit, a short
-- rest, StandUp), timed from the server's KneelAt so it lines up with the rider's seat. Clips cross-fade.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CamelAnim = require(ReplicatedStorage.Shared.CamelAnim)

local FADE = 0.25 -- seconds to cross-fade between clips
local RATE = { Walk = { 0.6, 2.0 }, Trot = { 0.7, 2.2 }, Gallop = { 0.7, 1.8 } } -- playback speed limits per gait
local FAR = 260 -- studs: camels farther than this from the camera are not animated

local camels = {}

local function watch(model)
	if camels[model] or not model:IsA("Model") or model.Name ~= "Camel" then
		return
	end
	camels[model] = false -- binding
	task.spawn(function()
		local rig
		for _ = 1, 60 do -- its bones may still be streaming in
			rig = model.Parent and CamelAnim.rig(model)
			if rig then
				break
			end
			task.wait(0.25)
		end
		if not rig or not model.Parent then
			camels[model] = nil
			return
		end
		camels[model] = { rig = rig, clip = "Idle", t = math.random() * 5, prev = nil, prevT = 0, fade = 1, a = {}, b = {}, mix = {} }
		model.Destroying:Connect(function()
			camels[model] = nil
		end)
	end)
end

local gameplay = workspace:WaitForChild("Gameplay", 30)
if not gameplay then
	return
end
gameplay.ChildAdded:Connect(watch)
for _, child in gameplay:GetChildren() do
	watch(child)
end

RunService.PreRender:Connect(function(dt)
	local camera = workspace.CurrentCamera
	local now = workspace:GetServerTimeNow()
	for model, s in camels do
		if not s then
			continue
		end
		if not model.Parent then
			camels[model] = nil
			continue
		end
		if camera and (camera.CFrame.Position - model:GetPivot().Position).Magnitude > FAR then
			continue
		end
		local pose
		local kneelAt = model:GetAttribute("KneelAt")
		if kneelAt and now - kneelAt >= 0 and now - kneelAt < CamelAnim.kneelLength() then
			pose = CamelAnim.kneelPose(now - kneelAt, s.a)
			s.clip, s.t, s.prev, s.fade = "Idle", 0, nil, 1
		else
			local gait = model:GetAttribute("Gait") or "Stand"
			local want = if gait == "Stand" or not CamelAnim.Clips[gait] then "Idle" else gait
			if want ~= s.clip then
				s.prev, s.prevT, s.fade = s.clip, s.t, 0
				s.clip = want
				-- keep the stride phase when changing between gaits, start Idle fresh
				if want == "Idle" or s.prev == "Idle" then
					s.t = 0
				else
					s.t = (s.prevT % CamelAnim.Clips[s.prev].duration) / CamelAnim.Clips[s.prev].duration * CamelAnim.Clips[want].duration
				end
			end
			local clip = CamelAnim.Clips[s.clip]
			local rate = 1
			if clip.speed then
				local speed = model:GetAttribute("Speed") or 0
				local limits = RATE[s.clip]
				rate = math.clamp(speed / (clip.speed * s.rig.k), limits[1], limits[2])
				if model:GetAttribute("Reverse") then
					rate = -rate
				end
			end
			s.t += dt * rate
			pose = CamelAnim.sample(clip, s.t, s.a)
			if s.prev and s.fade < 1 then
				s.fade = math.min(s.fade + dt / FADE, 1)
				s.prevT += dt
				local old = CamelAnim.sample(CamelAnim.Clips[s.prev], s.prevT, s.b)
				pose = CamelAnim.blend(old, pose, s.fade, s.mix)
			else
				s.prev = nil
			end
		end
		CamelAnim.apply(s.rig, pose)
	end
end)
