-- CamelAnimator (2026-12-26, camel rework): the camel's creature controller on this screen. It plays the Blender clips
-- (Shared.CamelAnim) from what the server says through the camel's attributes, and fires the animation events
-- (Shared.Camel.CamelSignals) that the effects and sounds answer to. Looks only, never gameplay.
--   Gait, Speed, Reverse   Idle / ChargedIdle / EmptyIdle, Walk, Trot, Run
--   KneelAt                the kneel for a rider getting on or off (lines up with the rider's seat)
--   Drinking, DrinkAt, DrinkYaw, DrinkDrop, Water, Capacity   Drink, then StoreWater when full
--   Spray (from ToolEffects)   Charge, SpitWater, Recovery, played on the head and neck while the legs keep walking
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Shared = ReplicatedStorage.Shared
local CamelAnim = require(Shared.CamelAnim)
local Config = require(Shared:WaitForChild("Camel"):WaitForChild("CamelConfig"))
local Signals = require(Shared.Camel.CamelSignals)

local Clips = CamelAnim.Clips
local FADE = 0.28
local RATE = { Walk = { 0.7, 2.1 }, Trot = { 0.75, 2.0 }, Run = { 0.8, 1.7 } } -- playback speed limits per gait
local CLIP_OF = { Walk = "Walk", Trot = "Trot", Gallop = "Run" }
-- when each foot comes down, as a share of the stride (the offsets the Blender gaits were built with)
local FEET = {
	Walk = { RL = 0, FL = -0.21, RR = 0.5, FR = 0.29 }, Trot = { RL = 0, FL = -0.07, RR = 0.5, FR = 0.43 },
	Run = { RL = 0, RR = -0.11, FL = -0.42, FR = -0.54 },
}
local YAW_SHARE = { Neck1 = 0.20, Neck2 = 0.20, Neck3 = 0.19, Neck4 = 0.17, Neck5 = 0.13, Head = 0.11 }
local X, Y = Vector3.xAxis, Vector3.yAxis
local me = Players.LocalPlayer
local camels = {}

local function ease(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function pitch(a)
	return CFrame.fromAxisAngle(X, a)
end
local function yaw(a)
	return CFrame.fromAxisAngle(Y, a)
end

local function watch(model)
	if camels[model] or not model:IsA("Model") or model.Name ~= "Camel" then
		return
	end
	camels[model] = false -- binding
	task.spawn(function()
		local rig
		for _ = 1, 80 do -- its bones may still be streaming in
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
		local base = model:GetPivot()
		local s = {
			model = model, rig = rig, base = base, clip = "Idle", t = math.random() * 5, fade = 1, pose = {}, a = {}, b = {}, level = 1,
			aim = 0, elev = 0, turn = 0, mouth = base.Position, mouthDirection = base.LookVector, reservoir = base, seat = model:FindFirstChild("RideSeat"),
		}
		camels[model] = s
		Signals.fire("Ready", s)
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

local function riderOf(s)
	local h = s.seat and s.seat.Occupant
	return h and Players:GetPlayerFromCharacter(h.Parent)
end

-- a spray the server accepted: spray = { who, target, flight, windup, radius, id }
Signals.on("Spray", function(spray)
	for _, s in camels do
		if s then
			local rider = riderOf(s)
			if rider and rider.UserId == spray.who then
				s.shot = { spray = spray, t0 = os.clock(), charge = spray.windup > 0.3 }
				s.lastShot = os.clock()
				Signals.fire("ChargeStart", s, spray.windup, spray.windup > 0.3)
				return
			end
		end
	end
	-- the camel is not on this screen (streamed out): the ground still answers
	task.delay(spray.flight, Signals.fire, "GroundImpact", nil, spray)
end)

-- ---------- standing and walking ----------
local function basePose(s, dt)
	local model = s.model
	local gait = model:GetAttribute("Gait") or "Stand"
	local want = CLIP_OF[gait]
	if not want then
		local ridden = model:GetAttribute("Riding")
		want = if s.level < 0.02 then "EmptyIdle" elseif ridden and s.level > 0.98 then "ChargedIdle" else "Idle"
	end
	if want ~= s.clip then
		local from, to = Clips[s.clip], Clips[want]
		s.prev, s.prevT, s.fade = s.clip, s.t, 0
		s.clip = want
		-- keep the stride when changing between gaits
		s.t = if from.speed and to.speed then (s.prevT % from.duration) / from.duration * to.duration else 0
		s.feet = nil
	end
	local clip = Clips[s.clip]
	local rate = 1
	if clip.speed then
		local limits = RATE[s.clip]
		rate = math.clamp((model:GetAttribute("Speed") or 0) / (clip.speed * s.rig.k), limits[1], limits[2])
		if model:GetAttribute("Reverse") then
			rate = -rate
		end
	end
	s.t += dt * rate
	local pose = CamelAnim.sample(clip, s.t, s.pose)
	if s.prev and s.fade < 1 then
		s.fade = math.min(s.fade + dt / FADE, 1)
		s.prevT += dt
		CamelAnim.mix(pose, CamelAnim.sample(Clips[s.prev], s.prevT, s.b), 1 - ease(s.fade))
	else
		s.prev = nil
	end
	-- feet landing
	local feet = FEET[s.clip]
	if feet then
		s.feet = s.feet or {}
		for leg, offset in feet do
			local p = (s.t / clip.duration + offset) % 1
			local last = s.feet[leg]
			s.feet[leg] = p
			if last and (if rate > 0 then last - p > 0.5 else p - last > 0.5) then
				s.stepped = s.stepped or {}
				table.insert(s.stepped, leg)
			end
		end
	end
	return pose, clip.speed ~= nil
end

-- ---------- drinking ----------
-- how much further the neck must reach (radians at its base) for the lips to touch water `drop` metres below the feet
local reachPose = {}
local function fitReach(drop, turnYaw)
	CamelAnim.sample(Clips.Drink, Clips.Drink.events.DrinkContact, reachPose)
	local rest1, restHead = reachPose.Neck1, reachPose.Head
	local lo, hi = math.rad(-30), math.rad(48)
	for _ = 1, 14 do
		local a = (lo + hi) / 2
		reachPose.Neck1 = yaw(turnYaw) * pitch(a) * rest1
		reachPose.Head = pitch(-a * 0.8) * restHead
		local m = CamelAnim.carry(reachPose, "Head", CamelAnim.Points.MouthWaterPoint[2])
		if m.Y > -drop then
			hi = a
		else
			lo = a
		end
	end
	return (lo + hi) / 2
end
local function drink(s, pose, now)
	local model = s.model
	local on = model:GetAttribute("Drinking") == true
	local d = s.drink
	if on and (not d or d.up) then
		local y = math.rad(model:GetAttribute("DrinkYaw") or 0)
		d = { at = model:GetAttribute("DrinkAt") or now, yaw = y, reach = fitReach(math.clamp(model:GetAttribute("DrinkDrop") or 0, -0.4, 1), y), water = model:GetAttribute("Water") }
		s.drink = d
	elseif d and not on and not d.up then
		d.up = now
		d.full = (model:GetAttribute("Water") or 0) >= (model:GetAttribute("Capacity") or 1)
		if d.contact then
			Signals.fire("DrinkEnd", s, d.full)
			if d.full then
				Signals.fire("RefillComplete", s)
				s.store = now + 0.35
			end
		end
	end
	if not d then
		return
	end
	local clip = Clips.Drink
	local ev = clip.events
	local t, w = now - d.at, 1
	if d.up then
		local e = now - d.up
		if d.contact then
			t = ev.DrinkRaise + e * 1.3
			if t >= clip.duration then
				s.drink = nil
				return
			end
		else -- called away before it reached the water
			t = math.min(d.up - d.at, ev.DrinkContact)
			w = 1 - ease(e / 0.35)
			if w <= 0 then
				s.drink = nil
				return
			end
		end
	elseif t > ev.DrinkContact then
		if not d.contact then
			d.contact = true
			Signals.fire("DrinkContact", s, s.mouth)
		end
		local water = model:GetAttribute("Water")
		if water ~= d.water then
			d.water = water
			Signals.fire("DrinkTick", s, water / (model:GetAttribute("Capacity") or 1))
		end
		t = ev.DrinkContact + (t - ev.DrinkContact) % (ev.DrinkRaise - ev.DrinkContact)
	end
	local k = ease(if d.up and d.contact then 1 - (t - ev.DrinkRaise) / (clip.duration - ev.DrinkRaise) else math.min(t, ev.DrinkContact) / ev.DrinkContact)
	local p = CamelAnim.sample(clip, t, s.a)
	p.Neck1 = yaw(d.yaw * k) * pitch(d.reach * k) * p.Neck1
	p.Head = pitch(-d.reach * 0.8 * k) * p.Head
	CamelAnim.mix(pose, p, w * math.min((now - d.at) / 0.2, 1))
end

-- ---------- water ability ----------
local RECOVER_FADE = 0.3
local function shoot(s, pose, now, moving)
	local shot = s.shot
	if not shot then
		return false
	end
	local spray, e = shot.spray, now - shot.t0
	local lead = Clips.SpitWater.events.WaterRelease
	local spitAt = math.max(spray.windup - lead, 0)
	local p, w = nil, 1
	if not shot.released and e >= spray.windup then
		shot.released = true
		Signals.fire("WaterRelease", s, spray)
	end
	if not shot.landed and e >= spray.flight then
		shot.landed = true
		Signals.fire("GroundImpact", s, spray)
	end
	local spit, rest = Clips.SpitWater.duration, Clips.Recovery.duration
	if e < spitAt then
		p = CamelAnim.sample(Clips.Charge, e / spitAt * Clips.Charge.duration, s.a)
		w = ease(e / 0.14)
	elseif e < spitAt + spit then
		p = CamelAnim.sample(Clips.SpitWater, e - spitAt, s.a)
		w = if shot.charge then 1 else ease(e / 0.08)
	elseif e < spitAt + spit + rest then
		local r = e - spitAt - spit
		p = CamelAnim.sample(Clips.Recovery, r, s.a)
		w = 1 - ease((r - (rest - RECOVER_FADE)) / RECOVER_FADE)
	else
		if not shot.landed then
			Signals.fire("GroundImpact", s, spray)
		end
		s.shot = nil
		Signals.fire("AbilityComplete", s)
		return false
	end
	CamelAnim.mix(pose, p, if moving then 0 else w, w)
	return e < spitAt + spit
end

local function step(s, dt, now)
	local model, rig = s.model, s.rig
	local base = model:GetPivot()
	local spin = base.Rotation:ToObjectSpace(s.base.Rotation)
	local _, turned = spin:ToOrientation()
	s.turn += (math.clamp(-turned / math.max(dt, 1 / 240), -3, 3) - s.turn) * math.min(dt * 6, 1)
	s.base = base
	-- how full: rises with each gulp, falls as the jet leaves
	local capacity = model:GetAttribute("Capacity")
	local full = if capacity and capacity > 0 then math.clamp((model:GetAttribute("Water") or 0) / capacity, 0, 1) else 1
	if s.shot and not s.shot.released then
		full = math.max(full, s.level)
	end
	s.level += math.clamp(full - s.level, -dt * 0.55, dt * 0.60)

	local kneelAt = model:GetAttribute("KneelAt")
	local tk = kneelAt and workspace:GetServerTimeNow() - kneelAt
	local pose
	if tk and tk >= 0 and tk < CamelAnim.kneelLength() then
		pose = CamelAnim.kneelPose(tk, s.pose)
		s.clip, s.t, s.prev, s.fade, s.shot, s.drink, s.store = "Idle", 0, nil, 1, nil, nil, nil
	else
		local moving
		pose, moving = basePose(s, dt)
		drink(s, pose, workspace:GetServerTimeNow())
		if s.store then
			local e = workspace:GetServerTimeNow() - s.store
			if e >= 0 then
				if not s.storing then
					s.storing = true
					Signals.fire("StoreWater", s)
				end
				local clip = Clips.StoreWater
				if e >= clip.duration then
					s.store, s.storing = nil, nil
				else
					local w = ease(e / 0.25) * (1 - ease((e - clip.duration + 0.3) / 0.3))
					CamelAnim.mix(pose, CamelAnim.sample(clip, e, s.a), if moving then 0 else w, w)
				end
			end
		end
		local aiming = shoot(s, pose, now, moving)
		-- where the head points: at the target while spraying, otherwise into the turn (and where its rider looks)
		local wantYaw, wantElev = math.clamp(s.turn * 0.24, -0.55, 0.55), 0
		if aiming then
			local spray = s.shot.spray
			local at = base:PointToObjectSpace(spray.target) / rig.k - Vector3.new(0, 0, -0.55)
			wantYaw = math.clamp(math.atan2(-at.X, -at.Z), -math.rad(Config.Spit.maxYaw), math.rad(Config.Spit.maxYaw))
			local T = math.max(spray.flight - spray.windup, 0.15)
			local v = (spray.target - s.mouth) / T + Vector3.new(0, 30 * T, 0)
			wantElev = math.clamp(math.atan2(v.Y, Vector3.new(v.X, 0, v.Z).Magnitude), -0.7, 0.75)
		elseif s.drink then
			wantYaw = 0
		elseif riderOf(s) == me then
			local look = base:VectorToObjectSpace(workspace.CurrentCamera.CFrame.LookVector)
			wantYaw += math.clamp(math.atan2(-look.X, -look.Z), -0.7, 0.7) * 0.45
		end
		s.aim += (wantYaw - s.aim) * math.min(dt * (aiming and 13 or 4), 1)
		s.elev += (wantElev - s.elev) * math.min(dt * (aiming and 13 or 5), 1)
		if math.abs(s.aim) > 0.004 then
			for bone, share in YAW_SHARE do
				CamelAnim.add(pose, bone, yaw(s.aim * share))
			end
		end
		if math.abs(s.elev) > 0.004 then
			CamelAnim.add(pose, "Neck5", pitch(s.elev * 0.25))
			CamelAnim.add(pose, "Head", pitch(s.elev * 0.40))
		end
	end
	CamelAnim.apply(rig, pose, s.level)
	-- points the effects use
	s.mouth = CamelAnim.point(rig, base, pose, "MouthWaterPoint")
	s.mouthDirection = (base.Rotation * CamelAnim.turnOf(pose, "Head")).LookVector
	local tilt = CFrame.Angles(math.rad(7), 0, 0)
	s.reservoir = CFrame.new(CamelAnim.point(rig, base, pose, "ReservoirGlowPoint")) * base.Rotation * CamelAnim.turnOf(pose, "Saddle") * tilt
	if s.stepped then
		local strength = if s.clip == "Run" then 1 elseif s.clip == "Trot" then 0.6 else 0.25
		for _, leg in s.stepped do
			local bone = "Foot_" .. leg
			local j = CamelAnim.Joint[bone]
			Signals.fire("Footstep", s, CamelAnim.world(rig, base, pose, bone, Vector3.new(j.X, 0, j.Z - 0.05)), strength, leg)
		end
		s.stepped = nil
	end
	-- the rider goes with the saddle (this screen only; the server keeps the seat over the camel's resting back)
	if s.seat and s.seat.Occupant then
		local sway = CFrame.identity:Lerp(CamelAnim.turnOf(pose, "Saddle"), 0.7)
		s.seat.CFrame = CFrame.new(CamelAnim.world(rig, base, pose, "RiderSeat")) * base.Rotation * sway * CFrame.new(0, 0.1, 0)
	end
end

RunService.PreRender:Connect(function(dt)
	local camera = workspace.CurrentCamera
	local now = os.clock()
	for model, s in camels do
		if not s then
			continue
		end
		if not model.Parent then
			camels[model] = nil
			continue
		end
		if camera and (camera.CFrame.Position - model:GetPivot().Position).Magnitude > Config.FAR then
			continue
		end
		step(s, dt, now)
		Signals.fire("Frame", s, dt)
	end
end)
