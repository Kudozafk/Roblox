-- Starts the Aqua Exo-Suit's server side (2027-01-01).
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers run none of this
require(script.Parent:WaitForChild("ExoServer")).start()
