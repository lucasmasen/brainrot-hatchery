--!strict
-- Owns every base: who owns it, which brainrot is on which pad, the cash vault, and the laser lock.
-- Placed brainrots get one ProximityPrompt. The client relabels it ("Sell" for the owner, "Steal!" for
-- everyone else, hidden while locked), and the server decides what a trigger actually does.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BrainrotModel = require(script.Parent.BrainrotModel)
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Config = require(ReplicatedStorage.Shared.Config)
local Data = require(script.Parent.Data)
local Format = require(ReplicatedStorage.Shared.Format)
local Map = require(script.Parent.Map)
local Remotes = require(script.Parent.Remotes)

export type Placed = {
	def: Catalog.BrainrotDef,
	built: BrainrotModel.Built,
	prompt: ProximityPrompt,
	plot: PlotState,
	pad: number,
	carrier: Player?,
}

export type PlotState = {
	geo: Map.PlotGeometry,
	owner: Player?,
	bot: string?, -- name of the computer rival holding this base, if any
	slots: { [number]: Placed },
	vault: number,
	lockedUntil: number,
	lockReadyAt: number,
	lockShown: boolean,
}

local Plots = {}

Plots.PROMPT_TAG = "PlacedBrainrotPrompt"

local plots: { PlotState } = {}
local byPlayer: { [Player]: PlotState } = {}
local stealHandler: ((thief: Player, placed: Placed) -> ())? = nil

local function playerFromHit(hit: BasePart): Player?
	local character = hit:FindFirstAncestorOfClass("Model")
	return if character then Players:GetPlayerFromCharacter(character) else nil
end

local function sellPrice(def: Catalog.BrainrotDef): number
	return math.floor(def.price * Config.SELL_REFUND)
end

