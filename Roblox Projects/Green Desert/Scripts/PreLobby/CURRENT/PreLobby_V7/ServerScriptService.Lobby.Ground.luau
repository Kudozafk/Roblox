-- Ground: the sky lobby's terrain (the dunes round the plaza, the fountain's and the pool's water). It is kept as a
-- TerrainRegion inside Workspace.Lobby (attribute Corner, in cells) and only poured when the lobby is really used: on lobby
-- servers (Lobby.Run) and by the DevPanel's "Sky lobby" button. Desert servers never have it.
local Ground = {}

function Ground.pour(lobby)
	for _, d in lobby:GetDescendants() do
		if d:IsA("TerrainRegion") then
			local corner = d:GetAttribute("Corner")
			workspace.Terrain:PasteRegion(d, Vector3int16.new(corner.X, corner.Y, corner.Z), true)
			d:Destroy() -- poured once; players do not need to download it
		elseif d:IsA("BasePart") and d.Name == "TerrainWater" then
			workspace.Terrain:FillBlock(d.CFrame, d.Size, Enum.Material.Water)
		end
	end
end

return Ground
