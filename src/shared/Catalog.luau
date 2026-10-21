--!strict
-- Every brainrot in the game. To add a new one, copy an entry, give it a unique id, and pick a rarity.
-- Models are built from parts in code (see shared/BrainrotModel), so no meshes or assets are needed.

export type RarityName = "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary" | "Mythic" | "Exotic"
export type BodyShape = "Block" | "Ball" | "Cylinder" | "Tall" | "Wide"
export type TopShape =
	"Ball"
	| "Hat"
	| "Antenna"
	| "None"
	| "Halo"
	| "Wings"
	| "Crystals"
	| "Orbit"
	| "Lollipop"
	| "Bolt"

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
	season: string?, -- seasonal brainrots ("halloween") only come from that season's egg, and sit outside the Index sets
}

export type RarityInfo = {
	name: RarityName,
	weight: number, -- how often it shows up on the conveyor (relative)
	color: Color3,
	scale: number, -- rarer brainrots are bigger
	glow: boolean,
	announce: boolean, -- tell the whole server when one appears
	rainbow: boolean?, -- the rarity label cycles through colors (Exotic)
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
	-- Weight 0: never rolled at random. Exotics come from Special Edition Eggs (and a tiny Galaxy Egg chance).
	{
		name = "Exotic",
		weight = 0,
		color = Color3.fromRGB(0, 255, 220),
		scale = 2.4,
		glow = true,
		announce = true,
		rainbow = true,
	},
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
	{
		id = "matitino",
		name = "Matitino Scribacchino",
		rarity = "Common",
		price = 50,
		income = 2,
		body = "Tall",
		top = "Antenna",
		bodyColor = Color3.fromRGB(255, 205, 60),
		accentColor = Color3.fromRGB(255, 120, 170),
	},
	{
		id = "leccalino",
		name = "Lecca Leccalino",
		rarity = "Common",
		price = 100,
		income = 5,
		body = "Ball",
		top = "Lollipop",
		bodyColor = Color3.fromRGB(255, 150, 210),
		accentColor = Color3.fromRGB(120, 230, 255),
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
	{
		id = "cuscinone",
		name = "Cuscinone Dormiglione",
		rarity = "Uncommon",
		price = 350,
		income = 11,
		body = "Wide",
		top = "None",
		bodyColor = Color3.fromRGB(235, 240, 255),
		accentColor = Color3.fromRGB(120, 160, 255),
	},
	{
		id = "divanetto",
		name = "Divanetto Pigrone",
		rarity = "Uncommon",
		price = 500,
		income = 15,
		body = "Wide",
		top = "Hat",
		bodyColor = Color3.fromRGB(220, 60, 70),
		accentColor = Color3.fromRGB(255, 220, 120),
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
	{
		id = "frullatore",
		name = "Frullatore Frullante",
		rarity = "Rare",
		price = 3000,
		income = 75,
		body = "Tall",
		top = "Ball",
		bodyColor = Color3.fromRGB(180, 230, 255),
		accentColor = Color3.fromRGB(255, 90, 60),
	},
	{
		id = "nuvoletta",
		name = "Nuvoletta Tuonante",
		rarity = "Rare",
		price = 5000,
		income = 110,
		body = "Wide",
		top = "Bolt",
		bodyColor = Color3.fromRGB(150, 160, 185),
		accentColor = Color3.fromRGB(255, 230, 40),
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
	{
		id = "caramellone",
		name = "Caramellone Twistone",
		rarity = "Epic",
		price = 20000,
		income = 380,
		body = "Ball",
		top = "Lollipop",
		bodyColor = Color3.fromRGB(255, 80, 120),
		accentColor = Color3.fromRGB(255, 255, 255),
	},
	{
		id = "fulminello",
		name = "Fulminello Saettino",
		rarity = "Epic",
		price = 30000,
		income = 520,
		body = "Tall",
		top = "Bolt",
		bodyColor = Color3.fromRGB(40, 50, 110),
		accentColor = Color3.fromRGB(255, 235, 60),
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
	{
		id = "ciambellone",
		name = "Ciambellone Volante",
		rarity = "Legendary",
		price = 130000,
		income = 1900,
		body = "Wide",
		top = "Halo",
		bodyColor = Color3.fromRGB(240, 160, 90),
		accentColor = Color3.fromRGB(255, 110, 200),
	},
	{
		id = "grattacielo",
		name = "Grattacielo Ballerino",
		rarity = "Legendary",
		price = 200000,
		income = 3000,
		body = "Tall",
		top = "Antenna",
		bodyColor = Color3.fromRGB(120, 200, 255),
		accentColor = Color3.fromRGB(255, 200, 40),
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
	{
		id = "tempestone",
		name = "Tempestone Supremo",
		rarity = "Mythic",
		price = 1600000,
		income = 16000,
		body = "Wide",
		top = "Bolt",
		bodyColor = Color3.fromRGB(70, 60, 120),
		accentColor = Color3.fromRGB(120, 240, 255),
	},
	{
		id = "zuccherino",
		name = "Zuccherino Galattico",
		rarity = "Mythic",
		price = 3500000,
		income = 30000,
		body = "Tall",
		top = "Lollipop",
		bodyColor = Color3.fromRGB(250, 245, 255),
		accentColor = Color3.fromRGB(255, 70, 230),
	},
	-- Exotic (only from Special Edition Eggs, or a 0.5% Galaxy Egg jackpot)
	{
		id = "prismatico",
		name = "Prismatico Dragonello",
		rarity = "Exotic",
		price = 5000000,
		income = 40000,
		body = "Block",
		top = "Wings",
		bodyColor = Color3.fromRGB(120, 255, 230),
		accentColor = Color3.fromRGB(255, 80, 220),
	},
	{
		id = "nebulino",
		name = "Nebulino Stellare",
		rarity = "Exotic",
		price = 7000000,
		income = 55000,
		body = "Ball",
		top = "Orbit",
		bodyColor = Color3.fromRGB(60, 30, 140),
		accentColor = Color3.fromRGB(120, 220, 255),
	},
	{
		id = "cristallo",
		name = "Cristallo Unicornio",
		rarity = "Exotic",
		price = 9000000,
		income = 70000,
		body = "Cylinder",
		top = "Crystals",
		bodyColor = Color3.fromRGB(240, 240, 255),
		accentColor = Color3.fromRGB(180, 120, 255),
	},
	{
		id = "fenice",
		name = "Fenice Fiammante",
		rarity = "Exotic",
		price = 12000000,
		income = 90000,
		body = "Ball",
		top = "Wings",
		bodyColor = Color3.fromRGB(255, 120, 40),
		accentColor = Color3.fromRGB(255, 230, 60),
	},
	{
		id = "polpetto",
		name = "Polpetto Galattico",
		rarity = "Exotic",
		price = 15000000,
		income = 110000,
		body = "Ball",
		top = "Halo",
		bodyColor = Color3.fromRGB(150, 80, 50),
		accentColor = Color3.fromRGB(255, 215, 90),
	},
	{
		id = "arcobaleno",
		name = "Arcobaleno Draghetto",
		rarity = "Exotic",
		price = 20000000,
		income = 150000,
		body = "Block",
		top = "Crystals",
		bodyColor = Color3.fromRGB(255, 90, 160),
		accentColor = Color3.fromRGB(90, 255, 200),
	},
	-- Halloween (cute, not scary): only from the Pumpkin Egg while the event runs. They keep their brainrots after.
	{
		id = "zuccone",
		name = "Zuccone Ridacchione",
		rarity = "Rare",
		price = 4500,
		income = 100,
		body = "Ball",
		top = "Antenna",
		bodyColor = Color3.fromRGB(255, 140, 30),
		accentColor = Color3.fromRGB(70, 170, 60),
		season = "halloween",
	},
	{
		id = "fantasmino",
		name = "Fantasmino Coccolone",
		rarity = "Epic",
		price = 28000,
		income = 500,
		body = "Tall",
		top = "Halo",
		bodyColor = Color3.fromRGB(245, 245, 255),
		accentColor = Color3.fromRGB(150, 210, 255),
		season = "halloween",
	},
	{
		id = "pipistrello",
		name = "Pipistrello Pasticcione",
		rarity = "Legendary",
		price = 180000,
		income = 2800,
		body = "Ball",
		top = "Wings",
		bodyColor = Color3.fromRGB(60, 40, 90),
		accentColor = Color3.fromRGB(190, 110, 255),
		season = "halloween",
	},
	{
		id = "streghetta",
		name = "Caramella Streghetta",
		rarity = "Mythic",
		price = 2800000,
		income = 26000,
		body = "Cylinder",
		top = "Hat",
		bodyColor = Color3.fromRGB(160, 80, 220),
		accentColor = Color3.fromRGB(120, 230, 90),
		season = "halloween",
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
end
-- Random rolls (normal eggs, bots, merges) only pick evergreen brainrots; seasonal ones come from their egg.
for _, def in BRAINROTS do
	if def.season then
		continue
	end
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
		if list and info.weight > 0 then
			pick -= info.weight
			if pick <= 0 then
				return list[rng:NextInteger(1, #list)]
			end
		end
	end
	return BRAINROTS[1]
end

return Catalog
