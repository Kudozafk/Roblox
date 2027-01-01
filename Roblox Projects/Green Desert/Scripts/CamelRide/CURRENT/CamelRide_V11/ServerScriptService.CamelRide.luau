-- Spawns the rideable camel at the stone bridge's landing; the rider steers it with CamelInput.
-- (2026-11-30) Behind the Camel Rider game pass (Shared.Monetization): pressing Ride without it opens the purchase,
-- and a player who buys it beside the camel is seated straight away. Riding has gaits: the camel eases up to a trot
-- (or a gallop: Shift, or a full stick push), slows smoothly, backs up slowly, leans into turns, kneels when a rider
-- gets on or off, and breathes while it stands. Its speed and gait are attributes (Speed, Gait) for the clients'
-- animation, footsteps and effects (Features.CamelAnimator, Features.CamelEffects).
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

-- At the bridge's landing, looking back at the island (v4 map, 2026-11-29). (2026-12-05) Moved onto the bridge's
-- centre line (was (292, 0, 247), 26 studs to its side): riding straight ahead used to end in the lake 75 studs on;
-- now straight ahead goes over the bridge to the island.
-- (2026-12-06, owner: "move the camel to spawn next to the tent") Now beside the market tent's south side, near the
-- spawn, head pointing east along the tent wall (was at the bridge's landing, (308, 0, 227)). A Robux sign stands by it.
local SPAWN = CFrame.new(16, 0, -21) * CFrame.Angles(0, math.rad(-90), 0)
-- (2027-01-01, owner: "change the camel to 24 normal and 40 in boost") was 18 / 32 / 7, speeding up 16 and slowing 30
local TROT = 24 -- studs/s: the normal speed
local GALLOP = 40 -- Shift, or the stick pushed all the way
local BACK = 9
local ACCEL = 21 -- studs/s per second
local BRAKE = 38
local CANTER = 20.5 -- from here up it runs (its trot would have to scurry to keep up)
local TURN = math.rad(95)
local MarketplaceService = game:GetService("MarketplaceService")
local Monetization = require(ReplicatedStorage.Shared.Monetization)
local Analytics = require(script.Parent.Analytics)
local StormSlow = require(ReplicatedStorage.Shared:WaitForChild("World"):WaitForChild("StormSlow"))
local CamelConfig = require(ReplicatedStorage.Shared:WaitForChild("Camel"):WaitForChild("CamelConfig"))
local CamelReserve = require(script.Parent:WaitForChild("Camel"):WaitForChild("CamelReserve"))

local events = ReplicatedStorage:FindFirstChild("GameEvents") or Instance.new("Folder")
events.Name = "GameEvents"
events.Parent = ReplicatedStorage
local input = events:FindFirstChild("CamelInput") or Instance.new("RemoteEvent")
input.Name = "CamelInput"
input.Parent = events

local gameplay = workspace:FindFirstChild("Gameplay") or Instance.new("Folder")
gameplay.Name = "Gameplay"
gameplay.Parent = workspace


-- (2026-12-06, owner: "add a robux sign next to the camel for player to buy it") A wooden sign beside the camel with
-- the pass's name, price and what it gives; its Buy prompt opens the purchase (each screen hides it once owned,
-- Features.CamelRider). A pass that is not created yet (id 0) shows the sign but opens no purchase.
-- (2026-12-30, owner: "fix the camel sign": its posts stood in front of the words) The sign is a Blender model now
-- (ReplicatedStorage.Assets.Models.CamelSign, front = its Board's Front): the board hangs from a beam, clear of the posts,
-- and the Buy prompt sits below the board instead of over it.
do
	local sign = ReplicatedStorage.Assets.Models:WaitForChild("CamelSign"):Clone()
	local at = SPAWN * CFrame.new(-13, 0, 4) * CFrame.Angles(0, math.rad(-90), 0) -- beside the camel, facing out
	local onTerrain = RaycastParams.new()
	onTerrain.FilterType = Enum.RaycastFilterType.Include
	onTerrain.FilterDescendantsInstances = { workspace.Terrain }
	-- on the lower ground of its two posts, so neither hangs in the air
	local ground = math.huge
	for _, side in { -4.35, 4.35 } do
		local foot = (at * CFrame.new(side, 0, 0)).Position
		local ray = workspace:Raycast(foot + Vector3.new(0, 60, 0), Vector3.new(0, -120, 0), onTerrain)
		ground = math.min(ground, if ray then ray.Position.Y else 8)
	end
	sign:PivotTo(at + Vector3.new(0, ground, 0))
	local board = sign:WaitForChild("Board")
	local pass = Monetization.Passes.Camel
	local words = board.Words
	words.Title.Text = string.upper(pass.name)
	words.Price.Amount.Text = `{pass.price} R$`
	words.Line2.Text = "Holds 150 water, soaks 25 studs"
	local buy = Instance.new("ProximityPrompt")
	buy.Name = "BuyCamelPrompt"
	buy.ActionText = "Buy"
	buy.ObjectText = `{pass.name} ({pass.price} R$)`
	buy.HoldDuration = 0
	buy.MaxActivationDistance = 12
	buy.RequiresLineOfSight = false
	buy.Parent = board.BuyPoint
	buy.Triggered:Connect(function(player)
		if Monetization.owns(player, "Camel") or pass.id == 0 then
			return
		end
		MarketplaceService:PromptGamePassPurchase(player, pass.id)
	end)
	sign.Parent = gameplay
end

local pending = setmetatable({}, { __mode = "k" }) -- players shown the purchase from the camel
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if purchased and passId == Monetization.Passes.Camel.id and pending[player] and os.clock() - pending[player][1] < 120 then
		local seatThem = pending[player][2]
		pending[player] = nil
		player:SetAttribute("Pass_Camel", true)
		seatThem(player)
	end
end)

