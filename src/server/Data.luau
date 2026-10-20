--!strict
-- Player saves (DataStore) and cash. Cash lives in leaderstats so it shows on the player list.
-- If a save can't be loaded, that player's data is never written back, so a DataStore outage can't wipe it.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

-- One thing on a pad. `kind` is "egg" or "brainrot" (old saves have no kind and mean brainrot);
-- `remaining` is an egg's seconds left until it hatches.
export type SavedItem = {
	id: string,
	pad: number,
	kind: string?,
	remaining: number?,
	protected: boolean?,
	mutation: string?,
}
export type Snapshot = { vault: number, brainrots: { SavedItem } }
export type SaveData = {
	cash: number,
	vault: number,
	brainrots: { SavedItem },
	starterGiven: boolean,
	tutorialStep: number, -- 1-3 = current tip, 4 = finished
	reduceEffects: boolean, -- player setting: no screen shake or flashes, fewer particles
	speedLevel: number, -- bought speed upgrades (0 to Config.SPEED_MAX_LEVEL)
	gadgets: { string }, -- ids of bought gadgets (the Bonk Bat is free and not listed)
	purchases: { string }, -- Robux receipt PurchaseIds already granted (newest last, capped)
	deliveries: { string }, -- Robux-bought egg ids waiting for a free pad
	luckyUntil: number, -- unix time the Lucky Boost runs out
	rebirths: number, -- times rebirthed (each one multiplies income)
	index: { string }, -- brainrot ids this player has ever owned (the Brainrot Index)
	indexSets: { string }, -- rarities whose Index set bonus was already paid
	lastSeen: number, -- unix time of the last save (for offline progress); 0 = never saved
	trophies: number, -- Brainrot Brawl wins (1 per bot win, 3 per player win)
	dailyDay: number, -- the streak day of the last daily reward claimed (1-7)
	dailyClaimed: number, -- the day number (unix days) the last daily reward was claimed; 0 = never
}

type Profile = {
	canSave: boolean,
	cash: IntValue,
	starterGiven: boolean,
	tutorialStep: number,
	reduceEffects: boolean,
	speedLevel: number,
	gadgets: { string },
	purchases: { string },
	deliveries: { string },
	luckyUntil: number,
	rebirths: IntValue,
	trophies: IntValue,
	dailyDay: number,
	dailyClaimed: number,
	index: { string },
	indexSets: { string },
}

local Data = {}

local profiles: { [Player]: Profile } = {}

local store: DataStore? = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.DATASTORE_NAME)
	end)
	if ok then
		store = result
	else
		warn("[Data] DataStores unavailable, progress will not save:", result)
	end
end

local function keyFor(player: Player): string
	return "player_" .. player.UserId
end

local function defaultData(): SaveData
	return {
		cash = Config.STARTING_CASH,
		vault = 0,
		brainrots = {},
		starterGiven = false,
		tutorialStep = 1,
		reduceEffects = false,
		speedLevel = 0,
		gadgets = {},
		purchases = {},
		deliveries = {},
		luckyUntil = 0,
		rebirths = 0,
		index = {},
		indexSets = {},
		lastSeen = 0,
		trophies = 0,
		dailyDay = 0,
		dailyClaimed = 0,
	}
end

local function sanitize(raw: any): SaveData
	local data = defaultData()
	if typeof(raw) ~= "table" then
		return data
	end
	if typeof(raw.cash) == "number" then
		data.cash = math.max(0, math.floor(raw.cash))
	end
	if typeof(raw.vault) == "number" then
		data.vault = math.max(0, math.floor(raw.vault))
	end
	if raw.starterGiven == true then
		data.starterGiven = true
	end
	if raw.reduceEffects == true then
		data.reduceEffects = true
	end
	if typeof(raw.gadgets) == "table" then
		for _, id in raw.gadgets do
			if typeof(id) == "string" and #id <= 32 and not table.find(data.gadgets, id) then
				table.insert(data.gadgets, id)
			end
		end
	end
	for _, field in { "index", "indexSets" } do
		local list = raw[field]
		if typeof(list) == "table" then
			for _, value in list do
				local target: { string } = (data :: any)[field]
				if typeof(value) == "string" and #value <= 32 and #target < 500 and not table.find(target, value) then
					table.insert(target, value)
				end
			end
		end
	end
	for _, field in { "purchases", "deliveries" } do
		local list = raw[field]
		if typeof(list) == "table" then
			for _, value in list do
				if typeof(value) == "string" and #value <= 64 then
					table.insert((data :: any)[field], value)
				end
			end
		end
	end
	if typeof(raw.luckyUntil) == "number" then
		data.luckyUntil = raw.luckyUntil
	end
	if typeof(raw.lastSeen) == "number" and raw.lastSeen > 0 and raw.lastSeen <= os.time() then
		data.lastSeen = math.floor(raw.lastSeen)
	end
	if typeof(raw.dailyDay) == "number" then
		data.dailyDay = math.clamp(math.floor(raw.dailyDay), 0, 7)
	end
	if typeof(raw.dailyClaimed) == "number" then
		data.dailyClaimed = math.max(0, math.floor(raw.dailyClaimed))
	end
	if typeof(raw.trophies) == "number" then
		data.trophies = math.clamp(math.floor(raw.trophies), 0, 1e9)
	end
	if typeof(raw.rebirths) == "number" then
		data.rebirths = math.clamp(math.floor(raw.rebirths), 0, 1000)
	end
	if typeof(raw.speedLevel) == "number" then
		data.speedLevel = math.clamp(math.floor(raw.speedLevel), 0, Config.SPEED_MAX_LEVEL)
	end
	if typeof(raw.tutorialStep) == "number" then
		data.tutorialStep = math.clamp(math.floor(raw.tutorialStep), 1, 4)
	end
	if typeof(raw.brainrots) == "table" then
		for _, entry in raw.brainrots do
			if typeof(entry) == "table" and typeof(entry.id) == "string" and typeof(entry.pad) == "number" then
				local mutation: string? = if entry.mutation == "golden" or entry.mutation == "rainbow"
					then entry.mutation
					else nil
				table.insert(data.brainrots, {
					id = entry.id,
					pad = entry.pad,
					kind = if entry.kind == "egg" then "egg" else "brainrot",
					remaining = if typeof(entry.remaining) == "number" then entry.remaining else nil,
					protected = if entry.protected == true then true else nil,
					mutation = mutation,
				})
			end
		end
	end
	return data
