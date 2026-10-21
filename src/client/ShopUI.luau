--!strict
-- The 🛒 shop window. It only opens when the player taps the button: no popups, no "offer ends" timers,
-- no pressure (DESIGN.md guardrails). It sells Special Edition Eggs (each guarantees one Exotic) and the
-- Lucky Boost, for Robux. Products whose id in Config is still 0 show "Coming soon".

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Config = require(ReplicatedStorage.Shared.Config)
local Eggs = require(ReplicatedStorage.Shared.Eggs)
local Format = require(ReplicatedStorage.Shared.Format)

local localPlayer = Players.LocalPlayer

local ShopUI = {}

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
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextWrapped = true
	for key, value in props do
		(label :: any)[key] = value
	end
	label.Parent = parent
	return label
end

local function card(list: Instance, order: number, color: Color3, title: string, detail: string, key: string): TextLabel
	local product = Config.PRODUCTS[key]
	local frame = Instance.new("Frame")
	frame.LayoutOrder = order
	frame.Size = UDim2.new(1, -8, 0, 74)
	frame.BackgroundColor3 = Color3.fromRGB(40, 30, 70)
	corner(frame, 12)
	local stripe = Instance.new("Frame")
	stripe.Size = UDim2.new(0, 8, 1, 0)
	stripe.BackgroundColor3 = color
	stripe.BorderSizePixel = 0
	corner(stripe, 12)
	stripe.Parent = frame
	text(frame, {
		Position = UDim2.fromOffset(18, 6),
		Size = UDim2.new(1, -150, 0, 28),
		TextSize = 22,
		Text = title,
		TextColor3 = color,
	})
	local detailLabel = text(frame, {
		Position = UDim2.fromOffset(18, 34),
		Size = UDim2.new(1, -150, 0, 34),
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		Text = detail,
		TextColor3 = Color3.fromRGB(215, 210, 235),
	})

	local button = Instance.new("TextButton")
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.new(1, -10, 0.5, 0)
	button.Size = UDim2.fromOffset(120, 44)
	button.Font = Enum.Font.FredokaOne
	button.TextSize = 22
	button.TextColor3 = Color3.new(1, 1, 1)
	corner(button, 10)
	local ready = product ~= nil and product.productId ~= 0
	if ready and product then
		button.Text = `R$ {product.robux}`
		button.BackgroundColor3 = Color3.fromRGB(75, 200, 90)
		button.Activated:Connect(function()
			MarketplaceService:PromptProductPurchase(localPlayer, product.productId)
		end)
	else
		button.Text = "Coming soon"
		button.TextSize = 16
		button.BackgroundColor3 = Color3.fromRGB(90, 80, 120)
		button.AutoButtonColor = false
	end
	button.Parent = frame
	frame.Parent = list
	return detailLabel
end

