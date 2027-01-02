-- TutorialConfig (2026-12-15, owner brief "Tutorial system build brief"): the first-time player's guided steps and the
-- look of the guide. Shared by ServerScriptService.Tutorial (which owns the step and decides when it is done) and
-- StarterPlayerScripts.Features.TutorialClient (which draws the bubble, the card and pin, the ground path, the target
-- outline and the banners). Steps only use systems the game really has: the Water Bottle every player starts with,
-- refilling at the oasis, water turning sand to grass, coins (the game's currency) and the Desert Villager's shop.
-- Text placeholders: {tool} = the first tool to buy (its display name), {price} = its price in coins.
local TutorialConfig = {}

TutorialConfig.Enabled = true
TutorialConfig.CanSkip = true -- a small "Skip" link on the step bubble
TutorialConfig.SaveProgress = true -- DataStore Tutorial_V1: the current step, or done
TutorialConfig.SkipPours = 100 -- a player with this many pours saved, or who owns the first tool to buy, already knows the loop

-- id: what completes it (the server checks): refill = a refill that filled a tool at water; grow = cells this player
-- restored inside the marked patch; coins = coins reach the first tool's price; shop = the Villager's Talk prompt;
-- buy = the player owns the first tool. icon: oasis drop, leaf, coin, cart (the HUD's own art). banner: the green
-- banner shown as the step begins (the previous step's reward and this step's first move).
TutorialConfig.Steps = {
	{
		id = "refill", instruction = "Collect water at the oasis", card = "Fill your bottle", icon = "drop", target = "water",
	},
	{
		id = "grow", instruction = "Water the marked sand until grass grows", card = "Grow this patch", icon = "leaf", target = "patch",
		goal = 10, -- cells
	},
	{
		id = "coins", instruction = "Grow grass to earn {price} coins", card = "Earn {price} coins", icon = "coin", target = "patch",
		banner = { headline = "THE OASIS IS GROWING!", text = "Green ground earns coins.", next = "Keep watering to earn {price}." },
	},
	{
		id = "shop", instruction = "Follow the path to the Desert Villager", card = "Visit the shop", icon = "cart", target = "villager",
		banner = { headline = "YOU EARNED {price} COINS!", text = "Enough for your first new tool.", next = "Follow the line to the Villager." },
	},
	{
		id = "buy", instruction = "Buy the {tool} from the Villager", card = "Buy the {tool}", icon = "cart", target = "villager",
	},
	{
		id = "refill", instruction = "Refill your water and keep greening the desert", card = "Refill your tool", icon = "drop", target = "water",
		-- (2026-12-16 play test) the new tool arrives full, so a refill can answer "full": reaching the water is enough
		arrive = true,
		banner = { headline = "NEW: {tool}!", text = "Your first upgrade is in your hotbar.", next = "Equip it and refill at the oasis." },
	},
}
-- (2026-12-16 play test) shown while every water tool is empty during a patch step: the line leads to the nearest water
TutorialConfig.DryNote = { instruction = "Out of water! Follow the line to the water", card = "Refill your water", progress = "Stand in the water" }

-- shown when the last step is done
TutorialConfig.FinalBanner = { headline = "YOU'RE READY TO GREEN THE DESERT!", text = "Keep watering sand, earning coins and unlocking better tools.", next = "" }

-- the beginner patch (step 2): the nearest bare ground to the oasis with enough bare cells
TutorialConfig.PatchRadius = 10 -- studs
TutorialConfig.PatchSearch = 160 -- studs around the oasis to look in
TutorialConfig.PatchMinBare = 14 -- bare cells it must hold when picked

-- look and feel (design px at a 1080-tall screen; the client scales like the HUD)
TutorialConfig.Look = {
	StepBubbleWidthDesktop = 460,
	StepBubbleWidthMobile = 460, -- the HUD scale already shrinks it to about 276 px on a phone
	StepBubbleTopOffset = 8, -- below the Desert Restoration bar
	PathDashSpacing = 3.2,
	PathDashSize = Vector3.new(0.55, 0.08, 1.6),
	PathDashColor = Color3.fromRGB(110, 255, 220),
	PathDashTransparency = 0.2,
	PathGroundOffset = 0.12,
	PathRecalculateDistance = 6,
	PathMaxDashes = 70,
	PathStopShort = 6, -- studs before the target where the dashes end
	ObjectiveCardMaxDistance = 1500,
	ObjectiveCardNearDistance = 25,
	TargetOutlineColor = Color3.fromRGB(255, 170, 40),
	TargetOutlineThickness = 0.35,
	CompletionBannerDuration = 3.2,
	VFXQuality = "High", -- "Low" draws a shorter path and no dash shimmer
	Accent = Color3.fromRGB(255, 196, 46), -- the step label
	Active = Color3.fromRGB(70, 230, 210), -- the active dot
	Panel = Color3.fromRGB(16, 26, 20),
	BannerFill = Color3.fromRGB(34, 120, 46),
	BannerRim = Color3.fromRGB(120, 240, 90),
}

function TutorialConfig.fill(text, tool, price)
	return (string.gsub(string.gsub(text or "", "{tool}", tool or "tool"), "{price}", tostring(price or "")))
end

return TutorialConfig
