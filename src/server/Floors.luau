--!strict
-- Base expansion: the second floor. Every base has a glass deck over its back half with FLOOR_PADS more pads,
-- reached by a climbable ladder in the back-left corner. It stays hidden until the base's owner builds it at
-- the 🏗️ sign for FLOOR_PRICE cash; after that it's theirs for good (kept through rebirths). Thieves can climb
-- up too, so it's not a safe vault.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Data = require(script.Parent.Data)
local Format = require(ReplicatedStorage.Shared.Format)
local Plots = require(script.Parent.Plots)
local Remotes = require(script.Parent.Remotes)

local OWNER_PROMPT_TAG = "OwnerOnlyPrompt" -- shared with Speed: the client shows these only to the owner
local GOLD = Color3.fromRGB(255, 194, 51)

local Floors = {}

local shown: { [Plots.PlotState]: boolean } = {}

local function show(plot: Plots.PlotState, built: boolean)
	if shown[plot] == built then
		return
	end
	shown[plot] = built
	for _, item in plot.geo.floorParts do
		local glass = item.Name == "FloorDeck" or item.Name == "FloorRail"
		item.Transparency = if not built then 1 elseif item.Name == "FloorDeck" then 0.35 elseif glass then 0.3 else 0
		item.CanCollide = built
		item.CanQuery = built
	end
	plot.geo.floorSign.Transparency = if built then 1 else 0
	plot.geo.floorSign.CanCollide = not built
end

local function build(player: Player, plot: Plots.PlotState)
	if plot.owner ~= player or Plots.hasFloor(plot) or not Plots.withinReach(player, plot.geo.floorSign) then
		return
	end
	if not Data.trySpend(player, Config.FLOOR_PRICE) then
		Remotes.notify(player, `The 2nd floor costs {Format.cash(Config.FLOOR_PRICE)}. Keep hatching!`, "bad")
		return
	end
	Data.buildFloor(player)
	show(plot, true)
	local top = plot.geo.floorSign.Position + Vector3.new(0, Config.FLOOR_HEIGHT, 0)
	Remotes.fxAll({ kind = "burst", position = top, color = GOLD, size = 2 })
	Remotes.fx(player, { kind = "banner", text = `2ND FLOOR BUILT! +{Config.FLOOR_PADS} pads 🏗️`, color = GOLD })
	Remotes.fx(player, { kind = "punch", strength = 7 })
	Remotes.fx(player, { kind = "sound", text = "stole" })
	Remotes.notify(player, "Climb the yellow ladder in the corner to reach your new floor!", "rare")
end

function Floors.init()
	for _, plot in Plots.all() do
		show(plot, false)
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = `Build ({Format.cash(Config.FLOOR_PRICE)})`
		prompt.ObjectText = "🏗️ 2nd Floor"
		prompt.HoldDuration = 0.6
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt:SetAttribute("OwnerUserId", 0)
		CollectionService:AddTag(prompt, OWNER_PROMPT_TAG)
		prompt.Parent = plot.geo.floorSign
		prompt.Triggered:Connect(function(player)
			build(player, plot)
		end)
	end

	-- Keep each base's floor (and its sign/prompt) matching its current owner.
	task.spawn(function()
		while true do
			for _, plot in Plots.all() do
				local built = Plots.hasFloor(plot)
				show(plot, built)
				local owner = plot.owner
				local prompt = plot.geo.floorSign:FindFirstChildOfClass("ProximityPrompt")
				if prompt then
					prompt:SetAttribute("OwnerUserId", if owner and not built then owner.UserId else 0)
				end
				plot.geo.floorSignLabel.Text = if built or not owner
					then ""
					else `🏗️ 2nd Floor · {Format.cash(Config.FLOOR_PRICE)}`
			end
			task.wait(1)
		end
	end)
end

return Floors
