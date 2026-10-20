--!strict
-- Offline progress. When a player comes back, their eggs have kept incubating for the time away (finished ones
-- hatch with the usual reveal right after they join), and their brainrots earned OFFLINE_RATE of their income
-- for up to OFFLINE_MAX_SECONDS. The client shows a welcome-back popup from the "WelcomeBack" attribute (JSON).
-- Breaks shorter than OFFLINE_MIN_SECONDS (a quick rejoin) don't count.
-- Studio-only test hook: set the player attribute "TestAway" to a number of seconds to run it on the
-- current base (DataStores don't work in unpublished Studio, so the real join path can't be tested there).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Data = require(script.Parent.Data)
local Format = require(ReplicatedStorage.Shared.Format)
local Plots = require(script.Parent.Plots)

local Offline = {}

-- 8000 -> "2h 13m", 300 -> "5m".
local function awayText(seconds: number): string
	local hours = seconds // 3600
	local minutes = (seconds % 3600) // 60
	if hours > 0 then
		return `{hours}h {minutes}m`
	end
	return `{math.max(1, minutes)}m`
end

-- Applies `away` seconds of offline progress to the player's base and shows the welcome-back popup.
function Offline.apply(player: Player, plot: Plots.PlotState, away: number)
	if away < Config.OFFLINE_MIN_SECONDS then
		return
	end
	local readyEggs = 0
	for _, placed in plot.slots do
		if placed.kind == "egg" then
			placed.remaining = math.max(0, placed.remaining - away)
			if placed.remaining <= 0 then
				readyEggs += 1
			end
		end
	end
	local counted = math.min(away, Config.OFFLINE_MAX_SECONDS)
	local income = Plots.incomeOf(plot) * Plots.incomeMultiplier(player)
	local earned = math.floor(income * counted * Config.OFFLINE_RATE)
	if earned > 0 then
		Data.addCash(player, earned)
	end
	player:SetAttribute(
		"WelcomeBack",
		HttpService:JSONEncode({
			away = awayText(away),
			cash = Format.cash(earned),
			earned = earned > 0,
			eggs = readyEggs,
			capped = away > Config.OFFLINE_MAX_SECONDS,
			at = os.clock(), -- makes every popup a new value, even with the same numbers
		})
	)
end

-- Called once the player's base is set up from their save.
function Offline.onJoin(player: Player, plot: Plots.PlotState, saved: Data.SaveData)
	if saved.lastSeen > 0 then
		Offline.apply(player, plot, os.time() - saved.lastSeen)
	end
end

function Offline.init()
	if not RunService:IsStudio() then
		return
	end
	local function watch(player: Player)
		player:GetAttributeChangedSignal("TestAway"):Connect(function()
			local seconds = player:GetAttribute("TestAway")
			local plot = Plots.get(player)
			if typeof(seconds) == "number" and plot then
				Offline.apply(player, plot, seconds)
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return Offline
