--!strict
-- Server entry point: builds the world, starts the conveyor, and handles players joining and leaving.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Analytics = require(script.Analytics)
local Badges = require(script.Badges)
local Bots = require(script.Bots)
local BuddyPicker = require(script.Buddy)
local Brawl = require(script.Brawl)
local Config = require(ReplicatedStorage.Shared.Config)
local Codes = require(script.Codes)
local Conveyor = require(script.Conveyor)
local Daily = require(script.Daily)
local Data = require(script.Data)
local Diagnostics = require(script.Diagnostics)
local Eggs = require(ReplicatedStorage.Shared.Eggs)
local Events = require(script.Events)
local Floors = require(script.Floors)
local Friends = require(script.Friends)
local Gadgets = require(script.Gadgets)
local GlobalBoards = require(script.GlobalBoards)
local Group = require(script.Group)
local Halloween = require(script.Halloween)
local Index = require(script.Index)
local Leaderboard = require(script.Leaderboard)
local Map = require(script.Map)
local MegaEgg = require(script.MegaEgg)
local Merge = require(script.Merge)
local Offline = require(script.Offline)
local Passes = require(script.Passes)
local Plots = require(script.Plots)
local Quests = require(script.Quests)
local Rebirth = require(script.Rebirth)
local Remotes = require(script.Remotes)
local Settings = require(script.Settings)
local Shop = require(script.Shop)
local Speed = require(script.Speed)
local Steal = require(script.Steal)
local Streaks = require(script.Streaks)
local Themes = require(script.Themes)
local Tutorial = require(script.Tutorial)

-- Everyone moves faster than Roblox's default (Steal resets carriers back to this speed too).
StarterPlayer.CharacterWalkSpeed = Config.WALK_SPEED

local world = Map.build()
Plots.init(world.plots)
Steal.init()
Conveyor.start(world.beltStart, world.beltEnd)
Bots.start()
Tutorial.init()
Settings.init()
Speed.init()
Gadgets.init()
Events.start()
Shop.init()
Quests.init()
Rebirth.init()
Index.init()
Leaderboard.init(workspace:FindFirstChild("Map") or workspace)
Brawl.init(workspace:FindFirstChild("Map") or workspace)
Daily.init()
Themes.init()
GlobalBoards.init(workspace:FindFirstChild("Map") or workspace)
BuddyPicker.init()
Friends.init()
Codes.init()
Halloween.init()
Floors.init()
Analytics.init()
Badges.init()
MegaEgg.init(workspace:FindFirstChild("Map") or workspace)
Merge.init(workspace:FindFirstChild("Map") or workspace)
Passes.init()
Offline.init()
Diagnostics.init()

local function onCharacterAdded(player: Player, character: Model)
	if character.Parent == nil then
		character.AncestryChanged:Wait()
	end
	character:WaitForChild("HumanoidRootPart")
	task.wait(0.1) -- let the default spawn finish before moving them
	Plots.teleportHome(player)
	Speed.apply(player)
end

local function onPlayerAdded(player: Player)
	local saved = Data.load(player)
	if player.Parent == nil then
		Data.forget(player) -- left while their save was loading
		return
	end

	local plot = Plots.claim(player, saved)
	if plot == nil then
		Remotes.notify(player, "All bases are taken on this server, try another one!", "bad")
	else
		Offline.onJoin(player, plot, saved) -- eggs kept incubating and brainrots kept (half) earning
		-- Earning within seconds: brand-new players get a free egg that hatches almost right away.
		local starter = Eggs.get("starter")
		if starter and Plots.freePad(plot) and Data.takeStarterEgg(player) then
			Analytics.newPlayer(player) -- first ever join: start the onboarding funnel
			Plots.placeEgg(plot, starter)
			Remotes.notify(player, "🎁 Free Starter Egg! It hatches in 5 seconds...", "rare")
		end
		Tutorial.begin(player)
	end
	Gadgets.playerReady(player)
	Shop.playerReady(player)
	Quests.playerReady(player)
	Rebirth.playerReady(player)
	Index.playerReady(player)
	Daily.playerReady(player)
	Passes.playerReady(player)
	Group.playerReady(player)
	Halloween.playerReady(player)

	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
	end
end

local function saveAndRelease(player: Player)
	if Plots.get(player) then
		Data.save(player, Plots.snapshot(player), true) -- true: release the session lock
	end
	Plots.release(player)
	Data.forget(player)
	Settings.forget(player)
	Streaks.forget(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end
Players.PlayerRemoving:Connect(saveAndRelease)

task.spawn(function()
	while true do
		task.wait(Config.AUTOSAVE_INTERVAL)
		for _, player in Players:GetPlayers() do
			if Plots.get(player) then
				task.spawn(Data.save, player, Plots.snapshot(player))
			end
		end
	end
end)

game:BindToClose(function()
	local pending = 0
	for _, player in Players:GetPlayers() do
		if Plots.get(player) then
			pending += 1
			task.spawn(function()
				Data.save(player, Plots.snapshot(player), true)
				pending -= 1
			end)
		end
	end
	local deadline = os.clock() + 25
	while pending > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
end)
