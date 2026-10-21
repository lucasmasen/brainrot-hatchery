--!strict
-- Player saves (DataStore) and cash. Cash lives in leaderstats so it shows on the player list.
-- If a save can't be loaded, that player's data is never written back, so a DataStore outage can't wipe it.
-- Session locking: loading stamps the save with this server's JobId ("lock"), every save checks the stamp is
-- still ours (UpdateAsync), and leaving clears it. A player who hops servers fast waits until the old server
-- lets go (or takes over after a few seconds if it never does); a server that lost the lock stops writing,
-- so an old copy can never overwrite newer progress.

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
	musicOff: boolean, -- player setting: background music muted
	buddyOff: boolean, -- player setting: hide your 🐾 buddy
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
	floor: boolean, -- built the second floor (kept through rebirths)
	codes: { string }, -- codes this player already redeemed
	themes: { string }, -- base themes bought
	theme: string, -- base theme in use ("" = the base's own color)
	dailyDay: number, -- the streak day of the last daily reward claimed (1-7)
	dailyClaimed: number, -- the day number (unix days) the last daily reward was claimed; 0 = never
}

type Profile = {
	canSave: boolean,
	cash: IntValue,
	starterGiven: boolean,
	tutorialStep: number,
	reduceEffects: boolean,
	musicOff: boolean,
	buddyOff: boolean,
	speedLevel: number,
	gadgets: { string },
	purchases: { string },
	deliveries: { string },
	luckyUntil: number,
	rebirths: IntValue,
	trophies: IntValue,
	floor: boolean,
	codes: { string },
	themes: { string },
	theme: string,
	dailyDay: number,
	dailyClaimed: number,
	index: { string },
	indexSets: { string },
}

local Data = {}

local profiles: { [Player]: Profile } = {}

export type Lock = { jobId: string, time: number }

-- What a DataStore needs to offer (a real DataStore, or a fake one in Studio tests).
type Store = {
	UpdateAsync: (self: any, key: string, transform: (any) -> any) -> any,
}

local jobId = game.JobId
local loadTries = Config.SESSION_LOAD_TRIES

local store: Store? = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.DATASTORE_NAME)
	end)
	if ok then
		store = result :: any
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
		musicOff = false,
		buddyOff = false,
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
		floor = false,
		codes = {},
		themes = {},
		theme = "",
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
	if raw.musicOff == true then
		data.musicOff = true
	end
	if raw.buddyOff == true then
		data.buddyOff = true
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
	if typeof(raw.theme) == "string" and #raw.theme <= 24 then
		data.theme = raw.theme
	end
	for _, field in { "index", "indexSets", "codes", "themes" } do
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
	if raw.floor == true then
		data.floor = true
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

local function lockOf(raw: any): Lock?
	if typeof(raw) == "table" and typeof(raw.lock) == "table" then
		local lock = raw.lock
		if typeof(lock.jobId) == "string" and typeof(lock.time) == "number" then
			return lock
		end
	end
	return nil
end

