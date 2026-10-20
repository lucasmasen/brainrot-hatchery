--!strict
-- Client-side feel for gadgets: the Bonk Bat's swing animation, and a small cooldown readout above the
-- hotbar for whichever gadget you just used. The server decides what actually happens (server/Gadgets.luau).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Layout = require(script.Parent.Layout)

local BAT_NAME = "Bonk Bat" -- must match Gadgets.BAT_NAME

local localPlayer = Players.LocalPlayer

local GadgetsUI = {}

local hooked: { [Tool]: boolean } = {}
local readyAt: { [string]: number } = {} -- gadget name -> when it's usable again
local cooldownLabel: TextLabel

local function hook(tool: Tool)
	if hooked[tool] then
		return
	end
	hooked[tool] = true
	local restGrip = tool.Grip
	local cooldown = tool:GetAttribute("Cooldown")
	tool.Activated:Connect(function()
		local now = os.clock()
		if now < (readyAt[tool.Name] or 0) then
			return
		end
		readyAt[tool.Name] = now + (if typeof(cooldown) == "number" then cooldown else 1)
		if tool.Name ~= BAT_NAME then
			return -- only the bat has a swing animation
		end
		local started = os.clock()
		local connection: RBXScriptConnection
		connection = RunService.RenderStepped:Connect(function()
			local t = (os.clock() - started) / 0.28
			if t >= 1 or not tool.Parent then
				tool.Grip = restGrip
				connection:Disconnect()
				return
			end
			-- Wind up, smash down, return: a quick 0 -> -110 deg -> 0 arc.
			local angle = math.sin(t * math.pi) * math.rad(-110)
			tool.Grip = restGrip * CFrame.Angles(angle, 0, 0)
		end)
	end)
end

local function watch(container: Instance)
	for _, child in container:GetChildren() do
		if child:IsA("Tool") and child:GetAttribute("GadgetId") ~= nil then
			hook(child)
		end
	end
	container.ChildAdded:Connect(function(child)
		if child:IsA("Tool") and child:GetAttribute("GadgetId") ~= nil then
			hook(child)
		end
	end)
end

function GadgetsUI.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "GadgetCooldown"
	gui.ResetOnSpawn = false
	cooldownLabel = Instance.new("TextLabel")
	cooldownLabel.AnchorPoint = Vector2.new(0.5, 1)
	cooldownLabel.Position = UDim2.new(0.5, 0, 1, -170)
	cooldownLabel.Size = UDim2.fromOffset(260, 28)
	cooldownLabel.BackgroundTransparency = 1
	cooldownLabel.Font = Enum.Font.FredokaOne
	cooldownLabel.TextScaled = true
	cooldownLabel.TextColor3 = Color3.fromRGB(255, 230, 60)
	cooldownLabel.TextStrokeTransparency = 0.2
	cooldownLabel.Text = ""
	cooldownLabel.Visible = false
	cooldownLabel.Parent = gui
	Layout.apply(gui)
	gui.Parent = localPlayer:WaitForChild("PlayerGui")

	-- Show the countdown for the gadget you're holding.
	RunService.RenderStepped:Connect(function()
		local character = localPlayer.Character
		local held = character and character:FindFirstChildOfClass("Tool")
		local remaining = if held then (readyAt[held.Name] or 0) - os.clock() else 0
		cooldownLabel.Visible = remaining > 0
		if held and remaining > 0 then
			cooldownLabel.Text = string.format("%s ready in %.1fs", held.Name, remaining)
		end
	end)

	task.spawn(function()
		watch(localPlayer:WaitForChild("Backpack"))
	end)
	localPlayer.CharacterAdded:Connect(function(character)
		watch(character)
		task.spawn(function()
			watch(localPlayer:WaitForChild("Backpack"))
		end)
	end)
	if localPlayer.Character then
		watch(localPlayer.Character)
	end
end

return GadgetsUI