function Plots.rootPart(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- Server-side reach check, since exploiters can fire prompts from anywhere.
function Plots.withinReach(player: Player, part: BasePart): boolean
	local root = Plots.rootPart(player)
	return root ~= nil and (root.Position - part.Position).Magnitude <= Config.MAX_PROMPT_DISTANCE
end

function Plots.isLocked(plot: PlotState): boolean
	return os.clock() < plot.lockedUntil
end

function Plots.get(player: Player): PlotState?
	return byPlayer[player]
end

function Plots.freePad(plot: PlotState): number?
	for index = 1, #plot.geo.pads do
		if plot.slots[index] == nil then
			return index
		end
	end
	return nil
end

function Plots.incomeOf(plot: PlotState): number
	local total = 0
	for _, placed in plot.slots do
		if placed.carrier == nil then
			total += placed.def.income
		end
	end
	return total
end

function Plots.setStealHandler(handler: (thief: Player, placed: Placed) -> ())
	stealHandler = handler
end

local function syncPrompt(placed: Placed)
	local owner = placed.plot.owner
	placed.prompt:SetAttribute("OwnerUserId", if owner then owner.UserId else 0)
	placed.prompt:SetAttribute("Locked", Plots.isLocked(placed.plot))
	placed.prompt:SetAttribute("Carried", placed.carrier ~= nil)
end

local function applyLockVisuals(plot: PlotState)
	local locked = Plots.isLocked(plot)
	plot.lockShown = locked
	plot.geo.laser.Transparency = if locked then 0.35 else 1
	for _, placed in plot.slots do
		syncPrompt(placed)
	end
end

local function updateLabels(plot: PlotState)
	local geo = plot.geo
	geo.collectLabel.Text = "💰 " .. Format.cash(plot.vault)

	local now = os.clock()
	if now < plot.lockedUntil then
		geo.lockLabel.Text = `🔒 LOCKED {math.ceil(plot.lockedUntil - now)}s`
	elseif now < plot.lockReadyAt then
		geo.lockLabel.Text = `Lock ready in {math.ceil(plot.lockReadyAt - now)}s`
	else
		geo.lockLabel.Text = "🔒 Lock base"
	end
end

-- Turns on the laser door. Returns false if the lock is still on cooldown.
function Plots.lock(plot: PlotState): boolean
	local now = os.clock()
	if now < plot.lockReadyAt then
		return false
	end
	plot.lockedUntil = now + Config.LOCK_DURATION
	plot.lockReadyAt = plot.lockedUntil + Config.LOCK_COOLDOWN
	applyLockVisuals(plot)
	updateLabels(plot)
	return true
end

-- Clears every brainrot and resets the lock, leaving an empty unowned base.
local function reset(plot: PlotState)
	for _, placed in plot.slots do
		placed.built.model:Destroy()
	end
	table.clear(plot.slots)
	plot.owner = nil
	plot.bot = nil
	plot.vault = 0
	plot.lockedUntil = 0
	plot.lockReadyAt = 0
	plot.geo.signLabel.Text = "Empty Base"
	plot.geo.laser.Transparency = 1
	plot.lockShown = false
	updateLabels(plot)
end

-- Bases with no player and no bot.
function Plots.freePlots(): { PlotState }
	local result = {}
	for _, plot in plots do
		if plot.owner == nil and plot.bot == nil then
			table.insert(result, plot)
		end
	end
	return result
end

function Plots.botPlots(): { PlotState }
	local result = {}
	for _, plot in plots do
		if plot.bot ~= nil then
			table.insert(result, plot)
		end
	end
	return result
end

function Plots.setBot(plot: PlotState, name: string)
	reset(plot)
	plot.bot = name
	plot.geo.signLabel.Text = `🤖 {name}'s Base`
	updateLabels(plot)
end

function Plots.count(plot: PlotState): number
	local count = 0
	for _ in plot.slots do
		count += 1
	end
	return count
end

function Plots.remove(placed: Placed)
	local plot = placed.plot
	if plot.slots[placed.pad] == placed then
		plot.slots[placed.pad] = nil
	end
	placed.built.model:Destroy()
end

local function onPromptTriggered(player: Player, placed: Placed)
	local plot = placed.plot
	if plot.slots[placed.pad] ~= placed or placed.carrier ~= nil then
		return
	end
	if not Plots.withinReach(player, placed.built.body) then
		return
	end

	if player == plot.owner then
		local refund = sellPrice(placed.def)
		Plots.remove(placed)
		Data.addCash(player, refund)
		Remotes.notify(player, `Sold {placed.def.name} for {Format.cash(refund)}`, "good")
	elseif stealHandler then
		stealHandler(player, placed)
	end
end

-- Puts a new brainrot on a pad (the first free one if no pad is given). Returns nil if it doesn't fit.
function Plots.place(plot: PlotState, def: Catalog.BrainrotDef, padIndex: number?): Placed?
	local pad = padIndex or Plots.freePad(plot)
	if pad == nil or plot.slots[pad] ~= nil then
		return nil
	end
	local padPart: BasePart? = plot.geo.pads[pad]
	if padPart == nil then
		return nil
	end

	local built = BrainrotModel.build(def)
	BrainrotModel.placeOn(built, BrainrotModel.padTop(padPart))

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Steal!"
	prompt.ObjectText = def.name
	prompt.HoldDuration = Config.STEAL_HOLD_SECONDS
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("SellText", Format.cash(sellPrice(def)))
	CollectionService:AddTag(prompt, Plots.PROMPT_TAG)
	prompt.Parent = built.body

	local placed: Placed = { def = def, built = built, prompt = prompt, plot = plot, pad = pad, carrier = nil }
	plot.slots[pad] = placed
	syncPrompt(placed)
	prompt.Triggered:Connect(function(player)
		onPromptTriggered(player, placed)
	end)

	built.model.Parent = plot.geo.model
	return placed
end

-- Marks a brainrot as being carried by a thief (or not). Carried brainrots earn nothing.
function Plots.setCarrier(placed: Placed, carrier: Player?)
	placed.carrier = carrier
	syncPrompt(placed)
end

-- Sends a carried brainrot back to its pad.
function Plots.returnToPad(placed: Placed)
	placed.carrier = nil
	BrainrotModel.placeOn(placed.built, BrainrotModel.padTop(placed.plot.geo.pads[placed.pad]))
	syncPrompt(placed)
end

-- Moves a brainrot from its current base to another one. Returns nil if the target base is full.
function Plots.transfer(placed: Placed, target: PlotState): Placed?
	if Plots.freePad(target) == nil then
		return nil
	end
	Plots.remove(placed)
	return Plots.place(target, placed.def)
end

function Plots.isInside(plot: PlotState, position: Vector3): boolean
	return Map.isInside(plot.geo, position)
end

function Plots.teleportHome(player: Player)
	local plot = byPlayer[player]
	local character = player.Character
	if plot and character then
		character:PivotTo(plot.geo.spawnCFrame)
	end
end

-- Gives a joining player a free base and rebuilds their saved brainrots. Returns nil if all bases are taken.
function Plots.claim(player: Player, saved: Data.SaveData): PlotState?
	-- Prefer an empty base; otherwise a real player bumps a bot out of its base.
	local candidates = Plots.freePlots()
	for _, plot in Plots.botPlots() do
		table.insert(candidates, plot)
	end
	for _, plot in candidates do
		if plot.owner == nil then
			reset(plot)
			plot.owner = player
			plot.vault = saved.vault
			plot.lockedUntil = 0
			plot.lockReadyAt = 0
			byPlayer[player] = plot
			plot.geo.signLabel.Text = player.DisplayName .. "'s Base"

			for _, entry in saved.brainrots do
				local def = Catalog.get(entry.id)
				if def then
					Plots.place(plot, def, entry.pad)
				end
			end
			applyLockVisuals(plot)
			updateLabels(plot)
			return plot
		end
	end
	return nil
end

-- What gets saved for this player's base.
function Plots.snapshot(player: Player): Data.Snapshot
	local plot = byPlayer[player]
	local brainrots: { Data.SavedBrainrot } = {}
	if plot then
		for pad, placed in plot.slots do
			table.insert(brainrots, { id = placed.def.id, pad = pad })
		end
	end
	return { vault = if plot then plot.vault else 0, brainrots = brainrots }
end

-- Empties a leaving player's base. Their brainrots are already in the snapshot that was saved.
function Plots.release(player: Player)
	local plot = byPlayer[player]
	if not plot then
		return
	end
	byPlayer[player] = nil
	reset(plot)
end

local function connectPads(plot: PlotState)
	local geo = plot.geo

	geo.collectPad.Touched:Connect(function(hit)
		local player = playerFromHit(hit)
		if player == nil or player ~= plot.owner or plot.vault <= 0 then
			return
		end
		local amount = plot.vault
		plot.vault = 0
		Data.addCash(player, amount)
		Remotes.notify(player, "+" .. Format.cash(amount), "good")
		updateLabels(plot)
	end)

	geo.lockButton.Touched:Connect(function(hit)
		local player = playerFromHit(hit)
		if player == nil or player ~= plot.owner then
			return
		end
		if not Plots.lock(plot) then
			return
		end
		Remotes.notify(player, `Base locked for {Config.LOCK_DURATION} seconds!`, "good")
	end)

	-- The laser is not solid (so the owner can walk through); it bounces everyone else out.
	geo.laser.Touched:Connect(function(hit)
		local player = playerFromHit(hit)
		if player == nil or player == plot.owner or not Plots.isLocked(plot) then
			return
		end
		local character = player.Character
		if character then
			character:PivotTo(Map.outsideDoor(geo))
		end
	end)
end

function Plots.init(geometry: { Map.PlotGeometry })
	for _, geo in geometry do
		local plot: PlotState = {
			geo = geo,
			owner = nil,
			bot = nil,
			slots = {},
			vault = 0,
			lockedUntil = 0,
			lockReadyAt = 0,
			lockShown = false,
		}
		table.insert(plots, plot)
		connectPads(plot)
		updateLabels(plot)
	end

	-- Once a second: pay income into each vault, refresh labels, and turn lasers off when locks expire.
	task.spawn(function()
		while true do
			task.wait(1)
			for _, plot in plots do
				local owner = plot.owner
				if owner then
					local income = Plots.incomeOf(plot)
					plot.vault += income
					owner:SetAttribute("Income", income)
				end
				if owner or plot.bot then
					if Plots.isLocked(plot) ~= plot.lockShown then
						applyLockVisuals(plot)
					end
					updateLabels(plot)
				end
			end
		end
	end)
end

return Plots
