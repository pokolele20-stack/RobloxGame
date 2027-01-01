--!strict
-- Заезд на экране: шаг физики, сани, йети, камера, эффекты, конец заезда.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Hills = require(Shared:WaitForChild("Hills"))
local Sim = require(Shared:WaitForChild("Sim"))
local Zones = require(Shared:WaitForChild("Zones"))
local Tape = require(Shared:WaitForChild("Tape"))
local Balance = require(Shared:WaitForChild("Balance"))
local Foe = require(Shared:WaitForChild("Foe"))
local Weather = require(Shared:WaitForChild("Weather"))
local PetData = require(Shared:WaitForChild("PetData"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Env = require(script.Parent.Env)
local Rig = require(script.Parent.Rig)
local Animator = require(script.Parent.Animator)
local TrackView = require(script.Parent.TrackView)
local HillView = require(script.Parent.HillView)
local Trap = require(script.Parent.Trap)
local Trip = require(script.Parent.Trip)
local Alive = require(script.Parent.Alive)
local Party = require(script.Parent.Party)
local Hatch = require(script.Parent.Hatch)
local Track = require(Shared:WaitForChild("Track"))
local Path = require(script.Parent.Path)
local Leap = require(Shared:WaitForChild("Leap"))
local Guard = require(script.Parent.Guard)
local Arrive = require(script.Parent.Arrive)
local Balk = require(script.Parent.Balk)
local Roadside = require(script.Parent.Roadside)
local Halt = require(script.Parent.Halt)
local Gate = require(script.Parent.Gate)
local GateFilm = require(script.Parent.GateFilm)
local Giants = require(script.Parent.Giants)
local World = require(script.Parent.World)
local Yard = require(script.Parent.Yard)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)
local SnowTrail = require(script.Parent.SnowTrail)
local Controls = require(script.Parent.Controls)
local State = require(script.Parent.State)
local Hud = require(script.Parent.Hud)
local L = require(script.Parent.L10n)
local Ui = require(script.Parent.Ui)
local Lessons = require(script.Parent.Lessons)
local Teach = require(script.Parent.Teach)
local Make = require(script.Parent.Make)
local Rescue = require(script.Parent.Rescue)
local PairRules = require(Shared:WaitForChild("Pair"))
local Dive = require(script.Parent.Dive)
local Hop = require(script.Parent.Hop)
local Film = require(script.Parent.PairFilm)
local PairView = require(script.Parent.PairView)
local PairTape = require(script.Parent.PairTape)
local Pan = require(script.Parent.Pan)
local Rush = require(script.Parent.Rush)
local Sway = require(script.Parent.Sway)
local Skid = require(script.Parent.Skid)
local Kit = require(script.Parent.IntroKit)
local Camp = require(script.Parent.CampView)
local IntroFall = require(script.Parent.IntroFall)
local IntroHome = require(script.Parent.IntroHome)
local Screen = require(script.Parent.IntroScreen)
local Plots = require(Shared:WaitForChild("Plots"))
local Tube = require(script.Parent.Tube)
local Swap = require(script.Parent.Swap)
local DuelRider = require(script.Parent.DuelRider)
local Trace = require(script.Parent.Trace)
local Soil = require(script.Parent.Soil)
local Frost = require(script.Parent.Frost)
local AskView = require(script.Parent.AskView)
local Cargo = require(script.Parent.Cargo)

local RunView = { active = false }

type Phase = "off" | "start" | "ride" | "caught" | "saved" | "waiting" | "gate" | "hop" | "fall" | "home" -- fall, home: конец первой погони (IntroFall, IntroHome); hop: каюр спрыгнул, сани едут без него
local phase: Phase = "off"
local parcel = false -- в этом заезде новичку упадёт первый ящик, и он ещё не падал
local told = false
local clock = 0
local sim: Sim.State? = nil
local party: any = nil
-- Камера живёт в координатах трассы относительно саней: d вперёд, x вбок, y вверх. Сглаживание в мировых координатах дёргало сани в кадре.
type Spot = { d: number, x: number, y: number }
local camPos: Spot?, camLook: Spot? = nil, nil
local fov = 72
local tall, away = 0, 0 -- на сколько камера поднята и отодвинута: звери растут с уровнем, и дорогу за ними иначе не видно
local tape = Tape.new()
-- Сколько раз кто спрыгивал к началу заезда: от этого зависит, как он сделает это сейчас. Запоминается на старте: по ходу сервер уже прибавит.
local bails: { [number]: number } = {}
local saved = false -- спасён: следующий кадр ленты начинается со спасения
local owed = false -- сцена спасения прошла, а вписать его должен второй: пропадёт он, впишу я
local held = 0 -- 0..1: сани пойманы, скользят и разворачиваются
local skid = 0 -- сколько studs они ещё проедут
local enterAt = -1 -- когда начался выход нового хранителя
local asked = -1 -- когда открылось окно поимки
local scenes = 0 -- сколько раз Бо уже приходил: со второго раза сцену можно пропустить
local TAIL = 5 -- сколько секунд после толчка сцена за спиной доигрывает: Бо держит хранителя, снегирь едет на санях
local tail = 0
-- После сцены камера переходит на своё место: откуда и сколько прошло. Поворачивается она раньше, чем подъезжает: сани всё время в кадре, а рулить по дороге можно через полсекунды.
local GLIDE = 0.88
local glide: { t: number, from: CFrame, fov: number }? = nil
local gate: number? = nil -- мир, чей хранитель ещё не вышел: он прыгает через ворота, когда сани от них отъедут
local swingSide = 1 -- с какой стороны от упряжки камера в сцене
local film: any = nil -- сцена у закрытых ворот
local opening: any = nil -- ворота, которые распахнутся перед игроком впервые
local bigger = 1 -- рост хранителя: во время события йети больше
local recordAt = 0
local HERO_TEAM = "inferno_dragon:normal:16,astral_leviathan:normal:13,spirit_stag:normal:16,storm_wolf:normal:17"
-- Дикий зверь впереди. out: секунды с тех пор, как пойман или ушёл.
type Beastie = { rig: Rig.Rig, x: number, gap: number, far: number, ring: Frame, label: TextLabel, board: BillboardGui, pic: string, out: number?, won: boolean, from: number?, hop: Leap.Hop, side: number }
local wild: Beastie? = nil
local rider: Humanoid? = nil -- кто посажен в сани
local me: DuelRider.Rider? = nil -- его дублёр: его и видно в санях
local lurch, hug = Sway.body(), 0
local dress: any = nil -- шапка и шарф из начала игры
local worn: any = nil -- они же на самом персонаже: приехал в них и ходит до следующего заезда
local finale: any = nil -- сцена конца первой погони
local rest: any = nil -- её последние секунды, когда игрок уже ходит сам

local function character(): (BasePart?, Humanoid?)
	local char = Env.player.Character
	if not char then
		return nil, nil
	end
	return char:FindFirstChild("HumanoidRootPart") :: BasePart?, char:FindFirstChildOfClass("Humanoid")
end

local function seat(on: boolean)
	local _, humanoid = character()
	rider = humanoid
	if humanoid then
		humanoid.Sit = on
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, not on)
		humanoid.WalkSpeed = if on then 0 else 28
		if not on then
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end
end

local function hold(at: CFrame, velocity: Vector3)
	local root = character()
	if root then
		root.CFrame = at
		root.AssemblyLinearVelocity = velocity
		root.AssemblyAngularVelocity = Vector3.zero
	end
end

-- Игрок сидит в санях, что бы с ним ни случилось. Погиб и родился заново посреди заезда: садится обратно.
local function ridden(velocity: Vector3)
	local _, humanoid = character()
	if humanoid ~= rider then
		seat(true)
	end
	-- Пойман: игрок пригибается к носу саней, подальше от лапы.
	if PairView.watching() then
		return -- смотрит чужой заезд: персонаж ждёт в лагере
	end
	local duck = if phase == "caught" or phase == "waiting" then party.cower else 0
	hold(party:seatFrame() * CFrame.new(0, 1.6, -0.9 * duck) * CFrame.Angles(-0.35 * duck, 0, 0) * party:reel(), velocity)
end

local function drive(dt: number, s: Sim.State)
	local r = me
	PairView.driver = r and r.d or nil
	if r and Hop.empty() then
		Sway.hide(1)
	elseif r then
		hug += ((if phase == "caught" or phase == "waiting" or phase == "saved" then 1 else 0) - hug) * (1 - math.exp(-dt * 9))
		Sway.hide(1)
		Sway.driver(r, lurch, dt, s, party, { pose = Halt.driver(Guard.halt), at = Halt.seat(Guard.halt), hug = hug, calm = phase == "gate", low = Giants.near(0.45) })
	end
end

local bail = 0 -- сколько ещё ждём, когда сани сядут на дорогу: спрыгнуть решили в прыжке
local offered = false -- кнопка «спрыгнуть» на экране
local coast = 0 -- сколько сани проехали на экране друга, когда лента каюра оборвалась
local sent = false -- кусок ленты уйдёт в этом же кадре
local handed = false -- в этом кадре упряжка коснулась земли после смены мест
local takeover: number? = nil -- тот, кто рулил, вышел: с этого куска ленту пишу я
local given: number? = nil -- на какой полосе мне отдали руль: пока не свернул, висит подсказка
local regain = false -- первый кадр после этого
local ending = false -- итог уже запрошен
local flight = false -- сани летят с трамплина, а звери уже внизу
local function dropWild()
	if wild then
		wild.rig:destroy()
		wild = nil
	end
end