-- One camel, standing by the tent (2026-12-29: there can be several; `herd` below keeps them).
local function newCamel()
	local camel = ReplicatedStorage.Assets.Models.Camel:Clone()
	camel.Name = "Camel"
	-- (2026-12-06, streaming) always on every screen: its ride prompt and animator look for it at the start
	camel.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	for _, d in camel:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	local SCALE = CamelConfig.SCALE -- 4.5 (2026-12-05, owner: "increase camel size", then "make him 1.5 times bigger") was 2; reach distances below grow with it
	-- (2026-12-26, camel rework) the new Blender camel (water canister on its saddle). Its PrimaryPart's pivot is already on
	-- the ground between its feet, facing its head.
	local body = camel:WaitForChild("Camel_Body")
	camel:ScaleTo(SCALE)
	local boxSize = body.Size

	local seat = Instance.new("Seat")
	seat.Name = "RideSeat"
	seat.Size = Vector3.new(1, 0.2, 1)
	seat.Transparency = 1
	seat.Anchored = true
	seat.CanCollide = false
	seat.CanTouch = false -- only the Ride prompt seats a player
	seat.Parent = camel

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "RidePrompt"
	prompt.ActionText = "Ride"
	prompt.ObjectText = "Camel"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 6 * SCALE
	prompt.RequiresLineOfSight = false
	prompt.Parent = body

	camel:SetAttribute("Riding", false)
	camel:SetAttribute("Speed", 0)
	camel.Parent = gameplay

	local base = SPAWN
	camel:PivotTo(base)
	-- Its Blender animations play on every client (Features.CamelAnimator, Shared.CamelAnim). The server only times the kneel
	-- (the KneelAt attribute) and moves the rider's seat with it; the rider sits on the RiderSeat bone, on the top cushion.
	local CamelAnim = require(ReplicatedStorage.Shared.CamelAnim)
	local rig = CamelAnim.rig(camel)
	local kneelPose = {}
	local seatOffset = base:ToObjectSpace(CFrame.new(CamelAnim.world(rig, base, nil, "RiderSeat")) * base.Rotation) * CFrame.new(0, 0.1, 0)
	seat.CFrame = base * seatOffset

	local throttle, steer, run = 0, 0, false
	local phase = 0
	local speed = 0 -- current speed along the camel's facing (negative backing up)
	local kneel = 0 -- 0 standing .. 1 kneeling (eased)
	local kneelUntil = 0
	local breath = 0
	local lastCF, lastSeat = nil, nil -- what the camel and the seat were last put at

	-- kneel to let a rider on or off (once per kneel; the rigged camel kneels with its Sit / StandUp animation)
	local function startKneel()
		if os.clock() < kneelUntil then
			return
		end
		if rig then
			kneelUntil = os.clock() + CamelAnim.kneelLength()
			camel:SetAttribute("KneelAt", workspace:GetServerTimeNow())
		else
			kneelUntil = os.clock() + 0.9
		end
	end

	local function rider()
		local h = seat.Occupant
		return h and Players:GetPlayerFromCharacter(h.Parent)
	end

	local function seatPlayer(player)
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if h and root and not seat.Occupant and h.Health > 0 and (root.Position - seat.Position).Magnitude < 10 * SCALE then
			startKneel()
			seat:Sit(h)
			Analytics.camelRide(player)
		end
	end

	prompt.Triggered:Connect(function(player)
		if Monetization.owns(player, "Camel") then
			seatPlayer(player)
			return
		end
		-- (review) the join-time ownership check may not have finished (or may have failed): ask Roblox once more
		local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, Monetization.Passes.Camel.id)
		if ok and owns then
			player:SetAttribute("Pass_Camel", true)
			seatPlayer(player)
			return
		end
		pending[player] = { os.clock(), seatPlayer }
		MarketplaceService:PromptGamePassPurchase(player, Monetization.Passes.Camel.id)
	end)


	-- (2026-12-06, owner: "water base capacity 150, stud coverage 15"; 2026-12-26, camel rework) A rider who owns the Camel
	-- Rider pass gets the camel's water (Config.Tools.CamelWater) while on the camel. The camel carries it in its saddle
	-- canister, sprays it from its mouth, and drinks to refill whenever it stands at water: Camel.CamelReserve.
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local on = seat.Occupant ~= nil
		prompt.Enabled = not on
		camel:SetAttribute("Riding", on)
		startKneel() -- kneels to let the rider on or off
		if not on then
			throttle, steer, run = 0, 0, false
			CamelReserve.clear(camel)
		else
			local player = rider()
			if player and not Monetization.owns(player, "Camel") then -- (2026-12-30) only pass owners ride, however they got on
				task.spawn(function()
					for _ = 1, 10 do
						task.wait(0.1)
						local h = seat.Occupant
						local who = h and Players:GetPlayerFromCharacter(h.Parent)
						if not h or (who and Monetization.owns(who, "Camel")) then
							return
						end
						local weld = seat:FindFirstChild("SeatWeld")
						if weld then
							weld:Destroy()
						end
						h.Sit = false
					end
				end)
			elseif player then
				CamelReserve.setRider(camel, player)
			end
		end
	end)

	-- Collision (2026-11-29): the camel is anchored and moved by script, so it checks the world itself. It stands on
	-- terrain and on any solid part (bridge, stairs, seats), climbs steps up to MAX_STEP, and is stopped (sliding along)
	-- by walls, columns, ruins and deep water. Players and non-collidable decoration are ignored.
	local MAX_STEP = 3
	local BODY = Vector3.new(boxSize.X * 0.7, math.max(boxSize.Y - MAX_STEP - 1, 2), boxSize.Z * 0.85)
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.RespectCanCollide = true
	rayParams.IgnoreWater = false
	-- an invisible box the size of the body, for exact overlap tests when the camel turns
	local probe = Instance.new("Part")
	probe.Name = "CollisionProbe"
	probe.Anchored = true
	probe.CanCollide = false
	probe.CanQuery = false
	probe.CanTouch = false
	probe.Transparency = 1
	probe.Size = BODY * Vector3.new(0.75, 1, 0.75) -- a little inside the swept body, so it can turn while nosed up to a wall
	probe.Parent = camel
	local overlapParams = OverlapParams.new()
	overlapParams.FilterType = Enum.RaycastFilterType.Exclude
	overlapParams.RespectCanCollide = true
	local function refreshFilter()
		local ignore = { camel }
		for _, p in Players:GetPlayers() do
			if p.Character then
				table.insert(ignore, p.Character)
			end
		end
		rayParams.FilterDescendantsInstances = ignore
		table.insert(ignore, workspace.Terrain)
		overlapParams.FilterDescendantsInstances = ignore
	end
	refreshFilter()
	-- the ground under (x, z) that the camel can reach from height `fromY` (nothing overhead counts); nil if none or water
	local function groundY(x, z, fromY)
		local top = fromY + MAX_STEP + 0.5
		local hit = workspace:Raycast(Vector3.new(x, top, z), Vector3.new(0, -(top - fromY) - 60, 0), rayParams)
		if not hit or hit.Material == Enum.Material.Water then
			return nil
		end
		return hit.Position.Y
	end
	local function settle(cf)
		local p = cf.Position
		local y = groundY(p.X, p.Z, p.Y + 40 - MAX_STEP)
		return if y then cf + Vector3.new(0, y - p.Y, 0) else cf
	end
	-- sweep the body (above step height) along `step`; returns the part of the move that is free
	local function sweep(cf, step)
		local castCF = cf * CFrame.new(0, MAX_STEP + 0.5 + BODY.Y / 2, 0)
		for _ = 1, 2 do
			if step.Magnitude < 1e-3 then
				return Vector3.zero
			end
			local hit = workspace:Blockcast(castCF, BODY, step, rayParams)
			if not hit then
				return step
			end
			-- slide along what it hit
			local n = Vector3.new(hit.Normal.X, 0, hit.Normal.Z)
			if n.Magnitude < 1e-3 then
				return Vector3.zero
			end
			n = n.Unit
			step -= n * step:Dot(n)
		end
		return Vector3.zero
	end
	base = settle(base)

	local function step(dt)
		-- the speed eases toward what the rider asks (nothing while kneeling)
		local kneeling = os.clock() < kneelUntil
		CamelReserve.step(camel, dt, kneeling or throttle ~= 0 or steer ~= 0 or math.abs(speed) > 0.05)
		local want = 0
		if seat.Occupant and not kneeling then
			want = if throttle > 0 then throttle * (if run then GALLOP else TROT) else throttle * BACK
			local who = rider()
			if who then
				want *= StormSlow.share(who, base.Position) -- (2027-01-01) a sandstorm slows the camel like a walker
			end
		end
		local rate = if math.abs(want) > math.abs(speed) and math.sign(want) == math.sign(speed) or speed == 0 then ACCEL else BRAKE
		speed += math.clamp(want - speed, -rate * dt, rate * dt)
		if math.abs(speed) < 0.05 and want == 0 then
			speed = 0
		end
		if seat.Occupant and not kneeling then
			-- turns a little slower at a gallop, and still turns on the spot
			local turnRate = TURN * (1 - 0.35 * math.clamp((math.abs(speed) - TROT) / (GALLOP - TROT), 0, 1))
			local turned = base * CFrame.Angles(0, -steer * turnRate * dt, 0)
			-- turning on the spot must not swing the body into a wall
			if steer ~= 0 then
				probe.CFrame = turned * CFrame.new(0, MAX_STEP + 0.5 + BODY.Y / 2, 0)
				local after = #workspace:GetPartsInPart(probe, overlapParams)
				probe.CFrame = base * CFrame.new(0, MAX_STEP + 0.5 + BODY.Y / 2, 0)
				local now = if after > 0 then #workspace:GetPartsInPart(probe, overlapParams) else 0
				-- turn when it is clear, or when it is already touching something (so it can always steer away)
				if after == 0 or now >= after then
					base = turned
				end
			end
			local step = sweep(base, base.LookVector * speed * dt) -- head first (the head is at the model's -Z)
			if step.Magnitude < math.abs(speed * dt) * 0.3 then
				speed *= 0.5 -- ran into something: lose most of the speed
			end
			if step.Magnitude > 0 then
				local to = base.Position + step
				local y = groundY(to.X, to.Z, base.Position.Y)
				if y and y - base.Position.Y <= MAX_STEP then
					-- going down: ease, so a drop off a ledge reads as a hop rather than a teleport
					local ny = if y < base.Position.Y then math.max(y, base.Position.Y - 60 * dt) else y
					base = base.Rotation + Vector3.new(to.X, ny, to.Z)
				else
					speed *= 0.5 -- deep water or a wall too high to step: it stops (so the footsteps stop too)
				end
			else
				local p = base.Position
				local y = groundY(p.X, p.Z, p.Y)
				if y and y < p.Y then
					base += Vector3.new(0, math.max(y - p.Y, -60 * dt), 0)
				end
			end
		end
		-- the look: a pacing walk/trot (camels move both legs of a side together, so they roll side to side), a rocking
		-- gallop, a lean into turns, a kneel, and slow breathing when standing
		local pace = math.abs(speed)
		local gallop = math.clamp((pace - TROT * 0.8) / (GALLOP - TROT * 0.8), 0, 1)
		local gait = if pace < 0.5 then "Stand" elseif pace > CANTER then "Gallop" elseif pace < 10.5 then "Walk" else "Trot"
		if camel:GetAttribute("Gait") ~= gait then
			camel:SetAttribute("Gait", gait)
		end
		if math.abs((camel:GetAttribute("Speed") or 0) - pace) > 0.5 or (pace == 0 and camel:GetAttribute("Speed") ~= 0) then
			camel:SetAttribute("Speed", math.floor(pace * 10 + 0.5) / 10)
		end
		local reverse = speed < -0.05 -- backing up: the clients play the walk backwards
		if camel:GetAttribute("Reverse") ~= reverse then
			camel:SetAttribute("Reverse", reverse)
		end
		-- one stride every ~3.4 studs at a walk, ~5.5 at a gallop
		local stride = 3.4 + 2.1 * gallop
		phase += dt * (pace / stride) * math.pi * 2
		local moving = pace > 0.5
		local amp = math.clamp(pace / TROT, 0, 1)
		local bob = (math.abs(math.sin(phase)) * (0.18 + 0.45 * gallop)) * amp
		local roll = math.sin(phase) * math.rad(3.5) * amp * (1 - gallop * 0.6)
		local pitch = math.sin(phase * 2) * math.rad(1.5 + 3.5 * gallop) * amp
		local lean = -steer * math.rad(5) * math.clamp(pace / GALLOP, 0, 1) * (if seat.Occupant then 1 else 0)
		breath += dt
		local idle = if moving then 0 else math.sin(breath * 1.6) * 0.04
		local target = if os.clock() < kneelUntil then 1 else 0
		kneel += (target - kneel) * math.min(dt * 5, 1)
		local cf
		if rig then
			-- the animation does the stride, the breathing and the kneel; the server only leans it into turns
			cf = base * CFrame.Angles(0, 0, lean)
		else
			cf = base * CFrame.new(0, bob + idle - kneel * 1.4, 0) * CFrame.Angles(pitch - kneel * math.rad(7), 0, roll + lean)
		end
		local seatCF = cf * seatOffset
		if rig then
			local kneelAt = camel:GetAttribute("KneelAt")
			local tk = kneelAt and workspace:GetServerTimeNow() - kneelAt
			if tk and tk < CamelAnim.kneelLength() then
				-- the seat goes down and up with the saddle
				kneelPose = CamelAnim.kneelPose(tk, kneelPose)
				seatCF += CamelAnim.world(rig, cf, kneelPose, "RiderSeat") - CamelAnim.world(rig, cf, nil, "RiderSeat")
			end
		end
		-- (2026-12-28, owner: "it starts jittering and shaking") Moved only when it has somewhere new to be. Writing the same
		-- place every frame was sent to every screen every frame, where it fought the seat that screen moves with the saddle.
		if cf ~= lastCF or seatCF ~= lastSeat then
			if cf ~= lastCF then
				lastCF = cf
				camel:PivotTo(cf)
			end
			lastSeat = seatCF
			seat.CFrame = seatCF
		end
	end
	local entry = { camel = camel, seat = seat, step = step, refresh = refreshFilter, idle = 0 }
	function entry.where()
		return base.Position
	end
	function entry.rider()
		return rider()
	end
	function entry.drive(t, s, r)
		throttle = math.clamp(t, -1, 1)
		steer = math.clamp(s, -1, 1)
		run = r == true
	end
	return entry
end

-- ---------- the herd ----------
-- (2026-12-29, full game test: "there's one camel per server, and it never walks home") A camel always waits by the tent:
-- when it is ridden away another one takes its place, up to MOST. One that is left somewhere for LEFT seconds goes home
-- (it leaves the desert; the one by the tent is there), and so does a second one standing at the tent.
local MOST = 6
local LEFT, SPARE = 120, 15 -- seconds
local HOME = 45 -- studs from SPAWN that still count as "by the tent"
local herd = { newCamel() }

local function refreshAll()
	for _, one in herd do
		one.refresh()
	end
end
local function watchPlayer(p)
	p.CharacterAdded:Connect(refreshAll)
end
Players.PlayerAdded:Connect(watchPlayer)
for _, p in Players:GetPlayers() do
	watchPlayer(p)
end

input.OnServerEvent:Connect(function(player, t, s, r)
	if typeof(t) ~= "number" or typeof(s) ~= "number" or t ~= t or s ~= s then
		return
	end
	for _, one in herd do
		if one.rider() == player then
			one.drive(t, s, r)
			return
		end
	end
end)

local function keepHerd(dt)
	local waiting, near = nil, false -- a free camel by the tent; anything at all in its place
	for index = #herd, 1, -1 do
		local one = herd[index]
		local away = ((one.where() - SPAWN.Position) * Vector3.new(1, 0, 1)).Magnitude
		near = near or away < HOME
		if one.seat.Occupant then
			one.idle = 0
			continue
		end
		one.idle += dt
		if away < HOME and not waiting then
			waiting = one
		elseif one.idle >= (if away < HOME then SPARE else LEFT) and #herd > 1 then
			table.remove(herd, index)
			CamelReserve.clear(one.camel)
			one.camel:Destroy()
		end
	end
	if not waiting and not near and #herd < MOST then
		local one = newCamel()
		table.insert(herd, one)
		refreshAll()
	end
end

local sinceHerd = 0
RunService.Heartbeat:Connect(function(dt)
	for _, one in herd do
		one.step(dt)
	end
	sinceHerd += dt
	if sinceHerd >= 1 then
		keepHerd(sinceHerd)
		sinceHerd = 0
	end
end)
