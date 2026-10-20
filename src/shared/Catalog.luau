--!strict
-- Every brainrot in the game. To add a new one, copy an entry, give it a unique id, and pick a rarity.
-- Models are built from parts in code (see server/BrainrotModel), so no meshes or assets are needed.

export type RarityName = "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary" | "Mythic"
export type BodyShape = "Block" | "Ball" | "Cylinder"
export type TopShape = "Ball" | "Hat" | "Antenna" | "None"

export type BrainrotDef = {
	id: string,
	name: string,
	rarity: RarityName,
	price: number,
	income: number, -- cash per second while it sits in your base
	body: BodyShape,
	top: TopShape,
	bodyColor: Color3,
	accentColor: Color3,
}

export type RarityInfo = {
	name: RarityName,
	weight: number, -- how often it shows up on the conveyor (relative)
	color: Color3,
	scale: number, -- rarer brainrots are bigger
	glow: boolean,
	announce: boolean, -- tell the whole server when one appears
}

local RARITY_LIST: { RarityInfo } = {
	{ name = "Common", weight = 55, color = Color3.fromRGB(210, 210, 210), scale = 1, glow = false, announce = false },
	{
		name = "Uncommon",
		weight = 25,
		color = Color3.fromRGB(85, 220, 110),
		scale = 1.15,
		glow = false,
		announce = false,
	},
	{ name = "Rare", weight = 12, color = Color3.fromRGB(70, 150, 255), scale = 1.3, glow = false, announce = false },
	{ name = "Epic", weight = 5.5, color = Color3.fromRGB(180, 90, 255), scale = 1.5, glow = true, announce = false },
	{
		name = "Legendary",
		weight = 2,
		color = Color3.fromRGB(255, 190, 40),
		scale = 1.75,
		glow = true,
		announce = true,
	},
	{ name = "Mythic", weight = 0.5, color = Color3.fromRGB(255, 60, 120), scale = 2.1, glow = true, announce = true },
}

