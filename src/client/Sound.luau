--!strict
-- Звуки. Берёт загруженные из Shared/Assets, иначе встроенные в Roblox.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Assets = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Assets"))

local BUILTIN: { [string]: { any } } = {
	-- имя = { файл, громкость, высота }
	coin = { "electronicpingshort.wav", 0.25, 1.6 },
	click = { "clickfast.wav", 0.5, 1 },
	buy = { "electronicpingshort.wav", 0.5, 0.9 },
	egg = { "electronicpingshort.wav", 0.6, 0.7 },
	jump = { "action_jump.mp3", 0.5, 1 },
	land = { "action_jump_land.mp3", 0.5, 1 },
	crash = { "bass.wav", 0.9, 0.8 },
	smash = { "bass.wav", 0.7, 1.4 },
	boost = { "action_get_up.mp3", 0.9, 1.6 },
	nitro = { "action_get_up.mp3", 1, 1.1 },
	near = { "snap.mp3", 0.35, 1.4 },
	zone = { "electronicpingshort.wav", 0.7, 0.55 },
	roar = { "uuhhh.mp3", 1.4, 0.45 },
	caught = { "uuhhh.mp3", 1.2, 0.7 },
	hatch = { "electronicpingshort.wav", 0.8, 1.2 },
	win = { "electronicpingshort.wav", 0.8, 0.8 },
}

local Sound = {}
local pool: { [string]: Sound } = {}
local group = Instance.new("SoundGroup")
group.Name = "Effects"
group.Parent = SoundService
local musicGroup = Instance.new("SoundGroup")
musicGroup.Name = "Music"
musicGroup.Volume = 0.45
musicGroup.Parent = SoundService
local music: any = nil

function Sound.play(name: string, pitch: number?)
	local def = BUILTIN[name]
	local s = pool[name]
	if not s then
		s = Instance.new("Sound")
		s.Name = name
		s.SoundId = Assets.sounds[name] or (if def then "rbxasset://sounds/" .. def[1] else "")
		s.Volume = if def then def[2] else 0.7
		s.SoundGroup = group
		s.Parent = SoundService
		pool[name] = s
	end
	local base = if Assets.sounds[name] or not def then 1 else def[3]
	s.PlaybackSpeed = base * (pitch or (0.96 + math.random() * 0.08))
	s.TimePosition = 0
	s:Play()
end

-- Музыка: camp или run.
function Sound.music(name: string)
	local id = Assets.sounds["music_" .. name]
	if not id then
		return
	end
	if not music then
		music = Instance.new("Sound")
		music.Looped = true
		music.SoundGroup = musicGroup
		music.Parent = SoundService
	end
	if music.SoundId ~= id then
		music.SoundId = id
		music:Play()
	end
end

function Sound.mute(effects: boolean, songs: boolean)
	group.Volume = if effects then 0 else 1
	musicGroup.Volume = if songs then 0 else 0.45
end

return Sound
