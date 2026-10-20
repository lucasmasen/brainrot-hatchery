--!strict
-- The "juice" (DESIGN.md pillar 2): floating cash numbers over your brainrots, coin bursts, camera punches,
-- rarity particle bursts and big slide-in banners. Most effects come from the server's Fx event; cash pops
-- run locally from the brainrots' Income attribute. Respects the player's Reduce Effects setting.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local EventState = require(ReplicatedStorage.Shared.EventState)
local Format = require(ReplicatedStorage.Shared.Format)
local Sfx = require(script.Parent.Sfx)
local Layout = require(script.Parent.Layout)

local PROMPT_TAG = "PlacedBrainrotPrompt" -- must match Plots.PROMPT_TAG
local CASH_GREEN = Color3.fromRGB(75, 227, 107)
local NEAR_DISTANCE = 160 -- only animate hatches the camera can actually see
local WOBBLE_SECONDS = 0.95
local CONFETTI = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 61, 139)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 194, 51)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(75, 227, 107)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(63, 169, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(180, 92, 255)),
})
local GOLD = Color3.fromRGB(255, 205, 50)
-- Performance guard for phones: past this many live effect pieces, new bursts and coin showers are skipped
-- (banners, sounds and camera punches still play).
local MAX_FX_PIECES = 160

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

-- Floating numbers are pooled: the "+$" pops run every second, so reuse the same few billboards.
local floatPool: { BillboardGui } = {}

local function takeFloat(): BillboardGui
	local pooled = table.remove(floatPool)
	if pooled then
		return pooled
	end
	local gui = Instance.new("BillboardGui")
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = 90
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Parent = gui
	return gui
end

-- A number that floats up and fades, e.g. "+$12".
local function floatText(adornee: BasePart, text: string, color: Color3, size: number)
	local gui = takeFloat()
	local label = gui:FindFirstChild("Text") :: TextLabel
	gui.Size = UDim2.fromOffset(160 * size, 50 * size)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
	gui.Adornee = adornee
	label.Text = text
	label.TextColor3 = color
	label.TextTransparency = 0
	label.TextStrokeTransparency = 0
	gui.Parent = playerGui -- billboards only draw as direct children of PlayerGui

	local info = TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(gui, info, { StudsOffsetWorldSpace = Vector3.new(0, 7, 0) }):Play()
	TweenService:Create(label, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1.1, function()
		gui.Parent = nil
		if #floatPool < 40 then
			table.insert(floatPool, gui)
		else
			gui:Destroy()
		end
	end)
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

local function overBudget(): boolean
	return #fxFolder:GetChildren() > MAX_FX_PIECES
end

local function burst(position: Vector3, color: Color3, size: number)
	if overBudget() then
		return
	end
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
	emitter:Emit(if reduced() then 8 else math.min(40, math.floor(30 * size)))
	Debris:AddItem(anchor, 1.5)
end

-- Coins are pooled too (a collect throws up to 18 of them).
local coinPool: { Part } = {}

local function takeCoin(): Part
	local pooled = table.remove(coinPool)
	if pooled then
		return pooled
	end
	local coin = Instance.new("Part")
	coin.Shape = Enum.PartType.Cylinder
	coin.Size = Vector3.new(0.25, 1.1, 1.1)
	coin.Color = GOLD
	coin.Material = Enum.Material.Neon
	coin.CanCollide = false
	coin.CanQuery = false
	coin.CanTouch = false
	return coin
end

local function returnCoin(coin: Part)
	coin.Parent = nil
	if #coinPool < 60 then
		table.insert(coinPool, coin)
	else
		coin:Destroy()
	end
end

local function coins(position: Vector3, amount: number)
	Sfx.play("collect")
	if overBudget() then
		return
	end
	local count = if reduced() then 4 else math.clamp(6 + math.floor(math.log10(math.max(amount, 1)) * 3), 6, 18)
	for _ = 1, count do
		local coin = takeCoin()
		coin.Position = position + Vector3.new(0, 1.5, 0)
		coin.Parent = fxFolder
		local angle = math.random() * math.pi * 2
		coin.AssemblyLinearVelocity = Vector3.new(math.cos(angle) * 12, 26 + math.random() * 12, math.sin(angle) * 12)
		coin.AssemblyAngularVelocity = Vector3.new(math.random() * 20, math.random() * 20, 0)
		task.delay(0.9, returnCoin, coin)
	end
	local anchor = invisibleAnchor(position + Vector3.new(0, 2, 0))
	floatText(anchor, "+" .. Format.cash(amount), GOLD, 1.6)
	Debris:AddItem(anchor, 1.2)
