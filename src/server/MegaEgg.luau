--!strict
-- The Mega Egg: a giant rainbow egg on a pedestal across the belt from the spawn. Every egg anyone hatches
-- fills it a little (the bar above it shows "12 / 35"). When it's full it cracks open for the whole server:
-- everyone who helped gets a free bonus egg in their base plus a cash prize, and the top helper gets a bigger
-- one. A new Mega Egg appears a little later. Goals grow with the number of players.
-- Studio-only test hook: set the workspace attribute "TestMegaEgg" to a number to add that many hatches
-- (credited to everyone in the server).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Badges = require(script.Parent.Badges)
local Analytics = require(script.Parent.Analytics)
local BrainrotModel = require(ReplicatedStorage.Shared.BrainrotModel)
local Config = require(ReplicatedStorage.Shared.Config)
local Data = require(script.Parent.Data)
local EggModel = require(script.Parent.EggModel)
local Eggs = require(ReplicatedStorage.Shared.Eggs)
local Format = require(ReplicatedStorage.Shared.Format)
local Plots = require(script.Parent.Plots)
local Remotes = require(script.Parent.Remotes)
local Signals = require(script.Parent.Signals)

local POSITION = Vector3.new(0, 0, -15)
local RAINBOW = Color3.fromRGB(255, 120, 230)
local GOLD = Color3.fromRGB(255, 194, 51)
local PRIZE_EGGS = { { id = "golden", weight = 60 }, { id = "crystal", weight = 30 }, { id = "lava", weight = 10 } }

local MegaEgg = {}

local rng = Random.new()
local folder: Folder
local egg: Model?
local bar: Frame
local countLabel: TextLabel
local progress = 0
local goal = 0
local ready = false
local helpers: { [Player]: number } = {}

local function goalFor(playerCount: number): number
	return Config.MEGA_EGG_BASE_GOAL + Config.MEGA_EGG_GOAL_PER_PLAYER * math.max(1, playerCount)
end

local function render()
	bar.Size = UDim2.fromScale(math.clamp(progress / math.max(goal, 1), 0, 1), 1)
	countLabel.Text = if ready
		then `🥚 {progress} / {goal} · hatch eggs to fill it!`
		else "A new Mega Egg is coming..."
end

local function rollPrize(): string
	local total = 0
	for _, entry in PRIZE_EGGS do
		total += entry.weight
	end
	local pick = rng:NextNumber() * total
	for _, entry in PRIZE_EGGS do
		pick -= entry.weight
		if pick <= 0 then
			return entry.id
		end
	end
	return PRIZE_EGGS[1].id
end

