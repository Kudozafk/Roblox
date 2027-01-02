-- Starts the flying watering drones (DroneController). Settings: ReplicatedStorage.Shared.Drone.DroneConfig.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this

require(script.Parent.DroneController).start()
