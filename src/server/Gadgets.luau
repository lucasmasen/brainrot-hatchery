--!strict
-- Gadgets (DESIGN.md pillar 4, all non-violent). Everyone gets a free Bonk Bat; the Gadget Pad in your
-- base sells the Bubble Blaster and the Banana Peel (saved). The server checks every use: cooldowns,
-- range, facing, ownership. Models tagged "Bonkable" (e.g. a Studio test dummy) can be hit too, so all
-- of this is testable solo.
--   Bonk Bat:       nearest target in front tumbles back; a thief who's bonked drops their loot.
--   Bubble Blaster: a slow bubble that traps the first character it touches for 2 seconds.
--   Banana Peel:    drop up to 2 peels in or near your base; anyone else who steps on one slips.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")

local Config = require(ReplicatedStorage.Shared.Config)
local Data = require(script.Parent.Data)
local Format = require(ReplicatedStorage.Shared.Format)
local Map = require(script.Parent.Map)
local Plots = require(script.Parent.Plots)
local Remotes = require(script.Parent.Remotes)
local Signals = require(script.Parent.Signals)
local Speed = require(script.Parent.Speed)
local Steal = require(script.Parent.Steal)

local Gadgets = {}

Gadgets.BONKABLE_TAG = "Bonkable"

local PINK = Color3.fromRGB(255, 61, 139)
local GOLD = Color3.fromRGB(255, 194, 51)
local BUBBLE_BLUE = Color3.fromRGB(150, 220, 255)
local BANANA_YELLOW = Color3.fromRGB(255, 225, 60)
local OWNER_PROMPT_TAG = "OwnerOnlyPrompt" -- shared with Speed

type ShopItem = { id: string, name: string, price: number }

-- Bought at the Gadget Pad, in this order.
local SHOP: { ShopItem } = {
	{ id = "bubble", name = "Bubble Blaster", price = Config.BUBBLE_PRICE },
	{ id = "banana", name = "Banana Peel", price = Config.BANANA_PRICE },
}
local TOOL_NAMES: { [string]: string } = { bat = "Bonk Bat", bubble = "Bubble Blaster", banana = "Banana Peel" }

local lastUse: { [Player]: { [string]: number } } = {}
local peels: { [Player]: { BasePart } } = {}

-- Tools -------------------------------------------------------------------------------------------

