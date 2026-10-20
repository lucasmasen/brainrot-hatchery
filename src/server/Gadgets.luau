--!strict
-- Gadgets (DESIGN.md pillar 4, all non-violent). Everyone gets a Bonk Bat: a swing knocks the nearest
-- player in front of you back with a silly bounce, and a thief who gets bonked drops what they're
-- carrying (it flies back home). The server checks every swing (cooldown, range, facing).
-- Models tagged "Bonkable" (e.g. a Studio test dummy) can be bonked too, so this is testable solo.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Plots = require(script.Parent.Plots)
local Remotes = require(script.Parent.Remotes)
local Steal = require(script.Parent.Steal)

local Gadgets = {}

Gadgets.BAT_NAME = "Bonk Bat"
Gadgets.BONKABLE_TAG = "Bonkable"

local PINK = Color3.fromRGB(255, 61, 139)
local GOLD = Color3.fromRGB(255, 194, 51)

local lastBonk: { [Player]: number } = {}

local function makeBat(): Tool
	local tool = Instance.new("Tool")
	tool.Name = Gadgets.BAT_NAME
	tool.ToolTip = "Bonk thieves to make them drop their loot!"
	tool.CanBeDropped = false
	tool.Grip = CFrame.new(0, 0, 1.4)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.55, 0.55, 3.6)
	handle.Color = PINK
	handle.Material = Enum.Material.SmoothPlastic
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool

	local tip = Instance.new("Part")
	tip.Name = "Tip"
	tip.Shape = Enum.PartType.Ball
	tip.Size = Vector3.one * 1.5
	tip.Color = GOLD
	tip.Material = Enum.Material.Neon
	tip.CanCollide = false
	tip.Massless = true
	tip.CFrame = handle.CFrame * CFrame.new(0, 0, -1.9)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = handle
	weld.Part1 = tip
	weld.Parent = tip
	tip.Parent = tool
	return tool
end

local template = makeBat()

type Target = { model: Model, root: BasePart, player: Player? }

local function rootOf(model: Model): BasePart?
	local root = model:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- The nearest bonkable character within range and roughly in front of the swinger.
local function findTarget(swinger: Player, origin: CFrame): Target?
	local best: Target? = nil
	local bestDistance = Config.BONK_RANGE
	local function consider(model: Model, player: Player?)
		local root = rootOf(model)
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid or humanoid.Health <= 0 then
			return
		end
		local offset = root.Position - origin.Position
		local distance = offset.Magnitude
		if distance > bestDistance or distance < 0.01 then
			return
		end
		if origin.LookVector:Dot(offset.Unit) < 0.2 then
			return
		end
		best, bestDistance = { model = model, root = root, player = player }, distance
	end
	for _, other in Players:GetPlayers() do
		if other ~= swinger and other.Character then
			consider(other.Character, other)
		end
	end
	for _, tagged in CollectionService:GetTagged(Gadgets.BONKABLE_TAG) do
		if tagged:IsA("Model") then
			consider(tagged, nil)
		end
	end
	return best
end

local function bonk(player: Player)
	local now = os.clock()
	if now - (lastBonk[player] or 0) < Config.BONK_COOLDOWN then
		return
	end
	local root = Plots.rootPart(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 or player:GetAttribute("Carrying") ~= nil then
		return -- no swinging while carrying loot
	end
	lastBonk[player] = now

	local target = findTarget(player, root.CFrame)
	if not target then
		return
	end

	local flat = target.root.Position - root.Position
	local direction = Vector3.new(flat.X, 0, flat.Z)
	direction = if direction.Magnitude > 0.01 then direction.Unit else root.CFrame.LookVector
	local velocity = direction * Config.BONK_KNOCKBACK + Vector3.new(0, Config.BONK_LIFT, 0)

	local victim = target.player
	if victim then
		-- The victim's client owns their character's physics, so it applies the knockback.
		Remotes.fx(victim, { kind = "knockback", velocity = velocity })
		local dropped = Steal.drop(victim, player.DisplayName)
		if dropped then
			Remotes.feed(
				`{Remotes.escape(player.DisplayName)} bonked {Remotes.escape(victim.DisplayName)} and saved {Remotes.colored(
					dropped,
					GOLD
				)}!`
			)
			Remotes.fx(player, { kind = "banner", text = "SAVED IT! 🏏", color = GOLD })
		else
			Remotes.feed(
				`{Remotes.escape(player.DisplayName)} {Remotes.colored("bonked", PINK)} {Remotes.escape(
					victim.DisplayName
				)}`
			)
		end
	else
		-- Server-owned dummies get pushed here.
		local npcHumanoid = target.model:FindFirstChildOfClass("Humanoid")
		if npcHumanoid then
			npcHumanoid.PlatformStand = true
			task.delay(0.7, function()
				npcHumanoid.PlatformStand = false
			end)
		end
		target.root.AssemblyLinearVelocity = velocity
	end

	Remotes.fx(player, { kind = "punch", strength = 4 })
	Remotes.fx(
		player,
		{ kind = "text", position = target.root.Position + Vector3.new(0, 3, 0), text = "BONK!", color = GOLD }
	)
	Remotes.fx(player, { kind = "burst", position = target.root.Position, color = PINK, size = 0.8 })
end

local function equipBat(player: Player)
	local gear = player:WaitForChild("StarterGear", 10)
	if gear and not gear:FindFirstChild(Gadgets.BAT_NAME) then
		template:Clone().Parent = gear -- comes back every respawn
	end
end

local function hookCharacter(player: Player)
	local backpack = player:WaitForChild("Backpack", 10)
	if not backpack then
		return
	end
	task.wait(0.3) -- let StarterGear copy its bat into the Backpack first
	local bats: { Instance } = {}
	for _, child in backpack:GetChildren() do
		if child.Name == Gadgets.BAT_NAME then
			table.insert(bats, child)
		end
	end
	for i = 2, #bats do
		bats[i]:Destroy() -- never two bats
	end
	local tool: Instance? = bats[1]
	if tool == nil then
		local fresh = template:Clone()
		fresh.Parent = backpack
		tool = fresh
	end
	if tool and tool:IsA("Tool") then
		tool.Activated:Connect(function()
			bonk(player)
		end)
	end
end

function Gadgets.init()
	local function onPlayer(player: Player)
		task.spawn(equipBat, player)
		player.CharacterAdded:Connect(function()
			task.defer(hookCharacter, player)
		end)
		if player.Character then
			task.defer(hookCharacter, player)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		lastBonk[player] = nil
	end)
end

return Gadgets
