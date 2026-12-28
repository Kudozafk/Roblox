-- DesertTorches: the standing torches of the start oasis (2026-12-28; they replace the lamp posts and the bridge braziers).
-- Models are Workspace.Map.Landmarks.DesertTorches (tag "DesertTorch", template ServerStorage.TorchKit.DesertTorch).
-- The fire always burns. Its light is low by day, grows at dusk and in a sandstorm, and flickers. Far torches stop their particles.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers run none of this
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local TAG = "DesertTorch"
local DUSK, DAWN = 17.4, 6.4 -- hours
local DAY, NIGHT = 0.35, 1.9 -- light brightness
local FAR = 320 -- studs: beyond this the particles rest
local torches = {}
local nextSeed = 0

local function add(model)
	local flame = model:WaitForChild("Flame", 30)
	local at = model:WaitForChild("Light", 30)
	local light = at and at:WaitForChild("Shine", 30)
	if not flame or not light or torches[model] or not model:IsDescendantOf(workspace) then
		return
	end
	local emitters = {}
	for _, child in flame:GetDescendants() do
		if child:IsA("ParticleEmitter") then
			table.insert(emitters, child)
		end
	end
	nextSeed += 7.3
	torches[model] = { light = light, flame = flame, emitters = emitters, power = 0, seed = nextSeed, near = true }
end
CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(model)
	torches[model] = nil
end)
for _, model in CollectionService:GetTagged(TAG) do
	task.spawn(add, model)
end

local waited, sinceFar = 0, 0
RunService.Heartbeat:Connect(function(dt)
	waited += dt
	if waited < 1 / 20 then
		return
	end
	local step = waited
	waited = 0
	sinceFar += step
	local checkFar = sinceFar > 0.5
	if checkFar then
		sinceFar = 0
	end
	local hour = Lighting.ClockTime
	local want = if hour >= DUSK or hour < DAWN or workspace:GetAttribute("Weather") == "Sandstorm" then 1 else 0
	local now = os.clock()
	local camera = workspace.CurrentCamera
	for _, torch in torches do
		torch.power += math.clamp(want - torch.power, -step * 0.4, step * (0.35 + 0.2 * math.noise(torch.seed)))
		local flicker = 1 + 0.16 * math.noise(now * 3.1, torch.seed) + 0.07 * math.noise(now * 9, torch.seed)
		torch.light.Brightness = (DAY + (NIGHT - DAY) * torch.power) * flicker
		if checkFar and camera then
			local near = (torch.flame.Position - camera.CFrame.Position).Magnitude < FAR
			if near ~= torch.near then
				torch.near = near
				for _, emitter in torch.emitters do
					emitter.Enabled = near
				end
			end
		end
	end
end)
