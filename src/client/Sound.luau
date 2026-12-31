--!strict
-- Звуки. Все эффекты лежат в одном файле, каждый играет свой отрезок; две мелодии сменяют друг друга плавно. У вещей двора свои записи (YardSound).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = require(Shared:WaitForChild("Assets"))
local SoundMap = require(Shared:WaitForChild("SoundMap"))
local Voices = require(Shared:WaitForChild("Voices"))
local YardSound = require(Shared:WaitForChild("YardSound"))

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

-- Голоса зверей (Voices, docs/voices.md). Громкость события; что взять, если такого события у зверя нет; что звучит, пока файл голосов ещё качается.
local LEVEL: { [string]: number } = { roar = 1.1, effort = 1.2, pain = 1.3, win = 1.1, step = 0.5, call = 1.8, big = 1.6, soft = 1.8, puff = 1.8, growl = 1.3, breath = 1.2, laugh = 1.4, snore = 1.4, sniff = 1.4, grunt = 1.4 }
local NEXT: { [string]: string } = { roar = "big", win = "big", effort = "call", pain = "call", big = "roar", call = "effort", soft = "effort", puff = "effort" }
local OLD: { [string]: string } = { roar = "roar", win = "roar", effort = "bo_growl", pain = "roar", step = "step", call = "wild", big = "tame", soft = "bo_hum", puff = "bo_breath", hum = "bo_hum", growl = "bo_growl", breath = "bo_breath", laugh = "bo_growl", snore = "snore", sniff = "sniff", grunt = "bo_growl", sneeze = "sneeze" }
local LIVE = 5 -- столько голосов сразу из каждого файла
local throats: { { Sound } } = { {}, {}, {}, {} } -- по файлу Assets.voices
local last: { [string]: number }, hush: { [string]: number } = {}, {}
-- Кто, событие, откуда (nil: рядом с ухом), во сколько раз громче и с какого расстояния не слышно. Один вариант дважды подряд не звучит.
function Sound.voice(who: string, event: string, at: Vector3?, loud: number?, reach: number?)
	local far = if at then ((workspace.CurrentCamera :: Camera).CFrame.Position - at).Magnitude / (reach or 90) else 0
	local own = Voices[who]
	local kind = if own and own[event] then event else NEXT[event] or event
	local takes = own and own[kind]
	local key, now = who .. kind, os.clock()
	if not takes or far >= 1 or now < (hush[key] or 0) then
		return
	end
	hush[key] = now + (if at then 1.5 elseif kind == "laugh" then 1.3 else 0.12)
	local was, n = last[key], #takes
	local i = if was and n > 1 then (was - 1 + math.random(n - 1)) % n + 1 else math.random(n)
	last[key] = i
	local take = takes[i]
	local file = take[3] or 1
	-- Свободный, новый, а когда все заняты, тот, что начал раньше всех.
	local list = throats[file] :: { any }
	local k = 1
	while k <= #list and list[k].IsPlaying do
		k += 1
	end
	local s = table.remove(list, if k > LIVE then 1 else k)
	if not s then
		s = Instance.new("Sound")
		s.Name, s.SoundId, s.SoundGroup, s.PlaybackRegionsEnabled = "Voice", Assets["voices" .. file], group, true
		Instance.new("EqualizerSoundEffect", s)
		s.Parent = SoundService
	end
	table.insert(list, s)
	if not s.IsLoaded then
		Sound.play(OLD[event], nil, (loud or 1) * (1 - far) * 0.7)
		return
	end
	s:Stop()
	s.PlaybackRegion = NumberRange.new(take[1], take[2])
	s.PlaybackSpeed = 0.94 + math.random() * 0.12
	s.Volume = (LEVEL[kind] or 1) * (loud or 1) * (1 - far) * (0.85 + math.random() * 0.15)
	local ear = s:FindFirstChildOfClass("EqualizerSoundEffect") :: EqualizerSoundEffect
	ear.HighGain, ear.MidGain, ear.LowGain = -26 * far, -8 * far, 0 -- вдали верх пропадает
	s:Play()
end

