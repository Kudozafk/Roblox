-- Starts the first-time story cutscene's server side (IntroServer). Times and words: ReplicatedStorage.Shared.Intro.IntroConfig.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this

require(script.Parent.IntroServer).start()
