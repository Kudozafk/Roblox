-- HudIcons (2026-12-29, owner: "keep the stud design for the box but make the icons fit the theme and style of the hud"):
-- every small picture of the menus and the HUD, in one place. 512 x 512, see-through, modelled and rendered in Blender in the
-- game's own things (brass, turquoise, palm leaves, terracotta, sandstone, water) with one dark outline, so they read on any
-- stud colour. GameUI, ProgressPanel, JournalPanel, the lobby and the tutorial all read this table.
--   "rbxassetid://" .. HudIcons.Coin
local HudIcons = {
	Book = "130025540234643", -- the Restorer's Journal
	Cactus = "98351056096786", -- the flowering cactus of the restoration bar (2026-12-30)
	Camel = "126929984650403", Boot = "126589235808752", Clover = "128510914286670", -- the shop's Camel Rider, Sprint and Luck (2026-12-30)
	Calendar = "130014506902312", Checkmark = "101563885826210", Chest = "115431046749812", Clock = "103342167523394",
	Cloud = "94393515520570", Coin = "73372410726357", Colosseum = "81147444779821", Crown = "87217248031050",
	Crystal = "74297543315800", Diamond = "78135978695016", Drop = "138999356149216", Gift = "133734892111258",
	House = "90539941700245", -- the market tent (the Menu button, the spawn on the map)
	Info = "134715677873158", Leaf = "130308854301710", Lighting = "109269065262885", LocationPin = "124093505344495",
	Lock = "85994622094786", Medal = "124732889078317", Player = "125468727258695",
	Progress = "81046673769064", -- a green flag on a dune that is turning green (2027-01-01, the Progression button)
	Rocket = "119910543375988", -- a jar that pours by itself (Auto Refill)
	Ruins = "83521468275434", Scroll = "86426002390694", Settings = "131963617647037",
	ShoppingCart = "134142115988025", -- the merchant's coin pouch (the Shop button)
	Splash = "123495814928977", Spring = "97651066187928", Star = "104719058320490", Sun = "89119629503981",
	Teleporter = "105460700947497", Thunderstorm = "79523122526573", Tree = "86449954847263", Trophy = "97551970079947",
	Upgrade = "102387784227845", Warning = "98447680177426",
}
HudIcons.Stats = HudIcons.Book -- the Statistics button opens the Journal
HudIcons.Heart = HudIcons.Splash -- Splash Effects

return HudIcons
