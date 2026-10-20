--!strict
-- Mini-events every 2-3 minutes (DESIGN.md pillar 1: something always happening). They rotate:
--   🍀 Lucky Belt   - 30s of better eggs on the conveyor (Conveyor rolls twice, keeps the better one)
--   📦 Egg Drop     - a crate falls from the sky with a beam; the first player to touch it gets 3 eggs
--   💰 Double Cash  - 30s of double income (Plots)
--   ⚡ Speed Frenzy - 30s of everyone running faster (Speed)
-- State lives in workspace attributes (see shared/EventState) so other modules and clients just read it.
-- In Studio only, setting workspace attribute "ForceEvent" to an event id starts it right away (testing).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Data = require(script.Parent.Data)
local EggModel = require(script.Parent.EggModel)
local Eggs = require(ReplicatedStorage.Shared.Eggs)
local Format = require(ReplicatedStorage.Shared.Format)
local Plots = require(script.Parent.Plots)
local Remotes = require(script.Parent.Remotes)
local Speed = require(script.Parent.Speed)

type EventInfo = { id: string, name: string, color: Color3 }

local EVENTS: { EventInfo } = {
	{ id = "lucky", name = "🍀 LUCKY BELT", color = Color3.fromRGB(75, 227, 107) },
	{ id = "drop", name = "📦 EGG DROP", color = Color3.fromRGB(255, 194, 51) },
	{ id = "double", name = "💰 DOUBLE CASH", color = Color3.fromRGB(255, 230, 60) },
	{ id = "frenzy", name = "⚡ SPEED FRENZY", color = Color3.fromRGB(63, 169, 255) },
}

local Events = {}

local rng = Random.new()
local running = false

local function byId(id: string): EventInfo?
	for _, info in EVENTS do
		if info.id == id then
			return info
		end
	end
	return nil
end

local function applySpeedToAll()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and player:GetAttribute("Bubbled") == nil then
			humanoid.WalkSpeed = if player:GetAttribute("Carrying") ~= nil
				then Speed.carrySpeed(player)
				else Speed.walkSpeed(player)
		end
	end
end

-- Egg Drop -------------------------------------------------------------------------------------------

local function dropSpot(): Vector3
	-- The open strips between the belt and the bases, on either side.
	local side = if rng:NextNumber() < 0.5 then 1 else -1
	return Vector3.new(rng:NextNumber(-95, 95), 0, side * rng:NextNumber(11, 20))
end

local function rollDropEgg(): Eggs.EggDef
	-- Drops are generous: roll three times, keep the best.
	local best = Eggs.roll(rng)
	for _ = 1, 2 do
		local egg = Eggs.roll(rng)
		if egg.price > best.price then
			best = egg
		end
	end
	return best
end

local function giveDrop(player: Player)
	local plot = Plots.get(player)
	local names = {}
	local spare = 0
	for _ = 1, Config.DROP_EGGS do
		local egg = rollDropEgg()
		if plot and Plots.freePad(plot) and Plots.placeEgg(plot, egg) then
			table.insert(names, egg.name)
		else
			spare += egg.price -- base full: the egg's value as cash instead
		end
	end
	if spare > 0 then
		Data.addCash(player, spare)
	end
	local text = if #names > 0 then table.concat(names, ", ") else "cash"
	Remotes.notify(player, `📦 Egg Drop! You got {text}{if spare > 0 then ` + {Format.cash(spare)}` else ""}`, "rare")
	Remotes.fx(player, { kind = "banner", text = "EGG DROP GRABBED! 📦", color = Color3.fromRGB(255, 194, 51) })
	Remotes.fx(player, { kind = "punch", strength = 7 })
	Remotes.feed(
		`{Remotes.escape(player.DisplayName)} grabbed the {Remotes.colored("Egg Drop", Color3.fromRGB(255, 194, 51))}! 📦`
	)
end

