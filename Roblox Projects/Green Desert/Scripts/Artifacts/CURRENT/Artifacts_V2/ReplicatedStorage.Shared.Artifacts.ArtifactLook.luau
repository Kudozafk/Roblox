-- ArtifactLook: how the artifacts look and sound on screen (colours, reveal lengths, effects). Chances, prices and dig times
-- are the server's: ServerScriptService.Artifacts.ArtifactData.
local function id(n)
	return "rbxassetid://" .. n
end
local rgb = Color3.fromRGB
local Look = {}

-- before: seconds of build-up. show: seconds the find is shown. Rarer: longer, darker, brighter.
Look.Rarity = {
	Common = { color = rgb(214, 214, 214), glow = rgb(214, 180, 130), before = 0.15, show = 1.9, sound = "Found", label = 46 },
	Uncommon = { color = rgb(98, 226, 110), glow = rgb(98, 226, 110), before = 0.3, show = 2.3, sound = "Found", label = 50 },
	Rare = { color = rgb(74, 178, 255), glow = rgb(74, 178, 255), before = 0.75, show = 2.9, sound = "Rare", label = 56, sparkle = true },
	Legendary = { color = rgb(255, 200, 60), glow = rgb(255, 176, 40), before = 1.35, show = 4.2, sound = "Legendary", label = 68, sparkle = true, light = true, bars = true },
	OneOfAKind = { color = rgb(206, 120, 255), glow = rgb(180, 80, 255), before = 2.8, show = 5.6, sound = "OneOfAKind", label = 76, sparkle = true, light = true, bars = true },
}
-- What shows where an artifact is buried: the rarer, the harder to see. beam: how strong the light column is (none: no column).
-- stars: glints a second. size: of a glint. y: its height over the sand.
Look.Mounds = {
	Common = { beam = 0.4, stars = 3.5, size = 0.5, y = 1.1, color = Look.Rarity.Legendary.color },
	Uncommon = { stars = 1.8, size = 0.4, y = 0.8, color = Look.Rarity.Legendary.color },
	Rare = { stars = 0.8, size = 0.32, y = 0.5, color = Look.Rarity.Legendary.color },
	Legendary = { stars = 0.4, size = 0.28, y = 0.3, color = Look.Rarity.Legendary.color },
	OneOfAKind = { stars = 0.2, size = 0.26, y = 0.25, color = Look.Rarity.OneOfAKind.color },
}
Look.Sounds = { Dig = id("102367754864203"), Found = id("121497919818731"), Rare = id("133094211466356"), Legendary = id("73815612682832"), OneOfAKind = id("140123875410379"), Sold = id("94314894086573") }
Look.Images = { Glow = id("85572975361478"), Ring = id("86633944426057"), Rays = id("128840952601675"), Shovel = id("83385719305657") }
Look.Sparkle = "rbxasset://textures/particles/sparkles_main.dds"
Look.Gold = rgb(255, 205, 92)
Look.Total = 12

-- 25000 -> "25,000"
function Look.commas(n)
	local text = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (text:gsub("^,", ""))
end

-- What a found artifact wears, on the shelf and in the reveal (guide: Common and Uncommon nothing, Rare small sparkles,
-- Legendary a warm glow, One of a Kind bright glow and particles)
function Look.dress(model, rarityId, strength)
	local look = Look.Rarity[rarityId]
	local at = model:FindFirstChild("Gem") or model:FindFirstChild("Body")
	if not look or not look.sparkle or not at then
		return
	end
	local top = rarityId == "OneOfAKind"
	local spot = Instance.new("Attachment")
	spot.Name = "ArtifactFx"
	spot.Parent = at
	local stars = Instance.new("ParticleEmitter")
	stars.Texture, stars.LightEmission, stars.LightInfluence = Look.Sparkle, 1, 0
	stars.Color = ColorSequence.new(if top then look.color else rgb(255, 240, 200), look.color)
	stars.Rate = (if top then 14 elseif look.light then 6 else 3) * (strength or 1)
	stars.Lifetime, stars.Speed, stars.SpreadAngle = NumberRange.new(0.8, 1.6), NumberRange.new(0.4, if top then 2.4 else 1.2), Vector2.new(180, 180)
	stars.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, if top then 0.34 else 0.22), NumberSequenceKeypoint.new(1, 0) })
	stars.Shape, stars.ShapeStyle = Enum.ParticleEmitterShape.Sphere, Enum.ParticleEmitterShapeStyle.Volume
	stars.Parent = at
	if look.light then
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = look.glow, if top then 12 else 8, (if top then 0.9 else 0.8) * (strength or 1), false
		light.Parent = spot
		local halo = Instance.new("ParticleEmitter")
		halo.Texture, halo.LightEmission, halo.LightInfluence, halo.LockedToPart = Look.Images.Glow, 1, 0, true
		halo.Color, halo.Rate, halo.Lifetime, halo.Speed, halo.ZOffset = ColorSequence.new(look.glow), 1.6, NumberRange.new(1.6), NumberRange.new(0), -1.2
		halo.Size = NumberSequence.new(if top then 5.5 else 4)
		halo.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, if top then 0.45 else 0.62), NumberSequenceKeypoint.new(1, 1) })
		halo.Parent = spot
	end
end

return Look
