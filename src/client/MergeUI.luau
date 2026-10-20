--!strict
-- The Merge Machine panel: opens when you use the machine, lists every brainrot you have 3+ of with a MERGE
-- button ("Toastino Toastarino ×4 → random UNCOMMON"), and closes when you walk away. The server sends the
-- list in the "MergeOptions" attribute (JSON); MERGE fires the Merge remote, which the server checks.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Layout = require(script.Parent.Layout)

local PURPLE = Color3.fromRGB(180, 92, 255)
local CLOSE_DISTANCE = 18

local localPlayer = Players.LocalPlayer

local MergeUI = {}

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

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

function MergeUI.start()
	local mergeRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Merge") :: RemoteEvent

	local gui = Instance.new("ScreenGui")
	gui.Name = "Merge"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 10

	local window = Instance.new("Frame")
	window.Name = "Window"
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Position = UDim2.fromScale(0.5, 0.5)
	window.Size = UDim2.fromOffset(460, 360)
	window.BackgroundColor3 = Color3.fromRGB(24, 16, 44)
	window.Visible = false
	corner(window, 18)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = PURPLE
	stroke.Parent = window
	window.Parent = gui

	label(window, {
		Position = UDim2.fromOffset(18, 10),
		Size = UDim2.new(1, -80, 0, 36),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = PURPLE,
		Text = "🔀 MERGE MACHINE",
	})
	label(window, {
		Position = UDim2.fromOffset(18, 46),
		Size = UDim2.new(1, -36, 0, 18),
		Font = Enum.Font.GothamMedium,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(200, 195, 225),
		Text = "3 of the same brainrot → 1 random brainrot of the next rarity!",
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
	list.Position = UDim2.fromOffset(12, 74)
	list.Size = UDim2.new(1, -24, 1, -86)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	list.Parent = window

	local empty = label(window, {
		Position = UDim2.fromOffset(24, 120),
		Size = UDim2.new(1, -48, 0, 60),
		Font = Enum.Font.GothamMedium,
		TextColor3 = Color3.fromRGB(200, 195, 225),
		Text = "Nothing to merge yet! Get 3 of the same brainrot (🛡️ ones don't count).",
	})

	Layout.apply(gui)
	gui.Parent = localPlayer:WaitForChild("PlayerGui")

	local function render()
		local raw = localPlayer:GetAttribute("MergeOptions")
		if typeof(raw) ~= "string" then
			return
		end
		local ok, info = pcall(function()
			return HttpService:JSONDecode(raw)
		end)
		if not ok or typeof(info) ~= "table" or typeof(info.options) ~= "table" then
			return
		end
		for _, child in list:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		empty.Visible = #info.options == 0
		for i, option in info.options do
			local row = Instance.new("Frame")
			row.LayoutOrder = i
			row.Size = UDim2.new(1, -8, 0, 54)
			row.BackgroundColor3 = Color3.fromRGB(40, 30, 70)
			corner(row, 10)
			local fromColor = Catalog.rarity(option.rarity).color
			local toColor = Catalog.rarity(option.nextRarity).color
			label(row, {
				Position = UDim2.fromOffset(12, 4),
				Size = UDim2.new(1, -140, 0, 24),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = fromColor,
				Text = `{option.name} ×{option.count}`,
			})
			label(row, {
				Position = UDim2.fromOffset(12, 28),
				Size = UDim2.new(1, -140, 0, 20),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = toColor,
				Text = `→ a random {string.upper(option.nextRarity)}`,
			})
			local button = Instance.new("TextButton")
			button.AnchorPoint = Vector2.new(1, 0.5)
			button.Position = UDim2.new(1, -8, 0.5, 0)
			button.Size = UDim2.fromOffset(118, 40)
			button.BackgroundColor3 = PURPLE
			button.Font = Enum.Font.FredokaOne
			button.TextScaled = true
			button.TextColor3 = Color3.new(1, 1, 1)
			button.Text = "MERGE!"
			corner(button, 10)
			button.Activated:Connect(function()
				mergeRemote:FireServer(option.id)
			end)
			button.Parent = row
			row.Parent = list
		end
		window.Visible = true
	end
	localPlayer:GetAttributeChangedSignal("MergeOptions"):Connect(render)
	close.Activated:Connect(function()
		window.Visible = false
	end)

	-- Close when you walk away from the machine.
	RunService.Heartbeat:Connect(function()
		if not window.Visible then
			return
		end
		local character = localPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local map = workspace:FindFirstChild("Map")
		local machine = map and map:FindFirstChild("MergeMachine")
		local body = machine and machine:FindFirstChild("Body")
		if root and root:IsA("BasePart") and body and body:IsA("BasePart") then
			if (root.Position - body.Position).Magnitude > CLOSE_DISTANCE then
				window.Visible = false
			end
		end
	end)
end

return MergeUI
