--!strict
-- After someone steals from you, the server sets RevengeTarget (their UserId) and RevengeUntil (server time).
-- This draws a big red "😤 REVENGE x2" marker with a countdown over that player's head, for you only.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local localPlayer = Players.LocalPlayer

local RevengeUI = {}

function RevengeUI.start()
	local gui = Instance.new("BillboardGui")
	gui.Name = "RevengeMarker"
	gui.Size = UDim2.fromOffset(180, 56)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3.5, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.Enabled = false
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 70, 70)
	label.TextStrokeTransparency = 0
	label.Text = ""
	label.Parent = gui
	gui.Parent = localPlayer:WaitForChild("PlayerGui") -- billboards draw as direct children of PlayerGui

	RunService.RenderStepped:Connect(function()
		local targetId = localPlayer:GetAttribute("RevengeTarget")
		local untilTime = localPlayer:GetAttribute("RevengeUntil")
		local target = if typeof(targetId) == "number" then Players:GetPlayerByUserId(targetId) else nil
		local head = target and target.Character and target.Character:FindFirstChild("Head")
		local remaining = if typeof(untilTime) == "number" then untilTime - workspace:GetServerTimeNow() else 0
		if head and head:IsA("BasePart") and remaining > 0 then
			gui.Adornee = head
			gui.Enabled = true
			label.Text = string.format("😤 REVENGE x2 · %ds", math.ceil(remaining))
		else
			gui.Enabled = false
		end
	end)
end

return RevengeUI
