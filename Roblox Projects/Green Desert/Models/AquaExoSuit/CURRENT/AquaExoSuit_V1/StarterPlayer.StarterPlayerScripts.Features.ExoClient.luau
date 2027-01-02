-- ExoClient (2027-01-01, owner's board "Aqua Exo-Suit"): shows everyone's suit on this screen: whoever wears it becomes it. It hides the
-- avatar, draws the suit's own body (Shared.Exo.ExoBody) in its place, and adds jets, beam, bombs, trail, sounds and the suit-up. What a
-- suit does is read from attributes (ExoServer) and, for this player's own, from ExoState, which ExoFlight writes.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers run none of this
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local folder = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Exo")
local Config = require(folder:WaitForChild("ExoConfig"))
local State = require(folder:WaitForChild("ExoState"))
local Pose = require(folder:WaitForChild("ExoPose"))
local Body = require(folder:WaitForChild("ExoBody"))
local Fx = require(folder:WaitForChild("ExoFx"))
local Sound = require(folder:WaitForChild("ExoSound"))
local Screen = require(folder:WaitForChild("ExoScreen"))
local remotes = ReplicatedStorage:WaitForChild("ExoRemotes")
local act, aimed = remotes:WaitForChild("Act"), remotes:WaitForChild("Aim")
local player = Players.LocalPlayer

local suits = {} -- [player] = suit
local random = math.random
local STUDIO = RunService:IsStudio()

local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Exclude
rays.IgnoreWater = false
rays.RespectCanCollide = true

-- ---------- the avatar ----------
local function hide(suit, hidden)
	for thing in suit.avatar do
		if thing.Parent then
			thing.LocalTransparencyModifier = if hidden then 1 else 0
		end
	end
end
local function watchAvatar(suit)
	suit.avatar = {}
	local function add(thing)
		if (thing:IsA("BasePart") or thing:IsA("Decal")) then
			suit.avatar[thing] = true
		end
	end
	for _, thing in suit.character:GetDescendants() do
		add(thing)
	end
	suit.added = suit.character.DescendantAdded:Connect(add)
	suit.removed = suit.character.DescendantRemoving:Connect(function(thing)
		suit.avatar[thing] = nil
	end)
end

-- ---------- on and off ----------
local function wear(who, character, tool, root, humanoid)
	local own = who == player and not (STUDIO and workspace:GetAttribute("ExoAsOther")) -- (Studio only: my own suit as the others see it)
	local body = Body.new(Fx.place, character, root, humanoid, own)
	local suit = { who = who, own = own, character = character, tool = tool, root = root, humanoid = humanoid, body = body, jets = Fx.jets(body), beamFx = Fx.beam(), chargeFx = Fx.charge(body), owed = 0, count = 0, last = root.Position, velocity = Vector3.zero, sip = 0 }
	suits[who] = suit
	State.bodies[who] = body
	watchAvatar(suit)
	suit.node = Instance.new("Attachment")
	suit.node.Parent = Fx.place.Air
	suit.hitNode = Instance.new("Attachment")
	suit.hitNode.Parent = Fx.place.Air
	suit.loops = { Jet = Sound.loop("Jet", suit.node, 12), Beam = Sound.loop("Beam", suit.node, 20), Hit = Sound.loop("Hit", suit.hitNode, 22), Fill = Sound.loop("Fill", suit.node, 10), Hold = Sound.loop("Hold", suit.node, 16) }
	if own then
		suit.loops.Wind = Sound.loop("Wind", suit.node, 30)
	end
	body.onStep = function(foot, running)
		if suit.near then
			local at = body:at("FootJet" .. foot).Position
			Fx.foot(at)
			Sound.play("Step" .. random(1, 3), at, 0.6 + running * 0.5, 0.95 + random() * 0.1)
			if own and running > 0.5 then
				Screen.shake(0.07)
			end
		end
	end
	local snapped = 0
	body.onSnap = function(plate, at)
		if suit.near then
			Fx.snap(at, (at - body.base.Position).Unit)
			snapped += 1
			if own then
				Screen.shake(0.12 + snapped * 0.006)
			end
		end
	end
	suit.beamFx.onStrike = function(at, normal)
		if own then
			Screen.impact(at, body, 3)
			Screen.shake(0.18)
			body.hold = math.max(body.hold, os.clock() + 0.05)
		else
			Screen.shake(0.3, at)
		end
	end
	local since = (character:GetAttribute("ExoFrom") or 0) + math.max(0, workspace:GetServerTimeNow() - (character:GetAttribute("ExoAt") or 0))
	if since < Config.SuitUp - 0.3 then
		if since < 0.4 then
			since = 0
		end
		suit.feet = root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
		body:suitUp(since)
		Fx.suitUp(body, suit.feet, since, own)
		suit.node.Position = suit.feet + Vector3.new(0, 3, 0)
		Sound.play("SuitUp", suit.node, 1, 1, since)
	else
		suit.hidden = true
	end
	return suit
end

local function drop(who, quick)
	local suit = suits[who]
	if not suit then
		return
	end
	suits[who] = nil
	State.bodies[who] = nil
	suit.added:Disconnect()
	suit.removed:Disconnect()
	suit.jets.destroy()
	suit.beamFx.destroy()
	suit.chargeFx.destroy()
	suit.node:Destroy()
	suit.hitNode:Destroy()
	hide(suit, false)
	suit.body:destroy()
end
-- it bursts off: the plates turn into water, and the avatar stands there again
local function takeOff(suit)
	if suit.leaving then
		return
	end
	suit.leaving = 0
	suit.body.flying, suit.body.beam, suit.body.up = false, nil, nil
	suit.beamFx.stop()
	suit.body:lower()
	suit.chargeFx.stop(false)
	suit.body:suitDown()
	Sound.play("SuitDown", suit.node)
end

local function check()
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, who in Players:GetPlayers() do
		local character = who.Character
		local root, humanoid = character and character:FindFirstChild("HumanoidRootPart"), character and character:FindFirstChildOfClass("Humanoid")
		local suit = suits[who]
		if suit and (suit.character ~= character or not root or not humanoid or humanoid.Health <= 0) then
			drop(who)
			suit = nil
		end
		local wanted = root ~= nil and humanoid ~= nil and humanoid.Health > 0 and character:GetAttribute("ExoSuit") == true and (root.Position - eye).Magnitude < Config.DrawRange
		if wanted and suit and suit.leaving then
			drop(who)
			suit = nil
		end
		if wanted and not suit then
			local tool
			for _, child in character:GetChildren() do
				if child:IsA("Tool") and child:GetAttribute("WaterTool") == Config.ToolId then
					tool = child
				end
			end
			if tool then
				local ok, problem = pcall(wear, who, character, tool, root, humanoid)
				if not ok then
					warn("[ExoClient] " .. tostring(problem))
				end
			end
		elseif suit and not wanted then
			if character:GetAttribute("ExoSuit") == true then
				drop(who) -- too far to be seen
			else
				takeOff(suit)
			end
		end
	end
	for who in suits do
		if not who.Parent then
			drop(who)
		end
	end
end
local function follow(who)
	local function onCharacter(character)
		character:GetAttributeChangedSignal("ExoSuit"):Connect(check)
	end
	who.CharacterAdded:Connect(onCharacter)
	if who.Character then
		onCharacter(who.Character)
	end
end
Players.PlayerAdded:Connect(follow)
for _, who in Players:GetPlayers() do
	follow(who)
end
Players.PlayerRemoving:Connect(drop)
task.spawn(function()
	while true do
		check()
		task.wait(0.4)
	end
end)

-- ---------- the beam of one suit ----------
local function aimLine(suit, from, at)
	rays.FilterDescendantsInstances = { suit.character, Fx.place }
	local way = at - from
	local hit = if way.Magnitude > 1 then workspace:Raycast(from, way.Unit * (way.Magnitude + 3), rays) else nil
	if hit then
		return hit.Position, hit.Normal, true
	end
	return at, -way.Unit, false
end
local function beam(suit, dt)
	local body = suit.body
	local want
	if suit.own then
		want = State.beam
	elseif suit.tool:GetAttribute("Beam") == true and not suit.leaving then
		suit.beamAt = suit.beamAt or os.clock()
		want = if os.clock() - suit.beamAt < Config.Beam.Charge * 0.8 then "charge" else "fire"
	else
		suit.beamAt = nil
	end
	if want ~= body.beam then
		local before = body.beam
		body.beam = want
		if want == "charge" then
			suit.charging = os.clock()
			body:play("BeamCharge", { only = Pose.Upper, out = 0.05 })
			suit.chargeSound = Sound.play("BeamCharge", suit.node)
		elseif want == "fire" then
			suit.beamFx.fire()
			Sound.play("BeamFire", suit.node)
			if suit.own then
				Screen.shake(0.2)
				Screen.punch(8)
			end
		else
			if before == "fire" then
				body:play("BeamEnd", { only = Pose.Upper, into = 0.04 })
				Sound.play("BeamEnd", suit.node)
			elseif suit.chargeSound then
				suit.chargeSound:Stop()
				body:stop("BeamCharge")
			end
			suit.beamFx.stop()
		end
	end
	local at = if suit.own then State.aim else (suit.aim or (suit.root.CFrame * Vector3.new(0, 0, -60)))
	body.aimAt = at
	if body.world.HandR then
		local from = body:at("Muzzle")
		suit.beamFx.charge(from, if want == "charge" then math.min(1, (os.clock() - suit.charging) / Config.Beam.Charge) else nil)
		if want == "fire" or suit.beamFx.gone then
			local stop, normal, solid = aimLine(suit, from.Position, at)
			suit.beamFx.update(dt, from, stop, normal, solid, suit.near)
			suit.hitNode.Position = suit.beamFx.stopAt or stop
			suit.solid = solid and want == "fire"
			if want == "fire" and suit.own then
				Screen.rumble(if solid then 0.6 else 0.4) -- (2027-01-01, owner: "tune that down to minimal shakes")
			end
		else
			suit.solid = false
			suit.beamFx.update(dt, from, at, Vector3.yAxis, false, suit.near)
		end
	end
end

-- ---------- a bomb that grows in the hand ----------
local function bomb(suit, dt)
	local body, B = suit.body, Config.Bomb
	local stage, share, full
	if suit.leaving then
		stage = nil
	elseif suit.own then
		stage, share, full = State.bombStage, State.bombShare, State.bombFull
		stage = if stage == "press" then nil else stage
	elseif suit.tool:GetAttribute("Charging") == true then
		suit.chargeAt = suit.chargeAt or os.clock()
		stage, share = "charge", math.min(1, (os.clock() - suit.chargeAt) / B.Charge)
		full = share >= 1
	else
		suit.chargeAt = nil
	end
	if stage ~= suit.stage then
		local before = suit.stage
		suit.stage = stage
		if stage == "charge" then
			body:raise()
			suit.chargeFx.start()
			suit.growSound = Sound.play("BombCharge", suit.node)
			suit.wasFull = false
		elseif stage == nil and before then
			if suit.growSound then
				suit.growSound:Stop()
			end
			suit.chargeFx.stop(before == "charge" and suit.own) -- (let go without a throw: it falls apart)
			if before == "charge" then
				body:lower()
				if suit.own and State.ready then
					Sound.play("BombDrop", suit.node)
				end
			end
		end
	end
	if stage then
		suit.share = share or suit.share
		if stage == "charge" and full and not suit.wasFull then
			suit.wasFull = true
			Sound.play("BombReady", suit.node)
			suit.chargeFx.full()
			if suit.own then
				Screen.shake(0.22)
				Screen.punch(4)
			end
		end
		if suit.own and stage == "charge" then
			Screen.rumble(0.25 + 0.55 * suit.share)
		end
	end
	suit.chargeFx.update(dt, suit.share or 0, suit.near)
	Sound.to(suit.loops.Hold, if stage == "charge" then 0.2 + 0.4 * (suit.share or 0) else 0, dt, 9)
end

-- ---------- every frame ----------
local function step(suit, dt)
	local body, root, tool = suit.body, suit.root, suit.tool
	local own = suit.own
	local eye = workspace.CurrentCamera.CFrame.Position
	local away = (root.Position - eye).Magnitude
	suit.near = away < Config.FxRange
	suit.count += 1
	suit.owed += dt
	-- how it moves
	local now = root.Position
	if own and State.flying then
		suit.velocity = State.velocity
	elseif own then
		suit.velocity = if root.Anchored then Vector3.zero else root.AssemblyLinearVelocity
	else
		local speed = (now - suit.last) / math.max(dt, 1 / 240)
		if speed.Magnitude < 400 then
			suit.velocity = suit.velocity:Lerp(speed, 1 - math.exp(-dt * 11))
		end
	end
	suit.last = now
	local velocity = suit.velocity
	local speed = velocity.Magnitude
	if away > 130 and suit.count % 2 == 0 then
		return
	end
	dt = suit.owed
	suit.owed = 0
	local feet = now - Vector3.new(0, suit.humanoid.HipHeight + root.Size.Y / 2, 0)
	local _, facing = root.CFrame:ToOrientation()
	body.velocity = velocity

	-- taking off, landing
	local flying = if own then State.flying else (tool:GetAttribute("Flight") == true and not suit.leaving)
	local boost = if own then State.boost else (tool:GetAttribute("Boost") == true and speed > 50)
	if flying ~= body.flying then
		body.flying = flying
		if not body.up and not suit.leaving then
			if flying then
				body:play("TakeOff", { into = 0.05, out = 0.28 })
				Sound.play("TakeOff", suit.node)
				task.delay(0.15, Fx.takeOff, feet)
			elseif own and State.hard then
				body:play("LandHard", { into = 0.03, out = 0.25 })
			elseif suit.slamAt and os.clock() - suit.slamAt < 0.5 then
				suit.slamAt = nil
			else
				local floor = Fx.below(feet + Vector3.new(0, 2, 0), 8)
				if floor then
					body:play("Land", { into = 0.05, out = 0.2 })
					Sound.play("Land", suit.node)
					Fx.land(feet)
				end
			end
		end
	end
	if boost ~= body.boosting then
		body.boosting = boost
		if boost then
			body:play("BoostStart", { into = 0.04, out = 0.2, only = Pose.Upper })
			if body.world.Chest and suit.near then
				Fx.boost(body, velocity)
			end
			Sound.play("Boost", suit.node)
			if own then
				Screen.shake(0.45)
				Screen.punch(13)
			end
		end
	end
	body.filling = tool:GetAttribute("Refilling") == true
	body.lookAt = if own and (flying or body.beam or body.lifting) and State.ready then State.look elseif body.beam and suit.aim and body.world.Head then (suit.aim - body.world.Head.Position).Unit else nil

	beam(suit, dt)
	body:update(dt, feet, facing, velocity)
	bomb(suit, dt)
	local chest = body.world.Chest.Position
	suit.node.Position = chest

	-- the avatar disappears in the first flash and is back when the plates burst off
	if body.up then
		suit.hidden = body.up.at > 0.15
	elseif not suit.leaving then
		suit.hidden = true
	end
	if suit.leaving then
		suit.leaving += dt
		if suit.leaving > 0.34 and suit.hidden then
			suit.hidden = false
			hide(suit, false)
			if suit.near then
				Fx.suitDown(body, feet)
			end
		end
		if suit.leaving > 0.95 then
			drop(suit.who)
			return
		end
	end
	if suit.hidden then
		hide(suit, true)
	end

	-- ---- jets ----
	local water = tool:GetAttribute("Water") or 0
	local wet = flying and water > 0 and tool:GetAttribute("Trail") == true
	local power = { Foot = 0, Palm = 0, Back = 0 }
	if flying then
		local push = math.clamp(speed / Config.Flight.Cruise, 0, 1)
		power.Foot = 0.42 + push * 0.55 + math.clamp(velocity.Y / 40, -0.25, 0.5) + (if boost then 0.55 else 0)
		power.Palm = if body.beam then 0 else 0.45 - push * 0.15 + (if boost then 0.5 else 0)
		power.Back = push * 0.7 + (if boost then 0.75 else 0)
	elseif body.up and body.up.at > 2.64 then
		power.Foot, power.Palm = 0.35, 0.3
	end
	suit.jets.update(dt, power, wet, speed, boost, suit.near)
	if flying and suit.near then
		suit.jets.wash(dt, feet, speed, wet, velocity)
	end
	if body.filling and suit.near then
		suit.sip += dt
		if suit.sip > 0.13 then
			suit.sip = 0
			Fx.fill(body)
		end
	end

	-- ---- what it sounds like ----
	local loops = suit.loops
	Sound.to(loops.Jet, if flying then 0.24 + 0.3 * math.clamp(speed / Config.Flight.Boost, 0, 1) else 0, dt, 7)
	loops.Jet.PlaybackSpeed = 0.84 + 0.36 * math.clamp(speed / Config.Flight.Boost, 0, 1) + math.clamp(velocity.Y / 300, -0.1, 0.12)
	Sound.to(loops.Beam, if body.beam == "fire" then 0.75 else 0, dt, if body.beam == "fire" then 16 else 12)
	Sound.to(loops.Hit, if suit.solid then 0.8 else 0, dt, 10)
	Sound.to(loops.Fill, if body.filling then 0.5 else 0, dt, 6)
	if loops.Wind then
		Sound.to(loops.Wind, if flying then 0.42 * math.clamp((speed - 30) / 90, 0, 1) ^ 1.3 else 0, dt, 4)
		loops.Wind.PlaybackSpeed = 0.85 + 0.35 * math.clamp(speed / Config.Flight.Boost, 0, 1)
	end
end

RunService:BindToRenderStep("ExoSuits", Enum.RenderPriority.Camera.Value + 5, function(dt)
	dt = math.min(dt, 0.1) * Fx.pace
	Fx.pace = if STUDIO then workspace:GetAttribute("ExoPace") or 1 else 1
	Screen.pace = Fx.pace
	for _, suit in suits do
		if suit.root.Parent and suit.tool then
			local ok, problem = pcall(step, suit, dt)
			if not ok and not suit.told then
				suit.told = true
				warn("[ExoClient] " .. tostring(problem))
			end
		end
	end
	Fx.step(dt)
end)

-- ---------- what the others do ----------
act.OnClientEvent:Connect(function(userId, what, ...)
	local who = Players:GetPlayerByUserId(userId)
	local suit = who and suits[who]
	if not suit or suit.leaving then
		return
	end
	local body = suit.body
	if what == "roll" then
		body:roll(...)
		Sound.play("Servo", suit.node)
	elseif what == "bomb" then
		local origin, velocity, left, full = ...
		full = full or 0
		if suit.near or (origin - workspace.CurrentCamera.CFrame.Position).Magnitude < Config.FxRange then
			if full > 0 then
				body:hurl(0.12)
				Sound.play("BombHurl", suit.node)
			else
				body:bomb(if left then "L" else "R")
				Sound.play("BombThrow", suit.node)
			end
			Fx.bomb(origin, velocity, suit.character, false, full)
		end
	elseif what == "slam" then
		suit.slamAt = os.clock()
		body:play("LandHard", { into = 0.03, out = 0.25 })
		Sound.play("LandHard", suit.node)
		Fx.slam(suit.root.Position - Vector3.new(0, suit.humanoid.HipHeight + suit.root.Size.Y / 2, 0), false)
	elseif what == "full" then
		Sound.play("Full", suit.node)
		Fx.full(body)
	end
end)
aimed.OnClientEvent:Connect(function(userId, point)
	local who = Players:GetPlayerByUserId(userId)
	local suit = who and suits[who]
	if suit then
		suit.aim = point
	end
end)
