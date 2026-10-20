--!strict
-- Speed upgrades: the long-term "get faster" progression (DESIGN.md pillar 4). The base owner holds E at the
-- speed station to buy +1 walk speed per level, up to SPEED_MAX_LEVEL. Saved. No treadmills, no media.
-- Carrying still slows you down, but upgrades help a little there too.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Config = require(ReplicatedStorage.Shared.Config)
local EventState = require(ReplicatedStorage.Shared.EventState)
local Data = require(script.Parent.Data)
local Format = require(ReplicatedStorage.Shared.Format)
local Plots = require(script.Parent.Plots)
local Remotes = require(script.Parent.Remotes)

local Speed = {}

Speed.OWNER_PROMPT_TAG = "OwnerOnlyPrompt" -- the client only shows these prompts to the base owner

local GOLD = Color3.fromRGB(255, 194, 51)

function Speed.price(level: number): number
	return math.floor(Config.SPEED_BASE_PRICE * Config.SPEED_PRICE_GROWTH ^ (level - 1))
end

local function frenzyBonus(): number
	return if EventState.is("frenzy") then Config.FRENZY_SPEED_BONUS else 0
end

function Speed.walkSpeed(player: Player): number
	return Config.WALK_SPEED + Data.speedLevel(player) + frenzyBonus()
end

function Speed.carrySpeed(player: Player): number
	return Config.CARRY_WALKSPEED + Data.speedLevel(player) // 2 + frenzyBonus() // 2
end

function Speed.apply(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and player:GetAttribute("Carrying") == nil then
		humanoid.WalkSpeed = Speed.walkSpeed(player)
	end
end

local function labelFor(plot: Plots.PlotState): string
	local owner = plot.owner
	if not owner then
		return "⚡ Speed"
	end
	local level = Data.speedLevel(owner)
	if level >= Config.SPEED_MAX_LEVEL then
		return `⚡ Speed MAX ({level}/{Config.SPEED_MAX_LEVEL})`
	end
	return `⚡ Speed {level}/{Config.SPEED_MAX_LEVEL} · next {Format.cash(Speed.price(level + 1))}`
end

local function buy(player: Player, plot: Plots.PlotState)
	if plot.owner ~= player or not Plots.withinReach(player, plot.geo.speedStation) then
		return
	end
	local level = Data.speedLevel(player)
	if level >= Config.SPEED_MAX_LEVEL then
		Remotes.notify(player, "You're already at max speed! ⚡", "info")
		return
	end
	local price = Speed.price(level + 1)
	if not Data.trySpend(player, price) then
		Remotes.notify(player, `Speed level {level + 1} costs {Format.cash(price)}`, "bad")
		return
	end
	Data.setSpeedLevel(player, level + 1)
	Speed.apply(player)
	plot.geo.speedLabel.Text = labelFor(plot)
	Remotes.fx(player, { kind = "punch", strength = 5 })
	Remotes.fx(player, { kind = "burst", position = plot.geo.speedStation.Position, color = GOLD, size = 1.2 })
	Remotes.fx(player, { kind = "banner", text = `SPEED UP! ⚡ {level + 1}`, color = GOLD })
end

function Speed.init()
	for _, plot in Plots.all() do
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Upgrade Speed"
		prompt.ObjectText = "⚡ Speed Station"
		prompt.HoldDuration = 0.3
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt:SetAttribute("OwnerUserId", 0)
		CollectionService:AddTag(prompt, Speed.OWNER_PROMPT_TAG)
		prompt.Parent = plot.geo.speedStation
		prompt.Triggered:Connect(function(player)
			buy(player, plot)
		end)
	end

	-- Keep each station's owner tag and label current as bases change hands.
	task.spawn(function()
		while true do
			for _, plot in Plots.all() do
				local prompt = plot.geo.speedStation:FindFirstChildOfClass("ProximityPrompt")
				if prompt then
					local owner = plot.owner
					prompt:SetAttribute("OwnerUserId", if owner then owner.UserId else 0)
				end
				plot.geo.speedLabel.Text = labelFor(plot)
			end
			task.wait(1)
		end
	end)
end

return Speed
