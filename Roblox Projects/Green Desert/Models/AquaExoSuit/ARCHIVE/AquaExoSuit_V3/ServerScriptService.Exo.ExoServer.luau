-- ExoServer (2027-01-01, owner's board "Aqua Exo-Suit"): the server's side of the suit: who has it, its water, and all the ground it turns
-- green. A screen only says what its player does (fly, beam, bomb, slam); where water lands is worked out here from where the server
-- sees them, with the game's own restoration, so coins, goals, saving and grass are the same as for every other water tool.
--   Flying never costs water. Growing does: the flight trail (only over ground that is still bare), the beam, the bombs, the slam.
--   Over or at water the suit fills by itself.
-- Every screen draws every suit (Features.ExoClient) from: the character's attributes ExoSuit (worn) and ExoAt (since when), the tool's
-- Flight, Boost, Trail, Refilling, and the events of ReplicatedStorage.ExoRemotes: Act (reliable) and Aim (where a beam points).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Exo.ExoConfig)
local Bombs = require(Shared.Exo.ExoBombs)
local WaterConfig = require(Shared.Water.Config)
local ToolStats = require(Shared.Water.ToolStats)
local Refill = require(Shared.Water.Refill)
local Milestones = require(Shared:WaitForChild("Milestones"))
local Monetization = require(Shared:WaitForChild("Monetization"))
local WaterFolder = ServerScriptService:WaitForChild("Water")
local Tools = require(WaterFolder.Tools)
local Restore = require(WaterFolder.Restore)
local Growth = require(WaterFolder.Growth)
local Sources = require(WaterFolder.Sources)
local Areas = require(WaterFolder.Areas)
local Analytics = require(ServerScriptService:WaitForChild("Analytics"))
local ScarabData = require(ServerScriptService:WaitForChild("Scarabs"):WaitForChild("ScarabData"))
local remotes = ReplicatedStorage:WaitForChild("ExoRemotes")
local act, aimed = remotes:WaitForChild("Act"), remotes:WaitForChild("Aim")
local events = ReplicatedStorage:WaitForChild("WaterEvents")

local Exo = {}
local FLAT = Vector3.new(1, 0, 1)
local worn = {} -- [player] = the suit being worn
local offAt = {} -- [player] = when it came off last
local impactId = 0
local STEP = 0.1

local function isPoint(v)
	return typeof(v) == "Vector3" and v == v and v.Magnitude < 1e5
end

-- ---------- who has it ----------
function Exo.give(player)
	if (player:GetAttribute("Owns_" .. Config.ToolId) == true or Monetization.owns(player, Config.Pass)) and not Tools.find(player, Config.ToolId) then
		Tools.give(player, Config.ToolId)
	end
end

-- ---------- its water ----------
local function water(entry)
	return entry.tool:GetAttribute("Water") or 0
end
-- takes some water; whole numbers on the tool, the rest is kept here. Returns false when there was none.
local function spend(entry, amount)
	local have = water(entry)
	if have <= 0 then
		return false
	end
	entry.owed += amount * (WaterConfig.Economy.weather().water or 1)
	local whole = math.floor(entry.owed)
	if whole > 0 then
		entry.owed -= whole
		whole = math.min(whole, have)
		entry.tool:SetAttribute("Water", have - whole)
		Areas.bump(entry.player, "StatWater", whole)
		if have - whole <= 0 then
			events.Feedback:FireClient(entry.player, "empty", Config.ToolId)
		end
	end
	return true
end

-- pays and shows what the last moments restored, in one sum
local function flush(entry, last)
	if entry.cells > 0 then
		local earned = ScarabData.coins(entry.player, entry.cells * WaterConfig.Economy.CoinsPerCell * (WaterConfig.Economy.weather().coins or 1), true)
		Areas.bump(entry.player, "Coins", earned)
		entry.earned += earned
		impactId += 1
		events.Impact:FireAllClients(entry.spot, entry.cells, entry.player.UserId, Config.ToolId, impactId)
		entry.cells = 0
	end
	entry.told = os.clock()
	if entry.earned > 0 and (last or entry.told - entry.reported > 20) then
		Analytics.earn(entry.player, entry.earned, "restore")
		entry.earned, entry.reported = 0, entry.told
	end
end

