--!strict
-- Brainrot Brawl (Lucas's idea). Step on the red or blue pad under the left leaderboard and your 3 best
-- brainrots fight as holograms: copies, so your real ones never leave your base. If nobody takes the other pad
-- within a few seconds, a bot team steps in. The fight is a fast auto-battle (lunges, damage numbers, HP bars,
-- crits) where the stronger team usually wins but upsets happen.
-- No wagering, on purpose: nobody can lose a brainrot or cash. The winner gets cash and 🏆 trophies, and the
-- loser gets a small consolation. (Betting items that trace back to Robux counts as gambling under Roblox
-- rules, and losing your brainrots breaks the "big wins, small losses" pillar.)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BrainrotModel = require(ReplicatedStorage.Shared.BrainrotModel)
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Config = require(ReplicatedStorage.Shared.Config)
local Data = require(script.Parent.Data)
local Format = require(ReplicatedStorage.Shared.Format)
local Plots = require(script.Parent.Plots)
local Remotes = require(script.Parent.Remotes)
local Signals = require(script.Parent.Signals)

local CENTER = Vector3.new(-133, 0, 0) -- in front of the left leaderboard, past the end of the belt
local ARENA_RADIUS = 16
local PAD_OFFSET: { [string]: Vector3 } = { red = Vector3.new(12, 0, -17), blue = Vector3.new(12, 0, 17) }
local TEAM_COLORS: { [string]: Color3 } = { red = Color3.fromRGB(255, 70, 100), blue = Color3.fromRGB(63, 169, 255) }
local GOLD = Color3.fromRGB(255, 194, 51)
local FIGHTER_SPACING = 5
local TEAM_GAP = 3.5 -- distance from the middle line to each team's first fighter
local HOLOGRAM_HEIGHT = 4.5
local NOTICE_COOLDOWN = 3
local BOT_NAMES = { "Bot Bruiser", "Bot Bonko", "Bot Wobble", "Bot Smashini", "Bot Tumbles" }

type TeamColor = "red" | "blue"
type Fighter = {
	def: Catalog.BrainrotDef,
	model: Model,
	root: BasePart,
	hp: number,
	maxHp: number,
	strength: number,
	scale: number, -- bots fight at a handicap
	fill: Frame,
}
type Side = {
	color: TeamColor,
	player: Player?,
	name: string,
	fighters: { Fighter },
	income: number, -- the player's income at the start (for rewards)
}

local Brawl = {}

local rng = Random.new()
local folder: Folder
local statusLabel: TextLabel
local pads: { [string]: BasePart } = {}
local COLORS = { "red", "blue" }
local redPlayer: Player? = nil -- who's standing on each pad, waiting to fight
local bluePlayer: Player? = nil
local state: "idle" | "waiting" | "fighting" = "idle"
local startAt = 0
local cooldownUntil: { [Player]: number } = {}
local lastNotice: { [Player]: number } = {}
local needsStepOff: { [Player]: boolean } = {} -- after a brawl, step off and back on to go again (no AFK farming)

local function getSlot(color: string): Player?
	return if color == "red" then redPlayer else bluePlayer
end

local function setSlot(color: string, player: Player?)
	if color == "red" then
		redPlayer = player
	else
		bluePlayer = player
	end
end

local function notifyOnce(player: Player, text: string)
	local now = os.clock()
	if now - (lastNotice[player] or 0) < NOTICE_COOLDOWN then
		return
	end
	lastNotice[player] = now
	Remotes.notify(player, text, "info")
end

local function part(name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = folder
	return p
end

local function textLabel(parent: Instance, props: { [string]: any }): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.Text = ""
	for key, value in props do
		(label :: any)[key] = value
	end
	label.Parent = parent
	return label
end

-- A billboard on an invisible anchor at `position` (studs-sized, so it shrinks with distance).
local function sign(position: Vector3, size: Vector2): BillboardGui
	local anchor = part("SignAnchor", Vector3.one * 0.2, CFrame.new(position), Color3.new(1, 1, 1))
	anchor.Transparency = 1
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(size.X, size.Y)
	gui.MaxDistance = 140
	gui.LightInfluence = 0
	gui.Adornee = anchor
	gui.Parent = anchor
	return gui
end

-- Arena -------------------------------------------------------------------------------------------------

local function buildArena(parent: Instance)
	folder = Instance.new("Folder")
	folder.Name = "Brawl"
	folder.Parent = parent

	local upright = CFrame.Angles(0, 0, math.rad(90)) -- cylinders run along X
	part(
		"Rim",
		Vector3.new(0.8, ARENA_RADIUS * 2 + 2, ARENA_RADIUS * 2 + 2),
		CFrame.new(CENTER + Vector3.new(0, 0.4, 0)) * upright,
		Color3.fromRGB(180, 92, 255),
		Enum.Material.Neon
	).Shape =
		Enum.PartType.Cylinder
	part(
		"Floor",
		Vector3.new(1, ARENA_RADIUS * 2, ARENA_RADIUS * 2),
		CFrame.new(CENTER + Vector3.new(0, 0.5, 0)) * upright,
		Color3.fromRGB(45, 30, 80)
	).Shape =
		Enum.PartType.Cylinder
	-- A neon line down the middle splits the two sides.
	part(
		"Midline",
		Vector3.new(ARENA_RADIUS * 2 - 2, 0.1, 0.5),
		CFrame.new(CENTER + Vector3.new(0, 1.05, 0)),
		Color3.fromRGB(255, 230, 60),
		Enum.Material.Neon
	).CanCollide =
		false

	for _, team in COLORS do
		local offset = PAD_OFFSET[team]
		local pad = part(
			if team == "red" then "RedPad" else "BluePad",
			Vector3.new(9, 0.6, 9),
			CFrame.new(CENTER + offset + Vector3.new(0, 0.3, 0)),
			TEAM_COLORS[team],
			Enum.Material.Neon
		)
		pads[team] = pad
		local gui = sign(pad.Position + Vector3.new(0, 4.5, 0), Vector2.new(10, 2.5))
		textLabel(gui, {
			Size = UDim2.fromScale(1, 1),
			Text = if team == "red" then "🔴 STAND HERE TO BRAWL" else "🔵 STAND HERE TO BRAWL",
			TextColor3 = TEAM_COLORS[team],
		})
	end

	local status = sign(CENTER + Vector3.new(0, 10, 0), Vector2.new(22, 5))
	textLabel(status, {
		Size = UDim2.fromScale(1, 0.55),
		Text = "⚔️ BRAINROT BRAWL",
		TextColor3 = GOLD,
	})
	statusLabel = textLabel(status, {
		Position = UDim2.fromScale(0, 0.58),
		Size = UDim2.fromScale(1, 0.42),
	})
end

-- Teams -------------------------------------------------------------------------------------------------

local function strengthOf(income: number): number
	-- 1/s -> 0.3, 100/s -> 2, 10K/s -> 4, 100K/s -> 5: rarer is stronger, but not by a mile.
	return math.log10(math.max(income, 1) + 1)
end

type Pick = { def: Catalog.BrainrotDef, mutation: string?, income: number, scale: number }

-- The player's best brainrots (by income), up to the team size.
local function bestOf(player: Player): { Pick }
	local plot = Plots.get(player)
	local picks: { Pick } = {}
	if not plot then
		return picks
	end
	for _, placed in plot.slots do
		local def = placed.def
		if placed.kind == "brainrot" and def and placed.carrier == nil then
			table.insert(picks, { def = def, mutation = placed.mutation, income = placed.income, scale = 1 })
		end
	end
	table.sort(picks, function(a, b)
		return a.income > b.income
	end)
	while #picks > Config.BRAWL_TEAM_SIZE do
		table.remove(picks)
	end
	return picks
end

-- A bot team that mirrors the opponent: same rarities, never stronger, and a flat handicap on health and
-- damage, so solo players usually (not always) win.
local function botTeamFor(opponent: { Pick }): { Pick }
	local picks: { Pick } = {}
	for _, pick in opponent do
		local def = Catalog.randomOfRarity(pick.def.rarity, rng) or pick.def
		table.insert(picks, {
			def = def,
			mutation = nil,
			income = math.min(def.income, pick.income),
			scale = Config.BRAWL_BOT_HANDICAP,
		})
	end
	return picks
end

local function spawnFighter(pick: Pick, color: TeamColor, index: number): Fighter
	local built = BrainrotModel.build(pick.def, pick.mutation)
	for _, item in built.model:GetDescendants() do
		if item:IsA("BillboardGui") then
			item:Destroy()
		end
	end
	-- Both teams stand in one line across the arena (as seen from the belt, where people watch from):
	-- red on one side, blue on the other, facing each other.
	local distance = TEAM_GAP + (index - 1) * FIGHTER_SPACING
	local position = CENTER + Vector3.new(0, 1, if color == "red" then -distance else distance)
	local facing = if color == "red" then Vector3.zAxis else -Vector3.zAxis
	-- Holograms are all about the same size (rare ones are built much bigger), so teams fit and read well.
	local _, natural = built.model:GetBoundingBox()
	built.model:ScaleTo(math.clamp(HOLOGRAM_HEIGHT / natural.Y, 0.35, 1.2))
	BrainrotModel.placeOn(built, CFrame.lookAt(position, position + facing))

	-- Hologram look: a team-colored glow and outline.
	local glow = Instance.new("Highlight")
	glow.FillColor = TEAM_COLORS[color]
	glow.FillTransparency = 0.85
	glow.OutlineColor = TEAM_COLORS[color]
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.Parent = built.model

	local _, size = built.model:GetBoundingBox()
	local bar = Instance.new("BillboardGui")
	bar.Size = UDim2.fromOffset(130, 38)
	bar.StudsOffsetWorldSpace = Vector3.new(0, size.Y + 1, 0)
	bar.MaxDistance = 120
	bar.LightInfluence = 0
	bar.Adornee = built.root
	textLabel(bar, { Size = UDim2.new(1, 0, 0, 18), Text = pick.def.name, TextColor3 = TEAM_COLORS[color] })
	local back = Instance.new("Frame")
	back.Position = UDim2.fromOffset(10, 22)
	back.Size = UDim2.new(1, -20, 0, 12)
	back.BackgroundColor3 = Color3.fromRGB(30, 20, 50)
	back.BorderSizePixel = 0
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(75, 227, 107)
	fill.BorderSizePixel = 0
	fill.Parent = back
	back.Parent = bar
	bar.Parent = built.root

	built.model.Name = `{color}_{pick.def.id}`
	built.model.Parent = folder

	local strength = strengthOf(pick.income)
	local maxHp = math.floor((Config.BRAWL_HP_BASE + strength * Config.BRAWL_HP_PER_STRENGTH) * pick.scale)
	return {
		def = pick.def,
		model = built.model,
		root = built.root,
		hp = maxHp,
		maxHp = maxHp,
		strength = strength,
		scale = pick.scale,
		fill = fill,
	}
end

local function makeSide(color: TeamColor, player: Player?, name: string, picks: { Pick }, income: number): Side
	local fighters = {}
	for i, pick in picks do
		table.insert(fighters, spawnFighter(pick, color, i))
	end
	return { color = color, player = player, name = name, fighters = fighters, income = income }
end

-- Fighting ----------------------------------------------------------------------------------------------

local function alive(side: Side): { Fighter }
	local list = {}
	for _, fighter in side.fighters do
		if fighter.hp > 0 then
			table.insert(list, fighter)
		end
	end
	return list
end

local function healthShare(side: Side): number
	local total, max = 0, 0
	for _, fighter in side.fighters do
		total += math.max(0, fighter.hp)
		max += fighter.maxHp
	end
	return if max > 0 then total / max else 0
end

local function toPlayers(sides: { Side }, payload: { [string]: any })
	for _, side in sides do
		local player = side.player
		if player and player.Parent then
			Remotes.fx(player, payload)
		end
	end
end

local function strike(attacker: Fighter, target: Fighter, attackerSide: Side, sides: { Side })
	-- Lunge at the target and spring back.
	local toward = (target.root.Position - attacker.root.Position) * Vector3.new(1, 0, 1)
	if toward.Magnitude > 0.1 then
		TweenService:Create(
			attacker.root,
			TweenInfo.new(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true),
			{ CFrame = attacker.root.CFrame + toward.Unit * 3 }
		):Play()
	end
	local crit = rng:NextNumber() < Config.BRAWL_CRIT_CHANCE
	local spread = Config.BRAWL_DAMAGE_SPREAD
	local damage = math.floor(
		(Config.BRAWL_DAMAGE_BASE + attacker.strength * Config.BRAWL_DAMAGE_PER_STRENGTH)
			* attacker.scale
			* rng:NextNumber(1 - spread, 1 + spread)
			* (if crit then Config.BRAWL_CRIT_MULTIPLIER else 1)
	)
	target.hp -= damage
	target.fill.Size = UDim2.fromScale(math.clamp(target.hp / target.maxHp, 0, 1), 1)
	target.fill.BackgroundColor3 = if target.hp / target.maxHp > 0.35
		then Color3.fromRGB(75, 227, 107)
		else Color3.fromRGB(255, 80, 80)

	local above = target.root.Position + Vector3.new(0, 3, 0)
	Remotes.fxAll({ kind = "burst", position = above, color = TEAM_COLORS[attackerSide.color], size = 0.7 })
	Remotes.fxAll({
		kind = "text",
		position = above,
		text = if crit then `CRIT! -{damage}` else `-{damage}`,
		color = if crit then GOLD else Color3.new(1, 1, 1),
	})
	toPlayers(sides, { kind = "sound", text = "hit", size = if crit then 1.3 else 1 })

	if target.hp <= 0 then
		Remotes.fxAll({ kind = "burst", position = above, color = GOLD, size = 1.4 })
		Remotes.fxAll({ kind = "text", position = above + Vector3.new(0, 2, 0), text = "BONKED OUT!", color = GOLD })
		toPlayers(sides, { kind = "sound", text = "pop" })
		local model = target.model
		task.delay(0.15, function()
			model:Destroy()
		end)
	end
end

local function reward(side: Side, won: boolean, versusPlayer: boolean)
	local player = side.player
	if not player or not player.Parent or not Data.isLoaded(player) then
		return
	end
	local seconds = if versusPlayer then Config.BRAWL_WIN_SECONDS_PVP else Config.BRAWL_WIN_SECONDS_BOT
	local full = math.max(Config.BRAWL_MIN_REWARD, math.floor(side.income * seconds))
	if won then
		local trophies = if versusPlayer then Config.BRAWL_TROPHIES_PVP else Config.BRAWL_TROPHIES_BOT
		Data.addCash(player, full)
		Data.addTrophies(player, trophies)
		Remotes.fx(player, { kind = "banner", text = `VICTORY! 🏆+{trophies}  +{Format.cash(full)}`, color = GOLD })
		Remotes.fx(player, { kind = "punch", strength = 7 })
		Remotes.fx(player, { kind = "sound", text = "stole" })
	else
		local consolation = math.floor(full * Config.BRAWL_CONSOLATION)
		Data.addCash(player, consolation)
		Remotes.fx(
			player,
			{ kind = "banner", text = `SO CLOSE! GG +{Format.cash(consolation)}`, color = Color3.fromRGB(180, 92, 255) }
		)
	end
	cooldownUntil[player] = os.clock() + Config.BRAWL_COOLDOWN
	needsStepOff[player] = true
	Signals.brawled:Fire(player, won)
end

local function incomeOf(player: Player): number
	local value = player:GetAttribute("Income")
	return if typeof(value) == "number" then value else 0
end

local function fight()
	state = "fighting"
	local red, blue = redPlayer, bluePlayer
	redPlayer, bluePlayer = nil, nil

	local sides: { Side } = {}
	local redPicks = if red then bestOf(red) else {}
	local bluePicks = if blue then bestOf(blue) else {}
	if red and blue and #redPicks > 0 and #bluePicks > 0 then
		table.insert(sides, makeSide("red", red, red.DisplayName, redPicks, incomeOf(red)))
		table.insert(sides, makeSide("blue", blue, blue.DisplayName, bluePicks, incomeOf(blue)))
	else
		-- Whoever is there fights a bot team on the other side.
		local player = red or blue
		local picks = if red then redPicks else bluePicks
		if not player or #picks == 0 then
			state = "idle"
			return
		end
		local color: TeamColor = if red then "red" else "blue"
		local other: TeamColor = if red then "blue" else "red"
		table.insert(sides, makeSide(color, player, player.DisplayName, picks, incomeOf(player)))
		table.insert(sides, makeSide(other, nil, BOT_NAMES[rng:NextInteger(1, #BOT_NAMES)], botTeamFor(picks), 0))
	end
	local versusPlayer = sides[1].player ~= nil and sides[2].player ~= nil
	statusLabel.Text = `{sides[1].name} vs {sides[2].name}`
	for _, side in sides do
		local player = side.player
		if player and player.Parent then
			Remotes.fx(player, { kind = "banner", text = "⚔️ BRAWL!", color = TEAM_COLORS[side.color] })
			Remotes.fx(player, { kind = "sound", text = "horn" })
		end
	end
	task.wait(1.2)

	local turn = rng:NextInteger(1, 2)
	local deadline = os.clock() + Config.BRAWL_MAX_SECONDS
	while #alive(sides[1]) > 0 and #alive(sides[2]) > 0 and os.clock() < deadline do
		local attackerSide = sides[turn]
		local defenderSide = sides[3 - turn]
		local attackers, targets = alive(attackerSide), alive(defenderSide)
		strike(attackers[rng:NextInteger(1, #attackers)], targets[rng:NextInteger(1, #targets)], attackerSide, sides)
		turn = 3 - turn
		task.wait(Config.BRAWL_TICK)
	end

	local winner = if #alive(sides[1]) == 0
		then sides[2]
		elseif #alive(sides[2]) == 0 then sides[1]
		elseif healthShare(sides[1]) >= healthShare(sides[2]) then sides[1]
		else sides[2]
	local loser = if winner == sides[1] then sides[2] else sides[1]
	statusLabel.Text = `🏆 {winner.name} wins!`
	reward(winner, true, versusPlayer)
	reward(loser, false, versusPlayer)
	local winColor = TEAM_COLORS[winner.color]
	if versusPlayer then
		Remotes.feed(`⚔️ {Remotes.colored(winner.name, winColor)} beat {Remotes.escape(loser.name)} in the Brawl!`)
	elseif winner.player then
		Remotes.feed(`⚔️ {Remotes.colored(winner.name, winColor)} won a Brawl!`)
	end

	task.wait(2.5)
	for _, side in sides do
		for _, fighter in side.fighters do
			if fighter.model.Parent then
				fighter.model:Destroy()
			end
		end
	end
	state = "idle"
end

-- Pads --------------------------------------------------------------------------------------------------

local function slotOf(player: Player): TeamColor?
	if redPlayer == player then
		return "red"
	elseif bluePlayer == player then
		return "blue"
	end
	return nil
end

local function tryJoin(player: Player, color: string)
	if slotOf(player) or getSlot(color) ~= nil then
		return
	end
	if state == "fighting" then
		notifyOnce(player, "⚔️ A brawl is on! Hop on a pad when it's over.")
		return
	end
	local cooldown = (cooldownUntil[player] or 0) - os.clock()
	if cooldown > 0 then
		notifyOnce(player, `⚔️ Catch your breath! Next brawl in {math.ceil(cooldown)}s`)
		return
	end
	if player:GetAttribute("Carrying") ~= nil then
		notifyOnce(player, "Drop what you're carrying before you brawl!")
		return
	end
	if #bestOf(player) == 0 then
		notifyOnce(player, "⚔️ Hatch a brainrot first, then bring your team to brawl!")
		return
	end
	setSlot(color, player)
	Remotes.fx(player, { kind = "sound", text = "buy" })
	if redPlayer and bluePlayer then
		startAt = os.clock() + 2
		Remotes.notify(player, "⚔️ Challenger found! Get ready...", "rare")
	else
		state = "waiting"
		startAt = os.clock() + Config.BRAWL_WAIT_SECONDS
		Remotes.notify(player, "⚔️ You're in! Waiting for a challenger (or a bot team)...", "info")
	end
end

-- Which pad the player is standing on, if any. (Polled instead of using Touched, which only fires when
-- you first land on a pad and misses players who are already standing still on it.)
local function standingOn(player: Player): string?
	local root = Plots.rootPart(player)
	if not root then
		return nil
	end
	for _, color in COLORS do
		local pad = pads[color]
		local offset = pad.CFrame:PointToObjectSpace(root.Position)
		if
			math.abs(offset.X) <= pad.Size.X / 2 + 1
			and math.abs(offset.Z) <= pad.Size.Z / 2 + 1
			and offset.Y > -1
			and offset.Y < 7
		then
			return color
		end
	end
	return nil
end

function Brawl.init(parent: Instance)
	buildArena(parent)

	task.spawn(function()
		while true do
			task.wait(0.25)
			if state == "fighting" then
				continue
			end
			-- Players who walk off their pad before the fight starts give up their spot.
			for _, color in COLORS do
				local player = getSlot(color)
				if player and (not player.Parent or standingOn(player) ~= color) then
					setSlot(color, nil)
					if player.Parent then
						notifyOnce(player, "You left the brawl pad.")
					end
				end
			end
			-- Players standing on a free pad join it.
			for _, player in Players:GetPlayers() do
				local color = standingOn(player)
				if not color then
					needsStepOff[player] = nil
				elseif not needsStepOff[player] then
					tryJoin(player, color)
				end
			end
			if not redPlayer and not bluePlayer then
				state = "idle"
				statusLabel.Text = "Stand on a pad to fight with your best 3!"
			elseif os.clock() >= startAt then
				task.spawn(fight)
			else
				local waiting = redPlayer or bluePlayer
				statusLabel.Text = if redPlayer and bluePlayer
					then "Get ready..."
					else `{if waiting then waiting.DisplayName else "?"} wants to brawl! {math.ceil(
						startAt - os.clock()
					)}`
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		cooldownUntil[player] = nil
		lastNotice[player] = nil
		needsStepOff[player] = nil
	end)
end

return Brawl
