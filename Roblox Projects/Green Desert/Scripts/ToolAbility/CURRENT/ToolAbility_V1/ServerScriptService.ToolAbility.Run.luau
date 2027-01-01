-- Starts the guns' second abilities: the Terraformer's Hydro Beam and the Dual Water Guns' Water Dash (AbilityServer).
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
require(script.Parent:WaitForChild("AbilityServer")).start()
