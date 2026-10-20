--!strict
-- Compact quest list in the top-left (under the event pill): three quests, each with a progress bar and
-- its reward. Drawn from the "Quests" player attribute (JSON) that the server keeps up to date.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Layout = require(script.Parent.Layout)

local localPlayer = Players.LocalPlayer

local GREEN = Color3.fromRGB(75, 227, 107)

local QuestUI = {}

type QuestView = { text: string, progress: number, goal: number, reward: string }

function QuestUI.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Quests"
	gui.ResetOnSpawn = false

	local list = Instance.new("Frame")
	list.Name = "List"
	list.Position = UDim2.fromOffset(12, 60)
	list.Size = UDim2.fromOffset(300, 0)
	list.AutomaticSize = Enum.AutomaticSize.Y
	list.BackgroundTransparency = 1
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 4)
	layout.Parent = list
	list.Parent = gui
	Layout.apply(gui)
	gui.Parent = localPlayer:WaitForChild("PlayerGui")

	local rows: { [number]: Frame } = {}
	local function makeRow(index: number): Frame
		local frame = Instance.new("Frame")
		frame.Name = "Quest" .. index
		frame.LayoutOrder = index
		frame.Size = UDim2.fromOffset(300, 34)
		frame.BackgroundColor3 = Color3.fromRGB(24, 16, 44)
		frame.BackgroundTransparency = 0.2
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = frame
		local bar = Instance.new("Frame")
		bar.Name = "Bar"
		bar.Position = UDim2.new(0, 0, 1, -4)
		bar.Size = UDim2.fromOffset(0, 4)
		bar.BackgroundColor3 = GREEN
		bar.BorderSizePixel = 0
		bar.Parent = frame
		local label = Instance.new("TextLabel")
		label.Name = "Text"
		label.Position = UDim2.fromOffset(10, 0)
		label.Size = UDim2.new(1, -90, 1, -4)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextSize = 17
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextColor3 = Color3.new(1, 1, 1)
		label.Parent = frame
		local reward = Instance.new("TextLabel")
		reward.Name = "Reward"
		reward.AnchorPoint = Vector2.new(1, 0)
		reward.Position = UDim2.new(1, -8, 0, 0)
		reward.Size = UDim2.new(0, 80, 1, -4)
		reward.BackgroundTransparency = 1
		reward.Font = Enum.Font.FredokaOne
		reward.TextSize = 16
		reward.TextXAlignment = Enum.TextXAlignment.Right
		reward.TextColor3 = Color3.fromRGB(255, 230, 60)
		reward.Parent = frame
		frame.Parent = list
		return frame
	end
	local function row(index: number): (TextLabel, TextLabel, Frame)
		local existing: Frame? = rows[index]
		local frame = if existing then existing else makeRow(index)
		rows[index] = frame
		return frame:FindFirstChild("Text") :: TextLabel,
			frame:FindFirstChild("Reward") :: TextLabel,
			frame:FindFirstChild("Bar") :: Frame
	end

	local function refresh()
		local raw = localPlayer:GetAttribute("Quests")
		local ok, quests = pcall(function()
			return HttpService:JSONDecode(if typeof(raw) == "string" then raw else "[]")
		end)
		if not ok or typeof(quests) ~= "table" then
			return
		end
		for i, quest in quests :: { QuestView } do
			local label, reward, bar = row(i)
			label.Text = `{quest.text}  {quest.progress}/{quest.goal}`
			reward.Text = "+" .. quest.reward
			TweenService:Create(
				bar,
				TweenInfo.new(0.25),
				{ Size = UDim2.new(math.clamp(quest.progress / quest.goal, 0, 1), 0, 0, 4) }
			):Play()
		end
	end
	localPlayer:GetAttributeChangedSignal("Quests"):Connect(refresh)
	refresh()
end

return QuestUI
