--!strict
-- A pill in the top-left showing the mini-event countdown ("⚡ SPEED FRENZY in 0:08") and, while an event
-- runs, its name and time left ("🍀 LUCKY BELT · 0:23"), pulsing so it's hard to miss.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Layout = require(script.Parent.Layout)

local localPlayer = Players.LocalPlayer

local EventsUI = {}

local function clock(seconds: number): string
	local total = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", total // 60, total % 60)
end

function EventsUI.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Events"
	gui.ResetOnSpawn = false

	local pill = Instance.new("TextLabel")
	pill.Name = "Pill"
	pill.Position = UDim2.fromOffset(12, 8)
	pill.Size = UDim2.fromOffset(320, 44)
	pill.BackgroundColor3 = Color3.fromRGB(28, 20, 50)
	pill.BackgroundTransparency = 0.1
	pill.Font = Enum.Font.FredokaOne
	pill.TextScaled = true
	pill.TextColor3 = Color3.new(1, 1, 1)
	pill.Text = "" -- never flash the default "Label" text
	pill.Visible = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = pill
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 14)
	padding.PaddingRight = UDim.new(0, 14)
	padding.PaddingTop = UDim.new(0, 6)
	padding.PaddingBottom = UDim.new(0, 6)
	padding.Parent = pill
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.fromRGB(255, 194, 51)
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = pill
	pill.Parent = gui
	Layout.apply(gui)
	gui.Parent = localPlayer:WaitForChild("PlayerGui")

	RunService.RenderStepped:Connect(function()
		local now = workspace:GetServerTimeNow()
		local name = workspace:GetAttribute("EventName")
		local endsAt = workspace:GetAttribute("EventEndsAt")
		local nextName = workspace:GetAttribute("NextEventName")
		local nextAt = workspace:GetAttribute("NextEventAt")
		if typeof(name) == "string" and typeof(endsAt) == "number" and endsAt > now then
			pill.Visible = true
			pill.Text = `{name} · {clock(endsAt - now)}`
			stroke.Color = Color3.fromRGB(255, 61, 139)
			stroke.Thickness = 3 + math.abs(math.sin(os.clock() * 5)) * 2
		elseif typeof(nextName) == "string" and typeof(nextAt) == "number" and nextAt > now then
			pill.Visible = true
			pill.Text = `{nextName} in {clock(nextAt - now)}`
			stroke.Color = Color3.fromRGB(255, 194, 51)
			stroke.Thickness = 3
		else
			pill.Visible = false
		end
	end)
end

return EventsUI