-- Whether this server may take the lock on a stored save: no lock, our own lock, a stale lock (its server
-- probably crashed), or `force` (we've waited long enough).
function Data.canClaim(raw: any, server: string, now: number, force: boolean): boolean
	local lock = lockOf(raw)
	if lock == nil or lock.jobId == server or force then
		return true
	end
	return now - lock.time > Config.SESSION_LOCK_STALE
end

-- Whether a save from this server may overwrite the stored save: only while we still hold the lock.
function Data.mayWrite(raw: any, server: string): boolean
	local lock = lockOf(raw)
	return lock ~= nil and lock.jobId == server
end

-- Studio-only test helpers: swap in a fake store and pretend to be another server.
function Data.testSetup(fakeStore: any, fakeJobId: string?, tries: number?)
	store = fakeStore
	jobId = fakeJobId or game.JobId
	loadTries = tries or Config.SESSION_LOAD_TRIES
end

-- Yields. Creates leaderstats and returns the saved data (or fresh data for new players).
function Data.load(player: Player): SaveData
	local data = defaultData()
	local canSave = false

	local dataStore = store
	if dataStore then
		local key = keyFor(player)
		for attempt = 1, loadTries do
			local claimed = false
			local loaded: any = nil
			local force = attempt == loadTries -- the old server never let go: take over
			local ok, err = pcall(function()
				dataStore:UpdateAsync(key, function(raw: any): any
					loaded = raw
					claimed = Data.canClaim(raw, jobId, os.time(), force)
					if not claimed then
						return nil -- leave it alone; another server is still saving this player
					end
					local stamped: any = if typeof(raw) == "table" then table.clone(raw :: any) else {}
					stamped.lock = { jobId = jobId, time = os.time() }
					return stamped
				end)
			end)
			if ok and claimed then
				canSave = true
				if loaded ~= nil then
					data = sanitize(loaded)
				end
				break
			end
			if not ok then
				warn(`[Data] Load failed for {player.Name} (attempt {attempt}):`, err)
			end
			if attempt < loadTries then
				task.wait(Config.SESSION_LOAD_WAIT)
			end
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
		musicOff = data.musicOff,
		buddyOff = data.buddyOff,
		speedLevel = data.speedLevel,
		gadgets = data.gadgets,
		purchases = data.purchases,
		deliveries = data.deliveries,
		luckyUntil = data.luckyUntil,
		rebirths = rebirths,
		trophies = trophies,
		floor = data.floor,
		codes = data.codes,
		themes = data.themes,
		theme = data.theme,
		dailyDay = data.dailyDay,
		dailyClaimed = data.dailyClaimed,
		index = data.index,
		indexSets = data.indexSets,
	}
	player:SetAttribute("Rebirths", data.rebirths)
	player:SetAttribute("LuckyUntil", data.luckyUntil)
	player:SetAttribute("ReduceEffects", data.reduceEffects)
	player:SetAttribute("MusicOff", data.musicOff)
	player:SetAttribute("BuddyOff", data.buddyOff)
	player:SetAttribute("Floor", data.floor)
	player:SetAttribute("Theme", data.theme)
	player:SetAttribute("ThemesOwned", table.concat(data.themes, ","))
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

-- Base themes.
function Data.ownsTheme(player: Player, id: string): boolean
	local profile = profiles[player]
	return profile ~= nil and table.find(profile.themes, id) ~= nil
end

function Data.addTheme(player: Player, id: string)
	local profile = profiles[player]
	if profile and not table.find(profile.themes, id) then
		table.insert(profile.themes, id)
		player:SetAttribute("ThemesOwned", table.concat(profile.themes, ","))
	end
end

function Data.setTheme(player: Player, id: string)
	local profile = profiles[player]
	if profile then
		profile.theme = id
		player:SetAttribute("Theme", id)
	end
end

-- Codes: true the first time a player redeems this code.
function Data.useCode(player: Player, code: string): boolean
	local profile = profiles[player]
	if not profile or table.find(profile.codes, code) then
		return false
	end
	table.insert(profile.codes, code)
	return true
end

function Data.buildFloor(player: Player)
	local profile = profiles[player]
	if profile then
		profile.floor = true
		player:SetAttribute("Floor", true)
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

-- Yields. Returns true only if the save definitely went through. `release` (when the player leaves) clears
-- the session lock so their next server can load straight away.
function Data.save(player: Player, snapshot: Snapshot, release: boolean?): boolean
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
		musicOff = profile.musicOff,
		buddyOff = profile.buddyOff,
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
		floor = profile.floor,
		codes = profile.codes,
		themes = profile.themes,
		theme = profile.theme,
		dailyDay = profile.dailyDay,
		dailyClaimed = profile.dailyClaimed,
	}
	local key = keyFor(player)
	for attempt = 1, 3 do
		local wrote, lost = false, false
		local ok, err = pcall(function()
			dataStore:UpdateAsync(key, function(raw: any): any
				if not Data.mayWrite(raw, jobId) then
					lost, wrote = true, false
					return nil
				end
				local out: any = table.clone(payload)
				out.lock = if release then nil else { jobId = jobId, time = os.time() }
				lost, wrote = false, true
				return out
			end)
		end)
		if ok and lost then
			-- Another server has this player now (they hopped servers); never overwrite their newer save.
			profile.canSave = false
			warn(`[Data] {player.Name} is saving from another server now; this server stopped saving them.`)
			return false
		end
		if ok and wrote then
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

function Data.setBuddyOff(player: Player, off: boolean)
	local profile = profiles[player]
	if profile then
		profile.buddyOff = off
		player:SetAttribute("BuddyOff", off)
	end
end

function Data.setMusicOff(player: Player, off: boolean)
	local profile = profiles[player]
	if profile then
		profile.musicOff = off
		player:SetAttribute("MusicOff", off)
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
