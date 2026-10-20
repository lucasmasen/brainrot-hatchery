--!strict
-- The Merge Machine (under the right leaderboard, mirroring the Brawl arena on the left). Use it and a panel
-- lists every brainrot you have 3+ of; merging takes 3 copies and gives 1 random brainrot of the next rarity up,
-- with a big reveal. It turns spare Commons into something better. 🛡️ Protected (Robux-bought) and carried or
-- hatching brainrots are never merged, and Exotics can't go higher.
-- The panel reads the "MergeOptions" player attribute (JSON); merging goes through the Merge remote, which is
-- checked here (in reach of the machine, still 3 mergeable copies, rate-limited).

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Badges = require(script.Parent.Badges)
local Analytics = require(script.Parent.Analytics)
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Plots = require(script.Parent.Plots)
local Remotes = require(script.Parent.Remotes)

local POSITION = Vector3.new(133, 0, 0)
local COPIES = 3
local MIN_INTERVAL = 0.5
local PURPLE = Color3.fromRGB(180, 92, 255)

local Merge = {}

local rng = Random.new()
local machine: BasePart
local lastMerge: { [Player]: number } = {}

local function nextRarity(rarity: string): string?
	for i, info in Catalog.RARITIES do
		if info.name == rarity then
			local following = Catalog.RARITIES[i + 1]
			return if following then following.name else nil
		end
	end
	return nil
end

-- The player's mergeable brainrots, grouped by id.
local function groups(player: Player): { [string]: { Plots.Placed } }
	local plot = Plots.get(player)
	local byId: { [string]: { Plots.Placed } } = {}
	if not plot then
		return byId
	end
	for _, placed in plot.slots do
		local def = placed.def
		if
			placed.kind == "brainrot"
			and def
			and not placed.protected
			and placed.carrier == nil
			and not placed.hatching
			and nextRarity(def.rarity) ~= nil
		then
			local list = byId[def.id] or {}
			table.insert(list, placed)
			byId[def.id] = list
		end
	end
	return byId
end

local function publish(player: Player)
	local options = {}
	for id, list in groups(player) do
		local def = Catalog.get(id)
		if def and #list >= COPIES then
			table.insert(options, {
				id = id,
				name = def.name,
				count = #list,
				rarity = def.rarity,
				nextRarity = nextRarity(def.rarity),
			})
		end
	end
	table.sort(options, function(a, b)
		return a.name < b.name
	end)
	player:SetAttribute("MergeOptions", HttpService:JSONEncode({ options = options, at = os.clock() }))
end

local function merge(player: Player, id: unknown)
	local now = os.clock()
	if typeof(id) ~= "string" or now - (lastMerge[player] or 0) < MIN_INTERVAL then
		return
	end
	lastMerge[player] = now
	if not Plots.withinReach(player, machine) then
		return
	end
	local plot = Plots.get(player)
	local list = groups(player)[id]
	local def = Catalog.get(id)
	local target = def and nextRarity(def.rarity)
	if not plot or not list or #list < COPIES or not def or not target then
		return
	end
	local result = Catalog.randomOfRarity(target :: Catalog.RarityName, rng)
	if not result then
		return
	end

	-- Cheapest copies go in (mutated ones are worth more, so they're used last).
	table.sort(list, function(a, b)
		return a.income < b.income
	end)
	local pad = list[1].pad
	for i = 1, COPIES do
		Plots.remove(list[i])
	end
	local placed = Plots.place(plot, result, pad)
	local color = Catalog.rarity(result.rarity).color
	Remotes.fxAll({ kind = "burst", position = machine.Position + Vector3.new(0, 6, 0), color = color, size = 1.6 })
	if placed then
		Remotes.fx(player, { kind = "hatchPop", model = placed.built.model, color = color, size = 1.2, big = true })
	end
	Remotes.fx(player, {
		kind = "banner",
		text = `MERGED! → {string.upper(result.rarity)} {result.name}`,
		color = color,
	})
	Remotes.fx(player, { kind = "punch", strength = 6 })
	Remotes.fx(player, { kind = "sound", text = "pop", size = 1.2 })
	Analytics.event(player, "Merge", nil, { from = def.rarity, to = result.rarity })
	Badges.award(player, "first_merge")
	Remotes.feed(
		`🔀 {Remotes.escape(player.DisplayName)} merged 3 {Remotes.escape(def.name)} into {Remotes.colored(
			result.name,
			color
		)}!`
	)
	publish(player)
end

local function part(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, neon: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function build(parent: Instance)
	local model = Instance.new("Model")
	model.Name = "MergeMachine"
	local base = CFrame.new(POSITION)
	machine = part(model, "Body", Vector3.new(10, 8, 8), base * CFrame.new(0, 4, 0), Color3.fromRGB(60, 40, 110))
	part(model, "Trim", Vector3.new(10.4, 0.6, 8.4), base * CFrame.new(0, 8.1, 0), PURPLE, true)
	part(model, "Window", Vector3.new(0.3, 3, 4), base * CFrame.new(-5.05, 4.5, 0), Color3.fromRGB(120, 230, 255), true)
	-- Three funnels on top (3 in → 1 out) and a spinning gem.
	for i = -1, 1 do
		local funnel = part(
			model,
			"Funnel",
			Vector3.new(2.6, 2, 2.6),
			base * CFrame.new(0, 9.5, i * 3) * CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(255, 194, 51),
			true
		)
		funnel.Shape = Enum.PartType.Cylinder
	end
	local gem = part(
		model,
		"Gem",
		Vector3.new(2.4, 2.4, 2.4),
		base * CFrame.new(0, 13, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)),
		Color3.fromRGB(255, 120, 230),
		true
	)
	gem.CanCollide = false
	gem:SetAttribute("Speed", 2.5)
	gem:SetAttribute("Bob", 0.6)
	CollectionService:AddTag(gem, "Spinner")
	CollectionService:AddTag(gem, "RainbowPart")

	local anchor = part(model, "LabelAnchor", Vector3.one * 0.2, base * CFrame.new(0, 17, 0), Color3.new(1, 1, 1))
	anchor.Transparency = 1
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(18, 4)
	gui.MaxDistance = 140
	gui.LightInfluence = 0
	gui.Adornee = anchor
	for i, line in { "🔀 MERGE MACHINE", "3 of the same → 1 rarer brainrot" } do
		local label = Instance.new("TextLabel")
		label.Position = UDim2.fromScale(0, if i == 1 then 0 else 0.58)
		label.Size = UDim2.fromScale(1, if i == 1 then 0.55 else 0.42)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextStrokeTransparency = 0
		label.TextColor3 = if i == 1 then PURPLE else Color3.new(1, 1, 1)
		label.Text = line
		label.Parent = gui
	end
	gui.Parent = anchor

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Merge"
	prompt.ObjectText = "🔀 Merge Machine"
	prompt.HoldDuration = 0.2
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = machine
	prompt.Triggered:Connect(function(player)
		if Plots.get(player) then
			publish(player)
		end
	end)

	model.Parent = parent
end

function Merge.init(parent: Instance)
	build(parent)
	Remotes.merge.OnServerEvent:Connect(merge)
	Players.PlayerRemoving:Connect(function(player)
		lastMerge[player] = nil
	end)
end

return Merge
