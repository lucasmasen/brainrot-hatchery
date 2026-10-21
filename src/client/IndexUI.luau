--!strict
-- The 📖 Brainrot Index: a collection book with a card for every brainrot, grouped by rarity. Brainrots you've
-- owned show in full color with their name and income; the rest are dark silhouettes marked "???". Every card
-- says which eggs can hatch it, so kids know what to hunt for. Each rarity shows its set bonus. A red dot on the
-- 📖 button means something new was added since you last looked. Drawn from the "Index" / "IndexSets"
-- player attributes the server keeps up to date.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BrainrotModel = require(ReplicatedStorage.Shared.BrainrotModel)
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Format = require(ReplicatedStorage.Shared.Format)
local IndexInfo = require(ReplicatedStorage.Shared.IndexInfo)

local localPlayer = Players.LocalPlayer

local SILHOUETTE = Color3.fromRGB(40, 32, 62)
local PANEL = Color3.fromRGB(24, 16, 44)
local CARD = Color3.fromRGB(40, 30, 70)
local BLUE = Color3.fromRGB(63, 169, 255)

local IndexUI = {}

type Card = { frame: Frame, viewport: ViewportFrame, name: TextLabel, income: TextLabel, found: boolean? }

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function text(parent: Instance, props: { [string]: any }): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	for key, value in props do
		(label :: any)[key] = value
	end
	label.Parent = parent
	return label
end

local function idSet(attribute: string): { [string]: boolean }
	local raw = localPlayer:GetAttribute(attribute)
	local set: { [string]: boolean } = {}
	if typeof(raw) == "string" then
		for id in string.gmatch(raw, "[^,]+") do
			set[id] = true
		end
	end
	return set
end

-- Puts a small copy of the brainrot in the card's viewport: full color if found, a dark silhouette if not.
local function showModel(viewport: ViewportFrame, def: Catalog.BrainrotDef, found: boolean)
	viewport:ClearAllChildren()
	local model = BrainrotModel.build(def).model
	for _, item in model:GetDescendants() do
		if
			item:IsA("BillboardGui")
			or item:IsA("ParticleEmitter")
			or item:IsA("Sparkles")
			or item:IsA("Highlight")
			or item:IsA("Trail")
			or item:IsA("PointLight")
			or (not found and (item:IsA("Decal") or item:IsA("SurfaceGui")))
		then
			item:Destroy()
		elseif item:IsA("BasePart") and not found then
			item.Color = SILHOUETTE
			item.Material = Enum.Material.SmoothPlastic
			item.Reflectance = 0
			for _, tag in item:GetTags() do
				item:RemoveTag(tag)
			end
		end
	end
	model:PivotTo(CFrame.new())
	model.Parent = viewport

	local center, size = model:GetBoundingBox()
	local reach = math.max(size.X, size.Y) * 1.25 + 2
	local camera = Instance.new("Camera")
	camera.FieldOfView = 40
	camera.CFrame = CFrame.lookAt(center.Position + Vector3.new(reach * 0.35, size.Y * 0.15, -reach), center.Position)
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	viewport.Ambient = if found then Color3.fromRGB(170, 170, 190) else Color3.fromRGB(60, 50, 90)
end

local function makeCard(grid: Instance, def: Catalog.BrainrotDef, order: number): Card
	local frame = Instance.new("Frame")
	frame.Name = def.id
	frame.LayoutOrder = order
	frame.BackgroundColor3 = CARD
	corner(frame, 10)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Catalog.rarity(def.rarity).color
	stroke.Parent = frame

	local viewport = Instance.new("ViewportFrame")
	viewport.Position = UDim2.fromOffset(4, 4)
	viewport.Size = UDim2.new(1, -8, 0, 88)
	viewport.BackgroundColor3 = Color3.fromRGB(55, 42, 95)
	viewport.LightColor = Color3.new(1, 1, 1)
	viewport.LightDirection = Vector3.new(-0.5, -1, 0.6)
	corner(viewport, 8)
	viewport.Parent = frame

	local name = text(frame, {
		Position = UDim2.fromOffset(4, 94),
		Size = UDim2.new(1, -8, 0, 18),
	})
	local income = text(frame, {
		Position = UDim2.fromOffset(4, 112),
		Size = UDim2.new(1, -8, 0, 15),
		TextColor3 = Color3.fromRGB(90, 255, 120),
	})
	text(frame, {
		Position = UDim2.fromOffset(4, 128),
		Size = UDim2.new(1, -8, 0, 16),
		Font = Enum.Font.GothamMedium,
		TextColor3 = Color3.fromRGB(200, 195, 225),
		Text = "🥚 " .. table.concat(IndexInfo.dropsFrom(def), " · "),
	})
	frame.Parent = grid
	return { frame = frame, viewport = viewport, name = name, income = income, found = nil }
end