local BRAINROTS: { BrainrotDef } = {
	-- Common
	{
		id = "toastino",
		name = "Toastino Toastarino",
		rarity = "Common",
		price = 25,
		income = 1,
		body = "Block",
		top = "None",
		bodyColor = Color3.fromRGB(222, 170, 95),
		accentColor = Color3.fromRGB(120, 72, 30),
	},
	{
		id = "sockolino",
		name = "Sockolino Stinkolino",
		rarity = "Common",
		price = 40,
		income = 2,
		body = "Cylinder",
		top = "Ball",
		bodyColor = Color3.fromRGB(240, 240, 240),
		accentColor = Color3.fromRGB(120, 200, 60),
	},
	{
		id = "bananino",
		name = "Bananino Bombastico",
		rarity = "Common",
		price = 60,
		income = 3,
		body = "Cylinder",
		top = "Antenna",
		bodyColor = Color3.fromRGB(255, 225, 60),
		accentColor = Color3.fromRGB(110, 75, 30),
	},
	-- Uncommon
	{
		id = "frigolino",
		name = "Frigolino Frigorifero",
		rarity = "Uncommon",
		price = 250,
		income = 8,
		body = "Block",
		top = "Hat",
		bodyColor = Color3.fromRGB(200, 235, 255),
		accentColor = Color3.fromRGB(70, 120, 200),
	},
	{
		id = "cactuso",
		name = "Cactuso Abbraccioso",
		rarity = "Uncommon",
		price = 400,
		income = 12,
		body = "Cylinder",
		top = "Antenna",
		bodyColor = Color3.fromRGB(60, 170, 70),
		accentColor = Color3.fromRGB(255, 120, 190),
	},
	{
		id = "burgerino",
		name = "Burgerino Bossino",
		rarity = "Uncommon",
		price = 600,
		income = 18,
		body = "Ball",
		top = "Hat",
		bodyColor = Color3.fromRGB(190, 120, 60),
		accentColor = Color3.fromRGB(220, 40, 40),
	},
	-- Rare
	{
		id = "dinosauro",
		name = "Dinosauro Skateboardo",
		rarity = "Rare",
		price = 2500,
		income = 60,
		body = "Block",
		top = "Antenna",
		bodyColor = Color3.fromRGB(90, 200, 90),
		accentColor = Color3.fromRGB(255, 140, 30),
	},
	{
		id = "gelatone",
		name = "Gelatone Vulcanone",
		rarity = "Rare",
		price = 4000,
		income = 90,
		body = "Cylinder",
		top = "Ball",
		bodyColor = Color3.fromRGB(255, 170, 200),
		accentColor = Color3.fromRGB(230, 50, 30),
	},
	-- Epic
	{
		id = "pinguino",
		name = "Pianoforte Pinguino",
		rarity = "Epic",
		price = 15000,
		income = 300,
		body = "Block",
		top = "Hat",
		bodyColor = Color3.fromRGB(35, 35, 45),
		accentColor = Color3.fromRGB(255, 255, 255),
	},
	{
		id = "espresso",
		name = "Espresso Ninjaccio",
		rarity = "Epic",
		price = 25000,
		income = 450,
		body = "Cylinder",
		top = "Ball",
		bodyColor = Color3.fromRGB(110, 70, 40),
		accentColor = Color3.fromRGB(20, 20, 20),
	},
	-- Legendary
	{
		id = "piccionzilla",
		name = "Piccionzilla Galattico",
		rarity = "Legendary",
		price = 100000,
		income = 1500,
		body = "Ball",
		top = "Antenna",
		bodyColor = Color3.fromRGB(150, 150, 165),
		accentColor = Color3.fromRGB(150, 60, 255),
	},
	{
		id = "mangone",
		name = "Mangone Tornadone",
		rarity = "Legendary",
		price = 175000,
		income = 2400,
		body = "Ball",
		top = "Ball",
		bodyColor = Color3.fromRGB(255, 160, 40),
		accentColor = Color3.fromRGB(80, 200, 80),
	},
	-- Mythic
	{
		id = "imperatore",
		name = "Gelato Imperatore Supremo",
		rarity = "Mythic",
		price = 1000000,
		income = 10000,
		body = "Cylinder",
		top = "Hat",
		bodyColor = Color3.fromRGB(250, 250, 255),
		accentColor = Color3.fromRGB(255, 200, 30),
	},
	{
		id = "spaghettironzo",
		name = "Spaghettironzo Cosmico",
		rarity = "Mythic",
		price = 2500000,
		income = 22000,
		body = "Ball",
		top = "Antenna",
		bodyColor = Color3.fromRGB(250, 220, 120),
		accentColor = Color3.fromRGB(255, 40, 220),
	},
}

local Catalog = {}

Catalog.ALL = BRAINROTS
Catalog.RARITIES = RARITY_LIST

local rarityByName: { [string]: RarityInfo } = {}
for _, info in RARITY_LIST do
	rarityByName[info.name] = info
end

local defsById: { [string]: BrainrotDef } = {}
local defsByRarity: { [string]: { BrainrotDef } } = {}
for _, def in BRAINROTS do
	assert(defsById[def.id] == nil, "Duplicate brainrot id: " .. def.id)
	defsById[def.id] = def
	local list = defsByRarity[def.rarity]
	if not list then
		list = {}
		defsByRarity[def.rarity] = list
	end
	table.insert(list, def)
end

function Catalog.get(id: string): BrainrotDef?
	return defsById[id]
end

-- A random brainrot of one rarity, or nil if that rarity has none.
function Catalog.randomOfRarity(name: RarityName, rng: Random): BrainrotDef?
	local list = defsByRarity[name]
	if not list or #list == 0 then
		return nil
	end
	return list[rng:NextInteger(1, #list)]
end

function Catalog.rarity(name: RarityName): RarityInfo
	return rarityByName[name]
end

-- Picks a random brainrot for the conveyor: first a rarity by weight, then one brainrot of that rarity.
function Catalog.roll(rng: Random): BrainrotDef
	local total = 0
	for _, info in RARITY_LIST do
		if defsByRarity[info.name] then
			total += info.weight
		end
	end

	local pick = rng:NextNumber() * total
	for _, info in RARITY_LIST do
		local list = defsByRarity[info.name]
		if list then
			pick -= info.weight
			if pick <= 0 then
				return list[rng:NextInteger(1, #list)]
			end
		end
	end
	return BRAINROTS[1]
end

return Catalog
