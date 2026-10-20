--!strict
-- Fortnite-style feed in the top-right: steals, catches, and (later) rare hatches and events.
-- The server sends ready-made, escaped RichText lines; entries slide in, then fade out after 5 seconds.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Layout = require(script.Parent.Layout)

local MAX_ENTRIES = 5
local MAX_ENTRIES_TOUCH = 2
local LIFETIME = 5

local FeedUI = {}

local order = 0

function FeedUI.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Feed"
	gui.ResetOnSpawn = false

	local list = Instance.new("Frame")
	list.Name = "Entries"
	list.AnchorPoint = Vector2.new(1, 0)
	list.Position = UDim2.new(1, -12, 0, 12)
	list.Size = UDim2.fromOffset(380, 220)
	list.BackgroundTransparency = 1
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	layout.Padding = UDim.new(0, 4)
	layout.Parent = list
	list.Parent = gui

	Layout.apply(gui)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local function add(richText: string)
		order += 1
		local entry = Instance.new("TextLabel")
		entry.LayoutOrder = order
		entry.Size = UDim2.new(1, 0, 0, 30)
		entry.BackgroundColor3 = Color3.fromRGB(18, 14, 34)
		entry.BackgroundTransparency = 0.25
		entry.RichText = true
		entry.Font = Enum.Font.FredokaOne
		entry.TextSize = 18
		entry.TextXAlignment = Enum.TextXAlignment.Right
		entry.TextColor3 = Color3.new(1, 1, 1)
		entry.TextStrokeTransparency = 0.5
		entry.Text = richText
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = entry
		local padding = Instance.new("UIPadding")
		padding.PaddingRight = UDim.new(0, 10)
		padding.PaddingLeft = UDim.new(0, 10)
		padding.Parent = entry
		local accent = Instance.new("Frame")
		accent.Size = UDim2.new(0, 4, 1, 0)
		accent.Position = UDim2.new(1, 6, 0, 0)
		accent.BackgroundColor3 = Color3.fromRGB(255, 61, 139)
		accent.BorderSizePixel = 0
		accent.Parent = entry
		entry.Parent = list

		-- Slide in from the right.
		local scale = Instance.new("UIScale")
		scale.Scale = 0.6
		scale.Parent = entry
		TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()

		-- Keep only the newest few.
		local entries = {}
		for _, child in list:GetChildren() do
			if child:IsA("TextLabel") then
				table.insert(entries, child)
			end
		end
		table.sort(entries, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		-- Phones keep the feed short so it never reaches the ability buttons on the right.
		local limit = if Layout.touch() then MAX_ENTRIES_TOUCH else MAX_ENTRIES
		for i = 1, #entries - limit do
			entries[i]:Destroy()
		end

		task.delay(LIFETIME, function()
			if entry.Parent then
				local fade = TweenInfo.new(0.4)
				TweenService:Create(entry, fade, { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
				TweenService:Create(accent, fade, { BackgroundTransparency = 1 }):Play()
				task.wait(0.4)
				entry:Destroy()
			end
		end)
	end

	local feedEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Feed") :: RemoteEvent
	feedEvent.OnClientEvent:Connect(add)
end

return FeedUI
