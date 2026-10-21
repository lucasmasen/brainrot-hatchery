--!strict
-- 🐾 Buddies: every player's best brainrot floats along beside them, bobbing a little (cosmetic only). Drawn
-- locally on each client for every player from the server's "BuddyId" / "BuddyMutation" attributes, so it's
-- smooth and costs no network traffic. Hidden when that player turned it off ("BuddyOff"), and not drawn for
-- players far from the camera.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BrainrotModel = require(ReplicatedStorage.Shared.BrainrotModel)
local Catalog = require(ReplicatedStorage.Shared.Catalog)

local HEIGHT = 2.6 -- buddies are all about this tall
local OFFSET = Vector3.new(3.2, 0.6, 2.2) -- beside and a little behind the player
local DRAW_DISTANCE = 140
local FOLLOW = 10 -- higher = snappier follow

local Buddy = {}

type Shown = { key: string, model: Model, root: BasePart, phase: number }

function Buddy.start()
	local folder = Instance.new("Folder")
	folder.Name = "LocalBuddies"
	folder.Parent = workspace

	local shown: { [Player]: Shown } = {}

	local function remove(player: Player)
		local current = shown[player]
		if current then
			current.model:Destroy()
			shown[player] = nil
		end
	end

	local function build(player: Player, id: string, mutation: string?): Shown?
		local def = Catalog.get(id)
		if not def then
			return nil
		end
		local built = BrainrotModel.build(def, mutation)
		for _, item in built.model:GetDescendants() do
			if item:IsA("BillboardGui") or item:IsA("PointLight") then
				item:Destroy()
			elseif item:IsA("BasePart") then
				item.CanCollide = false
				item.CanQuery = false
				item.CanTouch = false
				item.CastShadow = false
			end
		end
		local _, size = built.model:GetBoundingBox()
		built.model:ScaleTo(math.clamp(HEIGHT / size.Y, 0.2, 1))
		built.root.Anchored = true
		built.model.Name = player.Name .. "_Buddy"
		built.model.Parent = folder
		return {
			key = id .. ":" .. tostring(mutation),
			model = built.model,
			root = built.root,
			phase = math.random() * 6,
		}
	end

	Players.PlayerRemoving:Connect(remove)

	RunService.RenderStepped:Connect(function(dt: number)
		local camera = workspace.CurrentCamera.CFrame.Position
		local t = os.clock()
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local hrp = character and character:FindFirstChild("HumanoidRootPart")
			local id = player:GetAttribute("BuddyId")
			local mutation = player:GetAttribute("BuddyMutation")
			local wanted = hrp
				and hrp:IsA("BasePart")
				and typeof(id) == "string"
				and player:GetAttribute("BuddyOff") ~= true
				and (hrp.Position - camera).Magnitude < DRAW_DISTANCE
			if not wanted or not hrp or not hrp:IsA("BasePart") or typeof(id) ~= "string" then
				remove(player)
				continue
			end
			local key = id .. ":" .. tostring(if typeof(mutation) == "string" then mutation else nil)
			local current: Shown? = shown[player]
			if current and current.key ~= key then
				remove(player)
				current = nil
			end
			if not current then
				local made = build(player, id, if typeof(mutation) == "string" then mutation else nil)
				if not made then
					continue
				end
				current = made
				shown[player] = made
				made.root.CFrame = hrp.CFrame * CFrame.new(OFFSET)
			end
			local active = current :: Shown
			local bob = math.sin(t * 3 + active.phase) * 0.35
			local target = hrp.CFrame * CFrame.new(OFFSET + Vector3.new(0, bob, 0))
			active.root.CFrame = active.root.CFrame:Lerp(target, math.clamp(dt * FOLLOW, 0, 1))
		end
	end)
end

return Buddy
