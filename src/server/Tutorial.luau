--!strict
-- Three quick tips for new players, each with a bouncing arrow: buy an egg, collect your cash, steal from a
-- bot. Progress is saved, so it only shows once. The client draws it from the player's attributes:
--   TutorialText (string), TutorialTarget (Vector3). Both are cleared when the tutorial is done.

local Players = game:GetService("Players")

local Analytics = require(script.Parent.Analytics)
local Data = require(script.Parent.Data)
local Map = require(script.Parent.Map)
local Plots = require(script.Parent.Plots)
local Remotes = require(script.Parent.Remotes)
local Signals = require(script.Parent.Signals)

local DONE = 4
local STEPS = {
	{ event = "bought", text = "🥚 Hold E on an egg on the conveyor to buy it!" },
	{ event = "collected", text = "💰 Step on your green pad to collect cash!" },
	{ event = "stole", text = "🤖 Sneak into a bot base and hold E to steal something!" },
}

local Tutorial = {}

local function targetFor(player: Player, step: number): Vector3?
	local home = Plots.get(player)
	if step == 1 then
		-- The stretch of belt right in front of the player's base.
		if home then
			local front = home.geo.cframe.Position
			return Vector3.new(front.X, 4, 0)
		end
		return Vector3.new(0, 4, 0)
	elseif step == 2 then
		return if home then home.geo.collectPad.Position + Vector3.new(0, 2, 0) else nil
	elseif step == 3 then
		local origin = if home then home.geo.cframe.Position else Vector3.zero
		local best: Vector3? = nil
		local bestDistance = math.huge
		for _, plot in Plots.botPlots() do
			local door = Map.outsideDoor(plot.geo).Position
			local distance = (door - origin).Magnitude
			if distance < bestDistance then
				best, bestDistance = door, distance
			end
		end
		return best
	end
	return nil
end

local function show(player: Player)
	local step = Data.tutorialStep(player)
	if step >= DONE then
		player:SetAttribute("TutorialText", nil)
		player:SetAttribute("TutorialTarget", nil)
		return
	end
	local target = targetFor(player, step)
	if step == 3 and target == nil then
		-- No bot bases (the server is full of players): stealing from anyone counts, just skip the arrow.
		player:SetAttribute("TutorialText", "🏃 Sneak into another base and hold E to steal something!")
		player:SetAttribute("TutorialTarget", nil)
		return
	end
	player:SetAttribute("TutorialText", `{STEPS[step].text}  ({step}/3)`)
	player:SetAttribute("TutorialTarget", target)
end

local function onEvent(player: Player, eventName: string)
	local step = Data.tutorialStep(player)
	if step >= DONE or STEPS[step].event ~= eventName then
		return
	end
	Data.setTutorialStep(player, step + 1)
	if step + 1 >= DONE then
		Remotes.notify(player, "🎉 You're a pro hatcher now!", "rare")
		Analytics.onboarding(player, 6, "Tutorial done")
	end
	show(player)
end

function Tutorial.begin(player: Player)
	show(player)
end

function Tutorial.init()
	Signals.bought.Event:Connect(function(player: Player)
		onEvent(player, "bought")
	end)
	Signals.collected.Event:Connect(function(player: Player)
		onEvent(player, "collected")
	end)
	Signals.stole.Event:Connect(function(player: Player)
		onEvent(player, "stole")
	end)

	-- Bot bases come and go, so keep the step-3 arrow pointing at one that exists.
	task.spawn(function()
		while true do
			task.wait(5)
			for _, player in Players:GetPlayers() do
				if Data.tutorialStep(player) == 3 then
					show(player)
				end
			end
		end
	end)
end

return Tutorial
