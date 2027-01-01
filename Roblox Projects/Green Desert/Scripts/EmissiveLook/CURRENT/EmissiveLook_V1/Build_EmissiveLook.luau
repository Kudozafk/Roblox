-- Sets the emissive masks again (run in Edit mode). Assets: user 4196286786.
local M = game.ReplicatedStorage.Assets.Models
local function glow(root, mask, strength)
	for _, d in root:GetDescendants() do
		if d:IsA("SurfaceAppearance") then
			d.EmissiveMaskContent, d.EmissiveStrength = Content.fromUri("rbxassetid://" .. mask), strength
		end
	end
end
glow(M.Scarabs.Common, 111451849490559, 0.35)
glow(M.Scarabs.Uncommon, 121743160829406, 0.45)
glow(M.Scarabs.Rare, 134390404726803, 0.9)
glow(M.Scarabs.Legendary, 140127167155311, 0.5)
glow(M.Scarabs.OneOfAKind, 122269060579774, 1.1)
glow(M.ScarabTeleporter, 106791519452460, 0.9)
glow(M.MagicWaterStaff.Staff_Gem, 119252444615415, 1.5) -- the whole gem: a white mask
