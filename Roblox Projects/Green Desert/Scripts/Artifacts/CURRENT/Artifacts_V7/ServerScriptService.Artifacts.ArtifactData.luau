-- ArtifactData: every artifact and every number of the artifact system (2026-12-28, owner's build guide "Artifact Rarity").
-- Server only: of the chances, screens are told only each rarity's (the sign by the tent, 2027-01-02). Change values here only.
local Data = {}

-- chance: out of 100. dig: seconds the arrow must be on the bar (the server refuses anything faster). price: coins each.
-- bar: the green bar's share of the track. speed: how fast it wanders. drain: how fast the meter falls off the bar.
Data.Rarities = {
	{ id = "Common", chance = 55, dig = 3, price = 150, bar = 0.40, speed = 0.18, drain = 0.6 },
	{ id = "Uncommon", chance = 28, dig = 4, price = 400, bar = 0.33, speed = 0.22, drain = 0.6 },
	{ id = "Rare", chance = 12, dig = 5, price = 1200, bar = 0.26, speed = 0.26, drain = 0.5 },
	{ id = "Legendary", chance = 4.5, dig = 7, price = 5000, bar = 0.20, speed = 0.24, drain = 0.35 },
	-- once: each player can find each of these one time
	{ id = "OneOfAKind", name = "One of a Kind", chance = 0.5, dig = 8, price = 25000, bar = 0.16, speed = 0.22, drain = 0.35, once = true },
}

-- model: in ReplicatedStorage.Assets.Models.Artifacts (its shelf spot in the Treasure Tent has the same id)
Data.Artifacts = {
	{ id = "ClayJar", name = "Clay Jar", rarity = "Common", model = "ClayJar" },
	{ id = "PapyrusScroll", name = "Papyrus Scroll", rarity = "Common", model = "PapyrusScroll" },
	{ id = "ScarabStone", name = "Scarab Stone", rarity = "Common", model = "ScarabStone" },
	{ id = "BronzeAnkh", name = "Bronze Ankh", rarity = "Uncommon", model = "BronzeAnkh" },
	{ id = "CatIdol", name = "Cat Idol", rarity = "Uncommon", model = "CatIdol" },
	{ id = "EyeAmulet", name = "Eye Amulet", rarity = "Uncommon", model = "EyeAmulet" },
	{ id = "GoldenScarab", name = "Golden Scarab", rarity = "Rare", model = "GoldenScarab" },
	{ id = "JackalJar", name = "Jackal Jar", rarity = "Rare", model = "JackalJar" },
	{ id = "PharaohMask", name = "Pharaoh Mask", rarity = "Legendary", model = "PharaohMask" },
	{ id = "SunDisk", name = "Sun Disk", rarity = "Legendary", model = "SunDisk" },
	{ id = "TearOfTheNile", name = "Tear of the Nile", rarity = "OneOfAKind", model = "TearOfTheNile" },
	{ id = "FirstSeed", name = "First Seed", rarity = "OneOfAKind", model = "FirstSeed" },
}

Data.Spots = {
	-- spread over the three desert zones, never on the Ever Oasis
	Base = 26, PerPlayer = 2, Most = 44, -- dig spots in the world at once: Base + PerPlayer for everyone here, up to Most
	Respawn = 240, -- seconds after a dig until a new spot appears somewhere else
	Life = 900, -- seconds until a spot nobody dug moves somewhere else (else the well hidden ones would pile up)
	Near = 90, -- studs from a player: no spot appears or goes away closer than this
	Apart = 110, -- least studs between two spots
	MaxHeight = 32, -- no spots on top of the cliffs
	-- how even the ground must be under each mound, in studs: a flat mound shows only on flat ground
	Even = { Common = 0.35, Uncommon = 0.28, Rare = 0.16, Legendary = 0.09, OneOfAKind = 0.07 },
	Reach = 13, -- studs a digger may be from the spot
}

Data.SellReach = 18 -- studs from the Treasure Tent's counter

-- ---------- look-ups ----------
Data.rarity, Data.byId = {}, {}
for order, rarity in Data.Rarities do
	rarity.order, rarity.name, rarity.list = order, rarity.name or rarity.id, {}
	Data.rarity[rarity.id] = rarity
end
for _, artifact in Data.Artifacts do
	Data.byId[artifact.id] = artifact
	table.insert(Data.rarity[artifact.rarity].list, artifact)
end

-- player attributes: Art_<id> how many the player carries, Shelf_<id> true once one was sold (it stands on their shelf)
function Data.held(player, id)
	return player:GetAttribute("Art_" .. id) or 0
end
function Data.onShelf(player, id)
	return player:GetAttribute("Shelf_" .. id) == true
end

-- May this player still find it? (One of a Kind: not when they carry it or have sold it)
function Data.canFind(player, id)
	local rarity = Data.rarity[Data.byId[id].rarity]
	return not rarity.once or (Data.held(player, id) == 0 and not Data.onShelf(player, id))
end

-- What a new spot hides: the rarity by chance (its mound looks like it), chosen when the spot appears. Which artifact of that
-- rarity is chosen when somebody digs (Data.inside). A player who has every One of a Kind finds the rarity below it there.
function Data.roll(random)
	local roll = random:NextNumber() * 100
	local chosen = Data.Rarities[1]
	for _, rarity in Data.Rarities do
		chosen = rarity
		if roll < rarity.chance then
			break
		end
		roll -= rarity.chance
	end
	return chosen.id
end
-- (2026-12-30, owner: "10 percent luck, not overpowered") The Luck Boost. Every rarity above Common comes 10% more often than it
-- would (Uncommon 28 -> 30.8 in 100, Rare 12 -> 13.2, Legendary 4.5 -> 4.95, One of a Kind 0.5 -> 0.55): what those gain is taken
-- from Common ground, so now and then a plain mound holds something better. Returns the rarity it holds, or nil (no luck this
-- time). ArtifactServer rolls it once for each player and mound, so walking away never rolls again.
function Data.lucky(rarityId, times, random)
	local plain = Data.Rarities[1]
	if rarityId ~= plain.id or times <= 1 then
		return nil
	end
	local roll = random:NextNumber() * plain.chance
	for order = #Data.Rarities, 2, -1 do
		local share = Data.Rarities[order].chance * (times - 1)
		if roll < share then
			return Data.Rarities[order].id
		end
		roll -= share
	end
	return nil
end

function Data.inside(player, rarityId, random)
	for order = Data.rarity[rarityId].order, 1, -1 do
		local open = {}
		for _, artifact in Data.Rarities[order].list do
			if Data.canFind(player, artifact.id) then
				table.insert(open, artifact.id)
			end
		end
		if #open > 0 then
			return open[random:NextInteger(1, #open)]
		end
	end
	return Data.Artifacts[1].id
end

-- ---------- saving (Water.PlayerData keeps this table in the player's save) ----------
function Data.save(player)
	local saved = { held = {}, shelf = {} }
	for id in Data.byId do
		local held = Data.held(player, id)
		if held > 0 then
			saved.held[id] = held
		end
		if Data.onShelf(player, id) then
			saved.shelf[id] = true
		end
	end
	return saved
end
function Data.load(player, saved)
	saved = if type(saved) == "table" then saved else {}
	for id, count in if type(saved.held) == "table" then saved.held else {} do
		if Data.byId[id] and type(count) == "number" and count > 0 then
			player:SetAttribute("Art_" .. id, Data.held(player, id) + math.floor(count))
		end
	end
	for id, value in if type(saved.shelf) == "table" then saved.shelf else {} do
		if Data.byId[id] and value == true then
			player:SetAttribute("Shelf_" .. id, true)
		end
	end
end

return Data
