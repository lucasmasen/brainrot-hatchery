--!strict
-- A ⚙ button that opens a small settings panel with two saved toggles: Reduce Effects (no screen punch or
-- flashes, fewer particles) and Music on/off. The panel shows whatever the server has
-- saved (the ReduceEffects attribute), so it's always in sync.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local localPlayer = Players.LocalPlayer

local SettingsUI = {}

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

function SettingsUI.start()
	local setSetting = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SetSetting") :: RemoteEvent

	local gui = Instance.new("ScreenGui")
	gui.Name = "Settings"
	gui.ResetOnSpawn = false

	local button = Instance.new("TextButton")
	button.Name = "Open"
	button.AnchorPoint = Vector2.new(0, 0.5)
	button.Position = UDim2.new(0, 12, 0.42, 0)
	button.Size = UDim2.fromOffset(52, 52)
	button.BackgroundColor3 = Color3.fromRGB(180, 92, 255)
	button.Font = Enum.Font.FredokaOne
	button.TextScaled = true
	button.Text = "⚙"
	button.TextColor3 = Color3.new(1, 1, 1)
	corner(button, 14)
	button.Parent = gui

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0, 0.5)
	panel.Position = UDim2.new(0, 74, 0.42, 0)
	panel.Size = UDim2.fromOffset(260, 134)
	panel.AutomaticSize = Enum.AutomaticSize.Y
	panel.BackgroundColor3 = Color3.fromRGB(28, 20, 50)
	panel.Visible = false
	corner(panel, 14)
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(180, 92, 255)
	stroke.Thickness = 3
	stroke.Parent = panel
	panel.Parent = gui

	local toggle = Instance.new("TextButton")
	toggle.Name = "ReduceEffects"
	toggle.Position = UDim2.fromOffset(10, 10)
	toggle.Size = UDim2.new(1, -20, 0, 54)
	toggle.Font = Enum.Font.FredokaOne
	toggle.TextScaled = true
	toggle.TextColor3 = Color3.new(1, 1, 1)
	corner(toggle, 10)
	toggle.Parent = panel

	local function refresh()
		local on = localPlayer:GetAttribute("ReduceEffects") == true
		toggle.Text = if on then "Reduce Effects: ON" else "Reduce Effects: OFF"
		toggle.BackgroundColor3 = if on then Color3.fromRGB(75, 227, 107) else Color3.fromRGB(90, 80, 120)
	end
	localPlayer:GetAttributeChangedSignal("ReduceEffects"):Connect(refresh)
	refresh()

	button.Activated:Connect(function()
		panel.Visible = not panel.Visible
	end)
	toggle.Activated:Connect(function()
		setSetting:FireServer("ReduceEffects", localPlayer:GetAttribute("ReduceEffects") ~= true)
	end)

	-- Music on/off (saved).
	local music = toggle:Clone()
	music.Name = "Music"
	music.Position = UDim2.fromOffset(10, 70)
	music.Parent = panel
	local function refreshMusic()
		local off = localPlayer:GetAttribute("MusicOff") == true
		music.Text = if off then "🔇 Music: OFF" else "🎵 Music: ON"
		music.BackgroundColor3 = if off then Color3.fromRGB(90, 80, 120) else Color3.fromRGB(75, 227, 107)
	end
	localPlayer:GetAttributeChangedSignal("MusicOff"):Connect(refreshMusic)
	refreshMusic()
	music.Activated:Connect(function()
		setSetting:FireServer("MusicOff", localPlayer:GetAttribute("MusicOff") ~= true)
	end)

	-- Group bonus line (only once the group exists in Config).
	if Config.GROUP_ID ~= 0 then
		local group = Instance.new("TextLabel")
		group.Name = "Group"
		group.Position = UDim2.fromOffset(10, 132)
		group.Size = UDim2.new(1, -20, 0, 34)
		group.BackgroundTransparency = 1
		group.Font = Enum.Font.FredokaOne
		group.TextScaled = true
		group.TextColor3 = Color3.fromRGB(120, 230, 255)
		group.Parent = panel
		local spacer = Instance.new("Frame")
		spacer.Name = "Bottom"
		spacer.Position = UDim2.fromOffset(0, 166)
		spacer.Size = UDim2.fromOffset(1, 8)
		spacer.BackgroundTransparency = 1
		spacer.Parent = panel
		local function refreshGroup()
			group.Text = if localPlayer:GetAttribute("GroupBonus") == true
				then "👥 Group bonus: +10% cash ✅"
				else "👥 Join our Roblox group for +10% cash!"
		end
		localPlayer:GetAttributeChangedSignal("GroupBonus"):Connect(refreshGroup)
		refreshGroup()
	end

	gui.Parent = localPlayer:WaitForChild("PlayerGui")
end

return SettingsUI