local function grow(entry, spot, radius, amount, more) -- more (2027-01-02): Monetization.STRIP for the trail and the beam
	if Restore.bareNear(spot.X, spot.Z, Monetization.widen(entry.player, radius, more) + 1) > 0 then
		local _, cells = Restore.water(spot, radius, entry.player, true, more) -- (true: paid in flush; only ground that was never paid before)
		if cells and cells > 0 then
			entry.cells += cells
			entry.spot = spot
		end
	end
	local now = os.clock()
	if now - entry.grown > 0.3 then
		entry.grown = now
		Growth.waterArea(spot, radius + 2, amount)
	end
end

-- ---------- putting it on and off ----------
local function takeOff(player)
	local entry = worn[player]
	if not entry then
		return
	end
	worn[player] = nil
	offAt[player] = os.clock()
	flush(entry, true)
	entry.tool:SetAttribute("Flight", false)
	entry.tool:SetAttribute("Boost", false)
	entry.tool:SetAttribute("Beam", false)
	entry.tool:SetAttribute("Charging", false)
	entry.tool:SetAttribute("Refilling", false)
	if entry.character.Parent then
		entry.character:SetAttribute("ExoSuit", nil)
		entry.character:SetAttribute("ExoAt", nil)
	end
end

local function putOn(player, character, tool)
	takeOff(player)
	local now = os.clock()
	worn[player] = { player = player, character = character, tool = tool, since = now, owed = 0, cells = 0, earned = 0, reported = now, told = now, grown = 0, spot = Vector3.zero, bombs = 0, slams = 0, asks = 0 }
	tool:SetAttribute("Flight", false)
	tool:SetAttribute("Boost", false)
	tool:SetAttribute("Beam", false)
	if tool:GetAttribute("Trail") == nil then
		tool:SetAttribute("Trail", true)
	end
	-- the whole show the first time, and the short one when it was on a moment ago
	character:SetAttribute("ExoFrom", if offAt[player] and now - offAt[player] < Config.FullAgain then Config.QuickFrom else 0)
	character:SetAttribute("ExoAt", workspace:GetServerTimeNow())
	character:SetAttribute("ExoSuit", true)
end

-- ---------- the ground ----------
local land = RaycastParams.new()
land.FilterType = Enum.RaycastFilterType.Include
land.FilterDescendantsInstances = { workspace.Terrain }
land.IgnoreWater = false
local function below(at, reach)
	local hit = workspace:Raycast(at, Vector3.new(0, -reach, 0), land)
	if hit then
		return hit.Position, hit.Material == Enum.Material.Water
	end
	return nil, false
end

local function boostedRadius(entry, radius) -- scarabs, and the milestones' 3x power and 2x speed
	return radius * ToolStats.power(entry.player, Config.ToolId) * (if Milestones.on(entry.player, "Fast") then Milestones.Effects.Fast.flying else 1)
end

local function trail(entry, from, to, dt)
	if entry.tool:GetAttribute("Trail") ~= true or water(entry) <= 0 then
		return
	end
	local T = Config.Trail
	local way = to - from
	local long = way.Magnitude
	if long > Config.Flight.Boost * 1.8 * dt + 12 then
		return -- a teleport, or too fast to be this suit
	end
	local radius = boostedRadius(entry, T.Radius)
	local steps = math.clamp(math.ceil(long / T.Step), 1, 5)
	local wet, before = false, entry.cells
	for i = 1, steps do
		local at = from + way * (i / steps)
		local spot, pool = below(at, T.Height + 4)
		if spot and not pool and Restore.bareNear(spot.X, spot.Z, Monetization.widen(entry.player, radius, Monetization.STRIP) + 1) > 0 then
			wet = true
			grow(entry, spot, radius, T.Growth, Monetization.STRIP)
		end
	end
	if wet then
		spend(entry, T.Cost * dt + (entry.cells - before) / T.Cells)
	end
end

local function beam(entry, root, dt)
	local B = Config.Beam
	local now = os.clock()
	if not entry.beam or not entry.aim or now - entry.aimAt > 0.8 then
		return
	end
	if now - entry.beam < B.Charge * 0.8 then
		return
	end
	if not spend(entry, B.Cost * dt) then -- (2027-01-01) no time limit: with more water it stopped here while the player still saw it fire
		entry.beam = nil
		entry.tool:SetAttribute("Beam", false)
		return
	end
	local origin = root.Position + Vector3.new(0, 1.5, 0)
	local way = entry.aim - origin
	if way.Magnitude < 1 then
		return
	end
	local hit = workspace:Raycast(origin, way.Unit * math.min(way.Magnitude + 8, B.Range + 12), land)
	if not hit or hit.Material == Enum.Material.Water then
		entry.beamAt = nil
		return
	end
	local radius = boostedRadius(entry, B.Radius)
	local last = entry.beamAt or hit.Position
	local sweep = hit.Position - last
	local steps = if sweep.Magnitude > 70 then 1 else math.clamp(math.ceil(sweep.Magnitude / radius), 1, 6) -- a fast sweep leaves no gaps
	for i = 1, steps do
		local p = if steps == 1 then hit.Position else last + sweep * (i / steps)
		grow(entry, if steps == 1 then p else (below(p + Vector3.new(0, 30, 0), 80)) or p, radius, B.Growth, Monetization.STRIP)
	end
	entry.beamAt = hit.Position
