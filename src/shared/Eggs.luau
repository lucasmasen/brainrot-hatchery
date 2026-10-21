--!strict
-- Every egg in the game. The conveyor sells eggs; each one incubates on a pad and hatches into a random
-- brainrot rolled from its odds. Better eggs shift the odds but never guarantee a return.
-- Odds are percentages and are always shown to players.

local Catalog = require(script.Parent.Catalog)

export type Odds = { rarity: Catalog.RarityName, chance: number }

export type EggDef = {
	id: string,
	name: string,
	price: number,
	incubate: number, -- seconds on a pad before it hatches
	weight: number, -- how often it shows up on the conveyor (0 = never)
	scale: number,
	shellColor: Color3,
	spotColor: Color3,
	glow: boolean,
	announce: boolean, -- tell the whole server when one appears on the belt
	odds: { Odds },
	guarantee: string?, -- Special Edition Eggs always hatch this brainrot id
	special: boolean?,
	favorites: { string }?, -- themed eggs: once the rarity is rolled, these brainrots are picked more often
	blurb: string?, -- a short line for the odds panel
	favoriteChance: number?, -- how often favorites are picked (default FAVORITE_CHANCE)
	season: string?, -- seasonal eggs only ride the belt while that season is on (workspace "Season" attribute)
}

-- How often a themed egg picks one of its favorites (when one exists in the rolled rarity).
local FAVORITE_CHANCE = 0.6

local EGGS: { EggDef } = {
	{
		id = "starter",
		name = "Starter Egg",
		price = 0,
		incubate = 5,
		weight = 0,
		scale = 1,
		shellColor = Color3.fromRGB(255, 244, 210),
		spotColor = Color3.fromRGB(255, 160, 60),
		glow = false,
		announce = false,
		odds = { { rarity = "Uncommon", chance = 80 }, { rarity = "Rare", chance = 20 } },
	},
	{
		id = "dirt",
		name = "Dirt Egg",
		price = 75,
		incubate = 5,
		weight = 50,
		scale = 1,
		shellColor = Color3.fromRGB(160, 110, 70),
		spotColor = Color3.fromRGB(95, 62, 38),
		glow = false,
		announce = false,
		odds = {
			{ rarity = "Common", chance = 85 },
			{ rarity = "Uncommon", chance = 14 },
			{ rarity = "Rare", chance = 1 },
		},
	},
	{
		id = "spotted",
		name = "Spotted Egg",
		price = 600,
		incubate = 15,
		weight = 28,
		scale = 1.1,
		shellColor = Color3.fromRGB(250, 250, 240),
		spotColor = Color3.fromRGB(63, 169, 255),
		glow = false,
		announce = false,
		odds = {
			{ rarity = "Common", chance = 45 },
			{ rarity = "Uncommon", chance = 45 },
			{ rarity = "Rare", chance = 9 },
			{ rarity = "Epic", chance = 1 },
		},
	},
	{
		id = "golden",
		name = "Golden Egg",
		price = 5000,
		incubate = 30,
		weight = 13,
		scale = 1.2,
		shellColor = Color3.fromRGB(255, 200, 50),
		spotColor = Color3.fromRGB(255, 245, 170),
		glow = false,
		announce = false,
		odds = {
			{ rarity = "Uncommon", chance = 50 },
			{ rarity = "Rare", chance = 40 },
			{ rarity = "Epic", chance = 9 },
			{ rarity = "Legendary", chance = 1 },
		},
	},
	{
		id = "candy",
		name = "Candy Egg",
		price = 8000,
		incubate = 25,
		weight = 7,
		scale = 1.2,
		shellColor = Color3.fromRGB(255, 190, 225),
		spotColor = Color3.fromRGB(120, 230, 255),
		glow = false,
		announce = false,
		-- All or nothing: mostly Commons, but a big Epic chance and nothing in between.
		odds = {
			{ rarity = "Common", chance = 75 },
			{ rarity = "Epic", chance = 22 },
			{ rarity = "Legendary", chance = 3 },
		},
		favorites = { "leccalino", "caramellone", "ciambellone" },
		blurb = "🍬 All or nothing! Candy brainrots more likely",
	},
	{
		id = "crystal",
		name = "Crystal Egg",
		price = 25000,
		incubate = 60,
		weight = 6,
		scale = 1.3,
		shellColor = Color3.fromRGB(120, 230, 255),
		spotColor = Color3.fromRGB(190, 110, 255),
		glow = true,
		announce = false,
		odds = {
			{ rarity = "Rare", chance = 55 },
			{ rarity = "Epic", chance = 38 },
			{ rarity = "Legendary", chance = 6.5 },
			{ rarity = "Mythic", chance = 0.5 },
		},
	},
	{
		id = "storm",
		name = "Storm Egg",
		price = 60000,
		incubate = 45, -- hatches fast for its tier
		weight = 4,
		scale = 1.35,
		shellColor = Color3.fromRGB(55, 65, 110),
		spotColor = Color3.fromRGB(255, 235, 60),
		glow = true,
		announce = false,
		odds = {
			{ rarity = "Rare", chance = 40 },
			{ rarity = "Epic", chance = 40 },
			{ rarity = "Legendary", chance = 18 },
			{ rarity = "Mythic", chance = 2 },
		},
		favorites = { "nuvoletta", "fulminello", "tempestone" },
		blurb = "⚡ Hatches fast! Storm brainrots more likely",
	},
	{
		id = "pumpkin",
		name = "Pumpkin Egg",
		price = 15000,
		incubate = 35,
		weight = 9,
		scale = 1.3,
		shellColor = Color3.fromRGB(255, 140, 30),
		spotColor = Color3.fromRGB(110, 50, 170),
		glow = true,
		announce = false,
		odds = {
			{ rarity = "Rare", chance = 45 },
			{ rarity = "Epic", chance = 40 },
			{ rarity = "Legendary", chance = 13 },
			{ rarity = "Mythic", chance = 2 },
		},
		favorites = { "zuccone", "fantasmino", "pipistrello", "streghetta" },
		favoriteChance = 0.85,
		blurb = "🎃 Halloween only! Spooky-cute brainrots inside",
		season = "halloween",
	},
	{
		id = "lava",
		name = "Lava Egg",
		price = 120000,
		incubate = 90,
		weight = 2.5,
		scale = 1.4,
		shellColor = Color3.fromRGB(60, 22, 16),
		spotColor = Color3.fromRGB(255, 100, 20),
		glow = true,
		announce = true,
		odds = {
			{ rarity = "Epic", chance = 60 },
			{ rarity = "Legendary", chance = 36 },
			{ rarity = "Mythic", chance = 4 },
		},
	},
	{
		id = "galaxy",
		name = "Galaxy Egg",
		price = 600000,
		incubate = 150,
		weight = 0.5,
		scale = 1.5,
		shellColor = Color3.fromRGB(35, 22, 80),
		spotColor = Color3.fromRGB(255, 110, 255),
		glow = true,
		announce = true,
		odds = {
			{ rarity = "Legendary", chance = 74.5 },
			{ rarity = "Mythic", chance = 25 },
			{ rarity = "Exotic", chance = 0.5 },
		},
	},
}

