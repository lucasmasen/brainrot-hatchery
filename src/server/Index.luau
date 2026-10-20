--!strict
-- Brainrot Index: every brainrot a player has ever owned (hatched, stolen or kept) goes into their saved
-- collection book. A new entry gets a 📖 notice; finding every brainrot of a rarity pays a one-time set
-- bonus with a banner and a feed entry. Rebirths never reset the Index. The client draws the book from the
-- "Index" and "IndexSets" player attributes (comma-separated ids).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Badges = require(script.Parent.Badges)
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Data = require(script.Parent.Data)
local Format = require(ReplicatedStorage.Shared.Format)
local IndexInfo = require(ReplicatedStorage.Shared.IndexInfo)
local Plots = require(script.Parent.Plots)
local Remotes = require(script.Parent.Remotes)
local Signals = require(script.Parent.Signals)

local Index = {}

local function publish(player: Player)
	player:SetAttribute("Index", table.concat(Data.index(player), ","))
	player:SetAttribute("IndexSets", table.concat(Data.indexSets(player), ","))
end

local function checkSet(player: Player, rarity: string)
	if table.find(Data.indexSets(player), rarity) then
		return
	end
	local found = Data.index(player)
	for _, def in IndexInfo.setOf(rarity) do
		if not table.find(found, def.id) then
			return
		end
	end
	local bonus = IndexInfo.setBonus(rarity)
	Data.addIndexSet(player, rarity)
	Badges.award(player, "index_set")
	Data.addCash(player, bonus)
	local color = Catalog.rarity(rarity :: Catalog.RarityName).color
	Remotes.fx(
		player,
		{ kind = "banner", text = `{string.upper(rarity)} SET COMPLETE! 📖 +{Format.cash(bonus)}`, color = color }
	)
	Remotes.fx(player, { kind = "punch", strength = 6 })
	Remotes.feed(`{Remotes.escape(player.DisplayName)} completed the {Remotes.colored(rarity, color)} Index! 📖`)
end

-- Records a brainrot in the player's Index (does nothing if it's already there).
function Index.discover(player: Player, brainrotId: string)
	local def = Catalog.get(brainrotId)
	if not def or not Data.discover(player, brainrotId) then
		return
	end
	Remotes.notify(player, `📖 New in your Index: {def.name}!`, "rare")
	Remotes.fx(player, { kind = "sound", text = "sting" })
	checkSet(player, def.rarity)
	publish(player) -- after checkSet, so a set won by this find shows as won
end

function Index.playerReady(player: Player)
	publish(player)
end

function Index.init()
	Signals.hatched.Event:Connect(function(owner: Player?, brainrotId: string)
		if owner then
			Index.discover(owner, brainrotId)
		end
	end)

	-- Stolen brainrots, saved ones from before the Index existed, and Robux deliveries are picked up here.
	task.spawn(function()
		while true do
			task.wait(2)
			for _, player in Players:GetPlayers() do
				local plot = Plots.get(player)
				if plot and Data.isLoaded(player) then
					for _, placed in plot.slots do
						if placed.kind == "brainrot" and placed.carrier == nil and placed.def then
							Index.discover(player, placed.def.id)
						end
					end
				end
			end
		end
	end)
end

return Index
