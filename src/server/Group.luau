--!strict
-- Group bonus: members of Lucas's Roblox group earn +10% cash (Plots.incomeMultiplier reads the "GroupBonus"
-- attribute). Config.GROUP_ID stays 0 until he makes the group; until then nothing happens. The ⚙ panel shows
-- a friendly "join our group" line, or a ✅ for members.
-- Studio-only test hook: set the player attribute "TestGroup" = true to get the bonus.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

local Group = {}

function Group.playerReady(player: Player)
	if Config.GROUP_ID ~= 0 then
		task.spawn(function()
			local ok, member = pcall(function()
				return player:IsInGroupAsync(Config.GROUP_ID)
			end)
			if ok and player.Parent then
				player:SetAttribute("GroupBonus", member == true)
			end
		end)
	end
	if RunService:IsStudio() then
		player:GetAttributeChangedSignal("TestGroup"):Connect(function()
			if player:GetAttribute("TestGroup") == true then
				player:SetAttribute("GroupBonus", true)
			end
		end)
	end
end

return Group