end

-- Yields. Creates leaderstats and returns the saved data (or fresh data for new players).
function Data.load(player: Player): SaveData
	local data = defaultData()
	local canSave = false

	local dataStore = store
	if dataStore then
		local key = keyFor(player)
		for attempt = 1, 3 do
			local ok, result = pcall(function()
				return dataStore:GetAsync(key)
			end)
			if ok then
				canSave = true
				if result ~= nil then
					data = sanitize(result)
				end
				break
			end
			warn(`[Data] Load failed for {player.Name} (attempt {attempt}):`, result)
			task.wait(attempt)
		end
	end

	if not canSave then
		warn(`[Data] {player.Name} is playing without saving this session.`)
	end

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local cash = Instance.new("IntValue")
	cash.Name = "Cash"
	cash.Value = data.cash
	cash.Parent = leaderstats
	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Rebirths"
	rebirths.Value = data.rebirths
	rebirths.Parent = leaderstats
	local trophies = Instance.new("IntValue")
	trophies.Name = "Trophies"
	trophies.Value = data.trophies
	trophies.Parent = leaderstats
	leaderstats.Parent = player

	profiles[player] = {
		canSave = canSave,
		cash = cash,
		starterGiven = data.starterGiven,
		tutorialStep = data.tutorialStep,
		reduceEffects = data.reduceEffects,
		speedLevel = data.speedLevel,
		gadgets = data.gadgets,
		purchases = data.purchases,
		deliveries = data.deliveries,
		luckyUntil = data.luckyUntil,
		rebirths = rebirths,
		trophies = trophies,
		dailyDay = data.dailyDay,
		dailyClaimed = data.dailyClaimed,
		index = data.index,
		indexSets = data.indexSets,
	}
	player:SetAttribute("Rebirths", data.rebirths)
	player:SetAttribute("LuckyUntil", data.luckyUntil)
	player:SetAttribute("ReduceEffects", data.reduceEffects)
	player:SetAttribute("SpeedLevel", data.speedLevel)
	return data
end

function Data.getCash(player: Player): number
	local profile = profiles[player]
	return if profile then profile.cash.Value else 0
end

function Data.addCash(player: Player, amount: number)
	local profile = profiles[player]
	if profile then
		profile.cash.Value += math.floor(amount)
	end
end

function Data.trySpend(player: Player, amount: number): boolean
	local profile = profiles[player]
	if not profile or profile.cash.Value < amount then
		return false
	end
	profile.cash.Value -= amount
	return true
end

function Data.setCash(player: Player, amount: number)
	local profile = profiles[player]
	if profile then
		profile.cash.Value = math.floor(amount)
	end
end

function Data.rebirths(player: Player): number
	local profile = profiles[player]
	return if profile then profile.rebirths.Value else 0
end

function Data.addRebirth(player: Player)
	local profile = profiles[player]
	if profile then
		profile.rebirths.Value += 1
		player:SetAttribute("Rebirths", profile.rebirths.Value)
	end
end

function Data.trophies(player: Player): number
	local profile = profiles[player]
	return if profile then profile.trophies.Value else 0
end

function Data.addTrophies(player: Player, amount: number)
	local profile = profiles[player]
	if profile then
		profile.trophies.Value += amount
	end
end

-- Daily rewards: returns (last streak day claimed, unix day it was claimed).
function Data.daily(player: Player): (number, number)
	local profile = profiles[player]
	if not profile then
		return 0, 0
	end
	return profile.dailyDay, profile.dailyClaimed
end

function Data.setDaily(player: Player, day: number, claimedOn: number)
	local profile = profiles[player]
	if profile then
		profile.dailyDay = day
		profile.dailyClaimed = claimedOn
	end
