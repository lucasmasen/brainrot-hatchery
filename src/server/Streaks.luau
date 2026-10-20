--!strict
-- Big wins, small losses (DESIGN.md pillar 5):
--   * Steal streaks: 2, 3 and 5 steals within STREAK_WINDOW seconds give a banner and bonus cash.
--   * Revenge: when someone steals from you, you have REVENGE_SECONDS to steal anything back from them
--     for double (a bonus of 2x the item's sell value). The client marks the thief over their head.
--   * Auto-lock: a base that was just stolen from locks itself for AUTO_LOCK_SECONDS.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Data = require(script.Parent.Data)
local Format = require(ReplicatedStorage.Shared.Format)
local Plots = require(script.Parent.Plots)
local Remotes = require(script.Parent.Remotes)

type Streak = { count: number, last: number }
type Revenge = { thief: Player, untilTime: number }
type Tier = { count: number, text: string, incomeSeconds: number, minimum: number }

local TIERS: { Tier } = {
	{ count = 2, text = "DOUBLE STEAL!", incomeSeconds = 15, minimum = 150 },
	{ count = 3, text = "TRIPLE STEAL!", incomeSeconds = 30, minimum = 400 },
	{ count = 5, text = "STEAL FRENZY! 🔥", incomeSeconds = 60, minimum = 1500 },
}
local ORANGE = Color3.fromRGB(255, 140, 40)
local RED = Color3.fromRGB(255, 70, 70)

local Streaks = {}

local streaks: { [Player]: Streak } = {}
local revenge: { [Player]: Revenge } = {}

local function income(player: Player): number
	local value = player:GetAttribute("Income")
	return if typeof(value) == "number" then value else 0
end

local function clearRevenge(player: Player)
	revenge[player] = nil
	player:SetAttribute("RevengeTarget", nil)
	player:SetAttribute("RevengeUntil", nil)
end

-- Called by Steal after a successful steal (the item already moved to the thief's base).
function Streaks.onSteal(
	thief: Player,
	victim: Player?,
	victimPlot: Plots.PlotState,
	itemName: string,
	sellValue: number
)
	local now = os.clock()

	-- Revenge payout: stealing back from whoever robbed you.
	local owed = revenge[thief]
	if victim and owed and owed.thief == victim and now < owed.untilTime then
		local bonus = math.max(100, sellValue * 2)
		Data.addCash(thief, bonus)
		clearRevenge(thief)
		Remotes.fx(thief, { kind = "banner", text = `REVENGE! +{Format.cash(bonus)} 😤`, color = RED })
		Remotes.feed(
			`{Remotes.escape(thief.DisplayName)} got {Remotes.colored("REVENGE", RED)} on {Remotes.escape(
				victim.DisplayName
			)} with {Remotes.escape(itemName)}!`
		)
	end

	-- Streaks.
	local existing = streaks[thief]
	local streak: Streak = if existing and now - existing.last <= Config.STREAK_WINDOW
		then existing
		else { count = 0, last = now }
	streaks[thief] = streak
	streak.count += 1
	streak.last = now
	for _, tier in TIERS do
		if streak.count == tier.count then
			local bonus = math.max(tier.minimum, income(thief) * tier.incomeSeconds)
			Data.addCash(thief, bonus)
			Remotes.fx(thief, { kind = "banner", text = `{tier.text} +{Format.cash(bonus)}`, color = ORANGE })
			Remotes.fx(thief, { kind = "punch", strength = 7 })
			if tier.count >= 3 then
				Remotes.feed(
					`{Remotes.escape(thief.DisplayName)} is on a {Remotes.colored(`{tier.count}-steal streak`, ORANGE)}!`
				)
			end
		end
	end

	-- The victim gets a revenge window on the thief.
	if victim then
		revenge[victim] = { thief = thief, untilTime = now + Config.REVENGE_SECONDS }
		victim:SetAttribute("RevengeTarget", thief.UserId)
		victim:SetAttribute("RevengeUntil", workspace:GetServerTimeNow() + Config.REVENGE_SECONDS)
		Remotes.notify(
			victim,
			`😤 Steal back from {thief.DisplayName} in {Config.REVENGE_SECONDS}s for DOUBLE!`,
			"rare"
		)
		task.delay(Config.REVENGE_SECONDS, function()
			local current = revenge[victim]
			if current and current.thief == thief and os.clock() >= current.untilTime then
				clearRevenge(victim)
			end
		end)
	end

	-- Shields up: the robbed base locks itself for a moment.
	Plots.autoLock(victimPlot, Config.AUTO_LOCK_SECONDS)
end

function Streaks.forget(player: Player)
	streaks[player] = nil
	revenge[player] = nil
	for victim, owed in revenge do
		if owed.thief == player then
			clearRevenge(victim)
		end
	end
end

return Streaks
