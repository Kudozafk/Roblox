-- Starts the bought wells and drones (HelperServer). Settings: ReplicatedStorage.Shared.Helpers.HelperConfig.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this

require(script.Parent.HelperServer).start()