end

-- Brainrot Index --------------------------------------------------------------------------------------

function Data.index(player: Player): { string }
	local profile = profiles[player]
	return if profile then profile.index else {}
end

-- Adds a brainrot to the player's Index. True only the first time.
function Data.discover(player: Player, brainrotId: string): boolean
	local profile = profiles[player]
	if not profile or table.find(profile.index, brainrotId) then
		return false
	end
	table.insert(profile.index, brainrotId)
	return true
end

function Data.indexSets(player: Player): { string }
	local profile = profiles[player]
	return if profile then profile.indexSets else {}
end

function Data.addIndexSet(player: Player, rarity: string)
	local profile = profiles[player]
	if profile and not table.find(profile.indexSets, rarity) then
		table.insert(profile.indexSets, rarity)
	end
end

-- Yields. Returns true only if the save definitely went through.
function Data.save(player: Player, snapshot: Snapshot): boolean
	local profile = profiles[player]
	local dataStore = store
	if not profile or not profile.canSave or not dataStore then
		return false
	end

	local payload: SaveData = {
		cash = profile.cash.Value,
		vault = math.floor(snapshot.vault),
		brainrots = snapshot.brainrots,
		starterGiven = profile.starterGiven,
		tutorialStep = profile.tutorialStep,
		reduceEffects = profile.reduceEffects,
		speedLevel = profile.speedLevel,
		gadgets = profile.gadgets,
		purchases = profile.purchases,
		deliveries = profile.deliveries,
		luckyUntil = profile.luckyUntil,
		rebirths = profile.rebirths.Value,
		index = profile.index,
		indexSets = profile.indexSets,
		lastSeen = os.time(),
		trophies = profile.trophies.Value,
		dailyDay = profile.dailyDay,
		dailyClaimed = profile.dailyClaimed,
	}
	local key = keyFor(player)
	for attempt = 1, 3 do
		local ok, err = pcall(function()
			dataStore:SetAsync(key, payload, { player.UserId })
		end)
		if ok then
			return true
		end
		warn(`[Data] Save failed for {player.Name} (attempt {attempt}):`, err)
		task.wait(attempt)
	end
	return false
end

-- True exactly once per player, ever: whether to hand out the free Starter Egg.
function Data.takeStarterEgg(player: Player): boolean
	local profile = profiles[player]
	if not profile or profile.starterGiven then
		return false
	end
	profile.starterGiven = true
	return true
end

function Data.tutorialStep(player: Player): number
	local profile = profiles[player]
	return if profile then profile.tutorialStep else 4
end

function Data.setTutorialStep(player: Player, step: number)
	local profile = profiles[player]
	if profile then
		profile.tutorialStep = step
	end
end

function Data.setReduceEffects(player: Player, on: boolean)
	local profile = profiles[player]
	if profile then
		profile.reduceEffects = on
		player:SetAttribute("ReduceEffects", on)
	end
end

function Data.speedLevel(player: Player): number
	local profile = profiles[player]
	return if profile then profile.speedLevel else 0
end

function Data.setSpeedLevel(player: Player, level: number)
	local profile = profiles[player]
	if profile then
		profile.speedLevel = level
		player:SetAttribute("SpeedLevel", level)
	end
end

function Data.gadgets(player: Player): { string }
	local profile = profiles[player]
	return if profile then profile.gadgets else {}
end

function Data.addGadget(player: Player, id: string)
	local profile = profiles[player]
	if profile and not table.find(profile.gadgets, id) then
		table.insert(profile.gadgets, id)
	end
end

-- Robux receipts --------------------------------------------------------------------------------------

function Data.isLoaded(player: Player): boolean
	return profiles[player] ~= nil
end

function Data.hasPurchase(player: Player, purchaseId: string): boolean
	local profile = profiles[player]
	return profile ~= nil and table.find(profile.purchases, purchaseId) ~= nil
end

function Data.addPurchase(player: Player, purchaseId: string)
	local profile = profiles[player]
	if profile and not table.find(profile.purchases, purchaseId) then
		table.insert(profile.purchases, purchaseId)
		while #profile.purchases > 200 do
			table.remove(profile.purchases, 1)
		end
	end
end

function Data.queueDelivery(player: Player, eggId: string)
	local profile = profiles[player]
	if profile then
		table.insert(profile.deliveries, eggId)
	end
end

function Data.takeDelivery(player: Player): string?
	local profile = profiles[player]
	if profile and #profile.deliveries > 0 then
		return table.remove(profile.deliveries, 1)
	end
	return nil
end

function Data.luckyUntil(player: Player): number
	local profile = profiles[player]
	return if profile then profile.luckyUntil else 0
end

function Data.addLucky(player: Player, seconds: number)
	local profile = profiles[player]
	if profile then
		profile.luckyUntil = math.max(profile.luckyUntil, os.time()) + seconds
		player:SetAttribute("LuckyUntil", profile.luckyUntil)
	end
end

function Data.forget(player: Player)
	profiles[player] = nil
end

return Data