local function spawnCrate()
	local landing = dropSpot()
	local model = Instance.new("Model")
	model.Name = "EggDropCrate"

	-- The crate is a big golden egg (reusing the egg builder) on a glowing pad.
	local built = EggModel.build(Eggs.get("golden") or Eggs.ALL[2])
	local crate = built.model
	crate.Name = "Crate"
	-- Relabel the tag: one big line instead of the Golden Egg's name, odds and price.
	local first = true
	for _, descendant in crate:GetDescendants() do
		if descendant:IsA("TextLabel") then
			descendant.Visible = first
			if first then
				descendant.Text = `📦 EGG DROP x{Config.DROP_EGGS}`
				descendant.TextColor3 = Color3.fromRGB(255, 194, 51)
				first = false
			end
		end
	end
	crate:ScaleTo(1.8)
	crate.Parent = model

	local beam = Instance.new("Part")
	beam.Name = "Beam"
	beam.Shape = Enum.PartType.Cylinder
	beam.Size = Vector3.new(160, 3, 3)
	beam.CFrame = CFrame.new(landing + Vector3.new(0, 80, 0)) * CFrame.Angles(0, 0, math.rad(90))
	beam.Color = Color3.fromRGB(255, 194, 51)
	beam.Material = Enum.Material.Neon
	beam.Transparency = 0.45
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CanTouch = false
	beam.Parent = model

	local trigger = Instance.new("Part")
	trigger.Name = "Grab"
	trigger.Size = Vector3.new(9, 8, 9)
	trigger.Transparency = 1
	trigger.Anchored = true
	trigger.CanCollide = false
	trigger.CanQuery = false
	trigger.Position = landing + Vector3.new(0, 4, 0)
	trigger.Parent = model
	model.Parent = workspace

	-- Fall from the sky.
	crate:PivotTo(CFrame.new(landing + Vector3.new(0, 120, 0)))
	local value = Instance.new("CFrameValue")
	value.Value = crate:GetPivot()
	value.Changed:Connect(function(cf)
		crate:PivotTo(cf)
	end)
	local fall = TweenService:Create(
		value,
		TweenInfo.new(3, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ Value = CFrame.new(landing + Vector3.new(0, 0.5, 0)) }
	)
	fall:Play()

	local claimed = false
	local landed = false
	fall.Completed:Connect(function()
		landed = true
		value:Destroy()
	end)
	trigger.Touched:Connect(function(hit)
		if claimed or not landed then
			return
		end
		local character = hit:FindFirstAncestorOfClass("Model")
		local player = character and Players:GetPlayerFromCharacter(character)
		if player then
			claimed = true
			model:Destroy()
			giveDrop(player)
		end
	end)
	task.delay(Config.DROP_TIMEOUT + 3, function()
		if not claimed and model.Parent then
			model:Destroy()
		end
	end)
	Remotes.feed(`📦 An {Remotes.colored("Egg Drop", Color3.fromRGB(255, 194, 51))} is falling! Run to the beam!`)
end

-- Running events --------------------------------------------------------------------------------------

local function play(info: EventInfo)
	-- Countdown first, so everyone can get ready.
	workspace:SetAttribute("NextEventName", info.name)
	workspace:SetAttribute("NextEventAt", workspace:GetServerTimeNow() + Config.EVENT_WARNING)
	Remotes.fxAll({ kind = "sound", text = "horn" })
	task.wait(Config.EVENT_WARNING)
	workspace:SetAttribute("NextEventName", nil)
	workspace:SetAttribute("NextEventAt", nil)

	local duration = if info.id == "drop" then Config.DROP_TIMEOUT else Config.EVENT_DURATION
	workspace:SetAttribute("EventId", info.id)
	workspace:SetAttribute("EventName", info.name)
	workspace:SetAttribute("EventEndsAt", workspace:GetServerTimeNow() + duration)
	Remotes.fxAll({ kind = "banner", text = info.name .. "!", color = info.color })
	Remotes.feed(`{Remotes.colored(info.name, info.color)} started!`)

	if info.id == "frenzy" then
		applySpeedToAll()
	elseif info.id == "drop" then
		spawnCrate()
	end

	task.wait(duration)
end

-- Runs one event (or does nothing if one is already running). Whatever happens inside, the event always
-- ends cleanly, so an error can never leave "running" stuck and stop events for the rest of the server.
local function run(info: EventInfo)
	if running then
		return
	end
	running = true
	local ok, err = pcall(function(): string?
		play(info)
		return nil
	end)
	if not ok then
		warn(`[Events] {info.id} failed: {err}`)
	end
	for _, name in { "NextEventName", "NextEventAt", "EventId", "EventName", "EventEndsAt" } do
		workspace:SetAttribute(name, nil)
	end
	if info.id == "frenzy" then
		applySpeedToAll()
	end
	running = false
end

function Events.start()
	task.spawn(function()
		local order: { EventInfo } = {}
		task.wait(Config.EVENT_FIRST_DELAY)
		while true do
			if #order == 0 then
				-- A fresh shuffled rotation, so each event comes up once per cycle.
				for _, info in EVENTS do
					table.insert(order, rng:NextInteger(1, #order + 1), info)
				end
			end
			local info = table.remove(order, 1) :: EventInfo
			run(info)
			task.wait(rng:NextNumber(Config.EVENT_GAP_MIN, Config.EVENT_GAP_MAX) - Config.EVENT_WARNING)
		end
	end)

	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("ForceEvent"):Connect(function()
			local id = workspace:GetAttribute("ForceEvent")
			local info = if typeof(id) == "string" then byId(id) else nil
			if info then
				workspace:SetAttribute("ForceEvent", nil)
				task.spawn(run, info)
			end
		end)
	end
end

return Events
