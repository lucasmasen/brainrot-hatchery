--!strict
-- Spawns random eggs that ride the belt. Walk up and hold E to buy one; it goes to your base to incubate.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Analytics = require(script.Parent.Analytics)
local BrainrotModel = require(ReplicatedStorage.Shared.BrainrotModel)
local Config = require(ReplicatedStorage.Shared.Config)
local EventState = require(ReplicatedStorage.Shared.EventState)
local Data = require(script.Parent.Data)
local EggModel = require(script.Parent.EggModel)
local Eggs = require(ReplicatedStorage.Shared.Eggs)
local Format = require(ReplicatedStorage.Shared.Format)
local Plots = require(script.Parent.Plots)
local Remotes = require(script.Parent.Remotes)
local Signals = require(script.Parent.Signals)

local Conveyor = {}

local rng = Random.new()

local function spawnOne(folder: Folder, beltStart: CFrame, beltEnd: CFrame)
	local def = Eggs.roll(rng)
	-- Studio-only test hook: set workspace attribute ForceSpecialEgg to spawn a Special Edition Egg next.
	if RunService:IsStudio() and workspace:GetAttribute("ForceSpecialEgg") then
		workspace:SetAttribute("ForceSpecialEgg", nil)
		def = Eggs.get("special_prismatico") or def
	end
	if EventState.is("lucky") then
		-- Lucky Belt: roll twice and keep the better egg.
		local second = Eggs.roll(rng)
		if second.price > def.price then
			def = second
		end
	end
	local built = EggModel.build(def)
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
		Analytics.spent(player, def.price, Data.getCash(player), def.id)
		tween:Cancel()
		built.model:Destroy()
		local placed = Plots.placeEgg(plot, def)
		Signals.bought:Fire(player, def.id)
		Remotes.fx(player, { kind = "punch", strength = 3 })
		Remotes.fx(player, { kind = "sound", text = "buy" })
		if placed then
			Remotes.fx(
				player,
				{ kind = "burst", position = placed.built.body.Position, color = def.spotColor, size = 1 }
			)
		end
		Remotes.notify(player, `You got a {def.name}! It hatches in {Format.duration(def.incubate)}`, "good")
	end)

	if def.announce then
		Remotes.notifyAll(`A {def.name} is on the conveyor!`, "rare")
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
