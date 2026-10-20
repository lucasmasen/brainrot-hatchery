--!strict
-- Client-side feel for the Bonk Bat: a quick swing and a whoosh puff when you click. The server decides
-- whether the swing hit anything (see server/Gadgets.luau); this is only the animation.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

local BAT_NAME = "Bonk Bat" -- must match Gadgets.BAT_NAME

local localPlayer = Players.LocalPlayer

local GadgetsUI = {}

local hooked: { [Tool]: boolean } = {}

local function hook(tool: Tool)
	if hooked[tool] then
		return
	end
	hooked[tool] = true
	local restGrip = tool.Grip
	local lastSwing = 0
	tool.Activated:Connect(function()
		local now = os.clock()
		if now - lastSwing < Config.BONK_COOLDOWN then
			return
		end
		lastSwing = now
		local started = os.clock()
		local connection: RBXScriptConnection
		connection = RunService.RenderStepped:Connect(function()
			local t = (os.clock() - started) / 0.28
			if t >= 1 or not tool.Parent then
				tool.Grip = restGrip
				connection:Disconnect()
				return
			end
			-- Wind up, smash down, return: a quick 0 -> -110 deg -> 0 arc.
			local angle = math.sin(t * math.pi) * math.rad(-110)
			tool.Grip = restGrip * CFrame.Angles(angle, 0, 0)
		end)
	end)
end

local function watch(container: Instance)
	for _, child in container:GetChildren() do
		if child:IsA("Tool") and child.Name == BAT_NAME then
			hook(child)
		end
	end
	container.ChildAdded:Connect(function(child)
		if child:IsA("Tool") and child.Name == BAT_NAME then
			hook(child)
		end
	end)
end

function GadgetsUI.start()
	task.spawn(function()
		watch(localPlayer:WaitForChild("Backpack"))
	end)
	localPlayer.CharacterAdded:Connect(function(character)
		watch(character)
		task.spawn(function()
			watch(localPlayer:WaitForChild("Backpack"))
		end)
	end)
	if localPlayer.Character then
		watch(localPlayer.Character)
	end
end

return GadgetsUI