-- A game pass card: "R$ X" (or "Coming soon" while its id is 0), and "✅ Owned" once you have it.
local function passCard(list: Instance, order: number, key: string)
	local pass = Config.GAME_PASSES[key]
	local frame = Instance.new("Frame")
	frame.LayoutOrder = order
	frame.Size = UDim2.new(1, -8, 0, 74)
	frame.BackgroundColor3 = Color3.fromRGB(40, 30, 70)
	corner(frame, 12)
	local stripe = Instance.new("Frame")
	stripe.Size = UDim2.new(0, 8, 1, 0)
	stripe.BackgroundColor3 = Color3.fromRGB(120, 230, 255)
	stripe.BorderSizePixel = 0
	corner(stripe, 12)
	stripe.Parent = frame
	text(frame, {
		Position = UDim2.fromOffset(18, 6),
		Size = UDim2.new(1, -150, 0, 28),
		TextSize = 22,
		Text = `🎟️ {pass.name}`,
		TextColor3 = Color3.fromRGB(120, 230, 255),
	})
	text(frame, {
		Position = UDim2.fromOffset(18, 34),
		Size = UDim2.new(1, -150, 0, 34),
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		Text = pass.detail,
		TextColor3 = Color3.fromRGB(215, 210, 235),
	})
	local button = Instance.new("TextButton")
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.new(1, -10, 0.5, 0)
	button.Size = UDim2.fromOffset(120, 44)
	button.Font = Enum.Font.FredokaOne
	button.TextColor3 = Color3.new(1, 1, 1)
	corner(button, 10)
	local function refresh()
		if localPlayer:GetAttribute("Pass_" .. key) == true then
			button.Text = "✅ Owned"
			button.TextSize = 18
			button.BackgroundColor3 = Color3.fromRGB(60, 140, 80)
			button.AutoButtonColor = false
		elseif pass.passId == 0 then
			button.Text = "Coming soon"
			button.TextSize = 16
			button.BackgroundColor3 = Color3.fromRGB(90, 80, 120)
			button.AutoButtonColor = false
		else
			button.Text = `R$ {pass.robux}`
			button.TextSize = 22
			button.BackgroundColor3 = Color3.fromRGB(75, 200, 90)
		end
	end
	button.Activated:Connect(function()
		if pass.passId ~= 0 and localPlayer:GetAttribute("Pass_" .. key) ~= true then
			MarketplaceService:PromptGamePassPurchase(localPlayer, pass.passId)
		end
	end)
	localPlayer:GetAttributeChangedSignal("Pass_" .. key):Connect(refresh)
	refresh()
	button.Parent = frame
	frame.Parent = list
end

-- A base theme card (paid with in-game cash, not Robux): price, then "Use", then "✅ Using".
local function themeCard(list: Instance, order: number, id: string, name: string, price: number, swatch: Color3)
	local themeRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Theme") :: RemoteEvent
	local frame = Instance.new("Frame")
	frame.LayoutOrder = order
	frame.Size = UDim2.new(1, -8, 0, 56)
	frame.BackgroundColor3 = Color3.fromRGB(40, 30, 70)
	corner(frame, 12)
	local chip = Instance.new("Frame")
	chip.Position = UDim2.fromOffset(12, 10)
	chip.Size = UDim2.fromOffset(36, 36)
	chip.BackgroundColor3 = swatch
	corner(chip, 8)
	chip.Parent = frame
	text(frame, {
		Position = UDim2.fromOffset(58, 10),
		Size = UDim2.new(1, -200, 0, 36),
		TextSize = 22,
		Text = name,
	})
	local button = Instance.new("TextButton")
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.new(1, -10, 0.5, 0)
	button.Size = UDim2.fromOffset(120, 40)
	button.Font = Enum.Font.FredokaOne
	button.TextSize = 20
	button.TextColor3 = Color3.new(1, 1, 1)
	corner(button, 10)
	button.Parent = frame
	local function owned(): boolean
		local ownedList = localPlayer:GetAttribute("ThemesOwned")
		return id == "" or (typeof(ownedList) == "string" and table.find(string.split(ownedList, ","), id) ~= nil)
	end
	local function refresh()
		local using = (localPlayer:GetAttribute("Theme") or "") == id
		if using then
			button.Text = "✅ Using"
			button.BackgroundColor3 = Color3.fromRGB(60, 140, 80)
		elseif owned() then
			button.Text = "Use"
			button.BackgroundColor3 = Color3.fromRGB(63, 169, 255)
		else
			button.Text = Format.cash(price)
			button.BackgroundColor3 = Color3.fromRGB(200, 150, 30)
		end
	end
	button.Activated:Connect(function()
		themeRemote:FireServer(if owned() then "use" else "buy", id)
	end)
	localPlayer:GetAttributeChangedSignal("Theme"):Connect(refresh)
	localPlayer:GetAttributeChangedSignal("ThemesOwned"):Connect(refresh)
	refresh()
	frame.Parent = list
end

