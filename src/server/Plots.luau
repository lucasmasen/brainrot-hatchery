--!strict
-- Owns every base: who owns it, which egg or brainrot is on which pad, the cash vault, and the laser lock.
-- Eggs count down on their pad and hatch into a brainrot rolled from their odds.
-- Every placed item gets one ProximityPrompt. The client relabels it ("Sell" for the owner, "Steal!" for
-- everyone else, hidden while locked), and the server decides what a trigger actually does.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BrainrotModel = require(ReplicatedStorage.Shared.BrainrotModel)
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Config = require(ReplicatedStorage.Shared.Config)
local Data = require(script.Parent.Data)
local EggModel = require(script.Parent.EggModel)
local Eggs = require(ReplicatedStorage.Shared.Eggs)
local EventState = require(ReplicatedStorage.Shared.EventState)
local Format = require(ReplicatedStorage.Shared.Format)
local Map = require(script.Parent.Map)
local Remotes = require(script.Parent.Remotes)
local Signals = require(script.Parent.Signals)

export type Placed = {
	kind: "brainrot" | "egg",
	name: string,
	income: number, -- cash per second (eggs earn nothing)
	sellValue: number,
	def: Catalog.BrainrotDef?, -- set for brainrots
	egg: Eggs.EggDef?, -- set for eggs
	remaining: number, -- seconds until an egg hatches (0 for brainrots)
	hatching: boolean, -- true during the short reveal, when it can't be stolen or sold
	protected: boolean, -- bought with Robux: can never be stolen
	mutation: string?, -- "golden" / "rainbow" (brainrots only)
	timerLabel: TextLabel?,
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
local rng = Random.new()

local lastTickMs = 0

local function playerFromHit(hit: BasePart): Player?
	local character = hit:FindFirstAncestorOfClass("Model")
	return if character then Players:GetPlayerFromCharacter(character) else nil
end

local function sellPrice(price: number): number
	return math.floor(price * Config.SELL_REFUND)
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

-- How many bonus pads the base's owner has unlocked with game passes (Passes.luau sets "ExtraPads").
function Plots.extraPads(plot: PlotState): number
	local owner = plot.owner
	local extra = owner and owner:GetAttribute("ExtraPads")
	return if typeof(extra) == "number" then math.clamp(extra, 0, Config.BONUS_PADS) else 0
end

-- Whether the base's owner has built the second floor (Floors.luau sets the "Floor" attribute).
function Plots.hasFloor(plot: PlotState): boolean
	local owner = plot.owner
	return owner ~= nil and owner:GetAttribute("Floor") == true
end

-- Whether a pad can be used: the normal pads always, bonus pads with a pass, floor pads once built.
function Plots.padUsable(plot: PlotState, index: number): boolean
	local normal, bonus = Config.PADS_PER_PLOT, Config.BONUS_PADS
	if index <= normal then
		return true
	elseif index <= normal + bonus then
		return index - normal <= Plots.extraPads(plot)
	end
	return Plots.hasFloor(plot)
end

function Plots.freePad(plot: PlotState): number?
	for index = 1, #plot.geo.pads do
		if Plots.padUsable(plot, index) and plot.slots[index] == nil then
			return index
		end
	end
	return nil
end

function Plots.incomeOf(plot: PlotState): number
	local total = 0
	for _, placed in plot.slots do
		if placed.carrier == nil then
			total += placed.income
		end
	end
	return total
end

-- Rebirths multiply everything a player's base earns.
function Plots.incomeMultiplier(player: Player): number
	local multiplier = Config.REBIRTH_INCOME_MULTIPLIER ^ Data.rebirths(player)
	if player:GetAttribute("Pass_double_cash") == true then
		multiplier *= Config.DOUBLE_CASH_MULTIPLIER
	end
	if player:GetAttribute("Pass_vip") == true then
		multiplier *= Config.VIP_INCOME_BONUS
	end
	if player:GetAttribute("GroupBonus") == true then
		multiplier *= Config.GROUP_INCOME_BONUS
	end
	local friends = player:GetAttribute("FriendsHere")
	if typeof(friends) == "number" and friends > 0 then
		multiplier *= 1 + Config.FRIEND_BONUS * math.min(friends, Config.FRIEND_BONUS_MAX)
	end
	return multiplier
end

-- The color that represents an item in the feed: its rarity color, or the egg's tier color.
function Plots.colorOf(placed: Placed): Color3
	local egg = placed.egg
	if egg then
		-- Use the brighter of the egg's two colors, lifted toward white so it reads on the dark feed.
		local function brightness(c: Color3): number
			return c.R + c.G + c.B
		end
		local base = if brightness(egg.spotColor) > brightness(egg.shellColor) then egg.spotColor else egg.shellColor
		return base:Lerp(Color3.new(1, 1, 1), 0.3)
	elseif placed.def then
		return Catalog.rarity(placed.def.rarity).color
	end
	return Color3.new(1, 1, 1)
end

-- How an item reads in the feed, e.g. "🥚 Golden Egg" or "Gelatone Vulcanone".
function Plots.labelOf(placed: Placed): string
	if placed.kind == "egg" then
		return "🥚 " .. placed.name
	end
	local _, label = BrainrotModel.mutationInfo(placed.mutation)
	return if label then `{label} {placed.name}` else placed.name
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

-- Locks a base right away for a few seconds (after it's been stolen from), ignoring the cooldown.
-- Never shortens a longer lock that's already on.
function Plots.autoLock(plot: PlotState, seconds: number)
	local untilTime = os.clock() + seconds
	if untilTime > plot.lockedUntil then
		plot.lockedUntil = untilTime
	end
	plot.lockReadyAt = math.max(plot.lockReadyAt, plot.lockedUntil)
	applyLockVisuals(plot)
	updateLabels(plot)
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

-- Rebirth: removes everything on the base except 🛡️ Protected (Robux-bought) items, and empties the vault.
function Plots.clearForRebirth(plot: PlotState)
	for _, placed in plot.slots do
		if not placed.protected then
			Plots.remove(placed)
		end
	end
	plot.vault = 0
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

function Plots.all(): { PlotState }
	return plots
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
	if plot.slots[placed.pad] ~= placed or placed.carrier ~= nil or placed.hatching then
		return
	end
	if not Plots.withinReach(player, placed.built.body) then
		return
	end

	if player == plot.owner then
		Plots.remove(placed)
		Data.addCash(player, placed.sellValue)
		Remotes.notify(player, `Sold {placed.name} for {Format.cash(placed.sellValue)}`, "good")
	elseif stealHandler then
		stealHandler(player, placed)
	end
end

local function resolvePad(plot: PlotState, padIndex: number?): number?
	local pad = padIndex or Plots.freePad(plot)
	local padPart: BasePart? = if pad then plot.geo.pads[pad] else nil
	if pad == nil or plot.slots[pad] ~= nil or padPart == nil then
		return nil
	end
	return pad
end

local function newPrompt(objectText: string, sellValue: number, parent: BasePart): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Steal!"
	prompt.ObjectText = objectText
	prompt.HoldDuration = Config.STEAL_HOLD_SECONDS
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("SellText", Format.cash(sellValue))
	CollectionService:AddTag(prompt, Plots.PROMPT_TAG)
	prompt.Parent = parent
	return prompt
end

local function register(placed: Placed)
	if placed.protected then
		-- 🛡️ on the name tag, and the client hides the steal prompt.
		placed.prompt:SetAttribute("Protected", true)
		local info = placed.built.root:FindFirstChild("Info")
		local content = info and info:FindFirstChild("Content")
		if content then
			for _, child in content:GetChildren() do
				if child:IsA("TextLabel") and child.LayoutOrder == 1 then
					child.Text = "🛡️ " .. child.Text
				end
			end
		end
	end
	placed.plot.slots[placed.pad] = placed
	syncPrompt(placed)
	placed.prompt.Triggered:Connect(function(player)
		onPromptTriggered(player, placed)
	end)
	placed.built.model.Parent = placed.plot.geo.model
end

local function updateTimer(placed: Placed)
	local label = placed.timerLabel
	if label then
		label.Text = "🐣 Hatching " .. Format.duration(placed.remaining)
	end
end

-- Puts a new brainrot on a pad (the first free one if no pad is given). Returns nil if it doesn't fit.
function Plots.place(
	plot: PlotState,
	def: Catalog.BrainrotDef,
	padIndex: number?,
	protected: boolean?,
	mutation: string?
): Placed?
	local pad = resolvePad(plot, padIndex)
	if pad == nil then
		return nil
	end
	local multiplier = BrainrotModel.mutationInfo(mutation)
	local built = BrainrotModel.build(def, mutation)
	BrainrotModel.placeOn(built, BrainrotModel.padTop(plot.geo.pads[pad]))
	built.model:SetAttribute("Income", def.income * multiplier) -- the client floats "+$" numbers from this
	local sellValue = sellPrice(def.price * multiplier)
	local placed: Placed = {
		kind = "brainrot",
		name = def.name,
		income = def.income * multiplier,
		sellValue = sellValue,
		def = def,
		egg = nil,
		remaining = 0,
		timerLabel = nil,
		built = built,
		prompt = newPrompt(def.name, sellValue, built.body),
		plot = plot,
		pad = pad,
		carrier = nil,
		hatching = false,
		protected = protected == true,
		mutation = mutation,
	}
	register(placed)
	return placed
end

-- Puts an egg on a pad to incubate. `remaining` restores a saved or stolen egg's timer.
function Plots.placeEgg(
	plot: PlotState,
	egg: Eggs.EggDef,
	padIndex: number?,
	remaining: number?,
	protected: boolean?
): Placed?
	local pad = resolvePad(plot, padIndex)
	if pad == nil then
		return nil
	end
	-- Studio-only test hook: workspace attribute DebugHatchSeconds shortens new eggs' incubation.
	local debugSeconds = workspace:GetAttribute("DebugHatchSeconds")
	if remaining == nil and RunService:IsStudio() and typeof(debugSeconds) == "number" then
		remaining = debugSeconds
	end
	local built, timerLabel = EggModel.build(egg)
	BrainrotModel.placeOn(built, BrainrotModel.padTop(plot.geo.pads[pad]))
	timerLabel.Visible = true
	local sellValue = sellPrice(egg.price)
	local placed: Placed = {
		kind = "egg",
		name = egg.name,
		income = 0,
		sellValue = sellValue,
		def = nil,
		egg = egg,
		remaining = math.clamp(remaining or egg.incubate, 0, egg.incubate),
		timerLabel = timerLabel,
		built = built,
		prompt = newPrompt(egg.name, sellValue, built.body),
		plot = plot,
		pad = pad,
		carrier = nil,
		hatching = false,
		protected = protected == true,
		mutation = nil,
	}
	updateTimer(placed)
	register(placed)
	return placed
end

-- Replaces an egg with the brainrot it hatches into, on the same pad.
local function rarityRank(name: string): number
	for i, info in Catalog.RARITIES do
		if info.name == name then
			return i
		end
	end
	return 0
end

-- "a RARE" but "an EPIC" / "an EXOTIC".
local function article(word: string): string
	return if string.find(word, "^[AEIOUaeiou]") then "an" else "a"
end

local hatch: (placed: Placed) -> ()

-- Starts the reveal: everyone nearby sees the egg wobble and crack, then it hatches for real.
local function startHatch(placed: Placed)
	placed.hatching = true
	placed.prompt:SetAttribute("Hatching", true)
	Remotes.fxAll({ kind = "hatchStart", model = placed.built.model })
	task.delay(Config.HATCH_REVEAL_SECONDS, function()
		-- Still on its pad? (Its owner may have left during the reveal.)
		if placed.plot.slots[placed.pad] == placed then
			hatch(placed)
		end
	end)
end

function hatch(placed: Placed)
	local egg = placed.egg
	if egg == nil then
		return
	end
	local plot, pad = placed.plot, placed.pad
	local def = Eggs.rollHatch(egg, rng)
	-- Lucky Boost (Robux, guaranteed boost): the owner's eggs roll twice and keep the rarer result.
	local luckyOwner = plot.owner
	if luckyOwner and Data.luckyUntil(luckyOwner) > os.time() and not egg.guarantee then
		local second = Eggs.rollHatch(egg, rng)
		if rarityRank(second.rarity) > rarityRank(def.rarity) then
			def = second
		end
	end
	Plots.remove(placed)
	-- Shiny mutation roll (or a Studio-only forced one for testing).
	local mutation: string? = nil
	local forced = workspace:GetAttribute("ForceMutation")
	if RunService:IsStudio() and typeof(forced) == "string" then
		workspace:SetAttribute("ForceMutation", nil)
		mutation = forced
	else
		for _, info in Config.MUTATIONS do
			if rng:NextNumber() < info.chance then
				mutation = info.id
				break
			end
		end
	end
	local hatched = Plots.place(plot, def, pad, placed.protected, mutation)
	if hatched and mutation then
		local _, label = BrainrotModel.mutationInfo(mutation)
		local shiny = Color3.fromRGB(255, 200, 40)
		if plot.owner and label then
			Remotes.fx(plot.owner, { kind = "banner", text = `{label}!`, color = shiny })
			Remotes.feed(
				`{Remotes.escape(plot.owner.DisplayName)} hatched a {Remotes.colored(`{label} {def.name}`, shiny)}!`
			)
		end
	end

	local owner = plot.owner
	local rarity = Catalog.rarity(def.rarity)
	local big = def.rarity == "Epic" or rarity.announce
	Signals.hatched:Fire(owner, def.id, egg.id)
	if hatched then
		Remotes.fxAll({
			kind = "hatchPop",
			model = hatched.built.model,
			color = rarity.color,
			size = rarity.scale,
			big = big,
		})
	end
	if owner then
		Remotes.fx(owner, { kind = "punch", strength = if big then 8 else 3 })
		if rarity.announce then
			-- Legendary and up: the whole server hears about it.
			local line = `{string.upper(def.rarity)} {def.name}`
			Remotes.feed(
				`{Remotes.escape(owner.DisplayName)} hatched {article(def.rarity)} {Remotes.colored(line, rarity.color)}!`
			)
			Remotes.fxAll({
				kind = "banner",
				text = `{owner.DisplayName} hatched {article(def.rarity)} {string.upper(def.rarity)}!`,
				color = rarity.color,
			})
		end
		if big and not rarity.announce then
			Remotes.fx(owner, { kind = "banner", text = `{string.upper(def.rarity)} HATCH!`, color = rarity.color })
		end
		Remotes.notify(
			owner,
			`Your {egg.name} hatched {article(def.rarity)} {string.upper(def.rarity)} {def.name}!`,
			if big then "rare" else "good"
		)
	end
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

-- Moves an egg or brainrot from its current base to another one. Eggs keep their timer.
-- Returns nil if the target base is full.
function Plots.transfer(placed: Placed, target: PlotState): Placed?
	if Plots.freePad(target) == nil then
		return nil
	end
	Plots.remove(placed)
	if placed.egg then
		return Plots.placeEgg(target, placed.egg, nil, placed.remaining, placed.protected)
	elseif placed.def then
		return Plots.place(target, placed.def, nil, placed.protected, placed.mutation)
	end
	return nil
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
				if entry.kind == "egg" then
					local egg = Eggs.get(entry.id)
					if egg then
						Plots.placeEgg(plot, egg, entry.pad, entry.remaining, entry.protected)
					end
				else
					local def = Catalog.get(entry.id)
					if def then
						Plots.place(plot, def, entry.pad, entry.protected, entry.mutation)
					end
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
	local brainrots: { Data.SavedItem } = {}
	if plot then
		for pad, placed in plot.slots do
			if placed.egg then
				table.insert(brainrots, {
					id = placed.egg.id,
					pad = pad,
					kind = "egg",
					remaining = math.ceil(placed.remaining),
					protected = if placed.protected then true else nil,
				})
			elseif placed.def then
				table.insert(brainrots, {
					id = placed.def.id,
					pad = pad,
					kind = "brainrot",
					remaining = nil,
					protected = if placed.protected then true else nil,
					mutation = placed.mutation,
				})
			end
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
		Remotes.fx(player, { kind = "coins", position = geo.collectPad.Position, amount = amount })
		updateLabels(plot)
		Signals.collected:Fire(player, amount)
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
		Remotes.fx(player, { kind = "sound", text = "lock" })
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
			local tickStarted = os.clock()
			for _, plot in plots do
				local owner = plot.owner
				if owner then
					local income = math.floor(Plots.incomeOf(plot) * Plots.incomeMultiplier(owner))
					plot.vault += if EventState.is("double") then income * 2 else income
					owner:SetAttribute("Income", income)
				end
				if owner or plot.bot then
					if Plots.isLocked(plot) ~= plot.lockShown then
						applyLockVisuals(plot)
					end
					updateLabels(plot)

					-- Incubate eggs (carried eggs are paused) and hatch the finished ones.
					local ready: { Placed } = {}
					local rate = if plot.bot then 1 / Config.BOT_INCUBATE_SLOWDOWN else 1
					for _, placed in plot.slots do
						if placed.kind == "egg" and placed.carrier == nil then
							placed.remaining = math.max(0, placed.remaining - rate)
							updateTimer(placed)
							if placed.remaining <= 0 and not placed.hatching then
								table.insert(ready, placed)
							end
						end
					end
					for _, placed in ready do
						startHatch(placed)
					end
				end
			end
			lastTickMs = (os.clock() - tickStarted) * 1000
		end
	end)
end

-- How long the last once-a-second base update took (for Diagnostics).
function Plots.tickMs(): number
	return lastTickMs
end

return Plots
