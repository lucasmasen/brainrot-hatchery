--!strict
-- On-screen UI: cash and income at the top, a "run home!" banner while stealing, and pop-up messages.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Layout = require(script.Parent.Layout)

local localPlayer = Players.LocalPlayer

local NOTICE_COLORS: { [string]: Color3 } = {
	info = Color3.fromRGB(255, 255, 255),
	good = Color3.fromRGB(90, 255, 120),
	bad = Color3.fromRGB(255, 90, 90),
	rare = Color3.fromRGB(255, 210, 50),
}

local Hud = {}

local noticeCount = 0

local function label(parent: Instance, name: string, size: UDim2, position: UDim2, color: Color3): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.Size = size
	text.Position = position
	text.AnchorPoint = Vector2.new(0.5, 0)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = color
	text.TextStrokeTransparency = 0
	text.Text = ""
	text.Parent = parent
	return text
end

local function showNotice(container: Frame, text: string, kind: string)
	noticeCount += 1
	local notice = Instance.new("TextLabel")
	notice.LayoutOrder = noticeCount -- newest at the bottom
	notice.Size = UDim2.new(1, 0, 0, 34)
	notice.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
	notice.BackgroundTransparency = 0.3
	notice.Font = Enum.Font.FredokaOne
	notice.TextScaled = true
	notice.TextColor3 = NOTICE_COLORS[kind] or NOTICE_COLORS.info
	notice.Text = text
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = notice
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 10)
	padding.PaddingRight = UDim.new(0, 10)
	padding.PaddingTop = UDim.new(0, 4)
	padding.PaddingBottom = UDim.new(0, 4)
	padding.Parent = notice
	notice.Parent = container

	task.delay(3.5, function()
		local fade = TweenInfo.new(0.4)
		TweenService:Create(notice, fade, { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
		task.wait(0.4)
		notice:Destroy()
	end)
end

function Hud.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false

	local cashLabel =
		label(gui, "Cash", UDim2.fromOffset(320, 56), UDim2.new(0.5, 0, 0, 6), Color3.fromRGB(255, 230, 60))
	local incomeLabel =
		label(gui, "Income", UDim2.fromOffset(220, 26), UDim2.new(0.5, 0, 0, 62), Color3.fromRGB(90, 255, 120))
	local carryLabel =
		label(gui, "Carrying", UDim2.fromOffset(520, 40), UDim2.new(0.5, 0, 0, 116), Color3.fromRGB(255, 120, 220))
	carryLabel.Visible = false

	local notices = Instance.new("Frame")
	notices.Name = "Notices"
	notices.AnchorPoint = Vector2.new(0.5, 1)
	notices.Position = UDim2.new(0.5, 0, 1, -110)
	notices.Size = UDim2.fromOffset(460, 220)
	notices.BackgroundTransparency = 1
	local layout = Instance.new("UIListLayout")
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = notices
	notices.Parent = gui

	Layout.apply(gui)
	gui.Parent = localPlayer:WaitForChild("PlayerGui")

	-- Cash, with a little bounce when it changes
	local cashValue = localPlayer:WaitForChild("leaderstats"):WaitForChild("Cash") :: IntValue
	local baseSize = cashLabel.Size
	local function updateCash()
		cashLabel.Text = Format.cash(cashValue.Value)
		cashLabel.Size = UDim2.fromOffset(baseSize.X.Offset * 1.12, baseSize.Y.Offset * 1.12)
		TweenService:Create(cashLabel, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Size = baseSize }):Play()
	end
	cashValue.Changed:Connect(updateCash)
	updateCash()

	local speedLabel =
		label(gui, "SpeedLevel", UDim2.fromOffset(320, 22), UDim2.new(0.5, 0, 0, 88), Color3.fromRGB(255, 194, 51))
	local function updateSpeed()
		local level = localPlayer:GetAttribute("SpeedLevel")
		local rebirths = localPlayer:GetAttribute("Rebirths")
		local text = "⚡ Speed " .. tostring(if typeof(level) == "number" then level else 0)
		if typeof(rebirths) == "number" and rebirths > 0 then
			text ..= `   ⭐ {rebirths} ({Format.multiplier(Config.REBIRTH_INCOME_MULTIPLIER ^ rebirths)})`
		end
		local friends = localPlayer:GetAttribute("FriendsHere")
		if typeof(friends) == "number" and friends > 0 then
			text ..= `   👥 +{math.round(math.min(friends, Config.FRIEND_BONUS_MAX) * Config.FRIEND_BONUS * 100)}%`
		end
		speedLabel.Text = text
	end
	localPlayer:GetAttributeChangedSignal("SpeedLevel"):Connect(updateSpeed)
	localPlayer:GetAttributeChangedSignal("Rebirths"):Connect(updateSpeed)
	localPlayer:GetAttributeChangedSignal("FriendsHere"):Connect(updateSpeed)
	updateSpeed()

	local function updateIncome()
		local income = localPlayer:GetAttribute("Income")
		incomeLabel.Text = "+" .. Format.cash(if typeof(income) == "number" then income else 0) .. "/s"
	end
	localPlayer:GetAttributeChangedSignal("Income"):Connect(updateIncome)
	updateIncome()

	local function updateCarry()
		local carrying = localPlayer:GetAttribute("Carrying")
		carryLabel.Visible = carrying ~= nil
		if carrying ~= nil then
			carryLabel.Text = `🏃 Carrying {carrying}! Run to your base!`
		end
	end
	localPlayer:GetAttributeChangedSignal("Carrying"):Connect(updateCarry)
	updateCarry()

	local notifyEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Notify") :: RemoteEvent
	notifyEvent.OnClientEvent:Connect(function(text: string, kind: string)
		showNotice(notices, text, kind)
	end)
end

return Hud
