--!strict
-- Computer rivals: empty bases are taken over by bots that hold brainrots for players to steal.
-- Bots never move or earn. They restock over time, sometimes lock their base, and give their base up
-- the moment a real player needs it (see Plots.claim).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Eggs = require(ReplicatedStorage.Shared.Eggs)
local Config = require(ReplicatedStorage.Shared.Config)
local Plots = require(script.Parent.Plots)

local BOT_NAMES = { "Bot Bruno", "Bot Gigi", "Bot Pippo", "Bot Luna", "Bot Tito", "Bot Zara", "Bot Nino", "Bot Kiki" }
local TICK_SECONDS = 5

local Bots = {}

local rng = Random.new()
local lastRestock: { [Plots.PlotState]: number } = {}

local cheapest = Catalog.ALL[1]
for _, def in Catalog.ALL do
	if def.price < cheapest.price then
		cheapest = def
	end
end

-- Bots carry brainrots worth stealing for the best player on the server, but not wildly beyond them.
local function valueCap(): number
	local bestIncome = 0
	for _, player in Players:GetPlayers() do
		local income = player:GetAttribute("Income")
		if typeof(income) == "number" and income > bestIncome then
			bestIncome = income
		end
	end
	return math.max(Config.BOT_MIN_VALUE_CAP, bestIncome * Config.BOT_VALUE_SECONDS)
end

local function rollBrainrot(): Catalog.BrainrotDef
	local cap = valueCap()
	for _ = 1, 15 do
		local def = Catalog.roll(rng)
		if def.price <= cap then
			return def
		end
	end
	return cheapest
end

local function rollEgg(): Eggs.EggDef?
	local cap = valueCap()
	for _ = 1, 15 do
		local egg = Eggs.roll(rng)
		if egg.price <= cap then
			return egg
		end
	end
	return Eggs.get("dirt")
end

-- Bot bases hold a mix: some eggs (which hatch over time) and some brainrots.
local function stockOne(plot: Plots.PlotState)
	local egg = if rng:NextNumber() < Config.BOT_EGG_CHANCE then rollEgg() else nil
	if egg then
		Plots.placeEgg(plot, egg)
	else
		Plots.place(plot, rollBrainrot())
	end
end

local function unusedName(): string
	local taken: { [string]: boolean } = {}
	for _, plot in Plots.botPlots() do
		if plot.bot then
			taken[plot.bot] = true
		end
	end
	for _, name in BOT_NAMES do
		if not taken[name] then
			return name
		end
	end
	return "Bot " .. rng:NextInteger(10, 99)
end

local function tick()
	-- Open new bot bases while there's room.
	local free = Plots.freePlots()
	local botCount = #Plots.botPlots()
	while botCount < Config.BOT_BASES and #free > 0 do
		local plot = table.remove(free, rng:NextInteger(1, #free)) :: Plots.PlotState
		Plots.setBot(plot, unusedName())
		for _ = 1, Config.BOT_START_BRAINROTS do
			stockOne(plot)
		end
		lastRestock[plot] = os.clock()
		botCount += 1
	end

	local now = os.clock()
	for _, plot in Plots.botPlots() do
		if
			Plots.count(plot) < Config.BOT_MAX_BRAINROTS
			and now - (lastRestock[plot] or 0) >= Config.BOT_RESTOCK_SECONDS
		then
			stockOne(plot)
			lastRestock[plot] = now
		end
		if not Plots.isLocked(plot) and rng:NextNumber() < Config.BOT_LOCK_CHANCE then
			Plots.lock(plot)
		end
	end
end

function Bots.start()
	task.spawn(function()
		-- Give the first player a moment to claim a base before bots spread out.
		task.wait(2)
		while true do
			tick()
			task.wait(TICK_SECONDS)
		end
	end)
end

return Bots
