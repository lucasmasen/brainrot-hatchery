--!strict
-- Analytics (Roblox AnalyticsService), so Lucas can see where new players drop off and what people do.
-- * Onboarding funnel (brand-new players only, each step once): 1 Joined → 2 First hatch → 3 First egg bought
--   → 4 First collect → 5 First steal → 6 Tutorial done.
-- * Custom events from features: Rebirth, BrawlFinished, Merge, DailyClaim, QuestDone, MegaEggHelped.
-- * Economy: cash spent on eggs (a "sink").
-- Every call is wrapped so analytics can never break gameplay. In Studio the last few events are also written to
-- the workspace attribute "AnalyticsLog" so tests can see them.

local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Signals = require(script.Parent.Signals)

local STUDIO_LOG_SIZE = 12

local Analytics = {}

local onboarding: { [Player]: { [number]: boolean } } = {} -- new players this session -> steps already logged
local studioLog: { string } = {}

local function record(text: string)
	if not RunService:IsStudio() then
		return
	end
	table.insert(studioLog, text)
	while #studioLog > STUDIO_LOG_SIZE do
		table.remove(studioLog, 1)
	end
	workspace:SetAttribute("AnalyticsLog", table.concat(studioLog, " | "))
end

local function safely(fn: () -> ())
	local ok, err = pcall(function(): string?
		fn()
		return nil
	end)
	if not ok and RunService:IsStudio() then
		warn("[Analytics]", err)
	end
end

-- A custom event, e.g. Analytics.event(player, "Rebirth", 3).
function Analytics.event(player: Player, name: string, value: number?, fields: { [string]: any }?)
	safely(function()
		AnalyticsService:LogCustomEvent(player, name, value, fields)
	end)
	record(if value then `{name}={value}` else name)
end

-- Cash spent (e.g. buying an egg).
function Analytics.spent(player: Player, amount: number, balance: number, item: string)
	safely(function()
		AnalyticsService:LogEconomyEvent(
			player,
			Enum.AnalyticsEconomyFlowType.Sink,
			"Cash",
			amount,
			balance,
			Enum.AnalyticsEconomyTransactionType.Shop.Name,
			item
		)
	end)
	record(`spent {amount} on {item}`)
end

-- One onboarding step for a brand-new player (logged once each).
function Analytics.onboarding(player: Player, step: number, name: string)
	local steps = onboarding[player]
	if not steps or steps[step] then
		return
	end
	steps[step] = true
	safely(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, name)
	end)
	record(`onboarding {step} {name}`)
end

-- Call once when a player joins for the very first time.
function Analytics.newPlayer(player: Player)
	onboarding[player] = {}
	Analytics.onboarding(player, 1, "Joined")
end

function Analytics.init()
	Signals.hatched.Event:Connect(function(owner: Player?)
		if owner then
			Analytics.onboarding(owner, 2, "First hatch")
		end
	end)
	Signals.bought.Event:Connect(function(player: Player)
		Analytics.onboarding(player, 3, "First egg bought")
	end)
	Signals.collected.Event:Connect(function(player: Player)
		Analytics.onboarding(player, 4, "First collect")
	end)
	Signals.stole.Event:Connect(function(player: Player)
		Analytics.onboarding(player, 5, "First steal")
	end)
	Signals.brawled.Event:Connect(function(player: Player, won: boolean)
		Analytics.event(player, "BrawlFinished", if won then 1 else 0)
	end)
	Players.PlayerRemoving:Connect(function(player)
		onboarding[player] = nil
	end)
end

return Analytics
