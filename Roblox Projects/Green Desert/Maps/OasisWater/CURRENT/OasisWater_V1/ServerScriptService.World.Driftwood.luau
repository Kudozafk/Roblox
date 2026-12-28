-- Driftwood (server, 2026-12-27, owner: "physics area ... make it feel like water"): a few old logs float in the oasis. They are
-- loose parts, so Roblox's own water holds them up, the waves rock them and players can push or climb on them. One that
-- drifts far off, sinks or lands ashore is put back.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end
local HOMES = { -- open water, clear of the pier, the bridge and the falls
	Vector3.new(-120, 3, 80), Vector3.new(-60, 3, -150), Vector3.new(150, 3, -90), Vector3.new(230, 3, 60),
	Vector3.new(110, 3, 210), Vector3.new(-170, 3, -110), Vector3.new(320, 3, -40),
}
local FAR = 60
local template = script:WaitForChild("Log")
local folder = Instance.new("Folder")
folder.Name = "Driftwood"
folder.Parent = workspace:WaitForChild("Map")

local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances = { workspace.Terrain }
ray.IgnoreWater = false
local function overWater(p)
	local hit = workspace:Raycast(Vector3.new(p.X, 40, p.Z), Vector3.new(0, -60, 0), ray)
	return hit ~= nil and hit.Material == Enum.Material.Water
end

local logs = {}
local function home(log, at)
	log.AssemblyLinearVelocity, log.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	log.CFrame = CFrame.new(at) * CFrame.Angles(0, math.random() * 6.28, 0)
end
for index, at in HOMES do
	if overWater(at) then
		local log = template:Clone()
		log.Name = "Log" .. index
		log.Size *= 0.85 + math.random() * 0.35
		log.CustomPhysicalProperties = PhysicalProperties.new(0.38, 0.6, 0.1)
		log.Anchored, log.CanCollide = false, true
		home(log, at)
		log.Parent = folder
		logs[log] = at
	end
end
while true do
	task.wait(6)
	for log, at in logs do
		if not log.Parent then
			logs[log] = nil
		else
			local p = log.Position
			if (p - at).Magnitude > FAR or p.Y < -8 or p.Y > 14 or not overWater(p) then
				home(log, at)
			end
		end
	end
end
