--!strict
-- Leaderboard and crown. Two big boards at the ends of the conveyor list the server's top earners by income
-- per second (players and bots). The richest real player wears a glowing 👑 crown with a "👑 #1" marker that
-- everyone can see from across the map, Fortnite-style "you're the target". The crown changes hands live: a
-- challenger has to earn strictly more than the holder to take it, so it doesn't flicker on ties.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = require(script.Parent.Data)
local Format = require(ReplicatedStorage.Shared.Format)
local Plots = require(script.Parent.Plots)
local Remotes = require(script.Parent.Remotes)

local GOLD = Color3.fromRGB(255, 194, 51)
local ROWS = 8
local BOARD_X = 132 -- just past each end of the conveyor
local BOARD_Y = 22 -- bottom edge above the belt's end caps, so they never hide the list
local BOARD_SIZE = Vector3.new(1, 18, 26)
local MEDALS = { "🥇", "🥈", "🥉" }

type Entry = { name: string, income: number, player: Player? }
type Row = { frame: Frame, rank: TextLabel, name: TextLabel, income: TextLabel }

local Leaderboard = {}

local boards: { { Row } } = {}
local holder: Player? = nil

local function label(parent: Instance, props: { [string]: any }): TextLabel
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = Color3.new(1, 1, 1)
	for key, value in props do
		(text :: any)[key] = value
	end
	text.Parent = parent
	return text
end

