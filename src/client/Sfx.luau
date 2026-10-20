--!strict
-- Sound effects. Only sounds built into the Roblox client (rbxasset://sounds/...), all checked to load in
-- Studio. Volumes are gentle, and Reduce Effects halves them. Rarer hatches pop at a higher pitch.

local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

type SoundDef = { file: string, volume: number, pitch: number }

local SOUNDS: { [string]: SoundDef } = {
	buy = { file = "button.wav", volume = 0.5, pitch = 1.1 },
	collect = { file = "electronicpingshort.wav", volume = 0.45, pitch = 1.5 },
	crack = { file = "snap.wav", volume = 0.6, pitch = 1.1 },
	pop = { file = "Kerplunk.wav", volume = 0.6, pitch = 1 },
	grab = { file = "unsheath.wav", volume = 0.4, pitch = 1.3 },
	stole = { file = "victory.wav", volume = 0.35, pitch = 1.1 },
	hit = { file = "hit.wav", volume = 0.5, pitch = 1.2 },
	bubble = { file = "impact_water.mp3", volume = 0.35, pitch = 1.5 },
	splat = { file = "splat.wav", volume = 0.5, pitch = 1 },
	dash = { file = "swordlunge.wav", volume = 0.3, pitch = 1.3 },
	jump = { file = "action_jump.mp3", volume = 0.4, pitch = 1.4 },
	lock = { file = "metal.ogg", volume = 0.5, pitch = 0.8 },
	horn = { file = "bass.wav", volume = 0.5, pitch = 1 },
	sting = { file = "short spring sound.wav", volume = 0.4, pitch = 1.2 },
}

local Sfx = {}

local cache: { [string]: Sound } = {}

local function soundFor(name: string): Sound?
	local existing = cache[name]
	if existing then
		return existing
	end
	local def = SOUNDS[name]
	if not def then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = "Sfx_" .. name
	sound.SoundId = "rbxasset://sounds/" .. def.file
	sound.Volume = def.volume
	sound.Parent = SoundService
	cache[name] = sound
	return sound
end

-- Plays a sound by name. `pitch` multiplies the sound's normal pitch (e.g. 1.4 for a rarer hatch).
function Sfx.play(name: string, pitch: number?)
	local sound = soundFor(name)
	local def = SOUNDS[name]
	if not sound or not def then
		return
	end
	local quiet = Players.LocalPlayer:GetAttribute("ReduceEffects") == true
	sound.Volume = def.volume * (if quiet then 0.5 else 1)
	sound.PlaybackSpeed = def.pitch * (pitch or 1)
	SoundService:PlayLocalSound(sound)
end

function Sfx.names(): { string }
	local list = {}
	for name in SOUNDS do
		table.insert(list, name)
	end
	return list
end

return Sfx
