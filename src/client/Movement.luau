--!strict
-- Movement kit (DESIGN.md pillar 4): a dash (Q, or the on-screen button on phones) with a pink trail and a
-- 3s cooldown, and a double jump with a little puff. A small Valorant-style ability bar shows what's ready.
-- No dashing while carrying something, so chases stay fair. Character movement is client-owned in Roblox,
-- so this lives on the client.

local ContextActionService = game:GetService("ContextActionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Sfx = require(script.Parent.Sfx)

local PINK = Color3.fromRGB(255, 61, 139)
local READY = Color3.fromRGB(75, 227, 107)
local DIM = Color3.fromRGB(70, 60, 100)

local localPlayer = Players.LocalPlayer

local Movement = {}

local dashReadyAt = 0
local usedDoubleJump = false
local lastJumpRequest = 0
local leftGroundAt = 0

local function character(): (Model?, Humanoid?, BasePart?)
	local char = localPlayer.Character
	if not char then
		return nil, nil, nil
	end
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if humanoid and root and root:IsA("BasePart") and humanoid.Health > 0 then
		return char, humanoid, root
	end
	return nil, nil, nil
end

local function puff(position: Vector3, color: Color3)
	local ball = Instance.new("Part")
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.one * 1.5
	ball.Color = color
	ball.Material = Enum.Material.Neon
	ball.Transparency = 0.35
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CanTouch = false
	ball.Position = position
	ball.Parent = workspace
	TweenService:Create(ball, TweenInfo.new(0.3), { Size = Vector3.one * 6, Transparency = 1 }):Play()
	Debris:AddItem(ball, 0.35)
end

local function dash()
	local _, humanoid, root = character()
	if not humanoid or not root then
		return
	end
	if
		os.clock() < dashReadyAt
		or localPlayer:GetAttribute("Carrying") ~= nil
		or localPlayer:GetAttribute("Bubbled") == true
	then
		return
	end
	-- Dash where you're moving, or where you're facing if standing still.
	local direction = humanoid.MoveDirection
	if direction.Magnitude < 0.1 then
		direction = root.CFrame.LookVector
	end
	direction = Vector3.new(direction.X, 0, direction.Z).Unit
	dashReadyAt = os.clock() + Config.DASH_COOLDOWN

	local attachment = Instance.new("Attachment")
	attachment.Parent = root
	local push = Instance.new("LinearVelocity")
	push.Attachment0 = attachment
	push.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	push.PrimaryTangentAxis = Vector3.xAxis
	push.SecondaryTangentAxis = Vector3.zAxis
	push.RelativeTo = Enum.ActuatorRelativeTo.World
	push.PlaneVelocity = Vector2.new(direction.X, direction.Z) * Config.DASH_SPEED
	push.MaxForce = math.huge
	push.Parent = root

	local top = Instance.new("Attachment")
	top.Position = Vector3.new(0, 1.2, 0)
	top.Parent = root
	local bottom = Instance.new("Attachment")
	bottom.Position = Vector3.new(0, -1.2, 0)
	bottom.Parent = root
	local trail = Instance.new("Trail")
	trail.Attachment0 = top
	trail.Attachment1 = bottom
	trail.Color = ColorSequence.new(PINK, Color3.fromRGB(255, 194, 51))
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.Lifetime = 0.25
	trail.LightEmission = 0.8
	trail.Parent = root

	puff(root.Position, PINK)
	Sfx.play("dash")
	Debris:AddItem(push, Config.DASH_DURATION)
	Debris:AddItem(attachment, Config.DASH_DURATION)
	Debris:AddItem(trail, Config.DASH_DURATION + 0.3)
	Debris:AddItem(top, Config.DASH_DURATION + 0.3)
	Debris:AddItem(bottom, Config.DASH_DURATION + 0.3)
end

local function onJumpRequest()
	local now = os.clock()
	local fresh = now - lastJumpRequest > 0.2 -- holding jump doesn't trigger it; a new press does
	lastJumpRequest = now
	local _, humanoid, root = character()
	if not humanoid or not root or usedDoubleJump or not fresh then
		return
	end
	local state = humanoid:GetState()
	local airborne = state == Enum.HumanoidStateType.Freefall or state == Enum.HumanoidStateType.Jumping
	if airborne and now - leftGroundAt > 0.15 then
		usedDoubleJump = true
		local velocity = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(velocity.X, Config.DOUBLE_JUMP_POWER, velocity.Z)
		puff(root.Position - Vector3.new(0, 2.5, 0), Color3.new(1, 1, 1))
		Sfx.play("jump")
	end
end

local function watchCharacter(char: Model)
	local humanoid = char:WaitForChild("Humanoid") :: Humanoid
	usedDoubleJump = false
	humanoid.StateChanged:Connect(function(old, new)
		local grounded = new == Enum.HumanoidStateType.Landed
			or new == Enum.HumanoidStateType.Running
			or new == Enum.HumanoidStateType.RunningNoPhysics
		local inAir = new == Enum.HumanoidStateType.Jumping or new == Enum.HumanoidStateType.Freefall
		local wasInAir = old == Enum.HumanoidStateType.Jumping or old == Enum.HumanoidStateType.Freefall
		if grounded then
			usedDoubleJump = false
		elseif inAir and not wasInAir then
			leftGroundAt = os.clock()
		end
	end)
end

local function slot(parent: Instance, order: number, key: string, name: string): (Frame, TextLabel, UIStroke)
	local frame = Instance.new("Frame")
	frame.LayoutOrder = order
	frame.Size = UDim2.fromOffset(64, 64)
	frame.BackgroundColor3 = Color3.fromRGB(28, 20, 50)
	frame.BackgroundTransparency = 0.15
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 4
	stroke.Color = READY
	stroke.Parent = frame
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 0.62)
	label.Position = UDim2.fromScale(0, 0.08)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Text = name
	label.Parent = frame
	local keyLabel = Instance.new("TextLabel")
	keyLabel.Size = UDim2.fromScale(1, 0.3)
	keyLabel.Position = UDim2.fromScale(0, 0.66)
	keyLabel.BackgroundTransparency = 1
	keyLabel.Font = Enum.Font.FredokaOne
	keyLabel.TextScaled = true
	keyLabel.TextColor3 = Color3.fromRGB(255, 230, 60)
	keyLabel.Text = key
	keyLabel.Parent = frame
	frame.Parent = parent
	return frame, label, stroke
