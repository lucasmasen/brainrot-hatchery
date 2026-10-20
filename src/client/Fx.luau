--!strict
-- The "juice" (DESIGN.md pillar 2): floating cash numbers over your brainrots, coin bursts, camera punches,
-- rarity particle bursts and big slide-in banners. Most effects come from the server's Fx event; cash pops
-- run locally from the brainrots' Income attribute. Respects the player's Reduce Effects setting.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Format = require(ReplicatedStorage.Shared.Format)

local PROMPT_TAG = "PlacedBrainrotPrompt" -- must match Plots.PROMPT_TAG
local CASH_GREEN = Color3.fromRGB(75, 227, 107)
local GOLD = Color3.fromRGB(255, 205, 50)

local localPlayer = Players.LocalPlayer

local Fx = {}

local playerGui: PlayerGui
local bannerGui: ScreenGui
local fxFolder: Folder
local baseFov = 70
local punchTween: Tween? = nil

local function reduced(): boolean
	return localPlayer:GetAttribute("ReduceEffects") == true
end

local function invisibleAnchor(position: Vector3): Part
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.2
	anchor.Position = position
	anchor.Parent = fxFolder
	return anchor
end

-- A number that floats up and fades, e.g. "+$12".
local function floatText(adornee: BasePart, text: string, color: Color3, size: number)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(160 * size, 50 * size)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = 90
	gui.Adornee = adornee
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = color
	label.TextStrokeTransparency = 0
	label.Parent = gui
	gui.Parent = playerGui -- billboards only draw as direct children of PlayerGui

	local info = TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(gui, info, { StudsOffsetWorldSpace = Vector3.new(0, 7, 0) }):Play()
	TweenService:Create(label, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(gui, 1.1)
end

local function punch(strength: number)
	if reduced() then
		return
	end
	local camera = workspace.CurrentCamera
	if punchTween then
		punchTween:Cancel()
	end
	camera.FieldOfView = baseFov + strength
	local back = TweenService:Create(
		camera,
		TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ FieldOfView = baseFov }
	)
	punchTween = back
	back:Play()
end

local function burst(position: Vector3, color: Color3, size: number)
	local anchor = invisibleAnchor(position)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(color)
	emitter.LightEmission = 0.8
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9 * size), NumberSequenceKeypoint.new(1, 0) })
	emitter.Speed = NumberRange.new(14 * size, 28 * size)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Lifetime = NumberRange.new(0.5, 0.9)
	emitter.Drag = 3
	emitter.Rate = 0
	emitter.Parent = anchor
	emitter:Emit(if reduced() then 8 else math.floor(30 * size))
	Debris:AddItem(anchor, 1.5)
end

local function coins(position: Vector3, amount: number)
	local count = if reduced() then 4 else math.clamp(6 + math.floor(math.log10(math.max(amount, 1)) * 3), 6, 18)
	for _ = 1, count do
		local coin = Instance.new("Part")
		coin.Shape = Enum.PartType.Cylinder
		coin.Size = Vector3.new(0.25, 1.1, 1.1)
		coin.Color = GOLD
		coin.Material = Enum.Material.Neon
		coin.CanCollide = false
		coin.CanQuery = false
		coin.CanTouch = false
		coin.Position = position + Vector3.new(0, 1.5, 0)
		coin.Parent = fxFolder
		local angle = math.random() * math.pi * 2
		coin.AssemblyLinearVelocity = Vector3.new(math.cos(angle) * 12, 26 + math.random() * 12, math.sin(angle) * 12)
		coin.AssemblyAngularVelocity = Vector3.new(math.random() * 20, math.random() * 20, 0)
		Debris:AddItem(coin, 0.9)
	end
	local anchor = invisibleAnchor(position + Vector3.new(0, 2, 0))
	floatText(anchor, "+" .. Format.cash(amount), GOLD, 1.6)
	Debris:AddItem(anchor, 1.2)
end

local function banner(text: string, color: Color3)
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(1.5, 0.28)
	label.Size = UDim2.new(0.7, 0, 0, 90)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = color
	label.TextStrokeColor3 = Color3.fromRGB(20, 10, 40)
	label.TextStrokeTransparency = 0
	label.Rotation = -4
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(820, 90)
	limit.Parent = label
	label.Parent = bannerGui

	local slideIn = TweenService:Create(
		label,
		TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Position = UDim2.fromScale(0.5, 0.28) }
	)
	slideIn:Play()
	task.delay(1.2, function()
		local out = TweenService:Create(
			label,
			TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = UDim2.fromScale(-0.5, 0.28), TextTransparency = 1, TextStrokeTransparency = 1 }
		)
		out:Play()
		out.Completed:Wait()
		label:Destroy()
	end)
end

-- Every second, float "+$X" over each of your own brainrots that's earning.
local function cashPops()
	while true do
		task.wait(1)
		for _, prompt in CollectionService:GetTagged(PROMPT_TAG) do
			if
				prompt:IsA("ProximityPrompt")
				and prompt:GetAttribute("OwnerUserId") == localPlayer.UserId
				and prompt:GetAttribute("Carried") ~= true
			then
				local body = prompt.Parent
				local model = body and body.Parent
				local income = model and model:GetAttribute("Income")
				if body and body:IsA("BasePart") and typeof(income) == "number" and income > 0 then
					floatText(body, "+" .. Format.cash(income), CASH_GREEN, 0.8)
				end
			end
		end
	end
end

function Fx.start()
	playerGui = localPlayer:WaitForChild("PlayerGui") :: PlayerGui
	bannerGui = Instance.new("ScreenGui")
	bannerGui.Name = "Banners"
	bannerGui.ResetOnSpawn = false
	bannerGui.Parent = playerGui
	fxFolder = Instance.new("Folder")
	fxFolder.Name = "LocalFx"
	fxFolder.Parent = workspace
	baseFov = workspace.CurrentCamera.FieldOfView

	local fxEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Fx") :: RemoteEvent
	fxEvent.OnClientEvent:Connect(function(payload: { [string]: any })
		local kind = payload.kind
		if kind == "punch" and typeof(payload.strength) == "number" then
			punch(payload.strength)
		elseif kind == "burst" and typeof(payload.position) == "Vector3" and typeof(payload.color) == "Color3" then
			burst(payload.position, payload.color, if typeof(payload.size) == "number" then payload.size else 1)
		elseif kind == "coins" and typeof(payload.position) == "Vector3" and typeof(payload.amount) == "number" then
			coins(payload.position, payload.amount)
		elseif kind == "banner" and typeof(payload.text) == "string" and typeof(payload.color) == "Color3" then
			banner(payload.text, payload.color)
		end
	end)

	task.spawn(cashPops)
end

return Fx
