--!strict
-- Picks each player's 🐾 buddy: their highest-earning brainrot (mutations count). The choice is published as
-- the "BuddyId" / "BuddyMutation" player attributes; every client draws everyone's buddies locally (Buddy.luau
-- on the client), so a following buddy costs no network traffic. The ⚙ "BuddyOff" setting hides yours.

local Players = game:GetService("Players")

local Plots = require(script.Parent.Plots)

local REFRESH_SECONDS = 3

local BuddyPicker = {}

local function best(player: Player): (string?, string?)
	local plot = Plots.get(player)
	if not plot then
		return nil, nil
	end
	local top: Plots.Placed? = nil
	for _, placed in plot.slots do
		if placed.kind == "brainrot" and placed.def and placed.carrier == nil then
			if top == nil or placed.income > top.income then
				top = placed
			end
		end
	end
	if top and top.def then
		return top.def.id, top.mutation
	end
	return nil, nil
end

function BuddyPicker.init()
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				local id, mutation = best(player)
				if player:GetAttribute("BuddyId") ~= id then
					player:SetAttribute("BuddyId", id)
				end
				if player:GetAttribute("BuddyMutation") ~= mutation then
					player:SetAttribute("BuddyMutation", mutation)
				end
			end
			task.wait(REFRESH_SECONDS)
		end
	end)
end

return BuddyPicker