function IndexUI.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Index"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 10 -- above the odds panel and quest list

	local open = Instance.new("TextButton")
	open.Name = "Open"
	open.AnchorPoint = Vector2.new(0, 0.5)
	open.Position = UDim2.new(0, 12, 0.42, 128)
	open.Size = UDim2.fromOffset(52, 52)
	open.BackgroundColor3 = BLUE
	open.Font = Enum.Font.FredokaOne
	open.TextScaled = true
	open.Text = "📖"
	corner(open, 14)
	open.Parent = gui
	local dot = Instance.new("Frame")
	dot.Name = "NewDot"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.new(1, -4, 0, 4)
	dot.Size = UDim2.fromOffset(16, 16)
	dot.BackgroundColor3 = Color3.fromRGB(255, 61, 80)
	dot.Visible = false
	corner(dot, 8)
	dot.Parent = open

	local window = Instance.new("Frame")
	window.Name = "Window"
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Position = UDim2.fromScale(0.5, 0.5)
	window.Size = UDim2.fromScale(0.92, 0.84)
	window.BackgroundColor3 = PANEL
	window.Visible = false
	corner(window, 18)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(660, 680)
	limit.Parent = window
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = BLUE
	stroke.Parent = window
	window.Parent = gui

	local title = text(window, {
		Position = UDim2.fromOffset(18, 10),
		Size = UDim2.new(1, -80, 0, 38),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = BLUE,
	})
	text(window, {
		Position = UDim2.fromOffset(18, 48),
		Size = UDim2.new(1, -36, 0, 18),
		Font = Enum.Font.GothamMedium,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(200, 195, 225),
		Text = "Hatch or steal every brainrot of a rarity to win its set bonus!",
	})
	local close = Instance.new("TextButton")
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -12, 0, 12)
	close.Size = UDim2.fromOffset(40, 40)
	close.BackgroundColor3 = Color3.fromRGB(255, 61, 139)
	close.Font = Enum.Font.FredokaOne
	close.TextScaled = true
	close.Text = "X"
	close.TextColor3 = Color3.new(1, 1, 1)
	corner(close, 10)
	close.Parent = window

	local list = Instance.new("ScrollingFrame")
	list.Position = UDim2.fromOffset(12, 76)
	list.Size = UDim2.new(1, -24, 1, -88)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	local listLayout = Instance.new("UIListLayout")
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Padding = UDim.new(0, 6)
	listLayout.Parent = list
	list.Parent = window

	-- One header and one grid of cards per rarity, plus a Halloween section (cards are filled in the first
	-- time the book opens).
	local headers: { [string]: TextLabel } = {}
	local grids: { [string]: Frame } = {}
	local function section(key: string, order: number, color: Color3)
		headers[key] = text(list, {
			Name = key .. "Header",
			LayoutOrder = order * 2 - 1,
			Size = UDim2.new(1, -8, 0, 26),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = color,
		})
		local grid = Instance.new("Frame")
		grid.Name = key
		grid.LayoutOrder = order * 2
		grid.Size = UDim2.new(1, -8, 0, 0)
		grid.AutomaticSize = Enum.AutomaticSize.Y
		grid.BackgroundTransparency = 1
		local gridLayout = Instance.new("UIGridLayout")
		gridLayout.CellSize = UDim2.fromOffset(116, 148)
		gridLayout.CellPadding = UDim2.fromOffset(8, 8)
		gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
		gridLayout.Parent = grid
		grid.Parent = list
		grids[key] = grid
	end
	for i, rarity in Catalog.RARITIES do
		section(rarity.name, i, rarity.color)
	end
	section("Halloween", #Catalog.RARITIES + 1, Color3.fromRGB(255, 140, 30))

	local cards: { [string]: Card } = {}
	-- Draws one section's cards; returns how many of them the player has found.
	local function fill(key: string, members: { Catalog.BrainrotDef }, found: { [string]: boolean }): number
		local count = 0
		for order, def in members do
			local isFound = found[def.id] == true
			count += if isFound then 1 else 0
			if window.Visible then
				local card = cards[def.id] or makeCard(grids[key], def, order)
				cards[def.id] = card
				if card.found ~= isFound then
					card.found = isFound
					showModel(card.viewport, def, isFound)
					card.name.Text = if isFound then def.name else "???"
					card.income.Text = if isFound then Format.cash(def.income) .. "/s" else ""
				end
			end
		end
		return count
	end
	local function refresh()
		local found = idSet("Index")
		local sets = idSet("IndexSets")
		local total, have = 0, 0
		for _, rarity in Catalog.RARITIES do
			local members = IndexInfo.setOf(rarity.name)
			local count = fill(rarity.name, members, found)
			total += #members
			have += count
			local reward = if sets[rarity.name]
				then "✅ set bonus won"
				else `set bonus {Format.cash(IndexInfo.setBonus(rarity.name))}`
			headers[rarity.name].Text = `{rarity.name}  {count}/{#members}  ·  {reward}`
		end
		title.Text = `📖 BRAINROT INDEX  {have}/{total}`

		-- Halloween: shown while the event runs, or once you own one (no set bonus: they're limited).
		local spooky = IndexInfo.seasonal("halloween")
		local spookyFound = fill("Halloween", spooky, found)
		local visible = workspace:GetAttribute("Season") == "halloween" or spookyFound > 0
		headers.Halloween.Visible = visible
		grids.Halloween.Visible = visible
		headers.Halloween.Text = `🎃 Halloween (limited)  {spookyFound}/{#spooky}`
	end

	local lastCount = #(string.split(tostring(localPlayer:GetAttribute("Index") or ""), ","))
	localPlayer:GetAttributeChangedSignal("Index"):Connect(function()
		local count = #(string.split(tostring(localPlayer:GetAttribute("Index") or ""), ","))
		if count > lastCount and not window.Visible then
			dot.Visible = true
		end
		lastCount = count
		refresh()
	end)
	localPlayer:GetAttributeChangedSignal("IndexSets"):Connect(refresh)

	open.Activated:Connect(function()
		window.Visible = not window.Visible
		dot.Visible = false
		refresh()
	end)
	close.Activated:Connect(function()
		window.Visible = false
	end)

	gui.Parent = localPlayer:WaitForChild("PlayerGui")
	refresh()
end

return IndexUI
