--!strict
-- Player saves (DataStore) and cash. Cash lives in leaderstats so it shows on the player list.
-- If a save can't be loaded, that player's data is never written back, so a DataStore outage can't wipe it.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

-- One thing on a pad. `kind` is "egg" or "brainrot" (old saves have no kind and mean brainrot);
-- `remaining` is an egg's seconds left until it hatches.
export type SavedItem = { id: string, pad: number, kind: string?, remaining: number? }
export type Snapshot = { vault: number, brainrots: { SavedItem } }
export type SaveData = { cash: number, vault: number, brainrots: { SavedItem } }

type Profile = { canSave: boolean, cash: IntValue }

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
	return { cash = Config.STARTING_CASH, vault = 0, brainrots = {} }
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
	if typeof(raw.brainrots) == "table" then
		for _, entry in raw.brainrots do
			if typeof(entry) == "table" and typeof(entry.id) == "string" and typeof(entry.pad) == "number" then
				table.insert(data.brainrots, {
					id = entry.id,
					pad = entry.pad,
					kind = if entry.kind == "egg" then "egg" else "brainrot",
					remaining = if typeof(entry.remaining) == "number" then entry.remaining else nil,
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
	leaderstats.Parent = player

	profiles[player] = { canSave = canSave, cash = cash }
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

-- Yields.
function Data.save(player: Player, snapshot: Snapshot)
	local profile = profiles[player]
	local dataStore = store
	if not profile or not profile.canSave or not dataStore then
		return
	end

	local payload: SaveData = {
		cash = profile.cash.Value,
		vault = math.floor(snapshot.vault),
		brainrots = snapshot.brainrots,
	}
	local key = keyFor(player)
	for attempt = 1, 3 do
		local ok, err = pcall(function()
			dataStore:SetAsync(key, payload, { player.UserId })
		end)
		if ok then
			return
		end
		warn(`[Data] Save failed for {player.Name} (attempt {attempt}):`, err)
		task.wait(attempt)
	end
end

function Data.forget(player: Player)
	profiles[player] = nil
end

return Data
