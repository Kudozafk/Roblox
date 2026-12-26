-- Starts the Water Jetpack on the server, once the water tools are up.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
game:GetService("ReplicatedStorage"):WaitForChild("WaterToolModels")
require(script.Parent.JetpackServer).start()
