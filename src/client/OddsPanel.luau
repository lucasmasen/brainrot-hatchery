--!strict
-- "Know what you're buying": when you stand near an egg (on the belt or in a base), a panel on the left
-- shows its full odds in rarity colors and every brainrot that can hatch from it. Special Edition Eggs show
-- the one guaranteed brainrot instead. Purely client-side, built from the shared Eggs/Catalog data.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Eggs = require(ReplicatedStorage.Shared.Eggs)
local Format = require(ReplicatedStorage.Shared.Format)
local Layout = require(script.Parent.Layout)

local RANGE = 14 -- studs from the egg
local localPlayer = Players.LocalPlayer

local OddsPanel = {}

local function namesOf(rarity: Catalog.RarityName, egg: Eggs.EggDef): string
	local names = {}
	for _, def in Catalog.ALL do
		local fits = not def.season or (egg.favorites ~= nil and table.find(egg.favorites, def.id) ~= nil)
		if def.rarity == rarity and fits then
			table.insert(names, def.name)
		end
	end
	return table.concat(names, ", ")
end

local function nearestEgg(position: Vector3): (Model?, Eggs.EggDef?)
	local best: Model? = nil
	local bestEgg: Eggs.EggDef? = nil
	local bestDistance = RANGE
	local function consider(container: Instance)
		for _, child in container:GetChildren() do
			local id = child:GetAttribute("EggId")
			if child:IsA("Model") and typeof(id) == "string" and child.PrimaryPart then
				local distance = (child.PrimaryPart.Position - position).Magnitude
				local egg = Eggs.get(id)
				if distance < bestDistance and egg then
					best, bestEgg, bestDistance = child, egg, distance
				end
			end
		end
	end
	local conveyor = workspace:FindFirstChild("Conveyor")
	if conveyor then
		consider(conveyor)
	end
	local plots = workspace:FindFirstChild("Plots")
	if plots then
		for _, plot in plots:GetChildren() do
			consider(plot)
		end
	end
	return best, bestEgg
end

local function row(parent: Instance, order: number, color: Color3, left: string, right: string, detail: string)
	local frame = Instance.new("Frame")
	frame.LayoutOrder = order
	frame.Size = UDim2.fromScale(1, 0)
	frame.AutomaticSize = Enum.AutomaticSize.Y
	frame.BackgroundTransparency = 1

	local head = Instance.new("TextLabel")
	head.Size = UDim2.new(1, 0, 0, 24)
	head.BackgroundTransparency = 1
	head.Font = Enum.Font.FredokaOne
	head.TextSize = 20
	head.TextXAlignment = Enum.TextXAlignment.Left
	head.TextColor3 = color
	head.TextStrokeTransparency = 0.4
	head.Text = left
	head.Parent = frame

	local chance = Instance.new("TextLabel")
	chance.Size = UDim2.new(1, 0, 0, 24)
	chance.BackgroundTransparency = 1
	chance.Font = Enum.Font.FredokaOne
	chance.TextSize = 20
	chance.TextXAlignment = Enum.TextXAlignment.Right
	chance.TextColor3 = Color3.new(1, 1, 1)
	chance.TextStrokeTransparency = 0.4
	chance.Text = right
	chance.Parent = frame

	local names = Instance.new("TextLabel")
	names.Position = UDim2.fromOffset(0, 24)
	names.Size = UDim2.fromScale(1, 0)
	names.AutomaticSize = Enum.AutomaticSize.Y
	names.BackgroundTransparency = 1
	names.Font = Enum.Font.GothamMedium
	names.TextSize = 13
	names.TextWrapped = true
	names.TextXAlignment = Enum.TextXAlignment.Left
	names.TextColor3 = Color3.fromRGB(215, 210, 235)
	names.Text = detail
	names.Parent = frame

	frame.Parent = parent
end

function OddsPanel.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "OddsPanel"
	gui.ResetOnSpawn = false

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	-- Left side, beside the ⚙ button: clear of the feed, ability bar, notices and tips.
	panel.AnchorPoint = Vector2.new(0, 0.5)
	panel.Position = UDim2.new(0, 80, 0.5, 0)
	panel.Size = UDim2.fromOffset(300, 0)
	panel.AutomaticSize = Enum.AutomaticSize.Y
	panel.BackgroundColor3 = Color3.fromRGB(24, 16, 44)
	panel.BackgroundTransparency = 0.08
	panel.Visible = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = panel
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Parent = panel
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 10)
	padding.PaddingBottom = UDim.new(0, 12)
	padding.PaddingLeft = UDim.new(0, 12)
	padding.PaddingRight = UDim.new(0, 12)
	padding.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.Parent = panel

	local title = Instance.new("TextLabel")
	title.Text = ""
	title.LayoutOrder = 0
	title.Size = UDim2.new(1, 0, 0, 28)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.TextColor3 = Color3.new(1, 1, 1)
	title.TextStrokeTransparency = 0.3
	title.Parent = panel

	local rows = Instance.new("Frame")
	rows.LayoutOrder = 1
	rows.Size = UDim2.fromScale(1, 0)
	rows.AutomaticSize = Enum.AutomaticSize.Y
	rows.BackgroundTransparency = 1
	local rowLayout = Instance.new("UIListLayout")
	rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rowLayout.Padding = UDim.new(0, 6)
	rowLayout.Parent = rows
	rows.Parent = panel

	local footer = Instance.new("TextLabel")
	footer.Text = ""
	footer.LayoutOrder = 2
	footer.Size = UDim2.new(1, 0, 0, 18)
	footer.AutomaticSize = Enum.AutomaticSize.Y
	footer.TextWrapped = true
	footer.BackgroundTransparency = 1
	footer.Font = Enum.Font.GothamMedium
	footer.TextSize = 13
	footer.TextColor3 = Color3.fromRGB(170, 160, 200)
	footer.Parent = panel

	panel.Parent = gui
	Layout.apply(gui)
	gui.Parent = localPlayer:WaitForChild("PlayerGui")

	local shownId: string? = nil
	local function show(egg: Eggs.EggDef)
		if shownId == egg.id then
			return
		end
		shownId = egg.id
		for _, child in rows:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		title.Text = `🥚 {egg.name} · {Format.cash(egg.price)}`
		stroke.Color = egg.spotColor:Lerp(Color3.new(1, 1, 1), 0.3)
		local guaranteed = if egg.guarantee then Catalog.get(egg.guarantee) else nil
		if guaranteed then
			local info = Catalog.rarity(guaranteed.rarity)
			row(
				rows,
				1,
				info.color,
				"✨ GUARANTEED",
				"100%",
				`{guaranteed.name} · {Format.cash(guaranteed.income)}/s`
			)
		else
			for i, entry in egg.odds do
				local info = Catalog.rarity(entry.rarity)
				row(
					rows,
					i,
					info.color,
					entry.rarity,
					`{string.format("%g", entry.chance)}%`,
					namesOf(entry.rarity, egg)
				)
			end
		end
		footer.Text = `Hatches in {Format.duration(egg.incubate)} · nothing is guaranteed except ✨`
		if guaranteed then
			footer.Text = `Hatches in {Format.duration(egg.incubate)}`
		end
		if egg.blurb then
			footer.Text = egg.blurb .. "\n" .. footer.Text
		end
	end

	task.spawn(function()
		while true do
			task.wait(0.2)
			local character = localPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local _, egg = nil, nil
			if root and root:IsA("BasePart") then
				_, egg = nearestEgg(root.Position)
			end
			if egg then
				show(egg)
				panel.Visible = true
			else
				panel.Visible = false
				shownId = nil
			end
		end
	end)
end

return OddsPanel
