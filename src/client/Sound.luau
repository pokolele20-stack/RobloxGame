--!strict
-- Звуки. Все эффекты лежат в одном файле, каждый играет свой отрезок; две мелодии сменяют друг друга плавно.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = require(Shared:WaitForChild("Assets"))
local SoundMap = require(Shared:WaitForChild("SoundMap"))

-- Громкость там, где она отличается от обычной 0.7.
local VOLUME: { [string]: number } = { coin = 0.34, click = 0.5, near = 0.5, lane = 0.45, step = 0.5, crash = 0.95, roar = 1, caught = 1, wild = 0.8, zone = 0.8, win = 0.6, bo_hit = 1, bo_growl = 0.95, bo_gallop = 0.85, bo_fly = 0.6, bo_breath = 0.6 }
local VOICES = 3
local MUSIC = 0.4

local Sound = {}
local pool: { [string]: { Sound } } = {}
local turn: { [string]: number } = {}
local group = Instance.new("SoundGroup")
group.Name = "Effects"
group.Parent = SoundService
local musicGroup = Instance.new("SoundGroup")
musicGroup.Name = "Music"
musicGroup.Volume = MUSIC
musicGroup.Parent = SoundService

local function clip(name: string): Sound?
	local span = SoundMap[name]
	if not span then
		return nil
	end
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = Assets.effects
	s.Volume = VOLUME[name] or 0.7
	s.PlaybackRegionsEnabled = true
	s.PlaybackRegion = NumberRange.new(span[1], span[2])
	s.LoopRegion = NumberRange.new(span[1], span[2])
	s.SoundGroup = group
	s.Parent = SoundService
	return s
end

-- Одинаковые звуки накладываются: до трёх голосов сразу. loud множит громкость.
function Sound.play(name: string, pitch: number?, loud: number?)
	local voices = pool[name] or {}
	pool[name] = voices
	local i = (turn[name] or 0) % VOICES + 1
	turn[name] = i
	local s = voices[i] or clip(name)
	if not s then
		return
	end
	voices[i] = s
	s.PlaybackSpeed = pitch or (0.96 + math.random() * 0.08)
	s.Volume = (VOLUME[name] or 0.7) * (loud or 1)
	s:Play()
end

-- Шаги тяжёлых зверей: не чаще 14 раз в секунду, иначе упряжка превращается в шум.
local lastStep = 0
function Sound.step(heavy: number)
	local now = os.clock()
	if now - lastStep > 0.07 then
		lastStep = now
		Sound.play("step", math.clamp(1.45 - heavy * 0.4, 0.55, 1.3) * (0.94 + math.random() * 0.12), math.clamp((heavy - 0.5) / 1.5, 0.12, 1))
	end
end

-- Полозья и ветер: чем быстрее, тем громче и выше. nil выключает.
local ride: Sound? = nil
function Sound.ride(speed: number?, air: boolean?)
	local s = ride or clip("ride")
	if not s then
		return
	end
	ride = s
	if not speed then
		s:Stop()
		return
	end
	if not s.IsPlaying then
		s.Looped = true
		s:Play()
	end
	s.Volume = math.clamp(speed / 260, 0.08, 0.75) * (if air then 0.45 else 1)
	s.PlaybackSpeed = math.clamp(0.7 + speed / 320, 0.7, 1.7)
end

-- Живые записи оркестра: громкость, с какой секунды играть и где круг замыкается (в файле дальше тишина). Заезд начинается с нарастания меди перед ударными.
local SONG: { [string]: { number } } = { camp = { 0.48, 0, 150.3 }, run = { 1, 6.957, 128.67 } }
local tracks: { [string]: Sound } = {}
local playing = ""
local function fade(s: Sound, volume: number, time: number)
	TweenService:Create(s, TweenInfo.new(time), { Volume = volume }):Play()
end
-- Музыка: camp или run. Старая мелодия гаснет, новая вступает.
function Sound.music(name: string)
	if playing == name then
		return
	end
	local old = tracks[playing]
	playing = name
	if old then
		fade(old, 0, 0.8)
		task.delay(0.9, function()
			if tracks[playing] ~= old then
				old:Stop()
			end
		end)
	end
	local s = tracks[name]
	if not s then
		s = Instance.new("Sound")
		s.SoundId = Assets["music_" .. name] or ""
		s.Looped = true
		s.PlaybackRegionsEnabled = true
		s.PlaybackRegion = NumberRange.new(SONG[name][2], SONG[name][3])
		s.LoopRegion = s.PlaybackRegion
		s.SoundGroup = musicGroup
		s.Parent = SoundService
		tracks[name] = s
	end
	s.Volume = if name == "run" then SONG.run[1] else 0
	s.PlaybackSpeed = 1
	s:Play()
	fade(s, SONG[name][1], 1)
end

-- Сцена спасения: своя музыка на 6,6 с. Её последняя доля это толчок, с него же вступает мелодия заезда, сразу с громкой части.
local HOT = 30.957 -- вторая громкая часть, первая доля
local rescue: Sound? = nil
function Sound.rescue(on: boolean)
	local s, run = rescue, tracks.run
	if on then
		s = s or clip("rescue")
		if s then
			rescue = s
			s.SoundGroup = musicGroup
			s.Volume = 1
			s:Play()
		end
		if run then
			fade(run, 0, 0.15)
		end
	elseif s and s.IsPlaying then
		fade(s, 0, 0.5)
		if run and playing == "run" then
			run.TimePosition, run.PlaybackSpeed = HOT, 1
			fade(run, SONG.run[1], 0.05)
		end
	end
end

-- Долгий кадр сцена обрезает, а музыка нет: клип подтягивается ко времени сцены. Не чаще двух раз в секунду, иначе он заикался бы.
local pulled = 0
function Sound.follow(t: number)
	local s = rescue
	if not s or not s.IsPlaying or not s.IsLoaded or os.clock() - pulled < 0.5 then
		return
	end
	local at = SoundMap.rescue[1] + t
	if math.abs(s.TimePosition - at) > 0.12 then
		pulled = os.clock()
		s.TimePosition = at
	end
end

-- Мелодия вязнет, когда сани поймали, и оживает после спасения.
function Sound.bend(speed: number)
	local s = tracks[playing]
	if s then
		TweenService:Create(s, TweenInfo.new(0.7), { PlaybackSpeed = speed }):Play()
	end
end

function Sound.mute(effects: boolean, songs: boolean)
	group.Volume = if effects then 0 else 1
	musicGroup.Volume = if songs then 0 else MUSIC
end

return Sound
