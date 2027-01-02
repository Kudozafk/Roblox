-- Starts the ending cutscene's server side (OutroServer). Times and words: ReplicatedStorage.Shared.Outro.OutroConfig.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this

require(script.Parent.OutroServer).start()
