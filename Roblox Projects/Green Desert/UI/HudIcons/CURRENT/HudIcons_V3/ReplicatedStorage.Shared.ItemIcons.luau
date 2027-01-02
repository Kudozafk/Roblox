-- ItemIcons: the picture of every item, in one place (owner's handoff "Restoration Hotbar", 2026-12-26). 512 x 512, see-through
-- background, rendered in Blender from the game's own designs (the seven water tools again on 2026-12-28, after their remodel). The hotbar, the backpack and the merchant's book all read it.
--   ItemIcons.image(id)   id: a water tool (Shared.Water.Config.Tools) or an item (Kits.Items.Config.Items). nil: no picture yet
--   ItemIcons.of(tool)    the picture of a Tool instance
local function id(n)
	return "rbxassetid://" .. n
end

local ItemIcons = {}

ItemIcons.Images = {
	WaterBottle = id("123399094615878"),
	WateringCan = id("134828823974542"),
	WaterBucket = id("114157349008730"),
	WaterSprayer = id("91440817486592"),
	WaterTank = id("107644465661466"), -- shown as "Large Water Tank"
	DualWaterGuns = id("78123827134781"), -- (2027-01-01) the new guns of the owner's boards
	Terraformer = id("82315387805620"),
	MagicWaterStaff = id("133301041900094"),
	WaterJetpack = id("84823900914727"),
	AquaExoSuit = id("140557506683424"), -- (2027-01-01)
	CamelWater = id("111268186175790"), -- "Camel Canister": the water jar on the camel's saddle
	Backpack = id("80608192817809"),
	OasisLantern = id("88397870255923"),
	ScoutGoggles = id("100394050657271"), -- worn gear, Shared.Gear.GearConfig (2027-01-01: the new goggles; before 116432424425373)
	SandBoots = id("95366856327193"),
	WaterCloak = id("111611826893584"), -- (2027-01-01) the reward of 100%
	ScarabTeleporter = id("107943853232230"), -- (2026-12-30) the Teleport Pass's item, Shared.Teleporter
}
ItemIcons.Images.HalfWaterBottle = ItemIcons.Images.WaterBottle -- the bottle's name as an item

function ItemIcons.image(name)
	return name and ItemIcons.Images[name]
end

function ItemIcons.of(tool)
	return ItemIcons.image(tool:GetAttribute("WaterTool")) or ItemIcons.image(tool:GetAttribute("Item")) or ItemIcons.image(tool.Name)
end

return ItemIcons
