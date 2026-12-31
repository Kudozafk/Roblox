-- CamelEffects (2026-12-26, camel rework): joins the camel's animation events (Shared.Camel.CamelSignals) to its effects
-- (CamelVFX) and sounds (CamelSFX), so animation, picture and sound always line up. Also its idle breathing and snorts.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Camel = ReplicatedStorage.Shared:WaitForChild("Camel")
local Config = require(Camel:WaitForChild("CamelConfig"))
local Signals = require(Camel:WaitForChild("CamelSignals"))
local VFX = require(Camel:WaitForChild("CamelVFX"))
local SFX = require(Camel:WaitForChild("CamelSFX"))

local function near(s)
	local camera = workspace.CurrentCamera
	return camera and (camera.CFrame.Position - s.base.Position).Magnitude < Config.EffectsFar
end

Signals.on("Ready", function(s)
	VFX.attach(s)
	s.voice = SFX.pool(s.fx.mouth, 4)
	s.steps = SFX.pool(s.fx.foot, 6)
	s.tank = SFX.pool(s.fx.reservoir, 2)
	s.drinkLoop = SFX.loop(s.fx.mouth, "DrinkingLoop")
	s.streamLoop = SFX.loop(s.fx.mouth, "WaterStream")
	s.streamVolume, s.pouring = s.streamLoop.Volume, false
	s.streamLoop.Volume = 0
	s.nextBreath, s.nextCall = os.clock() + 3, os.clock() + math.random(7, 14)
	s.model:GetAttributeChangedSignal("Riding"):Connect(function()
		if s.model:GetAttribute("Riding") then
			SFX.play(s.voice, "CamelIdleGrumble")
		end
	end)
end)
Signals.on("Frame", function(s, dt)
	if not s.fx then
		return
	end
	VFX.step(s, dt)
	-- the stream's sound swells in and dies away with the water
	local loop = s.streamLoop
	if s.pouring or loop.Volume > 0 then
		loop.Volume = math.clamp(loop.Volume + (if s.pouring then dt / 0.12 else -dt / 0.22) * s.streamVolume, 0, s.streamVolume)
		if loop.Volume <= 0 then
			loop:Stop()
		end
	end
	local now = os.clock()
	if (s.model:GetAttribute("Speed") or 0) > 0.5 or s.shot or s.drink then
		s.nextBreath = math.max(s.nextBreath, now + 2.5)
		s.nextCall = math.max(s.nextCall, now + 4)
	elseif now > s.nextCall then
		s.nextCall, s.nextBreath = now + math.random(13, 26), now + 5
		SFX.play(s.voice, if math.random() < 0.5 then "CamelIdleSnort" else "CamelIdleGrumble", 0.8)
	elseif now > s.nextBreath then
		s.nextBreath = now + 4 + math.random() * 2
		SFX.play(s.voice, "CamelIdleBreath")
	end
end)
Signals.on("Footstep", function(s, at, strength)
	if s.fx and near(s) then
		VFX.footDust(s, at, strength)
		SFX.play(s.steps, "CamelFootsteps", 0.55 + 0.6 * strength, 1.06 - 0.14 * strength)
	end
end)

-- ---------- drink and store ----------
Signals.on("DrinkContact", function(s, at)
	VFX.drinkSplash(s, at, true)
	SFX.play(s.voice, "DrinkStart")
	s.drinkLoop.TimePosition = 0
	s.drinkLoop:Play()
end)
Signals.on("DrinkTick", function(s)
	VFX.drinkSplash(s, s.mouth, false)
	VFX.waterIntake(s)
	task.delay(0.5, VFX.reservoirCharge, s, false)
end)
Signals.on("DrinkEnd", function(s, full)
	s.drinkLoop:Stop()
	VFX.drips(s, 12)
	task.delay(0.25, VFX.drips, s, 7)
	if not full then
		SFX.play(s.voice, "DrinkFinish", 0.7)
	end
end)
Signals.on("RefillComplete", function(s)
	SFX.play(s.voice, "DrinkFinish")
end)
Signals.on("StoreWater", function(s)
	SFX.play(s.tank, "WaterStore")
	for i = 0, 2 do
		task.delay(0.35 + i * 0.33, VFX.pulse, s, 1, 0.75, 1)
	end
	task.delay(1.0, VFX.reservoirCharge, s, false)
	task.delay(1.45, VFX.reservoirCharge, s, true)
end)

-- ---------- charge, spray, land, grow ----------
Signals.on("ChargeStart", function(s, seconds, first)
	if first then
		SFX.play(s.voice, "AbilityCharge", 1, 0.45 / math.max(seconds, 0.3) * 1.1)
	end
	VFX.pulse(s, -1, math.max(seconds, 0.3), 1)
	VFX.mouthCharge(s, seconds)
end)
Signals.on("StreamStart", function(s, shot)
	VFX.streamStart(s, shot)
	SFX.play(s.voice, "WaterSpit", 0.8)
	s.pouring = true
	s.streamLoop.TimePosition = math.random() * 3
	s.streamLoop:Play()
end)
Signals.on("StreamEnd", function(s)
	s.pouring = false
	VFX.streamEnd(s)
	VFX.drips(s, 8)
end)
local lastImpact, lastGrowth = 0, 0 -- a stream lands four times a second: its sounds do not pile up
Signals.on("GroundImpact", function(_, spray, first)
	VFX.groundSplash(spray, first)
	if first or os.clock() - lastImpact > 0.45 then
		lastImpact = os.clock()
		SFX.at(spray.target, "WaterImpact", if first then 1 else 0.6)
	end
end)
Signals.on("AbilityComplete", function(s)
	VFX.drips(s, 5)
end)
Signals.on("RestoreArea", function(at, cells, radius)
	VFX.restoreGrowth(at, cells, radius)
	if cells > 0 and os.clock() - lastGrowth > 0.45 then
		lastGrowth = os.clock()
		SFX.at(at, "PlantGrowth")
	end
end)
local lastEmpty = 0
Signals.on("Empty", function()
	if os.clock() - lastEmpty > 0.8 then
		lastEmpty = os.clock()
		local camera = workspace.CurrentCamera
		SFX.at(camera.CFrame.Position + camera.CFrame.LookVector * 12, "AbilityEmpty")
	end
end)
-- the server refused a spray because the canister is empty
ReplicatedStorage:WaitForChild("WaterEvents"):WaitForChild("Feedback").OnClientEvent:Connect(function(kind, id)
	if kind == "empty" and id == Config.ToolId then
		Signals.fire("Empty")
	end
end)
