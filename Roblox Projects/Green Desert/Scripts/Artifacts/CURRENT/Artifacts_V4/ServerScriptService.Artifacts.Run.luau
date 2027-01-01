-- Starts the artifacts (ArtifactServer). Settings: ArtifactData, beside this script.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this

require(script.Parent.ArtifactServer).start()
