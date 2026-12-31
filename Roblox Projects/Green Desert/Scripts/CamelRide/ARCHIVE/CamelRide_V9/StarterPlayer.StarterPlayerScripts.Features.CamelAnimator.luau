-- CamelAnimator (2026-12-26, camel rework): the camel's creature controller on this screen. It plays the Blender clips
-- (Shared.CamelAnim) from what the server says through the camel's attributes, and fires the animation events
-- (Shared.Camel.CamelSignals) that the effects and sounds answer to. Looks only, never gameplay.
--   Gait, Speed, Reverse   Idle / ChargedIdle / EmptyIdle, Walk, Trot, Run
--   KneelAt                the kneel for a rider getting on or off (lines up with the rider's seat)
--   Drinking, DrinkAt, DrinkYaw, DrinkDrop, Water, Capacity   Drink, then StoreWater when full
--   Spray (from ToolEffects)   Charge, SpitWater (held while the stream pours), Recovery, on the head and neck while the legs keep walking
-- (2026-12-28, owner: "whenever someone gets on the camel it starts jittering and shaking") Two things shook it. The server
-- and this screen both moved the rider's seat, and the camera looked in between, so it saw the seat flip back and forth;
-- now everything is placed just before the camera moves. And the camel itself jumped from one server position to the next;
-- now it glides between them (`glide`).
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
		s.root = model.PrimaryPart
		s.parts, s.offsets, s.places = {}, {}, {}
		for _, p in model:GetDescendants() do
			-- the seat goes with the saddle bone (below); the probe is the server's
			if p:IsA("BasePart") and p.Name ~= "RideSeat" and p.Name ~= "CollisionProbe" then
				table.insert(s.parts, p)
				table.insert(s.offsets, base:ToObjectSpace(p.CFrame))
			end
		end
		s.wrote, s.heard, s.heardAt, s.trail = s.root.CFrame, base, os.clock(), {}
		s.velocity, s.spin, s.slip, s.slipTurn = Vector3.zero, 0, Vector3.zero, CFrame.identity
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

-- ---------- gliding ----------
-- The server's place for the camel arrives in steps (and not evenly). Between them the camel keeps the speed and the turn
-- it had, and the small error each new step shows is let go over about a tenth of a second instead of all at once.
local TRAIL = 0.16 -- seconds of steps the speed is worked out from
local COAST = 0.1 -- seconds it keeps going with no news
local SETTLE = 11 -- how fast an error is let go
local function heading(s, now)
	local age = math.min(now - s.heardAt, COAST)
	return s.heard.Position + s.velocity * age, CFrame.fromAxisAngle(Y, s.spin * age) * s.heard.Rotation
end
local function glide(s, dt, now)
	local seen = s.root.CFrame
	local news = seen ~= s.wrote
	local coast = if s.model:GetAttribute("Speed") == 0 and s.spin == 0 then 0.03 else COAST
	local stale = not news and (s.velocity ~= Vector3.zero or s.spin ~= 0) and now - s.heardAt > coast
	if news or stale then
		local p, r = heading(s, now)
		p, r = p + s.slip, s.slipTurn * r -- where it would have been
		if news then
			local at = seen * s.root.PivotOffset
			local trail = s.trail
			while #trail > 0 and now - trail[1].t > TRAIL do
				table.remove(trail, 1)
			end
			if (at.Position - p).Magnitude > 15 then -- too far to glide: it was put somewhere else
				table.clear(trail)
				p, r = at.Position, at.Rotation
			end
			table.insert(trail, { t = now, cf = at })
			s.heard, s.heardAt = at, now
			local first = trail[1]
			local span = now - first.t
			if span > 0.03 then
				local v = (at.Position - first.cf.Position) / span
				-- slowing down: the newer half of the trail says how fast it is now, so it does not run past the spot it stops at
				local half = trail[math.max(#trail // 2, 1)]
				if #trail >= 4 and now - half.t > 0.02 then
					local late = (at.Position - half.cf.Position) / (now - half.t)
					if late.Magnitude < v.Magnitude then
						local slower = late.Magnitude - (v.Magnitude - late.Magnitude)
						v = if slower > 0.05 then late.Unit * slower else Vector3.zero
					end
				end
				-- a step up or down is a jump, not a climb: only a slope's worth of it is carried on
				local climb = Vector3.new(v.X, 0, v.Z).Magnitude * 0.5
				s.velocity = Vector3.new(v.X, math.clamp(v.Y, -climb, climb), v.Z)
				local _, turned = (at.Rotation * first.cf.Rotation:Inverse()):ToOrientation()
				s.spin = turned / span
			elseif #trail == 1 then
				s.velocity, s.spin = Vector3.zero, 0
			end
		else
			s.velocity, s.spin = Vector3.zero, 0
			table.clear(s.trail)
		end
		local q, k = heading(s, now)
		s.slip, s.slipTurn = p - q, r * k:Inverse()
	end
	local keep = math.exp(-SETTLE * dt)
	s.slip = Vector3.new(s.slip.X * keep, s.slip.Y * math.exp(-SETTLE * 0.6 * dt), s.slip.Z * keep)
	s.slipTurn = s.slipTurn:Lerp(CFrame.identity, 1 - keep)
	local p, r = heading(s, now)
	local base = CFrame.new(p + s.slip) * (s.slipTurn * r)
	if s.velocity == Vector3.zero and s.spin == 0 and s.slip.Magnitude < 0.002 and (s.slipTurn.LookVector - Vector3.new(0, 0, -1)).Magnitude < 0.0005 then
		if s.resting and not news then
			return s.base -- standing still: nothing to move
		end
		s.resting, s.slip, s.slipTurn, base = true, Vector3.zero, CFrame.identity, s.heard
	else
		s.resting = false
	end
	for i, offset in s.offsets do
		s.places[i] = base * offset
	end
	workspace:BulkMoveTo(s.parts, s.places, Enum.BulkMoveMode.FireCFrameChanged)
	s.wrote = s.root.CFrame
	return base
end

-- ---------- the stream ----------
-- a helping of water the server accepted: spray = { who, target, flight, windup, radius, id }. The first one of a hold starts
-- the stream (after `windup`); the others keep it going and move where it is aimed.
local holding = false -- this player's button is down
Signals.on("Hold", function(on)
	holding = on
end)
Signals.on("Spray", function(spray)
	for _, s in camels do
		if s then
			local rider = riderOf(s)
			if rider and rider.UserId == spray.who then
				local now = os.clock()
				local shot = s.shot
				local T = math.max(spray.flight - spray.windup, 0.15)
				s.lands = s.lands or {}
				table.insert(s.lands, { at = now + spray.flight, spray = spray, first = not shot or shot.closed ~= nil })
				if shot and not shot.closed then
					shot.goal, shot.T, shot.last, shot.spray = spray.target, T, now, spray
				else
					s.shot = { spray = spray, goal = spray.target, target = spray.target, T = T, t0 = now, last = now, windup = spray.windup, mine = rider == me }
					Signals.fire("ChargeStart", s, spray.windup, spray.windup > 0.1)
				end
				return
			end
		end
	end
	-- the camel is not on this screen (streamed out): the ground still answers
	task.delay(spray.flight, Signals.fire, "GroundImpact", nil, spray, true)
end)

-- ---------- standing and walking ----------
local function keepPose(pose, into)
	into = into or {}
	table.clear(into)
	for bone, r in pose do
		into[bone] = r
	end
	return into
end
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
		-- (2026-12-28) a change in the middle of the last one fades from the pose on the screen: it used to jump
		s.held = if s.prev then s.shown else nil
		if s.held then
			s.shown = nil
		end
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
		CamelAnim.mix(pose, s.held or CamelAnim.sample(Clips[s.prev], s.prevT, s.b), 1 - ease(s.fade))
	else
		s.prev, s.held = nil, nil
	end
	s.shown = keepPose(pose, s.shown)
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
local POUR_AT = 0.2 -- seconds into SpitWater: the pose it holds while the stream pours
local function closeStream(s, now)
	local shot = s.shot
	if shot and not shot.closed then
		shot.closed = now
		if shot.released then
			Signals.fire("StreamEnd", s)
		end
	end
end
local function shoot(s, pose, now, moving, dt)
	-- helpings reaching the ground
	while s.lands and s.lands[1] and now >= s.lands[1].at do
		local land = table.remove(s.lands, 1)
		if now - land.at < 1 then
			Signals.fire("GroundImpact", s, land.spray, land.first)
		end
	end
	local shot = s.shot
	if not shot then
		return false
	end
	local e = now - shot.t0
	local S = Config.Spit
	if not shot.closed then
		if not shot.released and e >= shot.windup then
			shot.released = true
			Signals.fire("StreamStart", s, shot)
		end
		-- it pours while helpings keep coming; the rider's own screen knows at once when the button goes up
		local wait = if shot.mine then (if holding then 1 else 0) else S.keep
		if (s.model:GetAttribute("Water") or 1) <= 0 then
			wait = 0
		end
		if now > math.max(shot.last + wait, shot.last + 0.12, shot.t0 + shot.windup + S.tap) then
			closeStream(s, now)
		end
	end
	shot.target = shot.target:Lerp(shot.goal, 1 - math.exp(-9 * dt)) -- the jet sweeps to a new aim
	local lead = Clips.SpitWater.events.WaterRelease
	local spitAt = math.max(shot.windup - lead, 0)
	local spit, rest = Clips.SpitWater.duration, Clips.Recovery.duration
	local p, w = nil, 1
	if shot.closed then
		local c = now - shot.closed + POUR_AT
		if c < spit then
			p = CamelAnim.sample(Clips.SpitWater, c, s.a)
		elseif c < spit + rest then
			p = CamelAnim.sample(Clips.Recovery, c - spit, s.a)
			w = 1 - ease((c - spit - (rest - RECOVER_FADE)) / RECOVER_FADE)
		else
			s.shot = nil
			Signals.fire("AbilityComplete", s)
			return false
		end
	elseif e < spitAt then
		p = CamelAnim.sample(Clips.Charge, e / spitAt * Clips.Charge.duration, s.a)
		w = ease(e / 0.14)
	else
		-- into the spit, then held there with the push of the water
		local t = math.min(e - spitAt, POUR_AT)
		p = CamelAnim.sample(Clips.SpitWater, t + 0.012 * math.sin(now * 9) * (t / POUR_AT), s.a)
		w = if shot.windup > 0.1 then 1 else ease(e / 0.12)
	end
	CamelAnim.mix(pose, p, if moving then 0 else w, w)
	return not shot.closed or now - shot.closed < 0.15
end

local function step(s, dt, now)
	local model, rig = s.model, s.rig
	local base = glide(s, dt, now)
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
		if s.kneeling ~= kneelAt then
			s.kneeling, s.enter = kneelAt, s.shown and keepPose(s.shown)
		end
		pose = CamelAnim.kneelPose(tk, s.pose)
		if s.enter and tk < 0.25 then
			CamelAnim.mix(pose, s.enter, 1 - ease(tk / 0.25)) -- into the kneel from whatever it was doing
		end
		closeStream(s, now)
		s.clip, s.t, s.prev, s.fade, s.shot, s.drink, s.store, s.lands = "Idle", 0, "Idle", 0, nil, nil, nil, nil
		s.prevT, s.shown = 0, keepPose(pose, s.shown)
		s.held = keepPose(pose, s.held) -- and out of it into standing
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
		local aiming = shoot(s, pose, now, moving, dt)
		-- where the head points: at the target while spraying, otherwise into the turn (and where its rider looks)
		local wantYaw, wantElev = math.clamp(s.turn * 0.24, -0.55, 0.55), 0
		if aiming then
			local shot = s.shot
			local at = base:PointToObjectSpace(shot.target) / rig.k - Vector3.new(0, 0, -0.55)
			wantYaw = math.clamp(math.atan2(-at.X, -at.Z), -math.rad(Config.Spit.maxYaw), math.rad(Config.Spit.maxYaw))
			local T = shot.T
			local v = (shot.target - s.mouth) / T + Vector3.new(0, 30 * T, 0)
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

-- just before the camera takes its place (it follows the rider), so the camera always sees the seat where it is drawn
RunService:BindToRenderStep("WaterCamel", Enum.RenderPriority.Camera.Value - 1, function(dt)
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
