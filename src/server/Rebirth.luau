--!strict
-- Rebirth: the long-term goal. At the star station at the back of your base you trade everything you've
-- built (cash, eggs, brainrots, speed) for a permanent income multiplier, a ⭐ over your head and a big
-- celebration. The first one comes fast; later ones cost more. 🛡️ Protected (Robux-bought) items are never
-- reset, and you get a fresh Starter Egg so you're earning again within seconds (DESIGN.md pillar 1).
-- Using the station once only explains what happens; using it again within a few seconds confirms.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Badges = require(script.Parent.Badges)
local Analytics = require(script.Parent.Analytics)
local Config = require(ReplicatedStorage.Shared.Config)
local Data = require(script.Parent.Data)
local Eggs = require(ReplicatedStorage.Shared.Eggs)
local Format = require(ReplicatedStorage.Shared.Format)
local Plots = require(script.Parent.Plots)
local Remotes = require(script.Parent.Remotes)
local Speed = require(script.Parent.Speed)

local STAR = Color3.fromRGB(255, 120, 230)
local CONFETTI = {
	Color3.fromRGB(255, 194, 51),
	Color3.fromRGB(63, 169, 255),
	Color3.fromRGB(75, 227, 107),
	Color3.fromRGB(180, 92, 255),
}

local Rebirth = {}

local confirmUntil: { [Player]: number } = {}

-- Cash needed for the next rebirth when you've rebirthed `count` times.
function Rebirth.price(count: number): number
	return math.floor(Config.REBIRTH_BASE_PRICE * Config.REBIRTH_PRICE_GROWTH ^ count)
end

local function nextMultiplier(count: number): string
	return Format.multiplier(Config.REBIRTH_INCOME_MULTIPLIER ^ (count + 1))
end

local function labelFor(plot: Plots.PlotState): string
	local owner = plot.owner
	if not owner then
		return "⭐ Rebirth"
	end
	local count = Data.rebirths(owner)
	return `⭐ Rebirth · {Format.cash(Rebirth.price(count))} · {nextMultiplier(count)} income`
end

-- A ⭐ tag floating over the player's head (only once they've rebirthed).
local function applyTag(player: Player)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if not head then
		return
	end
	local count = Data.rebirths(player)
	local existing = head:FindFirstChild("RebirthTag")
	if count <= 0 then
		if existing then
			existing:Destroy()
		end
		return
	end
	local gui: BillboardGui
	if existing and existing:IsA("BillboardGui") then
		gui = existing
	else
		gui = Instance.new("BillboardGui")
		gui.Name = "RebirthTag"
		gui.Size = UDim2.fromOffset(90, 30)
		gui.StudsOffset = Vector3.new(0, 3.4, 0)
		gui.MaxDistance = 90
		local label = Instance.new("TextLabel")
		label.Name = "Text"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = Color3.fromRGB(255, 230, 60)
		label.TextStrokeTransparency = 0
		label.TextStrokeColor3 = Color3.fromRGB(120, 40, 160)
		label.Parent = gui
		gui.Parent = head
	end
	local label = gui:FindFirstChild("Text")
	if label and label:IsA("TextLabel") then
		label.Text = `⭐ {count}`
	end
end

local function rebirth(player: Player, plot: Plots.PlotState)
	if plot.owner ~= player or not Plots.withinReach(player, plot.geo.rebirthStation) then
		return
	end
	local count = Data.rebirths(player)
	local price = Rebirth.price(count)
	if Data.getCash(player) < price then
		Remotes.notify(
			player,
			`⭐ Rebirth needs {Format.cash(price)} cash. Keep hatching! (Income {nextMultiplier(count)} forever)`,
			"bad"
		)
		return
	end
	if player:GetAttribute("Carrying") ~= nil then
		Remotes.notify(player, "Drop what you're carrying before you rebirth!", "bad")
		return
	end
	for _, placed in plot.slots do
		if placed.carrier ~= nil then
			Remotes.notify(player, "Someone is stealing from you! Stop them first, then rebirth.", "bad")
			return
		end
	end

	-- First use explains; a second use within a few seconds confirms.
	local deadline = confirmUntil[player]
	if deadline == nil or os.clock() > deadline then
		confirmUntil[player] = os.clock() + Config.REBIRTH_CONFIRM_SECONDS
		Remotes.notify(
			player,
			`⭐ Rebirth resets your cash, eggs, brainrots and speed (🛡️ items stay). Income {nextMultiplier(count)} forever! Use it again to confirm.`,
			"rare"
		)
		return
	end
	confirmUntil[player] = nil

	Plots.clearForRebirth(plot)
	Data.setCash(player, Config.STARTING_CASH)
	Data.setSpeedLevel(player, 0)
	Speed.apply(player)
	Data.addRebirth(player)
	Analytics.event(player, "Rebirth", count + 1)
	if count + 1 >= 5 then
		Badges.award(player, "rebirth_5")
	end
	local newCount = count + 1
	local starter = Eggs.get("starter")
	if starter and Plots.freePad(plot) then
		Plots.placeEgg(plot, starter)
	end
	applyTag(player)
	plot.geo.rebirthLabel.Text = labelFor(plot)

	-- Celebration: a confetti fountain everyone can see, plus a banner and camera punch for the player.
	local position = plot.geo.rebirthStation.Position + Vector3.new(0, 3, 0)
	for i, color in CONFETTI do
		task.delay((i - 1) * 0.15, function()
			Remotes.fxAll({ kind = "burst", position = position, color = color, size = 1.6 })
		end)
	end
	Remotes.fx(player, { kind = "punch", strength = 8 })
	Remotes.fx(player, { kind = "sound", text = "stole" })
	Remotes.fx(player, {
		kind = "banner",
		text = `REBIRTH {newCount}! ⭐ Income {Format.multiplier(Plots.incomeMultiplier(player))}`,
		color = STAR,
	})
	Remotes.notify(player, "🎁 Fresh Starter Egg! Build your base back up, faster this time.", "rare")
	Remotes.feed(`{Remotes.escape(player.DisplayName)} {Remotes.colored("REBIRTHED", STAR)} to ⭐ {newCount}!`)
	task.spawn(Data.save, player, Plots.snapshot(player))
end

function Rebirth.playerReady(player: Player)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("Head", 5)
		applyTag(player)
	end)
	applyTag(player)
end

function Rebirth.init()
	for _, plot in Plots.all() do
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Rebirth"
		prompt.ObjectText = "⭐ Rebirth Station"
		prompt.HoldDuration = 1
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt:SetAttribute("OwnerUserId", 0)
		CollectionService:AddTag(prompt, Speed.OWNER_PROMPT_TAG)
		prompt.Parent = plot.geo.rebirthStation
		prompt.Triggered:Connect(function(player)
			rebirth(player, plot)
		end)
	end

	-- Keep each station's owner tag, its label and the base sign's ⭐ current.
	task.spawn(function()
		while true do
			for _, plot in Plots.all() do
				local owner = plot.owner
				local prompt = plot.geo.rebirthStation:FindFirstChildOfClass("ProximityPrompt")
				if prompt then
					prompt:SetAttribute("OwnerUserId", if owner then owner.UserId else 0)
				end
				plot.geo.rebirthLabel.Text = labelFor(plot)
				if owner then
					local count = Data.rebirths(owner)
					local name = owner.DisplayName .. "'s Base"
					plot.geo.signLabel.Text = if count > 0 then `⭐{count} {name}` else name
				end
			end
			task.wait(1)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		confirmUntil[player] = nil
	end)
end

return Rebirth
