--!strict
-- Daily rewards: one free reward per day (UTC days) with a 7-day streak that keeps getting better: cash, then
-- eggs, ending with a Galaxy Egg on day 7. Missing a day starts the streak over at day 1. Cash rewards scale
-- with your income so they stay worth claiming at every stage. An egg turns into its cash value if your base
-- is full. The client shows the popup from the "Daily" attribute (JSON) and claims through the ClaimDaily
-- remote, which is checked here (once per day, rate-limited).
-- Studio-only test hook: set the player attribute "TestDaily" to "next" (pretend the last claim was
-- yesterday) or "missed" (pretend it was 3 days ago) to offer the reward again.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Analytics = require(script.Parent.Analytics)
local Data = require(script.Parent.Data)
local Eggs = require(ReplicatedStorage.Shared.Eggs)
local Format = require(ReplicatedStorage.Shared.Format)
local Plots = require(script.Parent.Plots)
local Remotes = require(script.Parent.Remotes)

type Reward = { icon: string, label: string, cashSeconds: number?, minCash: number?, egg: string? }

-- Day 1..7. Cash = this many seconds of your income (at least minCash).
local REWARDS: { Reward } = {
	{ icon = "💰", label = "Cash", cashSeconds = 60, minCash = 500 },
	{ icon = "🥚", label = "Golden Egg", egg = "golden" },
	{ icon = "💰", label = "Big Cash", cashSeconds = 120, minCash = 2000 },
	{ icon = "💎", label = "Crystal Egg", egg = "crystal" },
	{ icon = "💰", label = "Huge Cash", cashSeconds = 300, minCash = 10000 },
	{ icon = "🌋", label = "Lava Egg", egg = "lava" },
	{ icon = "🌌", label = "GALAXY EGG", egg = "galaxy" },
}
local GOLD = Color3.fromRGB(255, 194, 51)
local CLAIM_MIN_INTERVAL = 1

local Daily = {}

local lastRequest: { [Player]: number } = {}

local function today(): number
	return os.time() // 86400
end

-- Which streak day the player can claim now, or nil if they already claimed today.
local function claimableDay(player: Player): number?
	local lastDay, claimedOn = Data.daily(player)
	local now = today()
	if claimedOn == now then
		return nil
	end
	if claimedOn == now - 1 and lastDay < #REWARDS then
		return lastDay + 1
	end
	return 1 -- first time, missed a day, or finished a full week
end

local function incomeOf(player: Player): number
	local value = player:GetAttribute("Income")
	return if typeof(value) == "number" then value else 0
end

local function cashFor(player: Player, reward: Reward): number
	return math.max(reward.minCash or 0, math.floor(incomeOf(player) * (reward.cashSeconds or 0)))
end

local function publish(player: Player)
	local day = claimableDay(player)
	local lastDay = select(1, Data.daily(player))
	local tiles = {}
	for _, reward in REWARDS do
		table.insert(tiles, {
			icon = reward.icon,
			label = if reward.cashSeconds then Format.cash(cashFor(player, reward)) else reward.label,
		})
	end
	player:SetAttribute(
		"Daily",
		HttpService:JSONEncode({
			day = day or lastDay,
			claimable = day ~= nil,
			tiles = tiles,
		})
	)
end

local function claim(player: Player)
	local now = os.clock()
	if now - (lastRequest[player] or 0) < CLAIM_MIN_INTERVAL then
		return
	end
	lastRequest[player] = now
	if not Data.isLoaded(player) then
		return
	end
	local day = claimableDay(player)
	if not day then
		return
	end
	local reward = REWARDS[day]
	Data.setDaily(player, day, today())
	Analytics.event(player, "DailyClaim", day)

	local text: string
	local eggDef = if reward.egg then Eggs.get(reward.egg) else nil
	local plot = Plots.get(player)
	if eggDef and plot and Plots.freePad(plot) then
		Plots.placeEgg(plot, eggDef)
		text = `{reward.icon} {eggDef.name}!`
	elseif eggDef then
		Data.addCash(player, eggDef.price)
		text = `{reward.icon} Base full: {Format.cash(eggDef.price)} instead!`
	else
		local cash = cashFor(player, reward)
		Data.addCash(player, cash)
		text = `{reward.icon} +{Format.cash(cash)}`
	end
	Remotes.fx(player, { kind = "banner", text = `DAY {day} REWARD! {text}`, color = GOLD })
	Remotes.fx(player, { kind = "punch", strength = 6 })
	Remotes.fx(player, { kind = "sound", text = "stole" })
	publish(player)
end

function Daily.playerReady(player: Player)
	publish(player)
	-- Again once income is known, so the cash tiles show real amounts.
	task.delay(2.5, function()
		if player.Parent then
			publish(player)
		end
	end)
end

function Daily.init()
	Remotes.claimDaily.OnServerEvent:Connect(claim)
	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
	end)
	if RunService:IsStudio() then
		local function watch(player: Player)
			player:GetAttributeChangedSignal("TestDaily"):Connect(function()
				local mode = player:GetAttribute("TestDaily")
				local lastDay = select(1, Data.daily(player))
				if mode == "next" then
					Data.setDaily(player, lastDay, today() - 1)
				elseif mode == "missed" then
					Data.setDaily(player, lastDay, today() - 3)
				end
				player:SetAttribute("TestDaily", nil)
				publish(player)
			end)
		end
		Players.PlayerAdded:Connect(watch)
		for _, player in Players:GetPlayers() do
			watch(player)
		end
	end
end

return Daily