-- Дикий зверь выбежал на дорогу: над ним имя, редкость и кольцо приручения.
local function meet(s: Sim.State)
	dropWild()
	local w = s.wild :: Sim.Chase
	local pet = PetData.pets[w.pet]
	-- За длинной упряжкой зверь бежит дальше от камеры: и он, и доска над ним крупнее, чтобы на экране не мельчали. Расстояние до упряжки растёт вместе с ним.
	local far = math.max(1, (party.length + 50) / 130)
	local rig = Party.petRig(w.pet, "normal", (7 + pet.rarity * 1.7) * math.min(far, 1.35))
	local anchor = Make.anchor(CFrame.identity, rig.model)
	anchor.Name = "Board"
	local board = Ui.new("BillboardGui", { Size = UDim2.fromScale(20 * far, 6 * far), StudsOffsetWorldSpace = Vector3.new(0, 5, 0), AlwaysOnTop = true, LightInfluence = 0 }, anchor)
	local label = Ui.text(board, L.name(pet), UDim2.new(), UDim2.fromScale(1, 0.55), 30, { over = true })
	label.TextScaled = true
	local back, fill = Ui.bar(board, UDim2.fromScale(0.5, 0.64), UDim2.fromScale(0.7, 0.18), Ui.RANK[pet.rarity], Vector2.new(0.5, 0))
	Ui.new("UIStroke", { Thickness = 3, Color = Ui.WHITE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, back)
	wild = { rig = rig, x = 0, gap = w.gap * far, far = far, ring = fill, label = label, board = board, pic = w.pet .. ".normal", out = nil, won = false, hop = Leap.new(), side = 0 }
	Sound.voice(w.pet, "call", nil, 1.4)
end

-- Приручённый прыгает к саням. Секунды: толчок, полёт.
local PUSH, FLY = 0.2, 0.9
local function updateWild(dt: number, s: Sim.State)
	local v = wild
	if not v then
		return
	end
	local w = s.wild
	local mood: Animator.Mood = "run"
	local tau: number? = nil -- фаза прыжка к саням
	local lift = 0
	if w then
		v.x, v.gap = w.x, w.gap * v.far
		v.ring.Size = UDim2.fromScale(w.meter, 1)
		mood = if w.meter > 0.5 then "panic" else "run"
	else
		local out = (v.out or 0) + dt
		v.out = out
		if v.won then
			-- Пойман: присел и прыжком через всю упряжку к саням. Сначала вверх, потом назад, иначе пролетел бы сквозь передних.
			local u = math.clamp((out - PUSH) / FLY, 0, 1)
			v.from = v.from or v.gap
			v.gap = v.from - (party.length + v.from) * u * u * (3 - 2 * u)
			lift = 4 * u * (1 - u) * (14 + math.min(tall, 16) * 1.3)
			tau = if out < PUSH then out / PUSH - 1 else u
			if u > 0 then
				v.x += (s.x - v.x) * (1 - math.exp(-dt * 5))
			end
		else
			v.gap += 190 * dt
			v.x += math.sign(v.x + 0.01) * 30 * dt
		end
		v.board.Enabled = false
		if out > (if v.won then PUSH + FLY else 1.1) then -- сел в сани: стоять на них нельзя, он закрыл бы дорогу
			if v.won then
				Fx.burst(v.rig:node("Body"), 30, { color = Color3.fromHex("B8FF3D"), color2 = Color3.fromHex("FFE04A"), size = 3, life = 0.7, speed = 40 })
			end
			dropWild()
			return
		end
	end
	local ahead = s.d + party.length + v.gap
	local body = Leap.body(v.rig)
	v.side += (Leap.aside(v.hop, s, ahead, v.x, body) - v.x - v.side) * (1 - math.exp(-dt * 16))
	local x = v.x + v.side
	local up, floor = Leap.at(v.hop, s, ahead, x, body)
	Leap.pose(v.rig.anim, v.hop, up, floor)
	if tau and lift >= up then
		local anim: any = v.rig.anim
		anim.tau, anim.up, anim.vault, anim.floor = tau, lift, false, 0
	end
	local at = Path.frame(ahead, x, math.max(lift, up))
	Animator.step(v.rig, dt, at, mood, s.v)
	local board = v.rig.model:FindFirstChild("Board") :: BasePart?
	if board then
		board.CFrame = at * CFrame.new(0, v.rig.height, 0)
	end
end

-- crew: готовая упряжка из фильма. Её звери бегут дальше с того же шага, и на стыке не надо строить новых.
local ready = false -- упряжка так и стояла в постромках: второй заезд подряд, сбегаться некому
function RunView.ready()
	ready = true
end
local TURN = 1.55 -- когда камера начинает возвращаться за сани
function RunView.begin(intro: boolean, seed: number, stats: Balance.RunStats, done: { number }?, crew: any, home: number?, open: number?, calm: boolean?, marks: { any }?, pair: PairView.Info?, learn: { [string]: number }?, crate: boolean?)
	-- home: из какого мира едем, open: последний открытый, calm: великаны новичка не трогают. learn: чего игрок (или каюр, если это пассажир) ещё не знает.
	-- pair: сани на двоих. У пассажира упряжка и дорога чужие.
	local guest = pair ~= nil and not pair.drive
	if worn then
		Kit.undress(worn)
		worn = nil
	end
	local start = home or 1
	local s = Sim.new(seed, stats, intro, done, start, open, calm, learn)
	start = s.home -- перед воротами следующего мира это ещё прежний мир
	sim = s
	if pair then
		Foe.begin(s)
	end
	for _, player in Env.players() do
		bails[player.UserId] = (player:GetAttribute("Bails") :: number?) or 0
	end
	TrackView.start(seed, intro, s.from, s.stop, if s.stop then (open :: number) + 1 else nil, if intro or guest then nil else GateFilm.fresh(s.from, s.stop), s.taken)
	-- Первый заезд везёт взятая взаймы легендарная упряжка: видно, к чему идти.
	party = crew or Party.new(Party.parse(if intro then HERO_TEAM elseif guest then (pair :: any).team else Env.player:GetAttribute("Team") :: string?), if intro then "sled_husky" elseif guest then (pair :: any).sled or "sled_start" else (Env.player:GetAttribute("Sled") :: string?) or "sled_start", nil, if intro then nil elseif guest then (pair :: any).flair else Env.player:GetAttribute("Flair") :: string?);
	-- Бык или кобра снесли препятствие (Sim.beast). Из-под колеса кобры летят монеты.
	party.smash = function(item)
		local now = sim :: Sim.State
		TrackView.smash(item.id, party.frame.LookVector * now.v)
		Sound.play("smash", if now.stats.ram then 0.85 else 1)
		Fx.shake(if now.stats.ram then 3 else 1.5)
		if now.stats.hoop then
			Fx.coin(Path.frame(item.d, item.x, 5))
			Sound.play("coin", 1.6)
			Hud.coin()
		end
	end
	(party :: any).loud = true
	tall, away = (party :: any):view()
	local event = not intro and ((Workspace:GetAttribute("YetiEvent") :: number?) or 0) > Workspace:GetServerTimeNow()
	bigger = if event then 1.25 else 1
	Guard.spawn(start, bigger)
	Giants.clear()
	recordAt = if intro or guest then 0 else (Env.player:GetAttribute("Best") :: number?) or 0
	if recordAt <= s.from then
		recordAt = 0 -- выехали дальше рекорда: на первой секунде хвалить не за что
	end
	tape, saved = Tape.new(), false
	parcel, told = crate == true and pair == nil, false -- вдвоём корма занята другом: ящик покажет лист итога
	held, clock, enterAt, tail, glide, gate = 0, 0, -1, 0, nil, nil
	flight, bail, coast = false, 0, 0
	handed, takeover, regain, ending, given = false, nil, false, false, nil
	swingSide = 1
	Guard.side = -1
	camPos, camLook = nil, nil
	phase = "start"
	Controls.read() -- нажатое в лагере в заезд не переходит
	RunView.active = true
	if not guest then
		seat(true)
	end
	World.zone(start)
	World.setEvent(event)
	Lessons.reset()
	if not guest then
		SnowTrail.begin(marks, pair ~= nil)
	end
	if not pair and not intro and not ready then
		(party :: any):gather(TURN - 0.1)
	end
	ready = false
	if pair then
		(party :: any):update(0, s.d, s.x, 0, 0, 0, "idle")
		PairView.begin(pair, s, party)
	end
	if not pair then
		me, lurch, hug = DuelRider.new(nil), Sway.body(), 0
	end
	Trace.begin(party, Guard.rig, start, stats.cruise)
	if intro then
		Trace.edge = IntroFall.LIP - 12 -- трамплин и пропасть: печатать не на чем
	end
	Frost.begin(party, start)
	Hud.runStart(sim :: any, intro)
	if not intro then
		Sound.voice((Guard.rig :: Rig.Rig).id, "roar")
	end
	Sound.music("run")
end
-- Чьи тела едут в санях: на них налипает снег на дороге с вопросом.
AskView.riders = function(): { Model }
	local out = {}
	for _, r in { me, PairView.mate() } :: { any } do
		table.insert(out, r.d.model)
	end
	local pal = PairView.friend()
	if pal then
		table.insert(out, pal.model)
	end
	return out
end

-- Начало игры привезло сани сюда на ходу: заезд продолжает с того же места, без выхода хранителя.
function RunView.join(l: any)
	local s = sim :: Sim.State
	s.d, s.x, s.v = l.d, l.x, l.v
	phase, dress = "ride", l.dress
	Guard.join(l.beast.lead, l.beast.x, if l.x < 0 then 1 else -1)
	local cam = Env.camera()
	glide = { t = 0, from = cam.CFrame, fov = cam.FieldOfView }
	Hud.riding(false)
	Controls.read()
end

local function undress()
	if dress then
		Kit.undress(dress)
		dress = nil
	end
end

-- Шапка и шарф на живом персонаже. Конец шарфа отстаёт от бега.
local wind = Vector3.zero
local function walk(dt: number)
	local char = Env.player.Character
	local root, head = character(), char and char:FindFirstChild("Head")
	if not root or not head then
		Kit.undress(worn)
		worn = nil
		return
	end
	wind = wind:Lerp(root.AssemblyLinearVelocity * -0.11, 1 - math.exp(-dt * 7))
	Kit.wear(worn, { model = char, root = root } :: any, root.CFrame * Vector3.new(0.3, -0.2, 0.8) + wind, Vector3.new(0, -0.1, 0), nil, 0.1 * wind.Magnitude)
	Kit.fade(worn, (head :: BasePart).LocalTransparencyModifier) -- вид из глаз: шапка уходит вместе с головой
end

-- Конец первой погони: от трамплина до гнезда. Отсюда сани ведёт сцена, от игрока ей нужны только нажатия.
local function plunge(s: Sim.State)
	phase = "fall"
	Lessons.reset()
	Hud.film(true)
	Screen.open(function()
		RunView.hurry()
	end)
	flight, s.nitro, s.boost = false, 0, 0
	party:setFire(false)
	TrackView.open(IntroFall.FROM - 20, IntroFall.FROM + 600)
	local who = me and (me :: any).d
	finale = IntroFall.new({ party = party, who = who, dress = dress, s = s, beast = { x = Guard.x, lead = Guard.lead } })
	Guard.clear()
end
local function arrive()
	local old = finale
	phase = "home"
	TrackView.clear()
	HillView.clear()
	World.zone(1)
	Trace.clear() -- дорога кончилась за белым облаком
	Frost.clear()
	finale = IntroHome.new({ party = party, who = old.who, dress = dress, nest = Camp.hearth((Env.player:GetAttribute("Plot") :: number?) or 1) })
	IntroFall.destroy(old)
end
-- Яйцо в гнезде, игрок стоит перед ним: погони больше нет, дальше он ходит сам.
local paid, won = false, 0
local function settle()
	local home = finale
	local at: CFrame = CFrame.new(home.spot) * home.stand.Rotation
	Screen.close()
	finale, party, rest = nil, nil, home -- сани и снег убирает сцена, когда на них никто не смотрит
	worn, dress = dress, nil
	RunView.stop()
	local root = character()
	if root then
		local _, look = at:ToEulerAnglesYXZ()
		root.CFrame = CFrame.new(at.Position + Vector3.new(0, 3.2, 0)) * CFrame.Angles(0, look, 0)
		root.AssemblyLinearVelocity = Vector3.zero
	end
	Hud.earn(won)
end
-- Пропуск: из пропасти сразу домой, из дома к гнезду.
function RunView.hurry()
	if phase == "fall" then
		finale.done = true
	elseif phase == "home" then
		finale.t = math.max(finale.t, finale.roll + finale.set)
	end
end
-- Снег на телах. calm: на санях не играет никакая сцена.
local function frost(dt: number, s: Sim.State, calm: boolean)
	Frost.update(dt, s, party, me and (me :: any).d or PairView.mate() and (PairView.mate() :: any).d, PairView.friend(), calm)
	PairView.carry()
end
local function act(dt: number)
	local s = sim :: Sim.State
	local over
	if phase == "fall" then
		local asks = IntroFall.asks(finale)
		if asks and Controls.tap then
			IntroFall.press(finale)
		end
		Controls.tap = false
		Screen.ask(if asks then L.t("intro_pull") else nil)
		Screen.nudge(finale.idle > 1.2)
		over = IntroFall.step(finale, dt)
		TrackView.update(s.d, s.t, dt, s, party.front)
		if s.d < IntroFall.LIP then
			Trace.update(dt, party, 1, false)
		else
			Trace.fade(dt)
		end
		frost(dt, s, false)
		Screen.white(IntroFall.white)
		if over then
			arrive()
		end
	else
		over = IntroHome.step(finale, dt)
		Screen.white(IntroHome.white)
		if not paid and finale.t > finale.roll + finale.set then
			paid = true
			task.spawn(function()
				local r = Net.Request("Run.Finish", Tape.cut(tape, s))
				won = if r.ok then r.data.coins else 0
			end)
		end
		if over then
			paid = false
			settle()
			return
		end
	end
	local cam = Env.camera()
	cam.CFrame *= Fx.shakeOffset(dt)
	hold(CFrame.new(0, -60, 120), Vector3.zero) -- игрока играет дублёр
end

local function stop()
	phase = "off"
	Dive.clear() -- раньше, чем исчезнет дублёр друга: сцена возвращает его в мир
	Hop.clear()
	PairView.finish()
	undress()
	if finale then -- вышли посреди сцены
		(if finale.roll then IntroHome else IntroFall).destroy(finale)
		finale = nil
		Screen.close()
	end
	if me then
		DuelRider.destroy(me)
		me = nil
		Sway.hide(0)
	end
	SnowTrail.finish()
	Lessons.reset()
	Teach.reset()
	RunView.active = false
	if film then
		film:finish()
		film = nil
	end
	Alive.dusk = 0
	if opening then
		opening:finish()
		opening = nil
	end
	Hud.film(false)
	TrackView.clear()
	HillView.clear()
	Trace.clear()
	Frost.clear()
	AskView.clear()
	Cargo.clear()
	if party then
		party:destroy()
		party = nil
	end
	Rescue.clear()
	offered = false
	Hud.bail(false)
	Hud.skip(false)
	Arrive.stop()
	Balk.clear()
	Roadside.stop()
	Guard.clear()
	Giants.clear()
	dropWild()
	World.setEvent(false)
	World.weather(Weather.of((Workspace:GetAttribute("Window") :: number?) or 0).id)
	World.zone(1)
	seat(false)
	Hud.runEnd()
	Sound.ride(nil)
	Sound.music("camp")
	Sound.rescue(false)
end
RunView.stop = stop
-- Начинается другое: прошлый заезд, если он ещё на экране, убран целиком.
function RunView.clear()
	if phase ~= "off" then
		stop()
	end
end

-- Кусок ленты уходит на сервер. Первая погоня не проверяется, её лента никому не нужна.
local function send()
	local part, b = Tape.cut(tape, sim :: Sim.State)
	if not (sim :: Sim.State).intro then
		Net.Send(if PairView.shared() then "Pair.Drive" else "Run.Tape", part, b)
	end
end

-- Затемнение, и снова лагерь. Пока темнеет, заезд ещё рисуется и может попроситься домой снова.
local leaving = false
local function home()
	if leaving then
		return
	end
	leaving = true
	local old = sim
	Hud.fade(function()
		leaving = false
		if sim ~= old then
			return -- пока темнело, начался следующий заезд
		end
		stop()
		local root = character()
		if root then
			local stand = if State.near then nil else Yard.stand() -- упряжка ждёт у двора: игрок за ней, и видно и её, и двор
			root.CFrame = stand or State.landing()
			root.AssemblyLinearVelocity = Vector3.zero
			if stand then
				State.at = stand
				Env.camera().CFrame = CFrame.lookAt(stand * Vector3.new(0, 7, 15), stand * Vector3.new(0, 1, -12))
			end
		end
	end)
end
-- Пассажир возвращается в лагерь: каюр доехал или он сошёл сам.
function RunView.leave()
	if phase ~= "off" then
		home()
	end
end

-- Заезд окончен: сервер считает итог по ленте. Возвращает в лагерь.
local function finish()
	local s = sim :: Sim.State
	if ending then
		return
	end
	ending = true
	if phase ~= "gate" and phase ~= "hop" and phase ~= "saved" and not Hop.on() then
		phase = "waiting"
	end
	local loan = PairView.active and PairView.loan
	local result = Net.Request("Run.Finish", Tape.cut(tape, if film then film.ended else s))
	if loan then
		RunView.out() -- сани чужие: итог пассажира сервер прислал отдельно
		return
	elseif sim ~= s or phase == "off" then
		return -- друг уже увёз в новый заезд
	end
	home()
	Hud.result(if result.ok then result.data else nil, s)
	-- Пойманный зверь оказался со ступенью: его сцена, как только игрок закроет итог.
	for _, beast in if result.ok then result.data.wild or {} else {} do
		if beast.g then
			task.spawn(function()
				while not Hud.free() do
					task.wait(0.3)
				end
				Hatch.show({ s = beast.s, m = beast.m, g = beast.g, x = 0, new = beast.new, wild = true })
			end)
		end
	end
end

local leaped = false -- друг уже прыгнул, а на этом экране сани ещё не пойманы
RunView.landed = nil :: ((boolean?) -> ())? -- друг упал в сугроб: Main показывает его итог
-- Моё участие кончилось. Хозяин саней забирает итог заезда, друг свой.
function RunView.out(wait: boolean?)
	if PairView.active and PairView.mine and not PairView.loan then
		task.spawn(finish)
	elseif RunView.landed then
		RunView.landed(wait)
	else
		RunView.leave()
	end
end
-- Чужой ли это заезд: решает и забирает итог другой.
local function theirs(): boolean
	return PairView.active and not PairView.mine
end
local called = false -- каюр позвал Бо, а у пассажира сани ещё не пойманы
-- Бо позвали. later: оплата дошла, когда спасать уже некого, зов остался за игроком.
function RunView.revive(later: boolean?)
	if later then
		Hud.toast(L.t("call_kept"))
		return
	end
	if phase ~= "caught" or PairView.watching() and asked < 0 then
		called = PairView.watching()
		return -- сдался, пока ответ был в пути: сервер вернёт зов сам
	end
	local s = sim :: Sim.State
	phase = "saved"
	scenes += 1
	if Hop.on() then
		PairView.drop() -- друг ещё кувыркается, а Бо уже здесь
	end
	PairView.wait(false)
	Hud.closeRevive()
	Hud.riding(false)
	if wild then
		wild.rig.model.Parent = nil -- Бо бежит ровно там, где на месте топчется дикий зверь
	end
	Hud.alone = false
	Sound.rescue(true)
	Halt.free(party)
	Rescue.play({ s = s, party = party, zone = if gate then gate - 1 else s.zone, skid = skid, skip = scenes > 1 and not PairView.watching() })
end

-- Друг выходит на ходу: прыгает на хранителя, а сани едут дальше.
local LEAP = 4.6 -- столько секунд от толчка до того, как друг улетел и камера каюра отвернулась
function RunView.hop(): boolean
	local s = sim :: Sim.State
	local next = s and Zones.list[s.zone + 1]
	-- Идёт въезд в мир или до ворот ближе, чем летит друг: хранитель сменился бы у него в руках. Тогда он просто сходит.
	if phase == "off" or phase == "start" or phase == "saved" or Arrive.on or gate or next and next.start < s.d + LEAP * s.v or not PairView.hop(s, party) then
		return false
	end
	if not PairView.drive then
		Hud.riding(false)
		Hud.hush()
	end
	return true
end

-- Друг прыгнул на хранителя: сцена вместо окна спасения.
function RunView.dive()
	local friend = PairView.friend()
	if not friend then
		return
	elseif phase ~= "caught" or asked < 0 then
		leaped = phase == "ride" or phase == "caught"
		return
	end
	PairView.offer(false)
	phase = "saved"
	PairView.wait(false)
	Hud.closeRevive()
	Hud.riding(false)
	if wild then
		wild.rig.model.Parent = nil
	end
	Hud.alone = true
	Sound.rescue(true)
	Halt.free(party)
	Halt.leave(Guard.halt)
	Dive.play({ s = sim :: Sim.State, party = party, zone = if gate then gate - 1 else (sim :: Sim.State).zone, skid = skid, pal = friend, drive = PairView.drive })
end

-- Толчок: сани срываются с места, управление у игрока с этого же кадра.
local function push(s: Sim.State)
	local cam = Env.camera()
	local guest = PairView.active and not PairView.drive
	owed = PairView.watching()
	saved = not owed -- само спасение проходит через ленту, в кадре заезда ниже
	flight = false
	phase = "ride"
	held, enterAt, asked, tail = 0, -1, -1, TAIL
	party.pitch, party.cower, party.heel = 0, 0, 0
	camPos, camLook = nil, nil
	local d = s.d + skid -- отсюда сани и сорвутся
	if guest then
		PairView.join(1.1, Path.frame(s.d, s.x, 0))
	else
		-- После прыжка друга склейка: пролёт прошёл бы сквозь хранителя. Камера уже за санями, у самой дороги.
		local cut = Dive.on()
		glide = { t = 0, from = if cut then CFrame.lookAt(Path.frame(d - 19, s.x + 3, 10).Position, Path.frame(d + 26, s.x, 5).Position) else cam.CFrame, fov = if cut then 74 else cam.FieldOfView }
	end
	TrackView.open(d - 10, d + Sim.ROOM.saved[2], true) -- сцена разбила не всё, если её пропустили
	Guard.lead = Balance.LEAD_MAX
	if wild then
		wild.rig.model.Parent = Rig.root
	end
	Hud.skip(false)
	Hud.riding(true, not guest and not PairView.tail)
	Sound.rescue(false)
	Sound.play("nitro")
	Fx.shake(2)
end

local function caught()
	phase = "caught"
	clock, asked = 0, -1
	Rescue.warm(if gate then gate - 1 else (sim :: Sim.State).zone) -- за воротами до выхода нового хранителя ловит прежний
	Lessons.reset() -- доска урока закрыла бы поимку
	skid = Sim.skid(sim :: Sim.State)
	held = 0
	local x = (sim :: Sim.State).x
	swingSide = if math.abs(x) > 4 then -math.sign(x) else -Guard.side
	Guard.pounce(swingSide)
	Giants.aside((sim :: Sim.State).d)
	Alive.hush()
	local s = sim :: Sim.State
	TrackView.open(s.d - Sim.ROOM.caught[1], s.d + Sim.ROOM.caught[2])
	local guest = PairView.watching()
	if not guest then
		send() -- сцена долгая: сервер узнаёт о поимке сразу
	end
	camPos, camLook = nil, nil -- новый ракурс, склейка
	Sound.voice((Guard.rig :: Rig.Rig).id, "win")
	Sound.ride(nil)
	Sound.bend(0.55)
	local other = theirs()
	task.spawn(function()
		task.wait(if Guard.halt then Halt.OPEN else 2.1)
		if phase ~= "caught" then
			return
		end
		if guest and Hop.on() then
			return -- друг уже спрыгнул и досматривает свой полёт
		end
		-- Пока окно открыто, хранитель держит сани. Позванный Бо приходит от сервера: RunView.revive.
		asked = clock
		if PairView.can(sim :: Sim.State) and not called and not leaped then
			PairView.offer(true)
			local till = os.clock() + PairRules.ASK + (if guest then 0 else 0.8) -- у друга всё идёт чуть позже
			while phase == "caught" and os.clock() < till and PairView.friend() do
				task.wait()
			end
			if phase ~= "caught" then
				return
			end
			PairView.offer(false)
		end
		if leaped then
			leaped = false
			RunView.dive()
			return
		end
		if other then
			-- Решает хозяин саней: дальше придёт либо Бо, либо конец заезда.
			if called then
				called = false
				RunView.revive()
			else
				PairView.wait(true)
			end
			return
		end
		Hud.askRevive(sim :: Sim.State)
		if phase == "caught" then
			finish()
		end
	end)
end

-- Каюр спрыгивает сам. Можно, пока дорога впереди ровная: сцена не ложится на горку, ворота, великана и чужие сцены.
-- lead: на столько секунд вперёд дорога должна оставаться такой же. Кнопка появляется, только если её успеют нажать, иначе она пропадала из-под пальца перед горкой или великаном.
local LEAD = 1.2
local PATIENT = 8 -- нажал в прыжке или перед горкой: спрыгнет на первом ровном месте, второй раз жать не надо
local function canBail(s: Sim.State, lead: number): boolean
	local far = s.d + (3 + lead) * s.v + 60
	local next = Zones.list[s.zone + 1]
	return phase == "ride" and not s.intro and not PairView.watching() and not Hop.on() and not s.swap and not Swap.on()
		and s.d - s.from > 120 and tail <= 0 and not glide and not gate and not opening and not Arrive.on and (enterAt < 0 or clock - enterAt > 4)
		and not (next and next.start < far) and not (s.stop and s.stop < far) and not Hills.over(s.d, far) and not Track.forkOver(s.seed, s.d, far) and not Track.turnOver(s.seed, s.d, far) and not Giants.busy(2) and not Giants.shown()
		and (lead == 0 or not Track.giantAt(Track.giantsOf(s.seed), s.d, s.d + (2 + lead) * s.v))
end
local PARCEL = 230 -- раньше этого пути ящик не падает: сперва игрок осваивается с рулём
Hud.bail_ = function()
	bail = PATIENT
end
-- Лента кончилась, дальше сани докатываются на экране.
local function hopOff(s: Sim.State)
	phase = "hop"
	flight, s.nitro, s.boost = false, 0, 0
	Lessons.reset()
	Hud.riding(false)
	Hud.hush()
	local r = me or PairView.mate()
	if not PairView.watching() then
		send()
	end
	if r and not Hop.on() then -- друг уже в прыжке: досматривает свой
		local a = r.at
		Hop.play({ kind = "drop", who = r.d, s = s, party = party, watch = true, turn = bails[if PairView.watching() then PairView.id() or 0 else Env.player.UserId], pose = Film.flat({ hip = { a.hip, a.hip }, knee = { a.knee, a.knee }, arm = { a.arm + a.skew, a.arm - a.skew }, fold = a.fold, splay = a.splay, lean = a.lean, neck = a.neck, turn = a.turn, twist = a.twist }) })
	end
	camPos, camLook = nil, nil
end

-- Удар великана: чем кончилось для саней. Сам великан рисуется в Giants.
local function giant(s: Sim.State, e: Sim.Event)
	if e.kind == "giant" and s.giant then
		-- Быстрым саням удар занимает больше дороги: что Sim с неё убрал, то пропадает и на экране.
		local room = Sim.giantRoom(s, s.giant)
		TrackView.open(s.d - room[1], s.d + room[2], false, s.taken)
	elseif e.kind == "giant_hit" then
		local g = Giants.now()
		party:bump(if g then g.data.kick or -g.side else -1, 1)
		Fx.burst(party.frame, 22, { color = Soil.color(s.d), size = 3.4, life = 0.7, speed = 30, smoke = true })
		Sound.play("crash", 0.9)
		Hud.combo(0)
		Hud.flash("FF3D4F")
		Guard.roar(0.9)
		Fx.shake(5)
	elseif e.kind == "giant_shield" or e.kind == "giant_soft" then
		party:bump(1, 0.4)
		Sound.play("crash")
		Fx.shake(3)
	elseif e.kind == "giant_smash" then
		Sound.play("smash")
		Fx.shake(3)
	elseif e.kind == "giant_lift" then
		flight = true
		Sound.play("jump", 0.7)
	elseif e.kind == "giant_end" and e.value == 2 then
		-- Проскочил рядом: крупнее обычного «впритирку», с монетами.
		Sound.play("near", 1.5)
		Sound.play("level", 1.2, 0.7)
		Hud.combo(s.combo)
		Fx.burst(party.frame, 26, { color = Color3.fromHex("FFD93D"), color2 = Color3.fromHex("FFFFFF"), size = 2.2, life = 0.7, speed = 34 })
	end
end

local function react(s: Sim.State, events: { Sim.Event })
	for _, e in events do
		local item = e.item
		if not PairView.watching() then
			Teach.event(e)
		end
		AskView.react(e, s, party)
		if e.kind == "ask" and phase == "ride" and not PairView.watching() then
			sent = true -- свернули на дорогу с вопросом: сервер должен узнать сразу, ответ нужен до тумана
		end
		if e.kind == "lucky" then
			Hud.egg()
		end
		if Giants.event(e) then
			giant(s, e)
		elseif e.kind == "rush_win" or e.kind == "rush_lost" then
			PairView.rushed(e.kind == "rush_win", s, party)
		elseif e.kind == "reel" then
			PairView.tripped(s)
		elseif e.kind == "tow" then -- третий набрал монет: шкала рывка подросла
			Sound.play("level", 1.3, 0.8)
			Fx.burst(party.frame * CFrame.new(0, 5, 0), 18, { color = Color3.fromHex("FFD93D"), color2 = Color3.new(1, 1, 1), size = 2, life = 0.6, speed = 24 })
		elseif string.sub(e.kind, 1, 4) == "egg_" then
			PairView.egg(e.kind, e.value, s, party)
		elseif e.kind == "coin" and item then
			local at = TrackView.take(item.id, true)
			if at then
				Fx.coin(at)
			end
			Sound.play("coin", 1.4 + math.min(0.6, (s.coinCount % 12) * 0.05))
			Hud.coin()
		elseif e.kind == "egg" and item then
			local at = TrackView.take(item.id, true)
			if at then
				Fx.burst(at, 26, { color = Color3.fromHex("FFF27A"), color2 = Color3.fromHex("FF8AF0"), size = 2.6, life = 0.8, speed = 34 })
			end
			Sound.play("egg")
			Hud.egg()
			Fx.shake(0.8)
		elseif e.kind == "near" then
			Sound.play("near", 1 + math.min(1, (e.value or 1) * 0.06))
			Hud.combo(e.value or 1)
		elseif e.kind == "wild" then
			meet(s)
		elseif e.kind == "tamed" and wild then
			local caught = wild :: Beastie
			caught.won = true
			Sound.play("tame", nil, 0.5)
			Sound.voice(caught.rig.id, "big")
			Hud.pop(L.t("tamed", caught.label.Text), caught.pic)
			Hud.flash("B8FF3D")
			Fx.burst(caught.rig:node("Body"), 40, { color = Color3.fromHex("B8FF3D"), color2 = Color3.fromHex("FFE04A"), size = 3, life = 0.9, speed = 44 })
			Fx.shake(1.5)
		elseif e.kind == "rage" and item then
			TrackView.take(item.id, true)
			Sound.play("nitro")
			Hud.flash("FF9A3D")
			Fx.shake(3)
		elseif (e.kind == "shield_up" or e.kind == "magnet_up") and item then
			TrackView.take(item.id, true)
			Sound.play("egg")
		elseif e.kind == "mud" then
			Sound.play("land", 0.7)
		elseif e.kind == "bounce" and item then
			flight = true
			TrackView.take(item.id)
			Sound.play("jump", 0.7)
		elseif e.kind == "shatter" and item then
			TrackView.smash(item.id, party.frame.LookVector * s.v)
			Sound.play("glass")
			Fx.shake(2)
		elseif e.kind == "pull" then
			Sound.play("land", 0.6)
			party:bump(-math.sign(s.x), 0.35)
		elseif e.kind == "vine" and item then
			TrackView.take(item.id)
			Sound.play("vine")
			party:bump(if s.x > item.x then 1 else -1, 0.5)
		elseif e.kind == "free" then
			Sound.play("vine", 1.5)
			Trap.loose(party.frame)
		elseif e.kind == "portal" and item then
			TrackView.take(item.id)
			party:warp(e.value :: number)
			Sound.play("portal", if item.model == "good" then 1.1 else 0.8)
			Trap.flash(item)
			Fx.shake(1.2)
		elseif e.kind == "float" then
			flight = true
			Sound.play("portal", 0.6)
		elseif e.kind == "dome" then
			Sound.voice("prism_ceratops", "call", nil, 0.7)
			Sound.play("whip", 0.9)
			Fx.shake(1)
		elseif e.kind == "dome_hit" and item then
			TrackView.smash(item.id, party.frame.LookVector * s.v)
			local dome = party.dome
			if dome then
				dome:blast()
			end
			Fx.coin(Path.frame(item.d, item.x, 5))
			Sound.play("glass", 1.25)
			Sound.play("smash", 1.15, 0.7)
			Sound.play("coin", 1.6)
			Hud.coin()
			Fx.shake(1.5)
		elseif e.kind == "dome_off" then
			local dome = party.dome
			if dome then
				dome:close(if e.value ~= 1 then "fold" elseif s.caught then "smash" else "snap")
			end
		elseif (e.kind == "smash" or e.kind == "soft") and item then
			TrackView.smash(item.id, party.frame.LookVector * s.v)
			Sound.play("smash")
			Fx.shake(2)
		elseif (e.kind == "crash" or e.kind == "shield") and item then
			TrackView.smash(item.id, party.frame.LookVector * s.v)
			Sound.play("crash")
			Fx.shake(if e.kind == "crash" then 4.5 else 2)
			if e.kind == "crash" then
				Hud.combo(0)
				Hud.flash("FF3D4F")
				Guard.roar(0.9)
				Sound.voice((Guard.rig :: Rig.Rig).id, "win", nil, 0.8)
			end
		elseif e.kind == "boost" then
			Sound.play("boost")
			Fx.shake(1)
		elseif e.kind == "ramp" then
			flight = true
			Sound.play("jump", 0.8)
		elseif e.kind == "lane" then
			Sound.play("lane", 0.94 + math.random() * 0.12)
		elseif e.kind == "fork" then
			Teach.done("fork")
			Sound.play("jump", 0.7, 0.5)
		elseif e.kind == "yank" then
			Teach.done("pull")
		elseif e.kind == "drift" then
			Teach.done("turn")
			Sound.play("lane", 0.62, 1.2)
			Sound.play("snow_out", 0.8, 0.8)
		elseif e.kind == "drift_out" then
			Sound.play("boost", 1.1)
			Fx.burst(party.frame * CFrame.new(0, 1, 5), 22, { color = Soil.color(s.d), size = 3.4, life = 0.6, speed = 32, smoke = true })
		elseif e.kind == "scrape" then
			local side = e.value or 1
			Sound.play("crash", 1.25, 0.8)
			Fx.shake(2.4)
			party:bump(-side, 0.55)
			Fx.burst(party.frame * CFrame.new(side * 6, 2, 0), 30, { color = Soil.color(s.d), size = 3.6, life = 0.8, speed = 36, smoke = true })
		elseif e.kind == "swerve" then
			PairView.swerve(e.value :: number)
		elseif e.kind == "duck" then
			Sound.play("lane", 0.7)
		elseif e.kind == "jump" then
			Sound.play("jump")
			Fx.burst(party.frame * CFrame.new(0, 0.2, party.sled.size.Z / 2), 18, { color = Soil.color(s.d), size = 3.2, life = 0.45, speed = 30, smoke = true }) -- полозья бьют в дорогу
		elseif e.kind == "land" then
			flight = false
			Sound.play("land")
			Fx.burst(party.frame, 16, { color = Soil.color(s.d), size = 3, life = 0.5, speed = 24, smoke = true })
			Fx.shake(1)
		elseif e.kind == "hill_up" then
			Sound.play("creak", 0.8, 0.7)
		elseif e.kind == "hill_fly" then
			Sound.play("bo_fly", 0.75)
			Sound.play("jump", 0.6)
		elseif e.kind == "hand" then
			handed = true
		elseif e.kind == "hill_land" then
			Sound.play("smash", 0.75, 0.8)
			Sound.play("land", 0.6, 1.4)
			Fx.shake(4)
			if Swap.on() then
				-- В кадре лица: пыль низом, от полозьев наружу.
				for _, x in { -3, 3 } do
					Fx.burst(party.frame * CFrame.new(x, 0.2, 3) * CFrame.Angles(0, 0, -0.35 * x), 12, { color = TrackView.ground(s.d), size = 2.6, life = 0.6, speed = 24, smoke = true, spread = 35 })
				end
			else
				Fx.burst(party.frame, 40, { color = TrackView.ground(s.d), size = 5, life = 0.8, speed = 46, smoke = true })
			end
		elseif e.kind == "nitro" then
			Sound.play("nitro")
			Fx.shake(2.5)
		elseif e.kind == "zone" then
			World.zone(e.value :: number)
			gate = e.value :: number
			local room = Sim.room(s)
			TrackView.open(s.d - room[1], s.d + room[2])
			Sound.play("zone")
		elseif e.kind == "caught" then
			caught()
		elseif e.kind == "quit" then
			hopOff(s)
		elseif e.kind == "gate" then
			-- Ворота закрыты: дальше сцену ведёт GateFilm.
			phase, clock = "gate", 0
			flight, s.nitro, s.boost, s.ghost = false, 0, 0, 1e3
			Lessons.reset()
			if not PairView.watching() then
				send()
			end
			local ended: any = { d = s.d, x = s.x } -- дальше сани ведёт сцена, а сервер сверяет место, где кончилась лента
			film = GateFilm.shut(e.value :: number, s, party)
			film.ended = ended
			Hud.film(true)
		end
	end
end

-- Облёт: камера впереди саней смотрит назад на хранителя, потом по дуге уходит за сани. u от 0 (впереди) до 1 (сзади).
local function swing(u: number, x: number, behind: Spot, ahead: Spot): (Spot, Spot)
	local e = u * u * (3 - 2 * u)
	-- Сбоку от упряжки: спереди зверей не обойти, они закрывают выход хранителя.
	local a = 0.92 + (math.pi - 0.92) * e
	local r = 37 + (-behind.d - 37) * e
	local low = if Guard.tall ~= 0 and phase == "ride" then 11 else 5 -- воронку и тень на дороге видно сверху
	local pos = { d = math.cos(a) * r, x = (behind.x + swingSide * math.sin(a) * r) * e + (x * 0.4 + swingSide * math.sin(a) * r) * (1 - e), y = low + (behind.y - low) * e }
	local look = { d = -34 + (ahead.d + 34) * e, x = ahead.x * e + x * 0.6 * (1 - e), y = math.min(13 + Guard.up * 0.45, 27) * (1 - e) + ahead.y * e } -- выше не смотрит: без земли в кадре одно небо
	if phase == "start" then
		look.y = math.min(look.y, 21) -- йети взлетает высоко: выше взгляд не поднимаем, сани остаются в нижней трети кадра
	end
	if phase == "ride" and Guard.tall > 0 then
		look.y = math.min(17 + Guard.up * 0.3, 30) * (1 - e) + ahead.y * e -- падает с неба: объектив шире, поэтому и смотреть можно выше
	end
	return pos, look
end

local BACK = 0.8

-- Рекорд хозяина саней: по нему решается, впервые ли этот мир.
local function record(): number
	local id = if PairView.active and not PairView.mine then PairView.id() else nil
	local who = if id then game:GetService("Players"):GetPlayerByUserId(id) else Env.player
	return if who then (who:GetAttribute("Best") :: number?) or 0 else math.huge
end

-- Камера догоняет сани вбок своей пружиной: полосу меняют сани, а не весь мир вокруг них.
local CALM, SHAKE = 5, 0.4 -- как быстро догоняет; сколько тряски остаётся, пока игрок рулит
local pan, panV = 0, 0
local turned: Skid.Chase = { x = 0, v = 0 } -- насколько камера сейчас ведёт крутой поворот
local function camera(dt: number, s: Sim.State)
	if not camPos then
		pan, panV = s.x, 0
	end
	panV += (CALM * CALM * (s.x - pan) - 2 * CALM * panV) * dt
	pan += panV * dt
	local cam = Env.camera()
	cam.CameraType = Enum.CameraType.Scriptable
	local mine, lens = Hop.view()
	if not mine then
		mine, lens = Swap.view(s, party)
	end
	if mine then
		mine *= Fx.shakeOffset(dt)
	else
		mine, lens = PairView.view(dt, s, party, phase)
		if mine then
			mine, lens = Arrive.view(mine, lens, true)
		end
	end
	if mine then
		cam.CFrame, cam.FieldOfView = mine, lens
		camPos, camLook = nil, nil
		return
	end
	if film then
		local at, angle = film:view()
		if at then
			cam.FieldOfView = angle
			cam.CFrame = at * Fx.shakeOffset(dt)
			camPos, camLook = nil, nil
			return
		end
	end
	-- Чем ближе хранитель, тем дальше камера: он входит в кадр сбоку, дорога и сани остаются открыты.
	local danger, staged = math.clamp((58 - Guard.lead) / 50, 0, 1), Hop.near()
	danger *= 1 - staged -- друг прыгнул на хранителя: тот рядом только на картинке, сани остаются крупными
	local clear = math.max(0, Guard.ASIDE - (Guard.x - s.x) * Guard.side) -- хранителю не хватило места сбоку: камера отходит в другую сторону
	local pos: Spot = { d = -29 - away - danger * 26, x = pan * (0.62 + danger * 0.38) - Guard.side * clear * danger, y = 24 + tall + danger * 6 + s.y * 0.2 }
	local look: Spot = { d = 45 - tall * 0.35, x = pan * 0.5, y = 1 - danger * 1 + s.y * 0.35 }
	local room, off = Tube.room() -- за санями ватрушка на верёвке: камера отходит, чтобы видеть и её. Третьему она ещё и по центру
	pos.d -= 24 * room
	pos.y += 2 * room
	if PairView.tail then
		pos.d, pos.y = pos.d + 6 * room, pos.y - 8 * room -- он сам крупнее, чем у каюра
		pos.x += 0.62 * off * room
		look.x += 0.4 * off * room
		look.d -= 12 * room
	end
	if not (PairView.tail and Trip.on()) then -- в подсечке хранитель перелетает на другой бок, свою камеру она ставит сама
		pos.x += (Guard.keepOff(pos.d, pos.x) - pos.x) * (1 - staged)
	end
	pos.d -= 5 * staged
	look.x += 9 * Guard.side * staged -- морде нужно место с её стороны, сани чуть отходят в другую
	local wantFov = 60 + math.clamp((s.v - 60) / 140, 0, 1) * 8 + danger * 14 + (if s.nitro > 0 then 14 elseif s.boost > 0 then 7 elseif s.spry then 4 else 0)
	wantFov += Giants.camera(s.d, pos, look, wantFov)
	local keen, muzzle = Hop.focus()
	if keen > 0 then -- друг летит на хранителя: в кадре пополам морда с другом и дорога
		local k = 0.5 * keen
		look = { d = look.d + (Path.near(muzzle) - s.d - look.d) * k, x = look.x + (muzzle.X - look.x) * k, y = look.y - 2 * keen }
		pos.d -= 7 * keen -- сани остаются в нижнем углу кадра
		wantFov += (48 - wantFov) * keen
	end
	-- Горка: в гору камера смотрит на сани и на гребень над ними, над обрывом нависает и открывает обзор, на скате догоняет.
	local climb, drop = party.climb, party.drop
	if climb > 0 then
		climb = math.min(1, 2 * climb)
		look.d -= 27 * climb -- смотрит ближе: иначе сани уходят под нижний край кадра
		look.y += 4 * climb
	elseif drop and drop > 0 then
		local k = if drop < 1 then math.sin(math.pi * drop ^ 0.7) else 0
		pos.d += 7 * k
		pos.y -= 5 * k
		look.d -= 14 * k
		wantFov += 16 * k
	end
	local hill = if s.race then nil else Hills.at(s.d)
	if hill then -- на скате высота камеры уводит её вперёд, прямо над сани: настолько же отходит назад
		local near = (hill.land - hill.lip) * 0.4
		pos.d -= 15 * math.clamp((s.d - hill.land + near) / near, 0, 1) * math.clamp((hill.foot + 20 - s.d) / (hill.foot + 20 - hill.land), 0, 1)
	end
	-- Малинник (AskWood): сани еле ползут, камера спускается к зверям и чуть отходит от куста, к которому они тянут.
	local bush: any = party.lens
	if bush then
		local k: number = bush.k
		pos.d, pos.y, pos.x = pos.d + 4 * k, pos.y - 6 * k, pos.x - 4 * bush.side * k
		look.d, look.y, look.x = look.d - 20 * k, look.y + 0.5 * k, look.x + 5 * bush.side * k
		wantFov -= 6 * k
	end
	-- Крутой поворот: камера смотрит ближе и поворачивает вслед за санями, а не раньше их. Горизонт почти ровный.
	local curl = if s.race or s.intro then nil else Track.turnOver(s.seed, s.d + 0.55 * s.v, s.d + 0.55 * s.v)
	local bend = Skid.chase(turned, if curl then 1 else 0, 3.2, dt)
	look.d -= 17 * bend
	look.y += 4.5 * bend
	wantFov += 5 * bend
	if PairView.tail then
		wantFov = Trip.view(dt, s, phase == "ride" and not Hills.over(s.d - 40, s.d + 60), pos, look, wantFov, if staged > 0 then muzzle else nil)
	else
		wantFov = Trip.lift(dt, s, pos, look, wantFov)
	end
	-- Под воротами мира камера ныряет: у них низкая перекладина.
	for i = 2, #Zones.list do
		local near = 1 - math.clamp((math.abs(s.d + pos.d - Zones.list[i].start) - 22) / 40, 0, 1)
		pos.y += (math.min(pos.y, 17) - pos.y) * near * near * (3 - 2 * near)
	end
	local near = 0
	if opening and phase == "ride" then -- ворота распахиваются: камера наезжает на замок, потом ныряет под арку
		local low
		near, low = opening:camera(s)
		pos.y += (math.min(pos.y, 11 + tall * 0.3) - pos.y) * low
		look.y += 12 * low
	end
	local rate = 14
	local since = if phase == "start" then clock else clock - enterAt
	if phase == "caught" or phase == "waiting" then
		-- Камера сбоку, у бордюра: упряжка впереди саней её не закрывает. Угол обзора по росту хранителя, поэтому он весь в кадре.
		local span = Guard.span
		local away = math.min(Balance.TRACK_HALF + 12 + math.abs(s.x), span * 1.3 + 8)
		local hit = clock > Guard.STRIKE + 0.12
		if hit then
			-- Поймал: ниже, ближе и чуть спереди, медленно подъезжает.
			local push = 1 - 0.14 * math.min(1, (clock - Guard.STRIKE) / 5)
			pos = { d = skid + away * 0.62 * push, x = s.x + swingSide * away * 0.84 * push, y = 3.5 + span * 0.1 }
			look = { d = skid - span * 0.2, x = s.x, y = span * 0.42 }
			if held < 1 then
				held = 1
				camPos, camLook = nil, nil
			end
		else
			-- Бросок: хранитель летит через весь кадр.
			pos = { d = away * 0.2 + skid * 0.5, x = s.x + swingSide * away, y = 6 }
			look = { d = -span * 0.3 + skid * 0.5, x = s.x, y = span * 0.46 }
		end
		wantFov = math.clamp(math.deg(2 * math.atan(span * (if hit then 0.64 else 0.74) / away)), 50, 88)
		rate = 9
		if Guard.halt then
			pos, look, wantFov = Guard.halt:camera(clock, s.x)
			rate = 60
		end
		if Tube.on() then -- ватрушка стоит ближе саней: кадр ниже и шире
			look = { d = look.d, x = look.x, y = look.y - 0.11 * math.sqrt((look.d - pos.d) ^ 2 + (look.x - pos.x) ^ 2) }
			wantFov += 8
		end
	elseif phase == "start" or (enterAt >= 0 and since < TURN + Guard.pre + BACK) then
		local turn = TURN + Guard.pre
		pos, look = swing(math.clamp((since - turn) / BACK, 0, 1), s.x, pos, look)
		-- Хранитель далеко: объектив длиннее, и отпускает, когда он приземлился.
		local near = math.clamp((since - Guard.pre) / Guard.fly, 0, 1)
		wantFov = if since < turn then (if phase == "start" then 62 elseif Guard.tall > 0 then 78 - 6 * near else 54 + 8 * near * near) else wantFov
		rate = 60
	end
	local function follow(now: Spot?, want: Spot): Spot
		if not now then
			return want
		end
		local k = 1 - math.exp(-dt * rate)
		return { d = now.d + (want.d - now.d) * k, x = now.x + (want.x - now.x) * k, y = now.y + (want.y - now.y) * k }
	end
	local cutTo = camPos == nil
	local p, l = follow(camPos, pos), follow(camLook, look)
	camPos, camLook = p, l
	if near > 0 then
		-- Наезд поверх сглаженной камеры: когда он кончится, она уже на своём месте.
		local gap = opening.g - s.d
		l = { d = l.d + (gap - l.d) * near, x = l.x * (1 - near), y = l.y + (27 - l.y) * near }
		cam.FieldOfView = fov + (math.clamp(math.deg(2 * math.atan(33 / (gap - p.d))), 12, 70) - fov) * near
	end
	TrackView.veil(s.d + p.d, p.x, s.x)
	fov += (wantFov - fov) * (if cutTo then 1 else 1 - math.exp(-dt * 5))
	local at = CFrame.lookAt(Path.frame(s.d + p.d, p.x, p.y).Position, Path.frame(s.d + l.d, l.x, l.y).Position) * CFrame.Angles(0, 0, if phase == "ride" then -panV / 1100 - 0.015 * party.slide else 0)
	local wide = fov
	local g = glide
	if g then
		g.t += dt
		local function ease(span: number): number
			local u = math.min(1, g.t / span)
			return u * u * (3 - 2 * u)
		end
		local k = ease(GLIDE)
		local eye = g.from.Position:Lerp(at.Position, k)
		-- Смотрит на сани, потом мимо них на дорогу. Быстрые сани уходят из кадра раньше, за ними и поворот короче.
		local sled = party.frame * Vector3.new(0, 5, 0)
		local aim = sled:Lerp(at.Position + at.LookVector * (sled - at.Position).Magnitude, k)
		local turn = ease(0.55 - 0.13 * math.clamp((s.v - 170) / 110, 0, 1))
		at = CFrame.lookAt(eye, eye + g.from.LookVector:Lerp((aim - eye).Unit, turn)) * CFrame.Angles(0, 0, -panV / 1100 * k)
		wide = g.fov + (fov - g.fov) * ease(GLIDE * 0.6)
		if g.t >= GLIDE then
			glide = nil
			Hud.riding(true)
		end
	end
	if near == 0 or g then
		cam.FieldOfView = wide
	end
	local back, open = PairView.back(dt, s, party, at, cam.FieldOfView)
	if back ~= at then
		cam.CFrame, cam.FieldOfView = back, open
	else
		at, cam.FieldOfView = Arrive.view(at, cam.FieldOfView)
		cam.CFrame = at * CFrame.identity:Lerp(Fx.shakeOffset(dt), if phase == "ride" then SHAKE else 1)
	end
end

-- Дальше ленту пишу я, с куска part.
local function reins(s: Sim.State, part: number)
	PairTape.rest(PairView.reel, s)
	tape, saved, bail = Tape.new(), owed and s.caught, 0
	tape.part = part
	Controls.read() -- нажатое, пока рулил другой, в ленту не идёт
	PairView.turn()
	rider = nil
end
-- Поводья у меня: второй вышел или пропал. part: с какого куска писать.
function RunView.wheel(part: number)
	if phase == "off" or not PairView.active then
		return
	elseif not PairView.mine then
		PairView.mine, PairView.loan = true, true
	end
	if not PairView.drive or Swap.flying() then
		takeover = part
		if not PairView.drive then
			PairTape.drop(PairView.reel, part)
		end
	end
end
-- Всё, что успел написать второй, сыграно: сажусь за руль сам.
local function assume(s: Sim.State)
	reins(s, takeover :: number)
	takeover = nil
	if phase == "ride" then
		regain = true
		Swap.climb(PairView.mate(), party, s)
		PairView.join(1, Path.frame(s.d, s.x, 0))
	end
end
-- Остаток кадра, на котором перешли поводья, доезжает новый каюр: без него сани на миг вставали.
local function spill(s: Sim.State)
	local spare = PairView.reel.spare
	PairView.reel.spare = 0
	if spare > 0.002 then
		local dt, input = Tape.write(tape, spare, spare, { steer = 0, jump = false, nitro = false })
		Tape.ride(s, dt, input, react)
	end
end
-- Упряжка коснулась земли после смены мест.
local function hand(s: Sim.State)
	handed = false
	if not PairView.drive then
		reins(s, PairTape.part(PairView.reel))
		spill(s)
		takeover = nil
		PairView.glide(1.6, s)
	elseif PairView.friend() then
		PairView.turn()
		PairView.reel.since = 0
		PairView.glide(1.6, s)
	else
		-- Меняться уже не с кем: руль остаётся у меня.
		PairTape.rest(PairView.reel, s)
		spill(s)
		regain, takeover = takeover ~= nil, nil
		Swap.climb(PairView.mate(), party, s)
		PairView.glide(1.6, s)
	end
	Swap.landed()
	given = s.lane
end

function RunView.update(dt: number)
	if rest then
		if rest.egg and Camp.nested() then
			IntroHome.give(rest)
		end
		if IntroHome.tail(rest, dt) then
			rest = nil
		end
	end
	if worn then
		walk(dt)
	end
	if phase == "off" or not sim then
		return
	end
	local s = sim :: Sim.State
	if phase == "fall" or phase == "home" then
		act(dt)
		return
	elseif s.intro and phase == "ride" and s.d > IntroFall.FROM then
		plunge(s)
		act(dt)
		return
	end
	Path.steer(s.d, s.lane, s.way, dt)
	if takeover and not PairView.drive and not Swap.flying() and PairTape.part(PairView.reel) >= takeover then
		assume(s)
	end
	if phase == "saved" then
		Controls.read() -- нажатое во время сцены в заезд не переходит
		TrackView.update(s.d + skid, s.t, dt, s)
		local diving = Dive.on()
		local go = if diving then Dive.update(dt) else Rescue.update(dt)
		if diving then
			if go and not PairView.drive then
				-- Друг остался в сугробе: дальше каюр едет один.
				if not leaving then
					RunView.out(false)
				end
				return
			end
		elseif PairView.watching() then
			-- Каюр мог пропустить сцену: он уже едет, и у пассажира она кончается тоже.
			go = go or PairTape.left(PairView.reel) > PairTape.DELAY
		else
			Hud.skip(Rescue.canSkip())
		end
		PairView.step(dt, s, party, phase, nil)
		Trace.fade(dt)
		frost(dt, s, false)
		drive(dt, s)
		ridden(Vector3.zero)
		if not go then
			return
		end
		if diving then
			local name = PairView.who()
			PairView.drop()
			Hud.toast(L.t("dive_gone", name), nil, nil, true)
		end
		push(s)
	end
	if phase == "ride" and PairView.active and not PairView.drive then
		dt *= Pan.rate() * Rush.slow() -- точный удар друга: замедляется только его картинка, лента потом нагоняет
	end
	clock += dt
	local real = dt
	if phase == "hop" then
		dt *= Hop.rate() -- лента уже кончилась: замедляется только картинка
	end
	-- Замедление: поимка и выход нового хранителя идут как в кино.
	if phase == "caught" and Guard.halt then
		dt *= Guard.halt:rate(clock)
	elseif (phase == "caught" and clock < Guard.STRIKE + 0.2) or (phase == "ride" and enterAt >= 0 and clock - enterAt < TURN + Guard.pre) then
		dt *= 0.45
	end
	local arrival = if phase == "ride" then Arrive.prepare(s, real, record()) else nil -- мир, у дороги которого уже ждёт его хранитель
	local free = not (s.egg3 or s.foe or s.giant or s.swap or s.wild or Hop.on() or Swap.flying())
	local away = Hop.on() and not PairView.drive -- друг досматривает свой прыжок: его хранитель не сменится
	if gate and not away and phase == "ride" and not glide and s.d > Zones.list[gate].start + (if arrival == gate then Arrive.FROM else Guard.wait(s.v, gate)) then
		if tail > 0 then
			tail = 0
			Rescue.clear()
			Dive.clear()
		end
		if arrival == gate then
			Arrive.begin(s, gate, bigger, free)
			gate, enterAt, Controls.tap = nil, -1, false
		end
	end
	if gate and not away and arrival ~= gate and phase == "ride" and not glide and s.d > Zones.list[gate].start + Guard.wait(s.v, gate) then
		if Guard.rig then
			Balk.take(Guard.rig, gate, Guard.d, Guard.x, free and not PairView.watching())
			Guard.rig = nil
		end
		Guard.spawn(gate, bigger, s.lead)
		gate, enterAt = nil, if free then clock else -1
		swingSide = if s.x > 0 then -1 else 1
		Guard.side = -swingSide
		if free then
			camPos, camLook = nil, nil
		end
		-- Камера потом облетает сани над обочиной: гриб или дерево там заслонили бы весь кадр. Склейка смотрит назад, пропажи не видно.
		TrackView.clearing(s.d + s.v * 0.5, s.d + s.v * 1.7 + 30, swingSide * 50, 26)
	end
	-- Кто падает с неба, сначала накрывает упряжку тенью: звери прижимаются, потом камера смотрит назад.
	if gate and not away and arrival ~= gate and phase == "ride" and not glide then
		local u = 1 - (Zones.list[gate].start + Guard.wait(s.v, gate) - s.d) / (math.max(s.v, 60) * Guard.OMEN * 0.9)
		if u > 0 and Guard.omen(gate, s, math.min(u, 1)) then
			party.cower = math.max(party.cower, 0.4 * math.min(u, 1))
		end
	end
	owed = owed and s.caught
	local mood: Animator.Mood = "run"
	if phase == "start" and PairView.active then
		-- Друга пинком отправляют в сани, и они срываются с места.
		mood = "idle"
		local over
		dt, over = PairView.film(real, party)
		if over then
			phase = "ride"
			Controls.read()
			PairView.join(1.6, Path.frame(s.d, s.x, 0))
		end
	elseif phase == "start" then
		-- Упряжка стоит: йети приземлился, звери прижались к снегу и рвут с места, когда сани трогаются.
		mood = "idle"
		local turn = TURN + Guard.pre
		local fright = if clock > Guard.fly + Guard.pre and clock < turn + BACK - 0.25 then 0.35 else 0
		party.cower += (fright - party.cower) * (1 - math.exp(-dt * 9))
		if clock > turn + BACK then
			phase = "ride"
			Controls.read() -- и нажатое до старта тоже
			Fx.shake(1.5)
		end
	elseif phase == "ride" and PairView.active and (PairView.watching() or Swap.flying()) then
		Tube.steer(Controls.read().steer)
		if Controls.tap and Arrive.canSkip() then
			Arrive.skip()
		end
		if opening then
			opening:step(real, s, party) -- хозяин едет сзади, а ворота распахиваются перед ним впервые
		end
		dt *= Swap.rate(s, PairTape.left(PairView.reel)) * PairView.slow() * Arrive.rate(s, real, true)
		PairTape.step(PairView.reel, s, dt, react, Swap.flying())
		if not theirs() then
			SnowTrail.pass(s)
		end
		if Hills.flying(s.d) and s.swap and not Swap.flying() then
			Swap.fly(s)
		end
		if handed then
			hand(s)
		end
		if Hop.on() and PairView.reel.since > 0.5 and PairTape.left(PairView.reel) <= 0 then
			coast += s.v * dt -- каюр вышел из игры, пока друг в воздухе: сани доезжают сами
			s.d += coast
		end
		mood = if s.slow > 0.45 then "trip" elseif s.lead < 42 or Giants.busy(1.7) then "panic" else mood
	elseif phase == "ride" then
		-- Кадр сначала записывается, потом играется по записи: сервер по той же ленте получит тот же заезд.
		local input = Controls.read() :: Sim.Input
		if s.intro and not glide then -- пока камера не за санями, учить не по чему, а доска легла бы на морду Бо
			dt *= Lessons.update(dt, s, input)
		end
		if opening then
			dt *= opening:step(real, s, party)
		end
		dt *= Arrive.rate(s, real)
		if Arrive.canSkip() and (Controls.tap or input.steer ~= 0 or input.jump or input.duck or input.nitro) then
			Arrive.skip()
			input.steer, input.jump, input.duck, input.nitro = 0, false, false, false
		end
		dt *= PairView.slow()
		input.revive, saved = saved, false
		bail -= real
		input.quit = bail > 0 and s.y <= 0 and canBail(s, 0)
		if input.quit and theirs() then
			-- Сани не мои: спрыгиваю один, а поводья подхватывает хозяин.
			send()
			task.spawn(Net.Request, "Pair.Leave")
			hopOff(s)
			return
		end
		input.swap = if regain then 2 elseif Swap.mark(s) and PairView.friend() then 1 else nil
		regain = false
		input.help = if s.caught or input.swap then nil else AskView.cue(s) or PairView.cue() -- в одном кадре ленты помещается что-то одно
		dt, input = Tape.write(tape, real, dt, input)
		Tape.ride(s, dt, input, react)
		SnowTrail.pass(s)
		if s.swap and Hills.flying(s.d) and PairView.friend() then
			-- Край обрыва: весь полёт уходит в ленту сразу, дальше сцена (Swap), а за ней рулит друг.
			send()
			local part, b = PairTape.flight(tape, s)
			Net.Send("Pair.Drive", part, b)
			PairView.reel = PairTape.new()
			PairView.reel.part = part
			PairTape.push(PairView.reel, part, b)
			Swap.fly(s)
		elseif handed or sent or Tape.full(tape, PairView.shared()) then
			handed, sent = false, false
			send()
		end
		if s.slow > 0.45 then
			mood = "trip"
		elseif s.lead < 42 or Giants.busy(1.7) then
			mood = "panic"
		end
	elseif phase == "hop" then
		-- Лента кончилась: упряжка без каюра просто бежит дальше.
		s.d += s.v * dt
		s.vx, s.y = s.vx * math.exp(-dt * 6), s.y * math.exp(-dt * 7)
	elseif phase == "gate" then
		mood = film:step(dt, s)
		if film.t > GateFilm.SKIP and not film.over then
			Hud.skippable()
		end
		if film.over and not film.done then
			film.done = true
			if not theirs() then
				task.spawn(finish)
			end
		end
	else
		mood = "idle"
	end

	if phase == "off" then
		return -- итог пришёл в этом же кадре: заезда уже нет
	end
	if PairView.active then
		Pan.tick(dt, s, not PairView.drive)
		Rush.tick(dt, s)
	end
	TrackView.update(s.d, s.t, dt, s, party.front)
	HillView.update(s.d, dt, Guard.d)
	Trap.grip(party.frame, s.vine, s.t)
	if TrackView.fresh and not opening then
		opening = GateFilm.await(TrackView.fresh)
		TrackView.fresh = nil
	elseif opening and opening.over then
		opening:finish()
		opening = nil
	end
	local shine = opening ~= nil and opening.t >= 0 and s.d < opening.g + 20
	Alive.dusk += math.clamp((if shine then 1 else 0) - Alive.dusk, -real * 3, real * 6)
	Gate.update(real, s.d, party.frame.Position + Vector3.new(0, 6, 0))
	updateWild(dt, s)
	Giants.update(dt, s)
	if recordAt > 200 and s.d > recordAt and not PairView.watching() then
		recordAt = 0
		Hud.pop(L.t("record"))
		Sound.play("win")
		for side = -1, 1, 2 do
			Fx.burst(Path.frame(s.d + 12, side * 24, 8), 40, { color = Color3.fromHex("FFE04A"), color2 = Color3.fromHex("FF6BF2"), size = 2.6, life = 1.2, speed = 60, gravity = 40 })
		end
	end
	if phase == "caught" or phase == "waiting" then
		-- Сани ещё едут, пока хранитель летит. Лапа падает на задок: нос саней задирается, звери оборачиваются и прижимаются к снегу.
		local two = PairView.riding()
		if Guard.halt then
			Guard.halt.two = two
			Guard.catch(real, clock, s, Guard.halt:ride(dt, clock, s, s.d, s.x, s.v, skid, party), party, two)
		else
			local slide = 1 - (1 - math.min(1, clock / (Guard.STRIKE + 0.15))) ^ 2
			local hit = math.clamp((clock - Guard.STRIKE) / 0.12, 0, 1)
			party.pitch = 0.2 * hit + 0.02 * hit * math.sin(clock * 31)
			party.cower += (hit - party.cower) * (1 - math.exp(-dt * 6))
			party:setFire(false)
			party:update(dt, s.d + skid * slide, s.x, 0, s.v * (1 - slide), 0, if hit > 0 then "idle" else "panic")
			Guard.catch(dt, clock, s, s.d + skid * slide, party, two)
		end
	else
		party:setFire(s.nitro > 0 or s.boost > 0.2)
		if phase == "ride" then
			party.cower *= math.exp(-dt * 9)
		end
		local shove, rush = Giants.shove(dt)
		party:update(dt, s.d, s.x + shove, s.y, if phase == "start" then 0 else s.v, s.vx + rush, mood, s, flight)
		Sound.ride(if phase == "start" then 30 else s.v, s.y > 0.4)
	end
	Alive.home = party.frame -- сюда летит собранное
	drive(dt, s)
	if dress and me then -- шарф стелется по ветру
		local neck = party:seatFrame() * Vector3.new(0, 3.2, 0)
		Kit.wear(dress, me.d, neck + party.frame.Rotation * Vector3.new(0.5 + 0.3 * math.sin(clock * 7), 0.4 + 0.3 * math.sin(clock * 9), 4), Vector3.new(0, 0.6, 0), nil, 0.3)
	end
	ridden(if phase == "ride" or phase == "gate" or phase == "hop" then party.frame.LookVector * s.v else Vector3.zero)

	if tail > 0 then
		tail -= real
		if Dive.on() then
			Dive.update(real)
		else
			Rescue.update(real)
		end
		Guard.lead = Balance.LEAD_MAX -- хранителя держат: камера от него больше не отходит
		if tail <= 0 then
			Rescue.clear()
			Dive.clear()
		end
	elseif phase == "start" or phase == "ride" or phase == "gate" or phase == "hop" then
		local taken = Giants.side()
		if taken then
			Guard.side = -taken -- хранитель обходит великана с другой стороны дороги и держится дальше
		end
		Guard.calm = Lessons.busy() or Giants.busy(1.8)
		-- Выход хранителя идёт с обычной скоростью, даже когда сани замедлены.
		if Arrive.on then
			Arrive.update(real, s, party)
		else
			Guard.chase(if enterAt >= 0 and clock - enterAt < TURN + Guard.pre then real else dt, s, phase == "start", if film then film.hold elseif gate then Zones.list[gate].start - 34 else nil)
		end
	end
	AskView.update(dt, s, party)
	if parcel and s.d - s.from > PARCEL and not Lessons.busy() and canBail(s, if s.d - s.from > 2 * PARCEL then 1.4 else 2.4) then
		parcel = false
		Cargo.start(if s.x > 0 then -1 else 1)
	end
	Cargo.update(dt, s, party)
	if Cargo.loaded() and not told and party.load and party.load > 0.5 then
		told = true
		Hud.pop(L.t("crate_got"), "crate_1")
	end
	Roadside.quiet = Hop.on() -- друг прыгает: кто уже стоит у дороги, просто стоит
	Balk.step(real, s.d, party.frame.Position + Vector3.yAxis * 5)
	Roadside.update(dt, s, phase == "start", Arrive.on or gate ~= nil or tail > 0 or Cargo.on() or s.egg3 ~= nil or s.foe ~= nil or s.giant ~= nil or s.wild ~= nil or s.swap ~= nil or s.lesson ~= nil or phase ~= "ride" or Hop.on(), record(), PairView.watching())
	PairView.step(if phase == "start" then dt else real, s, party, phase, if wild and not wild.out then wild else nil, tail <= 0 and not gate and not opening and not glide and not Arrive.on)
	if Hop.update(real) then
		if phase == "hop" then
			if not theirs() then
				task.spawn(finish)
			else
				RunView.out(true) -- итог друга присылает сервер, когда закроет заезд каюра: мог и не успеть
			end
		elseif PairView.drive then
			PairView.drop()
		else
			RunView.out(false)
		end
		if phase == "off" then
			return
		end
	end
	local fork = Track.forkOver(s.seed, s.d, s.d + s.v * 2.2)
	if fork and s.d < fork.at and not s.giant and not s.caught and not s.intro then
		Teach.tip("fork", { act = "steer" })
	end
	local curve = if s.drift then nil else Track.turnOver(s.seed, s.d, s.d + s.v * 1.8)
	if not s.caught and not s.intro and (curve and s.d < curve.from or s.drift and not s.drift.ok and not s.drift.out) then
		Teach.tip("turn", { act = "steer" })
	end
	local bush = (s :: any).ask
	if bush and bush.pull and not s.caught then -- малинник: звери тянут к ягодам
		Teach.tip("pull", { act = if bush.pull > 0 then "left" else "right" })
	end
	if given and PairView.active and PairView.drive and not s.caught then
		if s.lane == given then
			Teach.tip("swap", { act = "steer" })
		else
			given = nil
			Teach.done("swap")
		end
	end
	Teach.update(real, s, phase == "ride" and not glide and not s.caught, PairView.watching(), party.front)
	offered = canBail(s, if offered then 0 else LEAD)
	if phase ~= "ride" then
		bail = 0
	end
	Hud.bail(offered or bail > 0, bail > 0)
	Trace.update(dt, party, s.zone, s.air)
	frost(dt, s, phase == "ride" and not Guard.halt and PairView.still())
	camera(dt, s)
	Trip.tick(dt)
	if phase == "caught" and asked >= 0 then
		Rescue.tease(real, clock - asked)
	end
	if not film or not film.counted then -- кадр, в котором упёрлись в ворота, тоже на табло
		if film then
			film.counted = true
		end
		Hud.run(s, dt, phase == "start")
		-- Ворота распахнулись: приборы не ложатся на морду хозяина, пока сани не проедут под ним и не выйдет новый хранитель.
		local glad = opening ~= nil and opening.t >= 0
		Hud.away(dt, phase == "ride" and (gate ~= nil or glad or Arrive.away() or enterAt >= 0 and clock - enterAt < TURN + Guard.pre + BACK * 0.5 or Giants.shown()))
		Hud.clear(phase == "ride" and glad and opening.t < 1.1)
	end
end

return RunView
