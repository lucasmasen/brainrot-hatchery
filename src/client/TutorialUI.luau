--!strict
-- Draws the new-player tips the server sets in TutorialText / TutorialTarget: a bright banner near the
-- bottom of the screen and a big bouncing arrow over the target, both local to this player.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Layout = require(script.Parent.Layout)

local localPlayer = Players.LocalPlayer

local TutorialUI = {}

function TutorialUI.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Tutorial"
	gui.ResetOnSpawn = false

	local banner = Instance.new("TextLabel")
	banner.Name = "Tip"
	banner.AnchorPoint = Vector2.new(0.5, 1)
	banner.Position = UDim2.new(0.5, 0, 1, -24)
	banner.Size = UDim2.new(0.6, 0, 0, 52)
	banner.BackgroundColor3 = Color3.fromRGB(255, 61, 139)
	banner.Font = Enum.Font.FredokaOne
	banner.TextScaled = true
	banner.TextColor3 = Color3.new(1, 1, 1)
	banner.TextStrokeTransparency = 0.4
	banner.Visible = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = banner
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 230, 60)
	stroke.Thickness = 3
	stroke.Parent = banner
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 12)
	padding.PaddingRight = UDim.new(0, 12)
	padding.PaddingTop = UDim.new(0, 6)
	padding.PaddingBottom = UDim.new(0, 6)
	padding.Parent = banner
	local sizeLimit = Instance.new("UISizeConstraint")
	sizeLimit.MaxSize = Vector2.new(720, 52)
	sizeLimit.Parent = banner
	banner.Parent = gui

	Layout.apply(gui)
	gui.Parent = localPlayer:WaitForChild("PlayerGui")

	-- A local-only 3D arrow: a neon shaft over a stepped cone, spinning and bouncing over the target.
	local arrow = Instance.new("Model")
	arrow.Name = "TutorialArrow"
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Anchored = true
	root.Transparency = 1
	root.Size = Vector3.one
	root.Parent = arrow
	local pieces = {
		{ diameter = 1.6, height = 4.5, y = 5.1, color = Color3.fromRGB(255, 230, 60) },
		{ diameter = 5, height = 1, y = 2.4, color = Color3.fromRGB(255, 61, 139) },
		{ diameter = 3.7, height = 1, y = 1.4, color = Color3.fromRGB(255, 61, 139) },
		{ diameter = 2.4, height = 1, y = 0.4, color = Color3.fromRGB(255, 61, 139) },
		{ diameter = 1, height = 1, y = -0.6, color = Color3.fromRGB(255, 230, 60) },
	}
	for _, piece in pieces do
		local part = Instance.new("Part")
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(piece.height, piece.diameter, piece.diameter)
		part.CFrame = CFrame.new(0, piece.y, 0) * CFrame.Angles(0, 0, math.rad(90))
		part.Color = piece.color
		part.Material = Enum.Material.Neon
		part.Anchored = false
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = part
		weld.Parent = part
		part.Parent = arrow
	end
	arrow.PrimaryPart = root

	local target: Vector3? = nil
	local arrowVisible = false

	local function refresh()
		local text = localPlayer:GetAttribute("TutorialText")
		banner.Visible = typeof(text) == "string"
		if typeof(text) == "string" then
			banner.Text = text
		end
		local value = localPlayer:GetAttribute("TutorialTarget")
		target = if typeof(value) == "Vector3" then value else nil
		arrowVisible = target ~= nil
		arrow.Parent = if arrowVisible then workspace else nil
	end
	localPlayer:GetAttributeChangedSignal("TutorialText"):Connect(refresh)
	localPlayer:GetAttributeChangedSignal("TutorialTarget"):Connect(refresh)
	refresh()

	-- Bounce the arrow and pulse the banner so they're impossible to miss.
	RunService.RenderStepped:Connect(function()
		if not (arrowVisible or banner.Visible) then
			return
		end
		local t = os.clock()
		stroke.Thickness = 3 + math.sin(t * 6) * 1.5
		local point = target
		if point then
			local bounce = math.abs(math.sin(t * 4)) * 2.5
			root.CFrame = CFrame.new(point + Vector3.new(0, 2 + bounce, 0)) * CFrame.Angles(0, t * 2, 0)
		end
	end)
end

return TutorialUI