local function part(parent: Instance, name: string, size: Vector3, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.Massless = true
	p.Parent = parent
	return p
end

local function attach(handle: BasePart, child: BasePart, offset: CFrame)
	child.CFrame = handle.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = handle
	weld.Part1 = child
	weld.Parent = child
end

local function makeTool(id: string, tip: string, cooldown: number): Tool
	local tool = Instance.new("Tool")
	tool.Name = TOOL_NAMES[id]
	tool.ToolTip = tip
	tool.CanBeDropped = false
	tool:SetAttribute("GadgetId", id)
	tool:SetAttribute("Cooldown", cooldown) -- the client shows a countdown from this
	if id == "bat" then
		tool.Grip = CFrame.new(0, 0, 1.4)
		local handle = part(tool, "Handle", Vector3.new(0.55, 0.55, 3.6), PINK)
		local ball = part(tool, "Tip", Vector3.one * 1.5, GOLD, Enum.Material.Neon)
		ball.Shape = Enum.PartType.Ball
		attach(handle, ball, CFrame.new(0, 0, -1.9))
	elseif id == "bubble" then
		tool.Grip = CFrame.new(0, -0.3, 0.6)
		local handle = part(tool, "Handle", Vector3.new(0.6, 1.2, 1.8), Color3.fromRGB(63, 169, 255))
		local barrel = part(tool, "Barrel", Vector3.new(0.7, 0.7, 1.4), PINK, Enum.Material.Neon)
		attach(handle, barrel, CFrame.new(0, 0.4, -1.4))
		local orb = part(tool, "Orb", Vector3.one * 1.2, BUBBLE_BLUE, Enum.Material.Glass)
		orb.Shape = Enum.PartType.Ball
		orb.Transparency = 0.3
		attach(handle, orb, CFrame.new(0, 0.9, 0.2))
	else
		tool.Grip = CFrame.new(0, -0.2, 0)
		local handle = part(tool, "Handle", Vector3.new(0.5, 0.5, 2.2), BANANA_YELLOW)
		local tipPart = part(tool, "Tip", Vector3.new(0.3, 0.3, 0.3), Color3.fromRGB(110, 75, 30))
		attach(handle, tipPart, CFrame.new(0, 0, -1.2))
	end
	return tool
end

local templates: { [string]: Tool } = {
	bat = makeTool("bat", "Bonk thieves to make them drop their loot!", Config.BONK_COOLDOWN),
	bubble = makeTool("bubble", "Trap someone in a bubble for 2 seconds!", Config.BUBBLE_COOLDOWN),
	banana = makeTool("banana", "Drop a slippery peel in or near your base!", Config.BANANA_COOLDOWN),
}

-- Targets ------------------------------------------------------------------------------------------

type Target = { model: Model, root: BasePart, humanoid: Humanoid, player: Player? }

local function targetOf(model: Model, player: Player?): Target?
	local root = model:FindFirstChild("HumanoidRootPart")
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 then
		return { model = model, root = root, humanoid = humanoid, player = player }
	end
	return nil
end

local function allTargets(except: Player?): { Target }
	local list = {}
	for _, other in Players:GetPlayers() do
		if other ~= except and other.Character then
			local target = targetOf(other.Character, other)
			if target then
				table.insert(list, target)
			end
		end
	end
	for _, tagged in CollectionService:GetTagged(Gadgets.BONKABLE_TAG) do
		if tagged:IsA("Model") then
			local target = targetOf(tagged, nil)
			if target then
				table.insert(list, target)
			end
		end
	end
	return list
end

local function ready(player: Player, id: string, cooldown: number): boolean
	local uses = lastUse[player]
	if not uses then
		uses = {}
		lastUse[player] = uses
	end
	local now = os.clock()
	if now - (uses[id] or 0) < cooldown then
		return false
	end
	uses[id] = now
	return true
end

local function alive(player: Player): (BasePart?, Humanoid?)
	local root = Plots.rootPart(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and humanoid and humanoid.Health > 0 then
		return root, humanoid
	end
	return nil, nil
end

-- Pushes a target: players' clients apply it (they own their physics); dummies get pushed here.
local function push(target: Target, velocity: Vector3)
	if target.player then
		Remotes.fx(target.player, { kind = "knockback", velocity = velocity })
	else
		target.humanoid.PlatformStand = true
		task.delay(0.7, function()
			target.humanoid.PlatformStand = false
		end)
		target.root.AssemblyLinearVelocity = velocity
	end
end

local function nameOf(target: Target): string
	return if target.player then target.player.DisplayName else target.model.Name
end

-- Bonk Bat -----------------------------------------------------------------------------------------

local function bonk(player: Player)
	local root = alive(player)
	if not root or player:GetAttribute("Carrying") ~= nil or not ready(player, "bat", Config.BONK_COOLDOWN) then
		return -- no swinging while carrying loot
	end

	local best: Target? = nil
	local bestDistance = Config.BONK_RANGE
	for _, target in allTargets(player) do
		local offset = target.root.Position - root.Position
		local distance = offset.Magnitude
		if distance < bestDistance and distance > 0.01 and root.CFrame.LookVector:Dot(offset.Unit) >= 0.2 then
			best, bestDistance = target, distance
		end
	end
	local target = best
	if not target then
		return
	end

	local flat = target.root.Position - root.Position
	local direction = Vector3.new(flat.X, 0, flat.Z)
	direction = if direction.Magnitude > 0.01 then direction.Unit else root.CFrame.LookVector
	push(target, direction * Config.BONK_KNOCKBACK + Vector3.new(0, Config.BONK_LIFT, 0))

	local victim = target.player
	if victim then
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
	end

	Remotes.fx(player, { kind = "punch", strength = 4 })
	Signals.bonked:Fire(player)
	Remotes.fx(
		player,
		{ kind = "text", position = target.root.Position + Vector3.new(0, 3, 0), text = "BONK!", color = GOLD }
	)
	Remotes.fx(player, { kind = "burst", position = target.root.Position, color = PINK, size = 0.8 })
end

-- Bubble Blaster -----------------------------------------------------------------------------------

local function restoreMovement(target: Target)
	local player = target.player
	if player then
		target.humanoid.WalkSpeed = if player:GetAttribute("Carrying") ~= nil
			then Speed.carrySpeed(player)
			else Speed.walkSpeed(player)
		player:SetAttribute("Bubbled", nil)
	else
		target.humanoid.WalkSpeed = StarterPlayer.CharacterWalkSpeed
	end
	target.humanoid.JumpHeight = StarterPlayer.CharacterJumpHeight
end

local function trap(target: Target, by: Player)
	target.humanoid.WalkSpeed = 0
	target.humanoid.JumpHeight = 0
	if target.player then
		target.player:SetAttribute("Bubbled", true) -- the client blocks dashing while this is set
	end
	local shell = Instance.new("Part")
	shell.Name = "BubbleTrap"
	shell.Shape = Enum.PartType.Ball
	shell.Size = Vector3.one * 7
	shell.Color = BUBBLE_BLUE
	shell.Material = Enum.Material.Glass
	shell.Transparency = 0.45
	shell.CanCollide = false
	shell.CanQuery = false
	shell.CanTouch = false
	shell.Massless = true
	shell.CFrame = target.root.CFrame
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = target.root
	weld.Part1 = shell
	weld.Parent = shell
	shell.Parent = target.model

	Remotes.feed(
		`{Remotes.escape(by.DisplayName)} {Remotes.colored("bubbled", BUBBLE_BLUE)} {Remotes.escape(nameOf(target))} 🫧`
	)
	Remotes.fx(by, {
		kind = "text",
		position = target.root.Position + Vector3.new(0, 4, 0),
		text = "BUBBLED!",
		color = BUBBLE_BLUE,
	})

	task.delay(Config.BUBBLE_TRAP_SECONDS, function()
		shell:Destroy()
		if target.humanoid.Parent then
			restoreMovement(target)
		end
	end)
end

local projectileFolder = Instance.new("Folder")
projectileFolder.Name = "Projectiles"
projectileFolder.Parent = workspace

local function shootBubble(player: Player)
	local root = alive(player)
	if not root or not ready(player, "bubble", Config.BUBBLE_COOLDOWN) then
		return
	end
	local direction = root.CFrame.LookVector
	local bubble = Instance.new("Part")
	bubble.Name = "Bubble"
	bubble.Shape = Enum.PartType.Ball
	bubble.Size = Vector3.one * 2.6
	bubble.Color = BUBBLE_BLUE
	bubble.Material = Enum.Material.Glass
	bubble.Transparency = 0.3
	bubble.Anchored = true
	bubble.CanCollide = false
	bubble.CanQuery = false
	bubble.CanTouch = false
	bubble.Position = root.Position + Vector3.new(0, 1, 0) + direction * 3
	bubble.Parent = projectileFolder

	local traveled = 0
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function(dt)
		local step = direction * Config.BUBBLE_SPEED * dt
		bubble.Position += step
		traveled += step.Magnitude
		for _, target in allTargets(player) do
			if (target.root.Position - bubble.Position).Magnitude < 3.6 and target.humanoid.WalkSpeed > 0 then
				connection:Disconnect()
				bubble:Destroy()
				trap(target, player)
				return
			end
		end
		if traveled > Config.BUBBLE_RANGE then
			connection:Disconnect()
			bubble:Destroy()
		end
	end)
end

-- Banana Peel ---------------------------------------------------------------------------------------

local function slip(peel: BasePart, owner: Player, target: Target)
	peel:Destroy()
	local angle = math.random() * math.pi * 2
	push(target, Vector3.new(math.cos(angle) * 22, 26, math.sin(angle) * 22))
	Remotes.feed(
		`{Remotes.escape(nameOf(target))} {Remotes.colored("slipped", BANANA_YELLOW)} on {Remotes.escape(
			owner.DisplayName
		)}'s banana 🍌`
	)
	if owner.Parent then
		Remotes.fx(owner, {
			kind = "text",
			position = target.root.Position + Vector3.new(0, 4, 0),
			text = "SLIPPED!",
			color = BANANA_YELLOW,
		})
	end
end

local function dropBanana(player: Player)
	local root = alive(player)
	local plot = Plots.get(player)
	if not root or not plot then
		return
	end
	local nearHome = Plots.isInside(plot, root.Position)
		or (root.Position - Map.outsideDoor(plot.geo).Position).Magnitude <= Config.BANANA_PLACE_RANGE
	if not nearHome then
		Remotes.notify(player, "Drop banana peels in or near your own base!", "bad")
		return
	end
	if not ready(player, "banana", Config.BANANA_COOLDOWN) then
		return
	end

	local list = peels[player]
	if not list then
		list = {}
		peels[player] = list
	end
	while #list >= Config.BANANA_MAX do
		local oldest = table.remove(list, 1)
		if oldest then
			oldest:Destroy()
		end
	end

	local peel = Instance.new("Part")
	peel.Name = "BananaPeel"
	peel.Size = Vector3.new(2.6, 0.3, 1.4)
	peel.Color = BANANA_YELLOW
	peel.Material = Enum.Material.SmoothPlastic
	peel.Anchored = true
	peel.CanCollide = false
	peel.CanQuery = false
	-- Sit flat on whatever floor is under the player.
	local params = RaycastParams.new()
	local ignore: { Instance } = { projectileFolder }
	if player.Character then
		table.insert(ignore, player.Character)
	end
	params.FilterDescendantsInstances = ignore
	params.FilterType = Enum.RaycastFilterType.Exclude
	local floor = workspace:Raycast(root.Position, Vector3.new(0, -12, 0), params)
	local floorY = if floor then floor.Position.Y else root.Position.Y - 3
	peel.CFrame = CFrame.new(root.Position.X, floorY + peel.Size.Y / 2, root.Position.Z)
		* CFrame.Angles(0, math.random() * math.pi, 0)
	peel.Parent = projectileFolder
	table.insert(list, peel)

	local used = false
	peel.Touched:Connect(function(hit)
		if used then
			return
		end
		local model = hit:FindFirstAncestorOfClass("Model")
		if not model then
			return
		end
		local hitPlayer = Players:GetPlayerFromCharacter(model)
		if hitPlayer == player then
			return
		end
		if hitPlayer == nil and not CollectionService:HasTag(model, Gadgets.BONKABLE_TAG) then
			return
		end
		local target = targetOf(model, hitPlayer)
		if target then
			used = true
			local index = table.find(list, peel)
			if index then
				table.remove(list, index)
			end
			slip(peel, player, target)
		end
	end)
	task.delay(Config.BANANA_LIFETIME, function()
		if peel.Parent then
			peel:Destroy()
		end
		local index = table.find(list, peel)
		if index then
			table.remove(list, index)
		end
	end)
end

local handlers: { [string]: (Player) -> () } = { bat = bonk, bubble = shootBubble, banana = dropBanana }

-- Giving tools ---------------------------------------------------------------------------------------

local function ownedIds(player: Player): { string }
	local ids = { "bat" }
	for _, id in Data.gadgets(player) do
		if templates[id] then
			table.insert(ids, id)
		end
	end
	return ids
end

-- Makes sure the player has exactly one of each owned tool (now and after respawns), hooked up.
local function syncTools(player: Player)
	local backpack = player:FindFirstChild("Backpack")
	local gear = player:FindFirstChild("StarterGear")
	if not backpack or not gear then
		return
	end
	for _, id in ownedIds(player) do
		local name = TOOL_NAMES[id]
		if not gear:FindFirstChild(name) then
			templates[id]:Clone().Parent = gear -- comes back every respawn
		end
		local copies: { Tool } = {}
		local containers: { Instance } = { backpack }
		if player.Character then
			table.insert(containers, player.Character)
		end
		for _, container in containers do
			for _, child in container:GetChildren() do
				if child.Name == name and child:IsA("Tool") then
					table.insert(copies, child)
				end
			end
		end
		for i = 2, #copies do
			copies[i]:Destroy()
		end
		local tool: Tool? = copies[1]
		if tool == nil then
			local fresh = templates[id]:Clone()
			fresh.Parent = backpack
			tool = fresh
		end
		if tool and not tool:GetAttribute("Hooked") then
			tool:SetAttribute("Hooked", true)
			local handler = handlers[id]
			tool.Activated:Connect(function()
				handler(player)
			end)
		end
	end
end

-- Gadget Pad ---------------------------------------------------------------------------------------

local function nextItem(player: Player): ShopItem?
	local owned = Data.gadgets(player)
	for _, item in SHOP do
		if not table.find(owned, item.id) then
			return item
		end
	end
	return nil
end

local function buyNext(player: Player, plot: Plots.PlotState)
	if plot.owner ~= player or not Plots.withinReach(player, plot.geo.gadgetStation) then
		return
	end
	local item = nextItem(player)
	if not item then
		Remotes.notify(player, "You own every gadget! More coming soon 🫧", "info")
		return
	end
	if not Data.trySpend(player, item.price) then
		Remotes.notify(player, `The {item.name} costs {Format.cash(item.price)}`, "bad")
		return
	end
	Data.addGadget(player, item.id)
	syncTools(player)
	Remotes.fx(player, { kind = "punch", strength = 5 })
	Remotes.fx(player, { kind = "burst", position = plot.geo.gadgetStation.Position, color = PINK, size = 1.2 })
	Remotes.fx(player, { kind = "banner", text = `NEW GADGET: {string.upper(item.name)}!`, color = PINK })
end

local function stationText(plot: Plots.PlotState): (string, string)
	local owner = plot.owner
	if not owner then
		return "🫧 Gadgets", "Buy Gadget"
	end
	local item = nextItem(owner)
	if not item then
		return "🫧 Gadgets · all owned!", "All owned"
	end
	return `🫧 Next: {item.name} · {Format.cash(item.price)}`, `Buy {item.name}`
end

-- Setup ---------------------------------------------------------------------------------------------

-- Called once the player's save has loaded (so we know which gadgets they own).
function Gadgets.playerReady(player: Player)
	syncTools(player)
	player.CharacterAdded:Connect(function()
		task.wait(0.3) -- let StarterGear copy its tools into the Backpack first
		syncTools(player)
	end)
end

-- The phone USE button. Only the gadget the player is actually holding can fire, and its handler applies
-- the normal cooldown, range and carrying checks; this just adds a spam limit on the remote itself.
local USE_MIN_INTERVAL = 0.15
local lastRemoteUse: { [Player]: number } = {}

local function onUseGadget(player: Player)
	local now = os.clock()
	if now - (lastRemoteUse[player] or 0) < USE_MIN_INTERVAL then
		return
	end
	lastRemoteUse[player] = now
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	local id = tool and tool:GetAttribute("GadgetId")
	local handler = if typeof(id) == "string" then handlers[id] else nil
	if handler then
		handler(player)
	end
end

function Gadgets.init()
	Remotes.useGadget.OnServerEvent:Connect(onUseGadget)
	Players.PlayerRemoving:Connect(function(player)
		lastRemoteUse[player] = nil
	end)
	for _, plot in Plots.all() do
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Buy Gadget"
		prompt.ObjectText = "🫧 Gadget Pad"
		prompt.HoldDuration = 0.3
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt:SetAttribute("OwnerUserId", 0)
		CollectionService:AddTag(prompt, OWNER_PROMPT_TAG)
		prompt.Parent = plot.geo.gadgetStation
		prompt.Triggered:Connect(function(player)
			buyNext(player, plot)
		end)
	end

	task.spawn(function()
		while true do
			for _, plot in Plots.all() do
				local prompt = plot.geo.gadgetStation:FindFirstChildOfClass("ProximityPrompt")
				local label, action = stationText(plot)
				plot.geo.gadgetLabel.Text = label
				if prompt then
					local owner = plot.owner
					prompt:SetAttribute("OwnerUserId", if owner then owner.UserId else 0)
					prompt.ActionText = action
				end
			end
			task.wait(1)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastUse[player] = nil
		local list = peels[player]
		if list then
			for _, peel in list do
				peel:Destroy()
			end
		end
		peels[player] = nil
	end)
end

return Gadgets