end

local function banner(text: string, color: Color3)
	Sfx.play(if string.find(text, "YOINK") then "stole" else "sting")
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

local function near(position: Vector3): boolean
	return (workspace.CurrentCamera.CFrame.Position - position).Magnitude < NEAR_DISTANCE
end

-- The egg cracks open: white shards fly out and (unless Reduce Effects) a soft white puff.
local function crack(position: Vector3)
	Sfx.play("crack")
	for _ = 1, if reduced() then 3 else 7 do
		local shard = Instance.new("Part")
		shard.Size = Vector3.new(0.7, 0.15, 0.5)
		shard.Color = Color3.fromRGB(255, 250, 235)
		shard.Material = Enum.Material.SmoothPlastic
		shard.CanCollide = false
		shard.CanQuery = false
		shard.CanTouch = false
		shard.Position = position
		shard.Parent = fxFolder
		local angle = math.random() * math.pi * 2
		shard.AssemblyLinearVelocity = Vector3.new(math.cos(angle) * 16, 18 + math.random() * 8, math.sin(angle) * 16)
		shard.AssemblyAngularVelocity = Vector3.new(math.random() * 30, math.random() * 30, math.random() * 30)
		Debris:AddItem(shard, 0.7)
	end
	if not reduced() then
		local puff = Instance.new("Part")
		puff.Shape = Enum.PartType.Ball
		puff.Size = Vector3.one * 2
		puff.Color = Color3.new(1, 1, 1)
		puff.Material = Enum.Material.Neon
		puff.Transparency = 0.3
		puff.Anchored = true
		puff.CanCollide = false
		puff.CanQuery = false
		puff.CanTouch = false
		puff.Position = position
		puff.Parent = fxFolder
		TweenService:Create(puff, TweenInfo.new(0.25), { Size = Vector3.one * 9, Transparency = 1 }):Play()
		Debris:AddItem(puff, 0.3)
	end
end

-- Wobble the egg faster and faster, then crack it. The server swaps in the brainrot right after.
local function hatchStart(model: Model)
	local root = model.PrimaryPart
	if not root or not near(root.Position) then
		return
	end
	local base = root.CFrame
	local started = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		if not root.Parent then
			connection:Disconnect()
			return
		end
		local t = os.clock() - started
		if t >= WOBBLE_SECONDS then
			connection:Disconnect()
			root.CFrame = base
			local body = model:FindFirstChild("Body")
			crack(if body and body:IsA("BasePart") then body.Position else base.Position + Vector3.new(0, 2, 0))
			return
		end
		local intensity = t / WOBBLE_SECONDS
		local angle = math.sin(t * (12 + 34 * intensity)) * math.rad(5 + 17 * intensity)
		root.CFrame = base * CFrame.Angles(angle * 0.4, 0, angle)
	end)
end

