--!strict
-- Background music: an upbeat arena playlist, crossfading to a hype track while a mini-event runs. The ⚙ Music
-- toggle (saved as the "MusicOff" attribute) mutes it. Tracks come from Roblox's licensed APM library, listed
-- in Config.MUSIC.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local EventState = require(ReplicatedStorage.Shared.EventState)

local FADE = TweenInfo.new(1.2)

local localPlayer = Players.LocalPlayer

local Music = {}

local function newSound(name: string, id: number, looped: boolean): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = "rbxassetid://" .. id
	sound.Looped = looped
	sound.Volume = 0
	sound.Parent = SoundService
	return sound
end

function Music.start()
	local playlist = Config.MUSIC.arena
	if #playlist == 0 then
		return
	end
	local track = 1
	local arena = newSound("ArenaMusic", playlist[track], false)
	local hype = newSound("HypeMusic", Config.MUSIC.hype, true)

	-- Next song in the playlist when one ends.
	arena.Ended:Connect(function()
		track = track % #playlist + 1
		arena.SoundId = "rbxassetid://" .. playlist[track]
		arena:Play()
	end)

	local current: Sound? = nil
	local function update()
		local muted = localPlayer:GetAttribute("MusicOff") == true
		local wanted: Sound? = if muted then nil elseif EventState.active() then hype else arena
		if wanted == current then
			return
		end
		if current then
			local old = current
			local fade = TweenService:Create(old, FADE, { Volume = 0 })
			fade.Completed:Connect(function()
				if old ~= current then
					old:Pause()
				end
			end)
			fade:Play()
		end
		current = wanted
		if wanted then
			if not wanted.IsPlaying then
				wanted:Resume()
				if not wanted.IsPlaying then
					wanted:Play()
				end
			end
			TweenService:Create(wanted, FADE, { Volume = Config.MUSIC.volume }):Play()
		end
	end

	localPlayer:GetAttributeChangedSignal("MusicOff"):Connect(update)
	task.spawn(function()
		while true do
			update()
			task.wait(1)
		end
	end)
end

return Music
