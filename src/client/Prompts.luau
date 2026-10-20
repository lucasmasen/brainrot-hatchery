--!strict
-- Relabels the prompt on each placed brainrot for this player: "Sell" on your own, "Steal!" on others,
-- hidden while the base is locked or the brainrot is being carried. These changes are local to this
-- client; the server re-checks everything when a prompt fires.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local PROMPT_TAG = "PlacedBrainrotPrompt" -- must match Plots.PROMPT_TAG on the server

local localPlayer = Players.LocalPlayer

local Prompts = {}

local function refresh(prompt: ProximityPrompt)
	-- A carried or mid-reveal item can't be sold or stolen.
	local carried = prompt:GetAttribute("Carried") == true or prompt:GetAttribute("Hatching") == true
	if prompt:GetAttribute("OwnerUserId") == localPlayer.UserId then
		prompt.ActionText = "Sell " .. tostring(prompt:GetAttribute("SellText") or "")
		prompt.HoldDuration = 0.6
		prompt.Enabled = not carried
	else
		prompt.ActionText = "Steal!"
		prompt.HoldDuration = Config.STEAL_HOLD_SECONDS
		prompt.Enabled = not carried and prompt:GetAttribute("Locked") ~= true
	end
end

local function watch(instance: Instance)
	if not instance:IsA("ProximityPrompt") then
		return
	end
	refresh(instance)
	instance.AttributeChanged:Connect(function()
		refresh(instance)
	end)
end

function Prompts.start()
	CollectionService:GetInstanceAddedSignal(PROMPT_TAG):Connect(watch)
	for _, instance in CollectionService:GetTagged(PROMPT_TAG) do
		watch(instance)
	end
end

return Prompts
