-- Atmosphere (server): the day and night clock and the weather (roadmap Phase 7). It moves Lighting.ClockTime through
-- a WorldConfig.DayLength cycle (the night taking NightShare of it) and starts sandstorms and daytime heatwaves now and
-- then (the Workspace attribute Weather: "Clear", "Sandstorm" or "Heatwave"). Every screen blends the look from these two (WorldClient). Setting ClockTime from elsewhere
-- (the admin panel's time command) moves the clock there and it carries on from that hour.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldConfig = require(ReplicatedStorage.Shared.World.WorldConfig)

local LENGTH = WorldConfig.DayLength
local NIGHT = LENGTH * WorldConfig.NightShare
local DAY = LENGTH - NIGHT

-- Seconds into the cycle -> hour. The cycle starts at 06:00: the day (6 to 18) then the night (18 to 30).
local function clockAt(seconds)
	if seconds < DAY then
		return 6 + seconds / DAY * 12
	end
	return (18 + (seconds - DAY) / NIGHT * 12) % 24
end

local function secondsAt(hour)
	local h = (hour - 6) % 24
	if h < 12 then
		return h / 12 * DAY
	end
	return DAY + (h - 12) / 12 * NIGHT
end

local cycle = secondsAt(WorldConfig.StartClock)
local lastSet = clockAt(cycle)
Lighting.ClockTime = lastSet

task.spawn(function()
	local last = os.clock()
	while true do
		task.wait(0.1)
		local now = os.clock()
		if math.abs(Lighting.ClockTime - lastSet) > 0.02 then
			cycle = secondsAt(Lighting.ClockTime) -- moved from elsewhere
		end
		if not workspace:GetAttribute("ClockFrozen") then -- (2026-12-27) the DEV panel can freeze the clock
			cycle = (cycle + (now - last)) % LENGTH
		end
		last = now
		lastSet = clockAt(cycle)
		Lighting.ClockTime = lastSet
	end
end)

-- Weather: clear, with a sandstorm or (by day) a heatwave now and then. (2026-12-05) Heatwave added.
local weather = WorldConfig.Weather
local heatwave = weather.Heatwave
if workspace:GetAttribute("Weather") == nil then
	workspace:SetAttribute("Weather", "Clear")
end
-- (2026-12-06) the first one after the Buffer (10 minutes of calm when a server starts), then the next one Every
-- (15 to 23 minutes) after the last one ended
task.spawn(function()
	local rng = Random.new()
	task.wait(weather.Buffer or 0)
	local first = true
	while true do
		if not first then
			task.wait(rng:NextNumber(weather.Every[1], weather.Every[2]))
		end
		first = false
		while workspace:GetAttribute("Weather") ~= "Clear" do -- one set by hand is still on
			task.wait(5)
		end
		do
			local hour = Lighting.ClockTime
			local kind, length
			if hour >= heatwave.Hours[1] and hour <= heatwave.Hours[2] and rng:NextNumber() < heatwave.Chance then
				kind, length = "Heatwave", rng:NextNumber(heatwave.Duration[1], heatwave.Duration[2])
			else
				kind, length = "Sandstorm", rng:NextNumber(weather.Duration[1], weather.Duration[2])
			end
			if kind then
				workspace:SetAttribute("Weather", kind)
				local ends = os.clock() + length
				-- a heatwave fades when the evening comes; anything set by hand (admin) ends this one early
				while os.clock() < ends and workspace:GetAttribute("Weather") == kind do
					if kind == "Heatwave" and Lighting.ClockTime > heatwave.Hours[2] + 1 then
						break
					end
					task.wait(1)
				end
				if workspace:GetAttribute("Weather") == kind then
					workspace:SetAttribute("Weather", "Clear")
				end
			end
		end
	end
end)

-- (2026-12-06, owner: "during the sandstorm the players should also get a slow effect") Walking players are slowed
-- to Weather.Slow of their speed while a sandstorm blows, everywhere but the Ever Oasis (the spawn). Their own speed
-- comes back when it ends or when they walk into the oasis.
-- (2026-12-27) Desert Sand Boots take part of that slowdown away, never all of it (GearConfig.Boots.SlowCut).
local Players = game:GetService("Players")
local StormSlow = require(ReplicatedStorage.Shared.World.StormSlow)
-- (2027-01-01) Riding and flying are slowed by the same share (StormSlow: CamelRide, ScarabRider, JetpackFlight). A rider's own
-- walking speed is slowed too, so getting off in a storm is never a short sprint.
-- (2026-12-28) A scarab's speed (Scarabs.ScarabServer, humanoid attribute ScarabSpeed) may come or go in the middle of a storm:
-- both speeds kept here grow or shrink with it.
local slowed = {} -- [humanoid] = { normal speed, slowed speed, the scarab's share in them }
task.spawn(function()
	while true do
		task.wait(0.5)
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if humanoid and root then
				local want = humanoid.Health > 0 and StormSlow.blows(root.Position)
				local state = slowed[humanoid]
				local share = if want then StormSlow.share(player, root.Position) else 1
				local boost = humanoid:GetAttribute("ScarabSpeed") or 1
				if state and state[3] ~= boost then
					state[1], state[2], state[3] = state[1] * boost / state[3], state[2] * boost / state[3], boost
				end
				if want and not state then
					local normal = humanoid.WalkSpeed
					slowed[humanoid] = { normal, normal * share, boost }
					humanoid.WalkSpeed = normal * share
				elseif want and state[2] ~= state[1] * share then -- boots bought in the middle of a storm
					if math.abs(humanoid.WalkSpeed - state[2]) < 0.01 then
						humanoid.WalkSpeed = state[1] * share
					end
					state[2] = state[1] * share
				elseif not want and state then
					slowed[humanoid] = nil
					-- only put it back if nothing else changed it meanwhile
					if math.abs(humanoid.WalkSpeed - state[2]) < 0.01 then
						humanoid.WalkSpeed = state[1]
					end
				end
			end
		end
		for humanoid in slowed do
			if not humanoid.Parent then
				slowed[humanoid] = nil
			end
		end
	end
end)
