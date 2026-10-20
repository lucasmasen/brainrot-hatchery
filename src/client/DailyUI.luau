--!strict
-- The daily reward popup: 7 tiles (claimed days get a ✅, today's tile glows) and a big CLAIM! button. It
-- appears on its own when there's a reward to claim, after the welcome-back popup is gone, and closes once
-- claimed. Drawn from the server's "Daily" attribute (JSON); claiming goes through the ClaimDaily remote.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Layout = require(script.Parent.Layout)

local GOLD = Color3.fromRGB(255, 194, 51)
local TILE = Color3.fromRGB(45, 34, 80)
local DAYS = 7

local localPlayer = Players.LocalPlayer

local DailyUI = {}

type Tile = { frame: Frame, stroke: UIStroke, icon: TextLabel, label: TextLabel, check: TextLabel }

local function label(parent: Instance, props: { [string]: any }): TextLabel
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = Color3.new(1, 1, 1)
	text.Text = ""
	for key, value in props do
		(text :: any)[key] = value
	end
	text.Parent = parent
	return text
end

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

function DailyUI.start()
	local claimRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ClaimDaily") :: RemoteEvent

	local gui = Instance.new("ScreenGui")
	gui.Name = "Daily"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 21

	local card = Instance.new("Frame")
	card.Name = "Card"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.45)
	card.Size = UDim2.fromOffset(600, 270)
	card.BackgroundColor3 = Color3.fromRGB(24, 16, 44)
	card.Visible = false
	corner(card, 20)
	local cardStroke = Instance.new("UIStroke")
	cardStroke.Thickness = 4
	cardStroke.Color = GOLD
	cardStroke.Parent = card
	local pop = Instance.new("UIScale")
	pop.Parent = card
	card.Parent = gui

	local title =
		label(card, { Position = UDim2.fromOffset(20, 12), Size = UDim2.new(1, -40, 0, 40), TextColor3 = GOLD })

	local row = Instance.new("Frame")
	row.Position = UDim2.fromOffset(16, 64)
	row.Size = UDim2.new(1, -32, 0, 112)
	row.BackgroundTransparency = 1
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(74, 108)
	grid.CellPadding = UDim2.fromOffset(6, 0)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.Parent = row
	row.Parent = card

	local tiles: { Tile } = {}
	for day = 1, DAYS do
		local frame = Instance.new("Frame")
		frame.LayoutOrder = day
		frame.BackgroundColor3 = TILE
		corner(frame, 12)
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2
		stroke.Color = Color3.fromRGB(90, 75, 140)
		stroke.Parent = frame
		label(frame, { Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 0, 18), Text = `Day {day}` })
		local icon = label(frame, { Position = UDim2.fromOffset(4, 24), Size = UDim2.new(1, -8, 0, 40) })
		local text = label(frame, {
			Position = UDim2.fromOffset(4, 70),
			Size = UDim2.new(1, -8, 0, 30),
			Font = Enum.Font.GothamBold,
			TextColor3 = Color3.fromRGB(255, 230, 60),
		})
		local check = label(frame, { Size = UDim2.fromScale(1, 1), Text = "✅", Visible = false })
		frame.Parent = row
		table.insert(tiles, { frame = frame, stroke = stroke, icon = icon, label = text, check = check })
	end

	local button = Instance.new("TextButton")
	button.Name = "Claim"
	button.AnchorPoint = Vector2.new(0.5, 1)
	button.Position = UDim2.new(0.5, 0, 1, -16)
	button.Size = UDim2.fromOffset(220, 56)
	button.BackgroundColor3 = Color3.fromRGB(75, 200, 90)
	button.Font = Enum.Font.FredokaOne
	button.TextScaled = true
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Text = "CLAIM!"
	corner(button, 14)
	button.Parent = card

	Layout.apply(gui)
	gui.Parent = localPlayer:WaitForChild("PlayerGui")

	local claimable = false
	local today = 1

	local function render(): boolean
		local raw = localPlayer:GetAttribute("Daily")
		if typeof(raw) ~= "string" then
			return false
		end
		local ok, info = pcall(function()
			return HttpService:JSONDecode(raw)
		end)
		if not ok or typeof(info) ~= "table" or typeof(info.tiles) ~= "table" then
			return false
		end
		claimable = info.claimable == true
		today = if typeof(info.day) == "number" then info.day else 1
		title.Text = if claimable then `🎁 DAILY REWARD · DAY {today}` else "🎁 See you tomorrow!"
		for day, tile in tiles do
			local data = info.tiles[day]
			if typeof(data) == "table" then
				tile.icon.Text = tostring(data.icon)
				tile.label.Text = tostring(data.label)
			end
			local done = day < today or (day == today and not claimable)
			tile.check.Visible = done
			tile.icon.TextTransparency = if done then 0.6 else 0
			tile.frame.BackgroundColor3 = if day == today and claimable then Color3.fromRGB(110, 80, 20) else TILE
			tile.stroke.Color = if day == today and claimable then GOLD else Color3.fromRGB(90, 75, 140)
		end
		return true
	end

	-- Show the popup once there's something to claim and no other window (welcome-back, shop, Index, Merge) is open.
	local function welcomeOpen(): boolean
		for _, name in { "WelcomeBack/Card", "Shop/Window", "Index/Window", "Merge/Window" } do
			local guiName, frameName = string.match(name, "^(.-)/(.+)$")
			local other = guiName and localPlayer.PlayerGui:FindFirstChild(guiName)
			local frame = other and frameName and other:FindFirstChild(frameName)
			if frame and frame:IsA("Frame") and frame.Visible then
				return true
			end
		end
		return false
	end
	task.spawn(function()
		while true do
			task.wait(0.5)
			if not card.Visible and claimable and not welcomeOpen() then
				render()
				card.Visible = true
				pop.Scale = 0.6
				TweenService:Create(pop, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			end
		end
	end)

	-- Today's tile gently pulses.
	RunService.RenderStepped:Connect(function()
		if card.Visible and claimable then
			local tile = tiles[today]
			if tile then
				tile.stroke.Thickness = 2 + math.abs(math.sin(os.clock() * 4)) * 3
			end
		end
	end)

	button.Activated:Connect(function()
		if claimable then
			claimRemote:FireServer()
			button.Text = "..."
		end
	end)

	localPlayer:GetAttributeChangedSignal("Daily"):Connect(function()
		render()
		if card.Visible and not claimable then
			-- Just claimed: show the ✅ for a moment, then close.
			button.Text = "✅ CLAIMED!"
			task.delay(1.4, function()
				card.Visible = false
				button.Text = "CLAIM!"
			end)
		end
	end)
	render()
end

return DailyUI