local SHORT: { [string]: string } =
	{ Common = "C", Uncommon = "U", Rare = "R", Epic = "E", Legendary = "L", Mythic = "M", Exotic = "X" }

-- Special Edition Eggs: one per Exotic brainrot, guaranteed. Very rare on the belt (about 1 in 400
-- spawns all together) for a huge cash price; the Robux shop sells them too (they're guaranteed, so
-- they're not a loot box).
local SPECIAL_PRICES: { [string]: number } = {
	prismatico = 8000000,
	nebulino = 11000000,
	cristallo = 14000000,
	fenice = 18000000,
	polpetto = 22000000,
	arcobaleno = 30000000,
}
for _, def in Catalog.ALL do
	if def.rarity == "Exotic" then
		local firstWord = string.match(def.name, "^(%S+)") or def.name
		table.insert(EGGS, {
			id = "special_" .. def.id,
			name = firstWord .. " Special Egg",
			price = SPECIAL_PRICES[def.id] or 10000000,
			incubate = 180,
			weight = 0.04,
			scale = 1.6,
			shellColor = def.bodyColor,
			spotColor = def.accentColor,
			glow = true,
			announce = true,
			odds = { { rarity = "Exotic", chance = 100 } },
			guarantee = def.id,
			special = true,
		})
	end
end

local Eggs = {}

Eggs.ALL = EGGS

local byId: { [string]: EggDef } = {}
for _, egg in EGGS do
	assert(byId[egg.id] == nil, "Duplicate egg id: " .. egg.id)
	byId[egg.id] = egg
end

function Eggs.get(id: string): EggDef?
	return byId[id]
end

-- Picks a random egg for the conveyor by weight.
-- Seasonal eggs only count while their season is on.
local function onBelt(egg: EggDef): boolean
	return egg.weight > 0 and (egg.season == nil or workspace:GetAttribute("Season") == egg.season)
end

function Eggs.roll(rng: Random): EggDef
	local total = 0
	for _, egg in EGGS do
		if onBelt(egg) then
			total += egg.weight
		end
	end
	local pick = rng:NextNumber() * total
	for _, egg in EGGS do
		if onBelt(egg) then
			pick -= egg.weight
			if pick <= 0 then
				return egg
			end
		end
	end
	return byId.dirt
end

-- Rolls what an egg hatches into. If a rarity has no brainrots yet, falls back to the nearest lower one.
function Eggs.rollHatch(egg: EggDef, rng: Random): Catalog.BrainrotDef
	local guaranteed = if egg.guarantee then Catalog.get(egg.guarantee) else nil
	if guaranteed then
		return guaranteed
	end
	local total = 0
	for _, entry in egg.odds do
		total += entry.chance
	end
	local pick = rng:NextNumber() * total
	local rarity: Catalog.RarityName = egg.odds[1].rarity
	for _, entry in egg.odds do
		pick -= entry.chance
		if pick <= 0 then
			rarity = entry.rarity
			break
		end
	end

	-- Themed eggs lean toward their own brainrots (the rarity odds shown to players don't change).
	if egg.favorites and rng:NextNumber() < (egg.favoriteChance or FAVORITE_CHANCE) then
		local themed = {}
		for _, id in egg.favorites do
			local def = Catalog.get(id)
			if def and def.rarity == rarity then
				table.insert(themed, def)
			end
		end
		if #themed > 0 then
			return themed[rng:NextInteger(1, #themed)]
		end
	end

	local order = Catalog.RARITIES
	local index = 1
	for i, info in order do
		if info.name == rarity then
			index = i
		end
	end
	for i = index, 1, -1 do
		local def = Catalog.randomOfRarity(order[i].name, rng)
		if def then
			return def
		end
	end
	return Catalog.ALL[1]
end

-- Compact odds for a name tag, like "C 85% · U 14% · R 1%".
function Eggs.oddsText(egg: EggDef): string
	local parts = {}
	for _, entry in egg.odds do
		table.insert(parts, `{SHORT[entry.rarity] or entry.rarity} {string.format("%g", entry.chance)}%`)
	end
	return table.concat(parts, " · ")
end

return Eggs
