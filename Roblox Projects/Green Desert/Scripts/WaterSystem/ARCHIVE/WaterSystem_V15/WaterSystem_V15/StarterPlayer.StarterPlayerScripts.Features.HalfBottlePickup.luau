if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local SfxKit = require(SoundService.Sfx.SfxKit)
local GameEvents = ReplicatedStorage:WaitForChild("GameEvents")
local ItemsGained = GameEvents:WaitForChild("ItemsGained")

ItemsGained.OnClientEvent:Connect(function(id)
	if id == "HalfWaterBottle" then
		SfxKit.play(SoundService.Sfx.BottlePickup)
	end
end)
