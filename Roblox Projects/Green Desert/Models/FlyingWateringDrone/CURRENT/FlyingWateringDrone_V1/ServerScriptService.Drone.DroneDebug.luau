-- DroneDebug: prints what a drone decides, only with DroneConfig.DebugMode or the Workspace attribute DroneDebug.
local Config = require(game:GetService("ReplicatedStorage").Shared.Drone.DroneConfig)

local Debug = {}

function Debug.on()
	return Config.DebugMode or workspace:GetAttribute("DroneDebug") == true
end

function Debug.log(drone, text)
	if Debug.on() then
		print(string.format("[Drone %d] %s (water %d/%d)", drone.index, text, math.floor(drone.water.amount), drone.water.max))
	end
end

return Debug
