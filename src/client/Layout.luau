--!strict
-- Phone and tablet layout helpers. Info panels (cash, quests, feed, odds, event pill, banners) get a UIScale so
-- they shrink on small screens; buttons are left at full size so they stay easy to tap. The scale never drops
-- below MIN_SCALE so text stays readable.
-- Studio-only test hook: set the player attribute "ForcePhone" = true to get the phone layout on a PC
-- (812x375 scale and touch buttons).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local REFERENCE = Vector2.new(1100, 620) -- screens at least this big use scale 1
local PHONE = Vector2.new(812, 375)
local MIN_SCALE = 0.75

local localPlayer = Players.LocalPlayer

local Layout = {}

local function forcedPhone(): boolean
	return RunService:IsStudio() and localPlayer:GetAttribute("ForcePhone") == true
end

-- True on phones and tablets (or with the Studio ForcePhone hook): show the big touch buttons.
function Layout.touch(): boolean
	return UserInputService.TouchEnabled or forcedPhone()
end

function Layout.scale(): number
	local size = if forcedPhone() then PHONE else workspace.CurrentCamera.ViewportSize
	return math.clamp(math.min(size.X / REFERENCE.X, size.Y / REFERENCE.Y), MIN_SCALE, 1)
end

-- Gives a ScreenGui a UIScale that follows the screen size.
function Layout.apply(gui: ScreenGui)
	local scale = Instance.new("UIScale")
	scale.Name = "AutoScale"
	scale.Parent = gui
	local function update()
		scale.Scale = Layout.scale()
	end
	update()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	localPlayer:GetAttributeChangedSignal("ForcePhone"):Connect(update)
end

return Layout