end

local function step(entry, dt)
	local player, character = entry.player, entry.character
	local root, humanoid = character:FindFirstChild("HumanoidRootPart"), character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 or entry.tool.Parent ~= character then
		takeOff(player)
		return
	end
	if humanoid.SeatPart then
		humanoid:UnequipTools() -- nobody rides in the suit
		return
	end
	local here = root.Position
	local from = entry.at or here
	entry.at = here
	if entry.tool:GetAttribute("Flight") == true then
		trail(entry, from, here, dt)
	end
	beam(entry, root, dt)
	-- at water, or skimming over it: it drinks by itself
	entry.sip = (entry.sip or 0) + dt
	if entry.sip >= 0.2 then
		local R = Config.Refill
		local feet = here - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
		local capacity = entry.tool:GetAttribute("Capacity") or Config.Capacity
		local filling = false
		if water(entry) < capacity and os.clock() - entry.since > 3 then
			local _, pool = below(here, R.Height + 4)
			if pool or (entry.tool:GetAttribute("Flight") ~= true and Refill.near(feet, 2, { character })) then
				filling = true
				local now = math.min(capacity, water(entry) + math.ceil(R.Rate * entry.sip))
				entry.tool:SetAttribute("Water", now)
				if now >= capacity then
					filling = false
					Sources.refill(player, "refilled")
					act:FireClient(player, player.UserId, "full")
				end
			end
		end
		if entry.tool:GetAttribute("Refilling") ~= filling then
			entry.tool:SetAttribute("Refilling", filling)
		end
		entry.sip = 0
	end
	if os.clock() - entry.told > 0.6 then
		flush(entry)
	end
end

-- ---------- what a screen may say ----------
local function others(player, ...)
	for _, other in Players:GetPlayers() do
		if other ~= player or workspace:GetAttribute("ExoAsOther") then
			act:FireClient(other, player.UserId, ...)
		end
	end
end

local DO = {}
function DO.flight(entry, on)
	entry.tool:SetAttribute("Flight", on == true)
	if on ~= true then
		entry.tool:SetAttribute("Boost", false)
		entry.landed = os.clock()
	else
		Areas.bump(entry.player, "StatPours", 1)
	end
end
function DO.boost(entry, on)
	entry.tool:SetAttribute("Boost", on == true)
end
function DO.trail(entry, on)
	entry.tool:SetAttribute("Trail", on == true)
end
function DO.beam(entry, on)
	if on == true and water(entry) > 0 then
		DO.charge(entry, false)
		entry.beam, entry.beamAt = os.clock(), nil
		entry.tool:SetAttribute("Beam", true)
	else
		entry.beam = nil
		entry.tool:SetAttribute("Beam", false)
	end
end
function DO.roll(entry, side)
	others(entry.player, "roll", if side == -1 then -1 else 1)
end
function DO.charge(entry, on)
	entry.charge = if on == true and water(entry) >= 1 then os.clock() else nil
	entry.tool:SetAttribute("Charging", entry.charge ~= nil)