function ShopUI.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Shop"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 10 -- above the odds panel and quest list

	local open = Instance.new("TextButton")
	open.Name = "Open"
	open.AnchorPoint = Vector2.new(0, 0.5)
	open.Position = UDim2.new(0, 12, 0.42, 64)
	open.Size = UDim2.fromOffset(52, 52)
	open.BackgroundColor3 = Color3.fromRGB(255, 194, 51)
	open.Font = Enum.Font.FredokaOne
	open.TextScaled = true
	open.Text = "🛒"
	corner(open, 14)
	open.Parent = gui

	local window = Instance.new("Frame")
	window.Name = "Window"
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Position = UDim2.fromScale(0.5, 0.5)
	window.Size = UDim2.fromScale(0.9, 0.8)
	window.BackgroundColor3 = Color3.fromRGB(24, 16, 44)
	window.Visible = false
	corner(window, 18)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(560, 640)
	limit.Parent = window
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.fromRGB(255, 194, 51)
	stroke.Parent = window
	window.Parent = gui

	text(window, {
		Position = UDim2.fromOffset(18, 10),
		Size = UDim2.new(1, -80, 0, 40),
		TextSize = 32,
		Text = "🛒 SHOP",
		TextColor3 = Color3.fromRGB(255, 194, 51),
	})
	text(window, {
		Position = UDim2.fromOffset(18, 50),
		Size = UDim2.new(1, -36, 0, 36),
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		Text = "Everything here is guaranteed: no random rolls. Items you buy are 🛡️ Protected and can never be stolen.",
		TextColor3 = Color3.fromRGB(200, 195, 225),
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
	list.Position = UDim2.fromOffset(12, 92)
	list.Size = UDim2.new(1, -24, 1, -104)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 8)
	layout.Parent = list
	list.Parent = window

	local luckyDetail = card(
		list,
		0,
		Color3.fromRGB(75, 227, 107),
		"🍀 Lucky Boost",
		`For {Config.LUCKY_BOOST_MINUTES} min, eggs hatching in your base roll twice and keep the rarer result.`,
		"lucky_boost"
	)
	-- Game passes first (permanent perks), then the eggs.
	local passOrder = 1
	for _, key in { "double_cash", "vip", "big_base" } do
		passCard(list, passOrder, key)
		passOrder += 1
	end
	local order = 10
	for _, egg in Eggs.ALL do
		local def = if egg.guarantee then Catalog.get(egg.guarantee) else nil
		if def and Config.PRODUCTS[egg.id] then
			card(
				list,
				order,
				egg.spotColor:Lerp(Color3.new(1, 1, 1), 0.25),
				`✨ {egg.name}`,
				`Guaranteed EXOTIC {def.name} · earns {Format.cash(def.income)}/s · 🛡️ Protected`,
				egg.id
			)
			order += 1
		end
	end

	-- 🎨 Base themes (paid with cash).
	text(list, {
		LayoutOrder = 99,
		Size = UDim2.new(1, -8, 0, 30),
		TextSize = 22,
		Text = "🎨 Base Themes · paid with cash, not Robux",
		TextColor3 = Color3.fromRGB(255, 194, 51),
	})
	themeCard(list, 100, "", "🏠 Original colors", 0, Color3.fromRGB(150, 150, 170))
	for i, theme in Config.THEMES do
		themeCard(list, 100 + i, theme.id, theme.name, theme.price, theme.wall)
	end

	open.Activated:Connect(function()
		window.Visible = not window.Visible
	end)
	close.Activated:Connect(function()
		window.Visible = false
	end)

	-- Show how much Lucky Boost is left once it's active (no countdowns before buying).
	local baseDetail = luckyDetail.Text
	RunService.Heartbeat:Connect(function()
		if not window.Visible then
			return
		end
		local untilTime = localPlayer:GetAttribute("LuckyUntil")
		local left = if typeof(untilTime) == "number" then untilTime - os.time() else 0
		luckyDetail.Text = if left > 0 then `{baseDetail}  ✅ Active: {Format.duration(left)} left` else baseDetail
	end)

	gui.Parent = localPlayer:WaitForChild("PlayerGui")
end

return ShopUI
