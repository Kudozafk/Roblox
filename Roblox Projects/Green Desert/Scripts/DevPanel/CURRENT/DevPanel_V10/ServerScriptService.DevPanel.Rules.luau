-- Rules (2027-01-02): every command the admin panel may run, and exactly what it may be sent. A command that is not
-- listed here is refused. To add one: add its function to `actions` in Main and its rule here.
--   args      name -> { type, min, max, int, oneOf, optional, len }   (anything not listed is refused)
--   saves     changes something that is written into a save: asks for confirm, then reports the real save result
--   confirm   asks for confirm even though nothing is saved
--   everyone  may be aimed at all players in the server (targetId "all"), with confirm
--   selfOnly  acts on the admin who pressed it, whatever the target
--   cooldown  seconds between two uses by the same admin
local function num(min, max, int) return { type = "number", min = min, max = max, int = int } end
local function text(len) return { type = "string", len = len or 60 } end
local function one(list) return { type = "string", oneOf = list, len = 30 } end
local function opt(rule) rule.optional = true return rule end

return {
	heal = { everyone = true }, kill = { confirm = true }, respawn = {},
	god = { args = { on = opt({ type = "boolean" }) } },
	speed = { args = { value = num(0, 120) } }, jump = { args = { value = num(0, 200) } }, speed_reset = {},
	fly = { selfOnly = true, args = { on = { type = "boolean" } } },
	infinite_water = { selfOnly = true, args = { on = { type = "boolean" } } },

	tp_pos = { args = { x = num(-1e5, 1e5), y = num(-1e5, 1e5), z = num(-1e5, 1e5) } },
	tp_area = { args = { id = text() } }, tp_to = {}, bring = {}, tp_lobby = {}, tp_desert = {},

	time = { args = { hour = num(0, 24) }, cooldown = 0.5 }, freeze_time = {},
	weather = { args = { kind = one({ "Clear", "Sandstorm", "Heatwave" }) }, cooldown = 2 },
	area_show = { args = { id = text() }, cooldown = 10 },
	announce = { args = { text = text(150) }, confirm = true, cooldown = 10 },
	restore_here = { args = { radius = num(4, 32, true) }, saves = true, cooldown = 3 },
	restore_area = { args = { id = text() }, saves = true, cooldown = 30 },

	coins_add = { args = { amount = num(1, 1e9, true) }, saves = true, everyone = true },
	coins_take = { args = { amount = num(1, 1e9, true) }, saves = true },
	coins_set = { args = { amount = num(0, 1e9, true) }, saves = true },

	item_give = { args = { id = text(), amount = num(1, 999, true) } },
	item_take = { args = { id = text(), amount = num(1, 999, true) } },
	item_clear = { confirm = true },

	water_refill = { everyone = true }, water_set = { args = { percent = num(0, 100) } },
	water_give = { args = { id = text() }, saves = true }, water_give_all = { saves = true },
	upgrades_max = { saves = true }, upgrades_reset = { saves = true },
	goggles_tier = { args = { path = one({ "Core", "Storm" }) }, saves = true }, goggles_ping = {},

	boost_give = { args = { id = text(), minutes = num(1, 60, true) }, saves = true, everyone = true },
	boost_toggle = { args = { id = text() }, saves = true },
	pass_toggle = { args = { id = text() } },
	mile_try = { args = { at = num(1, 100, true) }, saves = true }, mile_stop = {}, cloak_toggle = {},
	storm_give = { saves = true, everyone = true }, storm_ready = { saves = true },

	artifact_list = { quiet = true },
	artifact_add = { args = { id = text() }, saves = true }, artifact_remove = { args = { id = text() }, saves = true },
	artifact_add_all = { saves = true }, artifact_remove_all = { saves = true }, artifact_reset = { saves = true },
	find_show = { args = { id = opt(text()), rarity = opt(text()) } }, find_show_all = {},

	intro_play = { selfOnly = true }, intro_reset = { selfOnly = true, saves = true },
	outro_play = { selfOnly = true }, outro_reset = { selfOnly = true, saves = true },
	freshstartrun = { selfOnly = true, confirm = true, cooldown = 10 },

	log = { quiet = true },
}