end
function DO.bomb(entry, origin, velocity, hand, power)
	local B = Config.Bomb
	local root = entry.character:FindFirstChild("HumanoidRootPart")
	local now = os.clock()
	local pace = Milestones.pace(entry.player)
	if not (root and isPoint(origin) and isPoint(velocity)) or now - entry.bombs < B.Cooldown * pace * 0.8 or water(entry) < 1 then
		return
	end
	local speed = Config.Flight.Boost * 1.4 + B.Speed
	if (origin - root.Position).Magnitude > 24 or velocity.Magnitude > speed then
		return
	end
	entry.bombs = now
	-- how full it was: what the screen says, but no more than the time it was held, nor than the water there is
	power = if type(power) == "number" and power == power then math.clamp(power, 0, 1) else 0
	power = math.min(power, if entry.charge then (now - entry.charge + 0.3) / (B.Charge * pace) else 0, math.max(0, (water(entry) - B.Cost) / (B.BigCost - B.Cost)))
	entry.charge = nil
	entry.tool:SetAttribute("Charging", false)
	spend(entry, B.Cost + (B.BigCost - B.Cost) * power)
	Areas.bump(entry.player, "StatPours", 1)
	others(entry.player, "bomb", origin, velocity, hand == "L", power)
	local seconds, at, normal = Bombs.path(origin, velocity, entry.character)
	task.delay(math.max(0, seconds - 0.05), function()
		if at and entry.player.Parent then
			local spot, pool = below(at + Vector3.new(0, 6, 0), 40)
			if spot and not pool then
				-- it turns green from the middle outwards, under the wave that runs out
				local radius = B.Radius + (B.BigRadius - B.Radius) * power
				local wide = math.min(radius * ToolStats.power(entry.player, Config.ToolId), B.BigRadius * 1.5)
				local rings = if radius > 30 then 4 else 2
				for i = 1, rings do
					grow(entry, spot, wide * i / rings, B.Growth)
					if i < rings then
						task.wait(0.12)
					end
				end
				Growth.waterArea(spot, radius, B.Growth)
				flush(entry)
			end
		end
	end)
end
-- a landing at full speed: the ground under it turns green
function DO.slam(entry)
	local S = Config.Slam
	local root = entry.character:FindFirstChild("HumanoidRootPart")
	local now = os.clock()
	if not root or now - entry.slams < 1.5 or not entry.landed or now - entry.landed > 1.5 then
		return
	end
	entry.slams = now
	others(entry.player, "slam")
	local spot, pool = below(root.Position, 20)
	if spot and not pool and spend(entry, S.Cost) then
		grow(entry, spot, S.Radius * ToolStats.power(entry.player, Config.ToolId), S.Growth)
		flush(entry)
	end
end

local function onAct(player, what, ...)
	local entry = worn[player]
	if not entry or type(what) ~= "string" or not DO[what] then
		return
	end
	-- at most 25 words a second
	local now = os.clock()
	if now - (entry.second or 0) > 1 then
		entry.second, entry.asks = now, 0
	end
	entry.asks += 1
	if entry.asks <= 25 then
		DO[what](entry, ...)
	end
end

local function onAim(player, point)
	local entry = worn[player]
	if entry and isPoint(point) and os.clock() - (entry.aimAt or 0) >= 0.03 then
		entry.aim, entry.aimAt = point, os.clock()
		for _, other in Players:GetPlayers() do
			if other ~= player or workspace:GetAttribute("ExoAsOther") then
				aimed:FireClient(other, player.UserId, point)
			end
		end
	end
end

-- ---------- start ----------
local function onPlayer(player)
	local function onCharacter(character)
		character.ChildAdded:Connect(function(child)
			if child:IsA("Tool") and child:GetAttribute("WaterTool") == Config.ToolId then
				putOn(player, character, child)
			end
		end)
		character.ChildRemoved:Connect(function(child)
			if worn[player] and worn[player].tool == child then
				takeOff(player)
			end
		end)
		task.delay(1.2, function()
			if player.Character == character then
				Exo.give(player)
			end
		end)
	end
	player.CharacterAdded:Connect(onCharacter)
	player:GetAttributeChangedSignal("Owns_" .. Config.ToolId):Connect(function()
		Exo.give(player)
	end)
	if player.Character then
		onCharacter(player.Character)
	end
end

function Exo.start()
	act.OnServerEvent:Connect(onAct)
	aimed.OnServerEvent:Connect(onAim)
	Players.PlayerAdded:Connect(onPlayer)
	Players.PlayerRemoving:Connect(function(player)
		takeOff(player)
		offAt[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	-- the Refill prompt with the suit on: it is filling already, so there is nothing more to do
	task.spawn(function()
		local waited = 0
		while not Tools.fillWorn and waited < 15 do
			waited += task.wait(0.25) -- the jetpack sets its own first
		end
		local before = Tools.fillWorn
		Tools.fillWorn = function(player, tool)
			if tool:GetAttribute("WaterTool") == Config.ToolId then
				return if (tool:GetAttribute("Water") or 0) >= (tool:GetAttribute("Capacity") or 0) then "full" else "filling"
			end
			return if before then before(player, tool) else "none"
		end
	end)
	task.spawn(function()
		while true do
			local dt = task.wait(STEP)
			for _, entry in table.clone(worn) do
				local ok, problem = pcall(step, entry, math.min(dt, 0.3))
				if not ok then
					warn("Exo: " .. tostring(problem))
				end
			end
		end
	end)
end

return Exo
