-- Starts the worn gear (boots, goggles) on the server.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
require(script.Parent.GearServer).start()
