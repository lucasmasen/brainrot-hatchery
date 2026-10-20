--!strict
-- Roblox badges for milestones (shown on players' profiles; Roblox pops its own "badge awarded" toast).
-- Badge ids live in Config.BADGES and stay 0 until Lucas creates the badges after publishing, so nothing is
-- awarded until then. In Studio, would-be awards go to the workspace attribute "BadgeLog" for testing.

local BadgeService = game:GetService("BadgeService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Config = require(ReplicatedStorage.Shared.Config)
local Signals = require(script.Parent.Signals)

local Badges = {}

local awarded: { [Player]: { [string]: boolean } } = {}

-- Awards a badge once per session (Roblox ignores repeats anyway).
function Badges.award(player: Player, key: string)
	local badge = Config.BADGES[key]
	if not badge then
		return
	end
	local mine = awarded[player] or {}
	awarded[player] = mine
	if mine[key] then
		return
	end
	mine[key] = true
	if RunService:IsStudio() then
		local log = workspace:GetAttribute("BadgeLog")
		workspace:SetAttribute("BadgeLog", (if typeof(log) == "string" and log ~= "" then log .. " | " else "") .. key)
	end
	if badge.badgeId == 0 then
		return -- not created yet
	end
	task.spawn(function()
		local ok, err = pcall(function()
			BadgeService:AwardBadge(player.UserId, badge.badgeId)
		end)
		if not ok then
			warn(`[Badges] Couldn't award {key} to {player.Name}:`, err)
		end
	end)
end

function Badges.init()
	Signals.stole.Event:Connect(function(thief: Player)
		Badges.award(thief, "first_steal")
	end)
	Signals.hatched.Event:Connect(function(owner: Player?, brainrotId: string)
		local def = Catalog.get(brainrotId)
		if owner and def and def.rarity == "Exotic" then
			Badges.award(owner, "first_exotic")
		end
	end)
	Signals.brawled.Event:Connect(function(player: Player, won: boolean)
		if won then
			Badges.award(player, "first_brawl_win")
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		awarded[player] = nil
	end)
end

return Badges
