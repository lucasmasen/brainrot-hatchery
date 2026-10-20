--!strict
-- Spawns random brainrots that ride the belt. Walk up and hold E to buy one; it goes to your base.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BrainrotModel = require(script.Parent.BrainrotModel)
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Config = require(ReplicatedStorage.Shared.Config)
local Data = require(script.Parent.Data)
local Format = require(ReplicatedStorage.Shared.Format)
local Plots = require(script.Parent.Plots)
local Remotes = require(script.Parent.Remotes)

local Conveyor = {}

local rng = Random.new()

local function spawnOne(folder: Folder, beltStart: CFrame, beltEnd: CFrame)
	local def = Catalog.roll(rng)
	local rarity = Catalog.rarity(def.rarity)
	local built = BrainrotModel.build(def)
	built.priceLabel.Visible = true
	BrainrotModel.placeOn(built, beltStart)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Buy " .. Format.cash(def.price)
	prompt.ObjectText = def.name
	prompt.HoldDuration = 0.2
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = built.body
	built.model.Parent = folder

	local sold = false
	local tween = TweenService:Create(
		built.root,
		TweenInfo.new(Config.BELT_TRAVEL_TIME, Enum.EasingStyle.Linear),
		{ CFrame = beltEnd * CFrame.new(0, 0.5, 0) }
	)
	tween.Completed:Connect(function()
		if not sold then
			built.model:Destroy()
		end
	end)
	tween:Play()

	prompt.Triggered:Connect(function(player)
		if sold or not Plots.withinReach(player, built.body) then
			return
		end
		local plot = Plots.get(player)
		if plot == nil then
			return
		end
		if Plots.freePad(plot) == nil then
			Remotes.notify(player, "Your base is full! Sell a brainrot first.", "bad")
			return
		end
		if not Data.trySpend(player, def.price) then
			Remotes.notify(player, `You need {Format.cash(def.price)} for {def.name}`, "bad")
			return
		end

		sold = true
		tween:Cancel()
		built.model:Destroy()
		Plots.place(plot, def)
		Remotes.notify(player, `You got {def.name}!`, "good")
	end)

	if rarity.announce then
		Remotes.notifyAll(`A {string.upper(def.rarity)} {def.name} is on the conveyor!`, "rare")
	end
end

function Conveyor.start(beltStart: CFrame, beltEnd: CFrame)
	local folder = Instance.new("Folder")
	folder.Name = "Conveyor"
	folder.Parent = workspace

	task.spawn(function()
		while true do
			spawnOne(folder, beltStart, beltEnd)
			task.wait(Config.SPAWN_INTERVAL)
		end
	end)
end

return Conveyor