local function spawnEgg()
	local def: Eggs.EggDef = {
		id = "mega",
		name = "Mega Egg",
		price = 0,
		incubate = 0,
		weight = 0,
		scale = 4.5,
		shellColor = Color3.fromRGB(255, 240, 250),
		spotColor = RAINBOW,
		glow = true,
		announce = false,
		odds = {},
	}
	local built = EggModel.build(def)
	for _, item in built.model:GetDescendants() do
		if item:IsA("BillboardGui") then
			item:Destroy()
		elseif item:IsA("BasePart") and item.Name ~= "Root" and item.Name ~= "Stand" then
			item:AddTag("RainbowPart") -- the spots shimmer through the rainbow
		end
	end
	BrainrotModel.placeOn(built, CFrame.new(POSITION + Vector3.new(0, 1.2, 0)))
	built.model.Parent = folder
	egg = built.model
	progress = 0
	goal = goalFor(#Players:GetPlayers())
	table.clear(helpers)
	ready = true
	render()
end

local function wobble(strength: number)
	local current = egg
	if not current or not current.PrimaryPart then
		return
	end
	local root = current.PrimaryPart
	local base = root.CFrame
	TweenService:Create(
		root,
		TweenInfo.new(0.08, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 3, true),
		{ CFrame = base * CFrame.Angles(0, 0, math.rad(strength)) }
	):Play()
end

local function crack()
	ready = false
	local current = egg
	egg = nil
	local top = current and current.PrimaryPart and current.PrimaryPart.Position or POSITION
	Remotes.fxAll({ kind = "burst", position = top + Vector3.new(0, 8, 0), color = RAINBOW, size = 3 })
	Remotes.fxAll({ kind = "burst", position = top + Vector3.new(0, 10, 0), color = GOLD, size = 3 })
	Remotes.fxAll({ kind = "sound", text = "pop", size = 0.7 })
	if current then
		current:Destroy()
	end

	-- Prizes for everyone who helped; the top helper gets triple cash.
	local mvp: Player? = nil
	for player, count in helpers do
		if player.Parent and (mvp == nil or count > (helpers[mvp] or 0)) then
			mvp = player
		end
	end
	for player, count in helpers do
		if player.Parent and Data.isLoaded(player) and count > 0 then
			local income = player:GetAttribute("Income")
			local cash = math.max(
				Config.MEGA_EGG_MIN_CASH,
				math.floor((if typeof(income) == "number" then income else 0) * Config.MEGA_EGG_CASH_SECONDS)
			)
			if player == mvp then
				cash *= 3
			end
			Data.addCash(player, cash)
			Analytics.event(player, "MegaEggHelped", count)
			Badges.award(player, "mega_egg")
			local prize = Eggs.get(rollPrize())
			local plot = Plots.get(player)
			local placed = prize and plot and Plots.freePad(plot) and Plots.placeEgg(plot, prize)
			local eggText = if placed and prize then ` + a {prize.name}` else ""
			Remotes.fx(player, {
				kind = "banner",
				text = `MEGA EGG CRACKED! +{Format.cash(cash)}{eggText}{if player == mvp
					then " · TOP HELPER! 🏆"
					else ""}`,
				color = RAINBOW,
			})
			Remotes.fx(player, { kind = "punch", strength = 8 })
		end
	end
	Remotes.feed(
		`🥚 The {Remotes.colored("MEGA EGG", RAINBOW)} cracked!{if mvp
			then ` Top helper: {Remotes.escape(mvp.DisplayName)}`
			else ""}`
	)
	render()
	task.delay(Config.MEGA_EGG_RESPAWN, spawnEgg)
end

local function build(parent: Instance)
	folder = Instance.new("Folder")
	folder.Name = "MegaEgg"
	folder.Parent = parent

	local pedestal = Instance.new("Part")
	pedestal.Name = "Pedestal"
	pedestal.Anchored = true
	pedestal.Shape = Enum.PartType.Cylinder
	pedestal.Size = Vector3.new(1.2, 14, 14)
	pedestal.CFrame = CFrame.new(POSITION + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.rad(90))
	pedestal.Color = Color3.fromRGB(180, 92, 255)
	pedestal.Material = Enum.Material.Neon
	pedestal.Parent = folder

	local anchor = Instance.new("Part")
	anchor.Name = "LabelAnchor"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.2
	anchor.CFrame = CFrame.new(POSITION + Vector3.new(0, 20, 0))
	anchor.Parent = folder
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(20, 5)
	gui.MaxDistance = 200
	gui.LightInfluence = 0
	gui.Adornee = anchor
	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(1, 0.45)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.TextStrokeTransparency = 0
	title.TextColor3 = RAINBOW
	title.Text = "🌈 MEGA EGG"
	title.Parent = gui
	local back = Instance.new("Frame")
	back.Position = UDim2.fromScale(0.1, 0.5)
	back.Size = UDim2.fromScale(0.8, 0.18)
	back.BackgroundColor3 = Color3.fromRGB(30, 20, 50)
	back.BorderSizePixel = 0
	bar = Instance.new("Frame")
	bar.BackgroundColor3 = GOLD
	bar.BorderSizePixel = 0
	bar.Size = UDim2.fromScale(0, 1)
	bar.Parent = back
	back.Parent = gui
	countLabel = Instance.new("TextLabel")
	countLabel.Position = UDim2.fromScale(0, 0.72)
	countLabel.Size = UDim2.fromScale(1, 0.28)
	countLabel.BackgroundTransparency = 1
	countLabel.Font = Enum.Font.FredokaOne
	countLabel.TextScaled = true
	countLabel.TextStrokeTransparency = 0
	countLabel.TextColor3 = Color3.new(1, 1, 1)
	countLabel.Text = ""
	countLabel.Parent = gui
	gui.Parent = anchor
end

function MegaEgg.init(parent: Instance)
	build(parent)
	spawnEgg()
	local function add(player: Player, amount: number)
		if not ready then
			return
		end
		helpers[player] = (helpers[player] or 0) + amount
		progress = math.min(goal, progress + amount)
		render()
		wobble(if progress / goal > 0.75 then 6 else 3)
		if progress >= goal then
			crack()
		end
	end
	Signals.hatched.Event:Connect(function(owner: Player?)
		if owner then
			add(owner, 1)
		end
	end)
	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("TestMegaEgg"):Connect(function()
			local amount = workspace:GetAttribute("TestMegaEgg")
			if typeof(amount) == "number" then
				workspace:SetAttribute("TestMegaEgg", nil)
				for _, player in Players:GetPlayers() do
					add(player, amount)
				end
			end
		end)
	end
	Players.PlayerRemoving:Connect(function(player)
		helpers[player] = nil
	end)
end

return MegaEgg
