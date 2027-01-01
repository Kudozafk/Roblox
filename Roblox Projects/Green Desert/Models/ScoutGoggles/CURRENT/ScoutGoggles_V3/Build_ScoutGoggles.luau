-- Builds ReplicatedStorage.Assets.Models.ScoutGoggles from the uploaded model (run in Edit mode).
-- Parts are in head units round the head's centre, front = -Z. Assets: user 4196286786.
local src = game:GetService("InsertService"):LoadAsset(98323651616284):FindFirstChildWhichIsA("Model")
local out = Instance.new("Model")
out.Name = "ScoutGoggles"
local pivot = src:GetPivot()
for _, d in src:GetDescendants() do
	if d:IsA("MeshPart") then
		local p = d:Clone()
		p.CFrame = pivot:ToObjectSpace(d.CFrame)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = true, false, false, false, true
		local skin = p:FindFirstChildOfClass("SurfaceAppearance")
		if skin and p.Name ~= "Wrap" then
			skin.EmissiveMaskContent = Content.fromUri("rbxassetid://" .. (if p.Name == "Frame" or p.Name == "Iris" then 132117463598134 else 110952029120159))
			if p.Name:find("Core") then
				skin.EmissiveTint = Color3.fromRGB(70, 205, 255)
			end
		end
		if p.Name == "Lens" or p.Name == "Filter" then
			p.Material, p.CastShadow = Enum.Material.Glass, false
			p.Transparency = if p.Name == "Lens" then 0.55 else 0.62
			p.Reflectance = if p.Name == "Lens" then 0.12 else 0.1
			p.Color = if p.Name == "Lens" then Color3.fromRGB(86, 200, 235) else Color3.fromRGB(255, 178, 84)
		end
		p.DoubleSided = p.Name == "Iris" or p.Name == "Lens" or p.Name == "Filter"
		p.Parent = out
	end
end
out.Parent = game.ReplicatedStorage.Assets.Models -- take the old one away first
