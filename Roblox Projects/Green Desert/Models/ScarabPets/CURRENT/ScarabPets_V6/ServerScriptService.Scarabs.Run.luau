-- Starts the scarabs (ScarabServer). Settings: ReplicatedStorage.Shared.Scarabs.ScarabConfig.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this

require(script.Parent.ScarabServer).start()