-- The brainrot pops out: scales up with a bounce, a rarity beam shoots up, confetti for Epic and up.
local function hatchPop(model: Model, color: Color3, size: number, big: boolean)
	local root = model.PrimaryPart
	if not root or not near(root.Position) then
		return
	end
	local body = model:FindFirstChild("Body")
	local center = if body and body:IsA("BasePart") then body.Position else root.Position
	Sfx.play("pop", 0.8 + size * 0.3) -- rarer brainrots are bigger, so they pop higher

	-- Scale pop: 0.35 -> 1.12 -> 1.0 over ~0.3s (local only; it always ends at exactly 1).
	local ok = pcall(function()
		model:ScaleTo(0.35)
	end)
	if ok then
		local started = os.clock()
		local connection: RBXScriptConnection
		connection = RunService.RenderStepped:Connect(function()
			local t = os.clock() - started
			if not model.Parent then
				connection:Disconnect()
				return
			end
			local scale
			if t < 0.18 then
				scale = 0.35 + (1.12 - 0.35) * (t / 0.18)
			elseif t < 0.3 then
				scale = 1.12 - 0.12 * ((t - 0.18) / 0.12)
			else
				scale = 1
				connection:Disconnect()
			end
			model:ScaleTo(scale)
		end)
	end

	-- Rarity beam.
	local beam = Instance.new("Part")
	beam.Shape = Enum.PartType.Cylinder
	beam.Size = Vector3.new(50, 2.2 * size, 2.2 * size)
	beam.CFrame = CFrame.new(root.Position + Vector3.new(0, 25, 0)) * CFrame.Angles(0, 0, math.rad(90))
	beam.Color = color
	beam.Material = Enum.Material.Neon
	beam.Transparency = 0.15
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CanTouch = false
	beam.Parent = fxFolder
	TweenService:Create(beam, TweenInfo.new(0.7, Enum.EasingStyle.Quad), {
		Transparency = 1,
		Size = Vector3.new(50, 0.3, 0.3),
	}):Play()
	Debris:AddItem(beam, 0.8)

	burst(center, color, size)

	if big then
		local anchor = invisibleAnchor(center)
		local confetti = Instance.new("ParticleEmitter")
		confetti.Color = CONFETTI
		confetti.LightEmission = 0.3
		confetti.Size = NumberSequence.new(0.5)
		confetti.Speed = NumberRange.new(25, 40)
		confetti.SpreadAngle = Vector2.new(35, 35)
		confetti.EmissionDirection = Enum.NormalId.Top
		confetti.Acceleration = Vector3.new(0, -40, 0)
		confetti.Lifetime = NumberRange.new(1.2, 1.8)
		confetti.RotSpeed = NumberRange.new(-200, 200)
		confetti.Rate = 0
		confetti.Parent = anchor
		confetti:Emit(if reduced() then 12 else 45)
		Debris:AddItem(anchor, 2.2)
	end
end

-- You got bonked: a silly tumble. Your client owns your character, so the push happens here.
local function knockback(velocity: Vector3)
	Sfx.play("hit", 0.9)
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then
		return
	end
	humanoid.PlatformStand = true
	root.AssemblyLinearVelocity = velocity
	root.AssemblyAngularVelocity = Vector3.new(math.random(-8, 8), math.random(-8, 8), math.random(-8, 8))
	punch(6)
	task.delay(0.7, function()
		if humanoid.Parent then
			humanoid.PlatformStand = false
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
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
					local amount = if EventState.is("double") then income * 2 else income
					floatText(body, "+" .. Format.cash(amount), CASH_GREEN, 0.8)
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
	Layout.apply(bannerGui)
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
		elseif kind == "sound" and typeof(payload.text) == "string" then
			Sfx.play(payload.text, if typeof(payload.size) == "number" then payload.size else nil)
		elseif kind == "knockback" and typeof(payload.velocity) == "Vector3" then
			knockback(payload.velocity)
		elseif
			kind == "text"
			and typeof(payload.position) == "Vector3"
			and typeof(payload.text) == "string"
			and typeof(payload.color) == "Color3"
		then
			local anchor = invisibleAnchor(payload.position)
			floatText(anchor, payload.text, payload.color, 1.5)
			local hitSound = ({ ["BONK!"] = "hit", ["BUBBLED!"] = "bubble", ["SLIPPED!"] = "splat" })[payload.text]
			if hitSound then
				Sfx.play(hitSound)
			end
			Debris:AddItem(anchor, 1.2)
		elseif kind == "hatchStart" and typeof(payload.model) == "Instance" and payload.model:IsA("Model") then
			hatchStart(payload.model)
		elseif
			kind == "hatchPop"
			and typeof(payload.model) == "Instance"
			and payload.model:IsA("Model")
			and typeof(payload.color) == "Color3"
		then
			hatchPop(
				payload.model,
				payload.color,
				if typeof(payload.size) == "number" then payload.size else 1,
				payload.big == true
			)
		end
	end)

	task.spawn(cashPops)
end

return Fx
