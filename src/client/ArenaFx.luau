--!strict
-- Client-only motion for the arena: spins and bobs the "Spinner" decorations, and scrolls neon chevrons
-- along the conveyor so the belt always looks like it's moving. Nothing here touches gameplay.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

local SPINNER_TAG = "Spinner" -- must match Arena.SPINNER_TAG on the server
local CHEVRON_SPACING = 14
local ARM_LENGTH = 3.2
local CHEVRON_COLOR = Color3.fromRGB(255, 61, 139)

local ArenaFx = {}

type Spinner = { part: BasePart, base: CFrame, speed: number, bob: number, phase: number }

function ArenaFx.start()
	local spinners: { [BasePart]: Spinner } = {}

	local function track(instance: Instance)
		if not instance:IsA("BasePart") then
			return
		end
		local speed = instance:GetAttribute("Speed")
		local bob = instance:GetAttribute("Bob")
		spinners[instance] = {
			part = instance,
			base = instance.CFrame,
			speed = if typeof(speed) == "number" then speed else 1,
			bob = if typeof(bob) == "number" then bob else 1,
			phase = math.random() * math.pi * 2,
		}
	end
	CollectionService:GetInstanceAddedSignal(SPINNER_TAG):Connect(track)
	CollectionService:GetInstanceRemovedSignal(SPINNER_TAG):Connect(function(instance)
		if instance:IsA("BasePart") then
			spinners[instance] = nil
		end
	end)
	for _, instance in CollectionService:GetTagged(SPINNER_TAG) do
		track(instance)
	end

	-- Chevrons ("> > >") riding the belt at the same speed as the eggs.
	local map = workspace:WaitForChild("Map")
	local belt = map:WaitForChild("Belt") :: BasePart
	local length = belt.Size.X
	local top = belt.Position.Y + belt.Size.Y / 2 + 0.07
	local speed = length / Config.BELT_TRAVEL_TIME
	local count = math.floor(length / CHEVRON_SPACING)

	local folder = Instance.new("Folder")
	folder.Name = "BeltChevrons"
	local arms: { { left: Part, right: Part } } = {}
	local function arm(): Part
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Size = Vector3.new(ARM_LENGTH, 0.12, 0.7)
		p.Color = CHEVRON_COLOR
		p.Material = Enum.Material.Neon
		p.Transparency = 0.15
		p.Parent = folder
		return p
	end
	for _ = 1, count do
		table.insert(arms, { left = arm(), right = arm() })
	end
	folder.Parent = workspace

	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for part, spin in spinners do
			if part.Parent then
				part.CFrame = spin.base
					* CFrame.new(0, math.sin(t * 1.5 + spin.phase) * spin.bob, 0)
					* CFrame.Angles(0, t * spin.speed, 0)
			end
		end

		local startX = belt.Position.X - length / 2 + 2
		for i, chevron in arms do
			local x = startX + ((t * speed + i * CHEVRON_SPACING) % (length - 4))
			local tip = CFrame.new(x, top, belt.Position.Z)
			chevron.left.CFrame = tip * CFrame.Angles(0, math.rad(35), 0) * CFrame.new(-ARM_LENGTH / 2, 0, 0)
			chevron.right.CFrame = tip * CFrame.Angles(0, math.rad(-35), 0) * CFrame.new(-ARM_LENGTH / 2, 0, 0)
		end
	end)
end

return ArenaFx
