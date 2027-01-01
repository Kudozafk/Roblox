-- Revival (2026-11-30, owner: "create a changing map, from dead to alive"): the world comes back to life as it is restored.
-- Two measures, both Workspace attributes the screens read (Features.Revival):
--   Revival (0..1): the whole server's restoration (DesertGreen) eased so the first few percent already show. It drives
--   the shared world: the oasis water clears from a murky green-brown to bright turquoise, the three waterfalls swell
--   from thin trickles to full falls (and their spring ponds bubble harder), and the sky, birds and fish follow.
--   AreaLife_<id> (0..1): each area's own restoration (its Area_<id> percent against its goal), for what lives there:
--   butterflies, the area's colour, tumbleweeds blowing through while it is still dead.
-- Stages (RevivalStage 0..4) pop a notice for everyone when the world reaches them.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Water.Config)

local FULL_AT = 0.3 -- DesertGreen at which the world is fully alive
local AREA_FULL = 4 -- an area is fully alive at this many times its goal
local STAGES = {
	{ at = 0.08, text = "The oasis stirs: the water is clearing." },
	{ at = 0.3, text = "The waterfalls are swelling and birds are returning!" },
	{ at = 0.6, text = "The desert is waking up: fish leap in the oasis!" },
	{ at = 0.95, text = "The Green Desert is fully alive!" },
}
-- (a tired, dull teal at first, not a swamp: it still reads as an oasis, just a weary one)
-- (2026-12-27, owner: "make it feel and look like water") deeper colours that mirror the sky: with 0.88 clear and hardly any
-- reflection the water read as tinted glass
local DEAD_WATER, LIVE_WATER = Color3.fromRGB(40, 86, 88), Color3.fromRGB(12, 92, 104)
local DEAD_CLEAR, LIVE_CLEAR = 0.34, 0.46

local terrain = workspace.Terrain
local falls = {}
local lake = workspace:WaitForChild("Map"):WaitForChild("Landmarks"):WaitForChild("Lake")
for _, model in lake:GetChildren() do
	if model.Name:match("^Waterfall%d+$") or model.Name:match("^WaterfallSource%d+$") then
		for _, d in model:GetDescendants() do
			if d:IsA("Beam") then
				table.insert(falls, { obj = d, w0 = d.Width0, w1 = d.Width1, t = d.Transparency })
			elseif d:IsA("ParticleEmitter") then
				table.insert(falls, { obj = d, rate = d.Rate })
			elseif d:IsA("Sound") then
				table.insert(falls, { obj = d, volume = d.Volume })
			end
		end
	end
end

local function shiftTransparency(seq, add)
	local points = {}
	for _, k in seq.Keypoints do
		table.insert(points, NumberSequenceKeypoint.new(k.Time, math.clamp(k.Value + add * (1 - k.Value), 0, 1), k.Envelope))
	end
	return NumberSequence.new(points)
end

local shown = -1
local function apply(life)
	if math.abs(life - shown) < 0.004 then
		return
	end
	shown = life
	terrain.WaterColor = DEAD_WATER:Lerp(LIVE_WATER, life)
	terrain.WaterTransparency = DEAD_CLEAR + (LIVE_CLEAR - DEAD_CLEAR) * life
	local flow = 0.62 + 0.38 * life -- (2026-12-27) already a real fall at first (was 0.3), swelling as the land comes back
	for _, f in falls do
		local o = f.obj
		if f.w0 then
			o.Width0 = f.w0 * flow
			o.Width1 = f.w1 * (0.66 + 0.34 * life)
			o.Transparency = shiftTransparency(f.t, 0.2 * (1 - life))
		elseif f.rate then
			o.Rate = f.rate * flow
		elseif f.volume then
			o.Volume = f.volume * (0.4 + 0.6 * life)
		end
	end
end

local function worldLife()
	local green = math.clamp(tonumber(workspace:GetAttribute("DesertGreen")) or 0, 0, 1)
	return math.sqrt(math.clamp(green / FULL_AT, 0, 1))
end

local function areaLife(area)
	local percent = tonumber(workspace:GetAttribute("Area_" .. area.id)) or 0
	return math.clamp(percent / (area.goal * AREA_FULL), 0, 1)
end

local feedback = ReplicatedStorage:WaitForChild("WaterEvents", 30)
feedback = feedback and feedback:WaitForChild("Feedback", 30)

local target, current = worldLife(), worldLife()
local stage = 0
for index, s in STAGES do
	if current >= s.at then
		stage = index -- already reached when the server started (a saved world): no notice
	end
end
workspace:SetAttribute("RevivalStage", stage)

local function refresh()
	target = worldLife()
	for _, area in Config.Areas.List do
		local life = math.floor(areaLife(area) * 100 + 0.5) / 100
		if workspace:GetAttribute("AreaLife_" .. area.id) ~= life then
			workspace:SetAttribute("AreaLife_" .. area.id, life)
		end
	end
end
workspace.AttributeChanged:Connect(function(name)
	if name == "DesertGreen" or name:sub(1, 5) == "Area_" then
		refresh()
	end
end)
refresh()
apply(current)
-- (2026-12-29) while a saved world comes back, the look follows at once and the stages it had reached stay silent (they
-- were announced again on every join)
local function catchUp()
	refresh()
	current = target
	apply(current)
	for index, s in STAGES do
		if current >= s.at then
			stage = math.max(stage, index)
		end
	end
	workspace:SetAttribute("RevivalStage", stage)
	workspace:SetAttribute("Revival", math.floor(current * 100 + 0.5) / 100)
end
workspace:GetAttributeChangedSignal("WorldRebuilding"):Connect(catchUp)

-- eased toward the target, so a burst of restoration swells the world over a few seconds
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.25 then
		return
	end
	local step = acc
	acc = 0
	if workspace:GetAttribute("WorldRebuilding") == true then
		catchUp()
		return
	end
	if current ~= target then
		current += math.clamp(target - current, -step * 0.05, step * 0.05)
		apply(current)
		local rounded = math.floor(current * 100 + 0.5) / 100
		if workspace:GetAttribute("Revival") ~= rounded then
			workspace:SetAttribute("Revival", rounded)
		end
		local nextStage = STAGES[stage + 1]
		if nextStage and current >= nextStage.at then
			stage += 1
			workspace:SetAttribute("RevivalStage", stage)
			if feedback then
				feedback:FireAllClients("revival", nextStage.text)
			end
		end
	end
end)
workspace:SetAttribute("Revival", math.floor(current * 100 + 0.5) / 100)