end

function Movement.start()
	ContextActionService:BindAction("Dash", function(_, inputState)
		if inputState == Enum.UserInputState.Begin then
			dash()
		end
		return Enum.ContextActionResult.Sink
	end, true, Enum.KeyCode.Q, Enum.KeyCode.ButtonX)
	ContextActionService:SetTitle("Dash", "DASH")
	ContextActionService:SetPosition("Dash", UDim2.new(1, -150, 1, -150))

	UserInputService.JumpRequest:Connect(onJumpRequest)
	localPlayer.CharacterAdded:Connect(watchCharacter)
	if localPlayer.Character then
		task.spawn(watchCharacter, localPlayer.Character)
	end

	-- Ability bar: DASH and DOUBLE JUMP.
	local gui = Instance.new("ScreenGui")
	gui.Name = "Abilities"
	gui.ResetOnSpawn = false
	local bar = Instance.new("Frame")
	-- Right edge, above where Roblox puts the phone jump button, clear of the center notices.
	bar.AnchorPoint = Vector2.new(1, 1)
	bar.Position = UDim2.new(1, -24, 1, -190)
	bar.Size = UDim2.fromOffset(150, 70)
	bar.BackgroundTransparency = 1
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = bar
	bar.Parent = gui
	local dashFrame, dashLabel, dashStroke = slot(bar, 1, if UserInputService.TouchEnabled then "TAP" else "Q", "💨")
	local jumpFrame, _, jumpStroke = slot(bar, 2, "x2", "⬆")
	gui.Parent = localPlayer:WaitForChild("PlayerGui")

	RunService.RenderStepped:Connect(function()
		local remaining = dashReadyAt - os.clock()
		local blocked = localPlayer:GetAttribute("Carrying") ~= nil
		if remaining > 0 then
			dashLabel.Text = string.format("%.1f", remaining)
			dashStroke.Color = DIM
		else
			dashLabel.Text = "💨"
			dashStroke.Color = if blocked then DIM else READY
		end
		dashFrame.BackgroundTransparency = if remaining > 0 or blocked then 0.5 else 0.15
		jumpStroke.Color = if usedDoubleJump then DIM else PINK
		jumpFrame.BackgroundTransparency = if usedDoubleJump then 0.5 else 0.15
	end)
end

return Movement