-- Одинаковые звуки накладываются: до трёх голосов сразу. loud множит громкость. Имя с точкой это голос: "bo.hum".
function Sound.play(name: string, pitch: number?, loud: number?): Sound?
	local who, event = string.match(name, "^(.+)%.(.+)$")
	if who and event then
		Sound.voice(who, event, nil, loud)
		return nil
	end
	local voices = pool[name] or {}
	pool[name] = voices
	local i = (turn[name] or 0) % VOICES + 1
	turn[name] = i
	local s = voices[i] or clip(name)
	if not s then
		return nil
	end
	voices[i] = s
	s.PlaybackSpeed = pitch or (0.96 + math.random() * 0.08)
	s.Volume = (VOLUME[name] or 0.7) * (loud or 1)
	s:Play()
	return s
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
-- Вещи двора. Разом не больше LIMIT на весь лагерь: громкий вытесняет самый тихий. Один и тот же key (зверь, вещь) не чаще раза в GAP секунд.
local LIMIT, GAP, REACH = 3, 0.25, 75
type Live = { s: Sound, loud: number }
local live: { Live } = {}
local heard = setmetatable({}, { __mode = "k" }) :: { [any]: number }
local function take(name: string): Sound -- свободный голос записи; первый такой вызов начинает её качать
	local voices = pool[name] or {}
	pool[name] = voices
	for _, s in voices do
		if not s.IsPlaying then
			return s
		end
	end
	local s = Instance.new("Sound")
	s.Name, s.SoundId, s.SoundGroup, s.PlaybackRegionsEnabled = name, `rbxassetid://{YardSound.play[name].id}`, group, true
	s.Parent = SoundService
	table.insert(voices, s)
	return s
end
-- Вещь встала во двор: её записи качаются заранее, при входе в игру их нет.
function Sound.ready(id: string)
	for _, names in { YardSound.any, YardSound.thing[id] } do
		for _, name in names do
			if not pool[name] then
				take(name)
			end
		end
	end
	if YardSound.play[id] and not pool[id] then
		take(id)
	end
end
-- Замолкает плавно, а не щелчком.
function Sound.hush(s: Sound)
	for i, q in live do
		if q.s == s then
			table.remove(live, i)
			fade(s, 0, 0.2)
			task.delay(0.22, s.Stop, s)
			return
		end
	end
end
-- name: запись YardSound или имя из сцены, id: какой вещи касаются. at: где в мире (nil: у самого уха). Не скачалось или занято: тишина.
function Sound.thing(key: any, id: string?, name: string, at: Vector3?, pitch: number?, loud: number?, note: number?): Sound? -- note: мелодия, ноты идут чаще и всегда этим куском записи, старшая уступает новой
	local own = if id then YardSound.thing[id] else nil
	local what = own and own[name] or YardSound.any[name] or name
	local rec, now = YardSound.play[what], os.clock()
	local power = (loud or 1) * (if at then 1 - ((workspace.CurrentCamera :: Camera).CFrame.Position - at).Magnitude / REACH else 1)
	if not rec or power <= 0 or not note and now - (heard[key] or -9) < GAP then
		return nil
	end
	for i = #live, 1, -1 do
		if not live[i].s.IsPlaying then
			table.remove(live, i)
		end
	end
	local s = take(what)
	if not s.IsLoaded then
		return nil
	end
	if #live >= LIMIT then
		local low = live[1]
		for _, q in live do
			low = if q.loud < low.loud then q else low
		end
		if low.loud >= power and not note then
			return nil
		end
		Sound.hush(low.s)
	end
	heard[key] = now
	local was, n = last[what], #rec.at
	local i = if was and n > 1 then (was - 1 + math.random(n - 1)) % n + 1 else math.random(n)
	i = note or i
	last[what] = i
	local span = rec.at[i]
	s.PlaybackRegion = NumberRange.new(span[1], span[2])
	s.PlaybackSpeed = rec.pitch[math.random(#rec.pitch)] * (pitch or 1)
	s.Volume = rec.vol * power
	s:Play()
	local mine: Live = { s = s, loud = power }
	table.insert(live, mine)
	local out = rec.fade or 0.06
	task.delay((span[2] - span[1]) / s.PlaybackSpeed - out, function()
		if table.find(live, mine) then
			fade(s, 0, out)
		end
	end)
	return s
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
