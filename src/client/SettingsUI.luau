--!strict
-- A ⚙ button that opens a small settings panel with two saved toggles: Reduce Effects (no screen punch or
-- flashes, fewer particles) and Music on/off. The panel shows whatever the server has
-- saved (the ReduceEffects attribute), so it's always in sync.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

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
	panel.Size = UDim2.fromOffset(260, 302)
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

	-- 🎟️ Codes: type a code, tap REDEEM; the server answers in the CodeResult attribute.
	local redeemRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RedeemCode") :: RemoteEvent
	local box = Instance.new("TextBox")
	box.Name = "CodeBox"
	box.Position = UDim2.fromOffset(10, 132)
	box.Size = UDim2.new(1, -112, 0, 40)
	box.BackgroundColor3 = Color3.fromRGB(45, 34, 80)
	box.Font = Enum.Font.FredokaOne
	box.TextScaled = true
	box.TextColor3 = Color3.new(1, 1, 1)
	box.PlaceholderText = "🎟️ Enter code"
	box.PlaceholderColor3 = Color3.fromRGB(170, 160, 200)
	box.Text = ""
	box.ClearTextOnFocus = false
	corner(box, 10)
	box.Parent = panel
	local redeem = Instance.new("TextButton")
	redeem.Name = "Redeem"
	redeem.AnchorPoint = Vector2.new(1, 0)
	redeem.Position = UDim2.new(1, -10, 0, 132)
	redeem.Size = UDim2.fromOffset(92, 40)
	redeem.BackgroundColor3 = Color3.fromRGB(255, 194, 51)
	redeem.Font = Enum.Font.FredokaOne
	redeem.TextScaled = true
	redeem.TextColor3 = Color3.fromRGB(40, 25, 60)
	redeem.Text = "REDEEM"
	corner(redeem, 10)
	redeem.Parent = panel
	local result = Instance.new("TextLabel")
	result.Name = "CodeResult"
	result.Position = UDim2.fromOffset(10, 176)
	result.Size = UDim2.new(1, -20, 0, 26)
	result.BackgroundTransparency = 1
	result.Font = Enum.Font.GothamBold
	result.TextScaled = true
	result.TextColor3 = Color3.fromRGB(220, 215, 240)
	result.Text = ""
	result.Parent = panel
	redeem.Activated:Connect(function()
		if box.Text ~= "" then
			redeemRemote:FireServer(box.Text)
		end
	end)
	localPlayer:GetAttributeChangedSignal("CodeResult"):Connect(function()
		local text = localPlayer:GetAttribute("CodeResult")
		result.Text = if typeof(text) == "string" then text else ""
		if typeof(text) == "string" and string.sub(text, 1, 3) == "✅" then
			box.Text = ""
		end
	end)

	-- 📨 Invite friends (Roblox's own invite screen). Friends in your server give +10% cash each.
	local invite = music:Clone()
	invite.Name = "Invite"
	invite.Position = UDim2.fromOffset(10, 206)
	invite.Size = UDim2.new(1, -20, 0, 40)
	invite.BackgroundColor3 = Color3.fromRGB(63, 169, 255)
	invite.Text = "📨 Invite friends (+10% cash each!)"
	invite.Parent = panel
	invite.Activated:Connect(function()
		pcall(function()
			if SocialService:CanSendGameInviteAsync(localPlayer) then
				SocialService:PromptGameInvite(localPlayer)
			end
		end)
	end)

	-- 🐾 Buddy on/off (saved): hides your buddy for everyone.
	local buddy = music:Clone()
	buddy.Name = "Buddy"
	buddy.Position = UDim2.fromOffset(10, 252)
	buddy.Size = UDim2.new(1, -20, 0, 40)
	buddy.Parent = panel
	local function refreshBuddy()
		local off = localPlayer:GetAttribute("BuddyOff") == true
		buddy.Text = if off then "🐾 Buddy: OFF" else "🐾 Buddy: ON"
		buddy.BackgroundColor3 = if off then Color3.fromRGB(90, 80, 120) else Color3.fromRGB(75, 227, 107)
	end
	localPlayer:GetAttributeChangedSignal("BuddyOff"):Connect(refreshBuddy)
	refreshBuddy()
	buddy.Activated:Connect(function()
		setSetting:FireServer("BuddyOff", localPlayer:GetAttribute("BuddyOff") ~= true)
	end)

	-- Group bonus line (only once the group exists in Config).
	if Config.GROUP_ID ~= 0 then
		local group = Instance.new("TextLabel")
		group.Name = "Group"
		group.Position = UDim2.fromOffset(10, 298)
		group.Size = UDim2.new(1, -20, 0, 34)
		group.BackgroundTransparency = 1
		group.Font = Enum.Font.FredokaOne
		group.TextScaled = true
		group.TextColor3 = Color3.fromRGB(120, 230, 255)
		group.Parent = panel
		local spacer = Instance.new("Frame")
		spacer.Name = "Bottom"
		spacer.Position = UDim2.fromOffset(0, 332)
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
