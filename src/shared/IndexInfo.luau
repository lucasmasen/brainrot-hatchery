--!strict
-- Shared facts for the Brainrot Index (the collection book): which brainrots make up each rarity set, what
-- finishing a set pays, and which eggs can drop each brainrot. Server and client both use this, so the book
-- always shows exactly what the server pays out.

local Catalog = require(script.Parent.Catalog)
local Config = require(script.Parent.Config)
local Eggs = require(script.Parent.Eggs)

local IndexInfo = {}

-- Every evergreen brainrot of one rarity, in catalog order (seasonal ones aren't part of the sets, so kids
-- who join after an event can still finish them).
function IndexInfo.setOf(rarity: string): { Catalog.BrainrotDef }
	local list = {}
	for _, def in Catalog.ALL do
		if def.rarity == rarity and not def.season then
			table.insert(list, def)
		end
	end
	return list
end

-- Every brainrot from one season (e.g. "halloween"), in catalog order.
function IndexInfo.seasonal(season: string): { Catalog.BrainrotDef }
	local list = {}
	for _, def in Catalog.ALL do
		if def.season == season then
			table.insert(list, def)
		end
	end
	return list
end

-- Cash paid once for finding every brainrot of a rarity.
function IndexInfo.setBonus(rarity: string): number
	local total = 0
	for _, def in IndexInfo.setOf(rarity) do
		total += def.income
	end
	return math.max(Config.INDEX_SET_MIN_BONUS, math.floor(total * Config.INDEX_SET_BONUS_SECONDS))
end

-- Names of the eggs that can hatch this brainrot (any egg whose odds include its rarity, or a Special
-- Edition Egg that guarantees it).
function IndexInfo.dropsFrom(def: Catalog.BrainrotDef): { string }
	local names = {}
	for _, egg in Eggs.ALL do
		local drops = egg.guarantee == def.id
		if def.season then
			drops = egg.favorites ~= nil and table.find(egg.favorites, def.id) ~= nil
		elseif not egg.guarantee then
			for _, odds in egg.odds do
				if odds.rarity == def.rarity and odds.chance > 0 then
					drops = true
				end
			end
		end
		if drops then
			table.insert(names, (string.gsub(egg.name, " Egg$", "")))
		end
	end
	return names
end

return IndexInfo