local function buildBoard(parent: Instance, position: Vector3, facing: Vector3): { Row }
	local board = Instance.new("Part")
	board.Name = "Leaderboard"
	board.Anchored = true
	board.Size = BOARD_SIZE
	board.CFrame = CFrame.lookAt(position, position + facing) * CFrame.Angles(0, math.rad(90), 0)
	board.Color = Color3.fromRGB(28, 20, 50)
	board.Material = Enum.Material.SmoothPlastic
	board.Parent = parent

	local trim = Instance.new("Part")
	trim.Name = "Trim"
	trim.Anchored = true
	trim.CanCollide = false
	trim.Size = BOARD_SIZE + Vector3.new(-0.4, 1, 1)
	trim.CFrame = board.CFrame * CFrame.new(-0.3, 0, 0)
	trim.Color = GOLD
	trim.Material = Enum.Material.Neon
	trim.Parent = parent

	-- The board's local +X faces the arena, so the gui goes on the Right face.
	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Right
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 30
	surface.LightInfluence = 0
	surface.Parent = board

	label(surface, {
		Position = UDim2.fromScale(0, 0.02),
		Size = UDim2.fromScale(1, 0.14),
		Text = "👑 TOP EARNERS",
		TextColor3 = GOLD,
	})
	local list = Instance.new("Frame")
	list.Position = UDim2.fromScale(0.04, 0.18)
	list.Size = UDim2.fromScale(0.92, 0.8)
	list.BackgroundTransparency = 1
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0.012, 0)
	layout.Parent = list
	list.Parent = surface

	local rows: { Row } = {}
	for i = 1, ROWS do
		local frame = Instance.new("Frame")
		frame.LayoutOrder = i
		frame.Size = UDim2.fromScale(1, 0.11)
		frame.BackgroundColor3 = Color3.fromRGB(50, 38, 88)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.25, 0)
		corner.Parent = frame
		local rank = label(frame, {
			Size = UDim2.fromScale(0.12, 1),
			Text = MEDALS[i] or `{i}.`,
		})
		local name = label(frame, {
			Position = UDim2.fromScale(0.13, 0.08),
			Size = UDim2.fromScale(0.55, 0.84),
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local income = label(frame, {
			Position = UDim2.fromScale(0.68, 0.08),
			Size = UDim2.fromScale(0.3, 0.84),
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = Color3.fromRGB(90, 255, 120),
		})
		frame.Parent = list
		table.insert(rows, { frame = frame, rank = rank, name = name, income = income })
	end
	return rows
end

-- Crown --------------------------------------------------------------------------------------------------

local function removeCrown(player: Player)
	local character = player.Character
	if character then
		for _, name in { "Crown", "CrownTag" } do
			local existing = character:FindFirstChild(name, true)
			if existing then
				existing:Destroy()
			end
		end
	end
end

local function weldPart(model: Model, head: BasePart, size: Vector3, offset: CFrame, shape: Enum.PartType?): Part
	local part = Instance.new("Part")
	part.Shape = shape or Enum.PartType.Block
	part.Size = size
	part.Color = GOLD
	part.Material = Enum.Material.Neon
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CFrame = head.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = head
	weld.Part1 = part
	weld.Parent = part
	part.Parent = model
	return part
end

local function giveCrown(player: Player)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if not character or not head or not head:IsA("BasePart") or character:FindFirstChild("Crown") then
		return
	end
	local model = Instance.new("Model")
	model.Name = "Crown"
	local top = head.Size.Y / 2
	-- A gold band with five spikes and a pink gem in front.
	weldPart(
		model,
		head,
		Vector3.new(0.45, 1.5, 1.5),
		CFrame.new(0, top + 0.2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.PartType.Cylinder
	)
	for i = 1, 5 do
		local angle = (i - 1) / 5 * math.pi * 2
		weldPart(
			model,
			head,
			Vector3.new(0.35, 0.35, 0.35),
			CFrame.new(math.cos(angle) * 0.62, top + 0.62, math.sin(angle) * 0.62),
			Enum.PartType.Ball
		)
	end
	local gem = weldPart(model, head, Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, top + 0.2, -0.75), Enum.PartType.Ball)
	gem.Color = Color3.fromRGB(255, 61, 139)
	local light = Instance.new("PointLight")
	light.Color = GOLD
	light.Range = 10
	light.Brightness = 2
	light.Parent = gem
	model.Parent = character

	-- "👑 #1" marker that shows through walls from far away, so everyone knows who to chase.
	local tag = Instance.new("BillboardGui")
	tag.Name = "CrownTag"
	tag.Size = UDim2.fromOffset(84, 30)
	tag.StudsOffset = Vector3.new(0, 5.2, 0)
	tag.AlwaysOnTop = true
	tag.MaxDistance = 300
	tag.LightInfluence = 0
	label(tag, {
		Size = UDim2.fromScale(1, 1),
		Text = "👑 #1",
		TextColor3 = GOLD,
		TextStrokeTransparency = 0,
	})
	tag.Parent = head
end

local function setHolder(newHolder: Player?)
	local old = holder
	if old == newHolder then
		return
	end
	holder = newHolder
	if old then
		removeCrown(old)
		if old.Parent and newHolder then
			Remotes.notify(old, `👑 {newHolder.DisplayName} took your crown! Earn more to take it back!`, "bad")
		end
	end
	if newHolder then
		giveCrown(newHolder)
		Remotes.fx(newHolder, { kind = "banner", text = "YOU GOT THE CROWN! 👑", color = GOLD })
		Remotes.fx(newHolder, { kind = "punch", strength = 6 })
		Remotes.fx(newHolder, { kind = "sound", text = "stole" })
		Remotes.feed(`👑 {Remotes.escape(newHolder.DisplayName)} took the {Remotes.colored("CROWN", GOLD)}!`)
	end
end

-- Ranking ------------------------------------------------------------------------------------------------

local function incomeOf(player: Player): number
	local value = player:GetAttribute("Income")
	return if typeof(value) == "number" then value else 0
end

local function entries(): { Entry }
	local list: { Entry } = {}
	for _, player in Players:GetPlayers() do
		if Plots.get(player) then
			local rebirths = Data.rebirths(player)
			local trophies = Data.trophies(player)
			local star = (if rebirths > 0 then ` ⭐{rebirths}` else "")
				.. (if trophies > 0 then ` 🏆{trophies}` else "")
			table.insert(list, { name = player.DisplayName .. star, income = incomeOf(player), player = player })
		end
	end
	for _, plot in Plots.botPlots() do
		table.insert(list, { name = `🤖 {plot.bot}`, income = Plots.incomeOf(plot), player = nil })
	end
	table.sort(list, function(a, b)
		return a.income > b.income
	end)
	return list
end

local function update()
	-- Crown: the richest real player with any income. A challenger must earn strictly more than the holder.
	local best: Player? = nil
	for _, player in Players:GetPlayers() do
		if Plots.get(player) and incomeOf(player) > 0 and (best == nil or incomeOf(player) > incomeOf(best)) then
			best = player
		end
	end
	local current = holder
	if current and current.Parent and Plots.get(current) and incomeOf(current) > 0 then
		if best and best ~= current and incomeOf(best) > incomeOf(current) then
			setHolder(best)
		end
	else
		setHolder(best)
	end

	local list = entries()
	for _, rows in boards do
		for i, row in rows do
			local entry = list[i]
			row.frame.Visible = entry ~= nil
			if entry then
				local crowned = entry.player ~= nil and entry.player == holder
				row.name.Text = if crowned then "👑 " .. entry.name else entry.name
				row.name.TextColor3 = if entry.player then Color3.new(1, 1, 1) else Color3.fromRGB(190, 185, 215)
				row.income.Text = Format.cash(entry.income) .. "/s"
				row.frame.BackgroundColor3 = if crowned then Color3.fromRGB(120, 85, 20) else Color3.fromRGB(50, 38, 88)
			end
		end
	end
end

function Leaderboard.init(parent: Instance)
	table.insert(boards, buildBoard(parent, Vector3.new(-BOARD_X, BOARD_Y, 0), Vector3.xAxis))
	table.insert(boards, buildBoard(parent, Vector3.new(BOARD_X, BOARD_Y, 0), -Vector3.xAxis))

	-- Put the crown back on whenever the holder respawns.
	local function watch(player: Player)
		player.CharacterAdded:Connect(function(character)
			character:WaitForChild("Head", 5)
			if holder == player then
				giveCrown(player)
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		if holder == player then
			holder = nil
		end
	end)

	task.spawn(function()
		while true do
			update()
			task.wait(2)
		end
	end)
end

return Leaderboard
