--!strict
-- Three short quests at a time (DESIGN.md pillar 1: always something to do). Each takes a minute or so,
-- pays cash scaled to your income, and is instantly replaced by a new one when done. The client draws the
-- list from the player's "Quests" attribute (JSON). Quests are per session, so there's nothing to save.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Analytics = require(script.Parent.Analytics)
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Data = require(script.Parent.Data)
local Format = require(ReplicatedStorage.Shared.Format)
local Remotes = require(script.Parent.Remotes)
local Signals = require(script.Parent.Signals)

type Template = {
	id: string,
	text: string, -- "{goal}" is replaced by the goal number, "{s}" by "s" unless the goal is 1
	goal: { number }, -- possible goals (picked at random)
	rewardSeconds: number, -- reward = this many seconds of the player's income (with a minimum)
}

type Quest = { template: Template, goal: number, progress: number, reward: number }

local TEMPLATES: { Template } = {
	{ id = "buy", text = "Buy {goal} egg{s}", goal = { 2, 3, 4 }, rewardSeconds = 40 },
	{ id = "hatch", text = "Hatch {goal} egg{s}", goal = { 2, 3 }, rewardSeconds = 45 },
	{ id = "rare", text = "Hatch a Rare or better", goal = { 1 }, rewardSeconds = 90 },
	{ id = "steal", text = "Steal {goal} thing{s}", goal = { 1, 2 }, rewardSeconds = 80 },
	{ id = "collect", text = "Collect cash {goal} time{s}", goal = { 2, 3 }, rewardSeconds = 35 },
	{ id = "bonk", text = "Bonk someone {goal} time{s}", goal = { 1, 2 }, rewardSeconds = 60 },
	{ id = "brawl", text = "Win {goal} brawl{s}", goal = { 1, 2 }, rewardSeconds = 70 },
}
local SLOTS = 3
local MIN_REWARD = 100
local QUEST_GREEN = Color3.fromRGB(75, 227, 107)

local Quests = {}

local rng = Random.new()
local active: { [Player]: { Quest } } = {}

local function income(player: Player): number
	local value = player:GetAttribute("Income")
	return if typeof(value) == "number" then value else 0
end

local function publish(player: Player)
	local list = active[player]
	if not list then
		return
	end
	local view = {}
	for _, quest in list do
		local text = string.gsub(quest.template.text, "{goal}", tostring(quest.goal))
		text = string.gsub(text, "{s}", if quest.goal == 1 then "" else "s")
		table.insert(view, {
			text = text,
			progress = quest.progress,
			goal = quest.goal,
			reward = Format.cash(quest.reward),
		})
	end
	player:SetAttribute("Quests", HttpService:JSONEncode(view))
end

-- A fresh quest whose type isn't already on the player's list.
local function newQuest(player: Player, list: { Quest }): Quest
	local taken: { [string]: boolean } = {}
	for _, quest in list do
		taken[quest.template.id] = true
	end
	local options = {}
	for _, template in TEMPLATES do
		if not taken[template.id] then
			table.insert(options, template)
		end
	end
	local template = options[rng:NextInteger(1, #options)]
	local goal = template.goal[rng:NextInteger(1, #template.goal)]
	local reward = math.max(MIN_REWARD, math.floor(income(player) * template.rewardSeconds * goal ^ 0.5))
	return { template = template, goal = goal, progress = 0, reward = reward }
end

local function advance(player: Player, id: string, amount: number?)
	local list = active[player]
	if not list then
		return
	end
	local changed = false
	for i, quest in list do
		if quest.template.id == id then
			quest.progress = math.min(quest.goal, quest.progress + (amount or 1))
			changed = true
			if quest.progress >= quest.goal then
				Data.addCash(player, quest.reward)
				Remotes.fx(
					player,
					{ kind = "banner", text = `QUEST DONE! +{Format.cash(quest.reward)}`, color = QUEST_GREEN }
				)
				Analytics.event(player, "QuestDone", nil, { quest = quest.template.id })
				table.remove(list, i)
				table.insert(list, i, newQuest(player, list))
			end
			break
		end
	end
	if changed then
		publish(player)
	end
end

function Quests.playerReady(player: Player)
	local list: { Quest } = {}
	for _ = 1, SLOTS do
		table.insert(list, newQuest(player, list))
	end
	active[player] = list
	publish(player)
end

function Quests.init()
	Signals.bought.Event:Connect(function(player: Player)
		advance(player, "buy")
	end)
	Signals.collected.Event:Connect(function(player: Player)
		advance(player, "collect")
	end)
	Signals.stole.Event:Connect(function(player: Player)
		advance(player, "steal")
	end)
	Signals.bonked.Event:Connect(function(player: Player)
		advance(player, "bonk")
	end)
	Signals.brawled.Event:Connect(function(player: Player, won: boolean)
		if won then
			advance(player, "brawl")
		end
	end)
	Signals.hatched.Event:Connect(function(owner: Player?, brainrotId: string)
		if not owner then
			return
		end
		advance(owner, "hatch")
		local def = Catalog.get(brainrotId)
		local rareRank = 3 -- Common, Uncommon, Rare...
		if def then
			for i, info in Catalog.RARITIES do
				if info.name == def.rarity and i >= rareRank then
					advance(owner, "rare")
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		active[player] = nil
	end)
end

return Quests
