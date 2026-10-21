--!strict
-- Handles the SetSetting remote: the only thing clients ever send. Every message is checked
-- (known key, right type) and rate-limited, and only that player's own setting changes.

local Data = require(script.Parent.Data)
local Remotes = require(script.Parent.Remotes)

local MIN_INTERVAL = 0.25

local Settings = {}

local lastChange: { [Player]: number } = {}

function Settings.init()
	Remotes.setSetting.OnServerEvent:Connect(function(player: Player, key: unknown, value: unknown)
		local now = os.clock()
		if now - (lastChange[player] or 0) < MIN_INTERVAL then
			return
		end
		lastChange[player] = now

		if key == "ReduceEffects" and typeof(value) == "boolean" then
			Data.setReduceEffects(player, value)
		elseif key == "MusicOff" and typeof(value) == "boolean" then
			Data.setMusicOff(player, value)
		elseif key == "BuddyOff" and typeof(value) == "boolean" then
			Data.setBuddyOff(player, value)
		end
	end)
end

function Settings.forget(player: Player)
	lastChange[player] = nil
end

return Settings
