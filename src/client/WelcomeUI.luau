--!strict
-- The welcome-back popup: how long you were away, what your brainrots earned meanwhile, and how many eggs are
-- ready to hatch. It closes with the button or on its own after a few seconds. Drawn from the server's
-- "WelcomeBack" player attribute (JSON).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Layout = require(script.Parent.Layout)
local Sfx = require(script.Parent.Sfx)

local GOLD = Color3.fromRGB(255, 194, 51)
local AUTO_CLOSE_SECONDS = 10

local localPlayer = Players.LocalPlayer

local WelcomeUI = {}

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

function WelcomeUI.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "WelcomeBack"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20

	local card = Instance.new("Frame")
	card.Name = "Card"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.45)
	card.Size = UDim2.fromOffset(440, 250)
	card.BackgroundColor3 = Color3.fromRGB(24, 16, 44)
	card.Visible = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 20)
	corner.Parent = card
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 4
	stroke.Color = GOLD
	stroke.Parent = card
	local scale = Instance.new("UIScale")
	scale.Parent = card
	card.Parent = gui

	label(card, {
		Position = UDim2.fromOffset(20, 14),
		Size = UDim2.new(1, -40, 0, 44),
		Text = "👋 WELCOME BACK!",
		TextColor3 = GOLD,
	})
	local away = label(card, {
		Position = UDim2.fromOffset(20, 62),
		Size = UDim2.new(1, -40, 0, 24),
		Font = Enum.Font.GothamMedium,
		TextColor3 = Color3.fromRGB(200, 195, 225),
	})
	local cash = label(card, {
		Position = UDim2.fromOffset(20, 94),
		Size = UDim2.new(1, -40, 0, 40),
		TextColor3 = Color3.fromRGB(90, 255, 120),
	})
	local eggs = label(card, {
		Position = UDim2.fromOffset(20, 138),
		Size = UDim2.new(1, -40, 0, 28),
	})
	local button = Instance.new("TextButton")
	button.Name = "Go"
	button.AnchorPoint = Vector2.new(0.5, 1)
	button.Position = UDim2.new(0.5, 0, 1, -16)
	button.Size = UDim2.fromOffset(200, 52)
	button.BackgroundColor3 = Color3.fromRGB(75, 200, 90)
	button.Font = Enum.Font.FredokaOne
	button.TextScaled = true
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Text = "LET'S GO!"
	local buttonCorner = Instance.new("UICorner")
	buttonCorner.CornerRadius = UDim.new(0, 14)
	buttonCorner.Parent = button
	button.Parent = card

	Layout.apply(gui)
	gui.Parent = localPlayer:WaitForChild("PlayerGui")

	local shownAt = 0
	local function close()
		card.Visible = false
	end
	button.Activated:Connect(close)

	local function show()
		local raw = localPlayer:GetAttribute("WelcomeBack")
		if typeof(raw) ~= "string" then
			return
		end
		local ok, info = pcall(function()
			return HttpService:JSONDecode(raw)
		end)
		if not ok or typeof(info) ~= "table" then
			return
		end
		away.Text = `You were away for {info.away}{if info.capped then " (8h max)" else ""}`
		cash.Text = if info.earned
			then `💰 Your brainrots earned {info.cash}!`
			else "💰 Hatch some brainrots so they earn while you're away!"
		cash.TextColor3 = if info.earned then Color3.fromRGB(90, 255, 120) else Color3.fromRGB(200, 195, 225)
		local readyEggs = if typeof(info.eggs) == "number" then info.eggs else 0
		eggs.Text = if readyEggs == 1
			then "🥚 1 egg is ready to hatch!"
			elseif readyEggs > 1 then `🥚 {readyEggs} eggs are ready to hatch!`
			else "(Earnings are half speed while you're offline.)"
		eggs.TextColor3 = if readyEggs > 0 then GOLD else Color3.fromRGB(170, 160, 200)
		card.Visible = true
		scale.Scale = 0.6
		TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		Sfx.play("stole")
		local thisShow = os.clock()
		shownAt = thisShow
		task.delay(AUTO_CLOSE_SECONDS, function()
			if shownAt == thisShow then
				close()
			end
		end)
	end
	localPlayer:GetAttributeChangedSignal("WelcomeBack"):Connect(show)
	show()
end

return WelcomeUI
