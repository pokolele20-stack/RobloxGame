--!strict
-- Физика заезда: сани, йети, столкновения. Один шаг — чистая функция над состоянием,
-- поэтому её же гоняет бот в tools/test, а клиент только рисует. «Йети» здесь любой хранитель мира.
local Zones = require(script.Parent.Zones)
local Balance = require(script.Parent.Balance)
local Track = require(script.Parent.Track)
local Pieces = require(script.Parent.Pieces)
local PetData = require(script.Parent.PetData)
local Strike = require(script.Parent.Strike)
local Hills = require(script.Parent.Hills)
local Egg3 = require(script.Parent.Egg3)
local Foe = require(script.Parent.Foe)
local Lesson = require(script.Parent.Lesson)
local Fork = require(script.Parent.Fork)
local Ask = require(script.Parent.Ask)

-- revive и gift тоже ввод: спасение после поимки и полная шкала рывка в уроке. Сервер проигрывает заезд по тем же нажатиям.
-- help: куда попал снежок пассажира (Pair): 1 в хранителя, 2 в мишень на нём, 3 в дикого зверя. 4: пассажир сам прыгнул на хранителя. 5 и 6: поймал горячее яйцо или упустил (Egg3). 7, 8: отбил глыбу вбок или точно в морду, 9: пассажира больше нет (Foe). 10: третий собрал с ватрушки столько монет, что рывок накопился быстрее (Tube), 11: он же подсёк хранителя верёвкой (Trip).
-- quit: каюр спрыгнул с саней, заезд окончен.
-- steer: перескочить на полосу влево (-1) или вправо (1), duck: пригнуться, в прыжке это быстро вниз.
-- swap: 1 на этой горке каюр и друг меняются местами, 2 поводья подхватил тот, кто остался: обмена не будет, а сани полторы секунды ни за что не цепляются.
export type Input = { steer: number, duck: boolean?, jump: boolean, nitro: boolean, revive: boolean?, gift: boolean?, help: number?, quit: boolean?, swap: number? }
export type Event = { kind: string, item: Track.Item?, value: number? }
-- Погоня за диким зверем: zone — чей, x — где бежит, gap — на сколько впереди, meter — насколько приручён.
export type Chase = { zone: number, pet: string, x: number, gap: number, meter: number, t: number, phase: number, rarity: number }
-- Гонка вдвоём (Duel): своя трасса, скорость хранителя, скорость саней и длина по времени. Мир один, диких зверей и ворот нет. after: счёт серии после каждого шага.
export type Race = { time: number, chunk: (number, number) -> { Track.Item }, pace: (number) -> number, speed: (any) -> number, after: (any, { Event }) -> () }
-- Изгиб крутого поворота, который сейчас проходят. at и stop: где он начинается и кончается, side: куда, ok: повернули, free: без награды, out: проспали и несёт наружу, hit: уже чиркнули о вал.
export type Drift = { at: number, stop: number, side: number, ok: boolean, free: boolean, out: boolean, hit: boolean }
export type State = {
	race: Race?, craft: any, -- craft: ряды трассы гонки и чем их проходят, ведёт Duel
	seed: number, intro: boolean, stats: Balance.RunStats,
	home: number, from: number, stop: number?, ended: number?, -- мир, откуда выехали, где это на трассе, где закрытые ворота и где перед ними кончился заезд
	lane: number, left: number, leftAt: number, duck: number, swerve: number, -- полоса (-1, 0, 1), с какого места и когда с неё ушли, сколько ещё едем пригнувшись, раньше какого времени друга с саней не срывает
	t: number, d: number, x: number, vx: number, y: number, vy: number, v: number,
	lead: number, slow: number, boost: number, nitro: number, energy: number,
	shields: number, coins: number, coinCount: number, eggs: { number }, combo: number, topCombo: number,
	mud: number, magnet: number, wild: Chase?, wildNext: number, got: { number }, lost: number?,
	revives: number, ghost: number, held: number, air: boolean, fly: boolean, -- fly: летим с трамплина над пропастью
	 caught: boolean, done: boolean, quit: boolean, zone: number,
	nearCount: number, smashCount: number, crashes: number, -- crashes: сколько раз врезался и потерял скорость
	giant: Strike.Live?, giantNext: number, grace: number, -- кто сейчас бьёт и кто следующий. 0: великанов в этом заезде нет. grace: сколько ещё после удара хранитель не ловит
	cue: { [number]: number }, live: { Track.Item }, vine: number, low: boolean, spry: boolean, -- когда какое препятствие проснулось, какие сейчас живут, сколько ещё держит лоза, невесомость, прыгнули сами
	swap: number?, hands: number, -- на какой горке меняются местами и сколько раз руль уже перешёл
	aid: number, dazed: number, streak: number, -- на сколько хранитель ещё отстанет от снежков пассажира сколько из них уже попало и сколько мишеней подряд
	won: number, owed: number, -- метры, которые отыграл третий: сколько проехано и сколько впереди (S.road)
	egg3: Egg3.Egg?, egg3at: Egg3.Spec?, hatched: Egg3.Spec?, -- горячее яйцо: что с ним сейчас, где оно ждёт на трассе и довезли ли
	foe: Foe.Foe?, foeAt: number?, foeSet: boolean, foeId: number, foeDebt: number, -- глыба хранителя: какая летит, где следующая (nil: едут не вдвоём), выбрано ли место
	dome: number, domeAt: number, -- сколько секунд купол ещё стоит (вместе с подъёмом) и с какой секунды готов снова
	doom: { [number]: Track.Item }, ramAt: number, ram: number?, -- что зверь из набора снесёт (для саней этого на дороге уже нет), с какой секунды бык снова готов и где его удар толкнёт сани
	learn: { [string]: number }, learned: { [string]: number }, lesson: Lesson.Lesson?, plans: { Lesson.Plan }, scout: number, mild: boolean, -- уроки (Lesson): чего игрок не знает и сколько раз показано, что изменилось за заезд, какой идёт, какие впереди, докуда просмотрена трасса; лоза урока не тормозит
	drift: Drift?, drifts: number, glide: boolean, -- изгиб крутого поворота и сколько из них взято вовремя; glide: полосу меняют плавно
	way: { [number]: number }, ask: Ask.Ask?, -- какую дорогу выбрали на каждой развилке: -1 левую, 1 правую, 0 среднюю; что на дороге с вопросом, по которой едем
	tamed: { [number]: boolean }, taken: { [number]: boolean }, near: { [number]: boolean }, chunks: { [number]: { Track.Item } },
}

local S = {}
local HALF, LANE = Balance.TRACK_HALF, Balance.LANE
local SLED = 3.2
S.INTRO_END = 1950
S.DUCK = 0.7 -- сколько едем пригнувшись
S.TURN, S.RACE = 9, 12 -- как резко сани уходят на соседнюю полосу: за 0,4 с, в гонке за 0,3 с: ряды там теснее
S.LEAP, S.FALL = 57.3, 137 -- прыжок: 12 studs вверх, 0,84 с в воздухе, как раз до следующего ряда. Падают быстрее, чем с трамплина: прыжок упругий, а не плывёт
S.THIN = { 0.3, 0.76 } -- через столько секунд лёд или плита трескается и проваливается под санями
S.LATE = 0.6 -- ушёл с полосы не раньше, чем за столько до препятствия: это впритирку
S.SWERVE = { 0.5, 9 } -- два рывка подряд быстрее первого числа выбрасывают друга за борт, но не чаще раза в столько секунд, сколько второе
-- Звери из наборов. Бык сносит препятствие раз в wait секунд, его удар толкает сани на boost секунд. Препятствие на полосе он берёт за see секунд, room: сколько от саней до его рогов.
-- Кобра на рывке сносит полосу перед собой и за каждое препятствие даёт coins монеток.
S.RAM = { wait = 12, see = { 0.45, 1.1 }, room = 40, boost = 1.5, coins = 6 }
-- Купол трицератопса. Готов раз в wait секунд и раскрывается сам, когда на полосе саней впереди препятствие: rise секунд встаёт, time держит.
-- see: за сколько секунд до препятствия он начинает вставать, reach: на сколько впереди середины саней его стенка, coins: монеток за каждое разбитое.
-- Держит только препятствия и удары великанов. От хранителя он не спасает, а в воздухе (трамплин, горка) складывается: остаток идёт в счёт следующего.
S.DOME = { wait = 20, first = 8, rise = 0.45, time = 4, warn = 1, see = { 0.55, 1.15 }, reach = 11, boost = 1.5, coins = 6 }
S.SOLID = { block = true, log = true, bar = true, roller = true } -- что они сносят заранее
S.MIN_ENERGY = 0.3 -- с какой доли шкалы можно рвануть

-- Сколько секунд надо держаться за зверем каждой редкости, и сколько он терпит.
S.TAME = { 1.2, 1.6, 2.1, 2.8 }
S.PATIENCE = { 8, 8, 8.5, 9 }

-- Сколько дороги позади и впереди саней расчищает сцена: выход хранителя, поимка и Бо, который разнёс всё, пока бежал навстречу.
-- road: на этом отрезке Бо едет без трамплинов и пропастей: сцена идёт по ровной дороге, и толчок не отправляет сани в яму.
S.ROOM = { zone = { 70, 130 }, caught = { 80, 90 }, saved = { 0, 180 }, road = { 170, 300 } }
S.RAMP = 18 -- пропасть начинается через столько после своего трамплина
-- Выход хранителя: камера смотрит назад 2,35 с. Столько дорога пуста, и ещё полторы секунды после этого сани ни за что не цепляются.
S.SCENE, S.SAFE = 2.4, Balance.SAFE
function S.room(s: State): { number }
	return { S.ROOM.zone[1], math.max(S.ROOM.zone[2], math.max(s.v, s.stats.cruise * 1.38) * S.SCENE + 20) }
end

-- Закрытые ворота: за сколько до них заезд кончается. Дальше сани докатываются сами, упряжке перед ними нужно место.
S.BRAKE = 300
-- После удара великана столько секунд хранитель держится не ближе этого: мгновенной поимки не бывает.
S.GRACE = { time = 1.2, lead = 14 }

-- done: миры, чьи звери на этой трассе уже пойманы. home: из какого мира едем, open: последний открытый, за ним ворота закрыты.
-- calm: новичок, великаны его ещё не трогают. learn: каких препятствий он ещё не знает (Lesson.left).
function S.new(seed: number, stats: Balance.RunStats, intro: boolean?, done: { number }?, home: number?, open: number?, calm: boolean?, learn: { [string]: number }?): State
	local taken = {}
	local from = Balance.startAt(home or 1)
	home = math.floor(home or 1)
	local shut = Zones.list[(open or #Zones.list) + 1]
	for _, zone in done or {} do
		taken[zone] = true
	end
	local s: State = {
		home = home or 1, from = from, stop = if shut and not intro then shut.start - S.BRAKE else nil,
		mud = 0, magnet = 0, wild = nil, wildNext = home or 1, got = {}, lost = nil, topCombo = 0, tamed = taken,
		seed = seed, intro = intro == true, stats = stats,
		lane = 0, left = 99, leftAt = -9, duck = 0, swerve = 0,
		t = 0, d = from, x = 0, vx = 0, y = 0, vy = 0, v = 20,
		lead = if intro then 60 else Balance.LEAD_START, slow = 0, boost = 0, nitro = 0, energy = 0.5,
		shields = stats.shields, coins = 0, coinCount = 0, eggs = {}, combo = 0,
		nearCount = 0, smashCount = 0, crashes = 0, revives = 0, ghost = 0, held = 0, air = false, fly = false, caught = false, done = false, quit = false, zone = home or 1,
		giant = nil, giantNext = if intro or calm then 0 else 1, grace = 0,
		aid = 0, dazed = 0, streak = 0, won = 0, owed = 0, swap = nil, hands = 0, foe = nil, foeAt = nil, foeSet = false, foeId = 0, foeDebt = 0,
		cue = {}, live = {}, vine = 0, low = false, spry = false,
		doom = {}, ramAt = 6, ram = nil, dome = 0, domeAt = S.DOME.first,
		learn = if learn and not intro then table.clone(learn) else {}, learned = {}, lesson = nil, plans = {}, scout = math.floor(from / Track.CHUNK), mild = false,
		drift = nil, drifts = 0, glide = false,
		way = {}, taken = {}, near = {}, chunks = {},
	}
	-- Великаны позади старта не в счёт.
	local giants = if s.giantNext > 0 then Track.giantsOf(seed) else {}
	while giants[s.giantNext] and giants[s.giantNext].d < from do
		s.giantNext += 1
	end
	if from > 0 then
		S.clear(s, S.ROOM.zone) -- у ворот мира хранителю и саням нужно место
	end
	S.school(s, {})
	return s
end

-- Полная копия заезда: дальше обе едут порознь.
function S.copy(s: State): State
	local seen: { [any]: any } = {}
	local function copy(v: any): any
		if type(v) ~= "table" then
			return v
		elseif not seen[v] then
			local new = {}
			seen[v] = new
			for k, x in v do
				new[k] = copy(x)
			end
		end
		return seen[v]
	end
	return copy(s)
end

-- Можно ли на этой горке поменяться местами: до обрыва и пока ничего другого не происходит.
function S.canSwap(s: State): boolean
	local h = if s.race or s.intro then nil else Hills.at(s.d)
	return h ~= nil and s.d < h.lip and not (s.swap or s.foe or s.egg3 or s.lesson or s.wild or s.giant or s.air or s.caught or s.done or s.quit)
end

function S.chunk(s: State, index: number): { Track.Item }
	local c = s.chunks[index]
	if not c then
		c = if s.race then s.race.chunk(s.seed, index) else Track.chunk(s.seed, index, s.intro, s.stop)
		if not s.race and not s.intro then
			for i = #c, 1, -1 do -- предметы другой дороги саней не касаются
				local side = c[i].side
				local fork = side and Track.forkOver(s.seed, c[i].d, c[i].d)
				if fork and s.way[fork.id] and s.way[fork.id] ~= side then
					table.remove(c, i)
				end
			end
		end
		s.chunks[index] = c
		s.chunks[index - 4] = nil
	end
	return c
end

function S.itemX(item: Track.Item, t: number): number
	if item.kind == "roller" or item.kind == "swing" then
		return math.sin(t * 1.5 + (item.phase :: number)) * (item.move :: number)
	end
	return Pieces.x(item, t)
end

-- Высота дороги под точкой: на шляпках верхней дороги сани едут выше. y: на какой высоте едут сейчас, снизу и сбоку на шляпку не заскочить.
function S.floor(s: State, d: number, x: number, y: number): number
	local top = 0
	for _, item in s.live do
		if item.kind == "cap" and not s.taken[item.id] then
			local deck = Pieces.deck(item, d, x)
			if deck < y + 3 then
				top = math.max(top, deck)
			end
		end
	end
	return top
end

-- Будит препятствия, до которых осталось Pieces.CUE секунд езды.
function S.wake(s: State)
	local far = s.d + math.max(s.v, s.stats.cruise * 0.9) * Pieces.CUE
	for _, item in S.chunk(s, math.floor(far / Track.CHUNK)) do
		if item.d <= far and not item.cue then
			S.rouse(s, item)
		end
	end
	for _, item in S.chunk(s, math.max(0, math.floor((far - 40) / Track.CHUNK))) do
		if item.d <= far and not item.cue then
			S.rouse(s, item)
		end
	end
end
function S.rouse(s: State, item: Track.Item)
	item.cue = s.cue[item.id] or s.t -- кусок трассы могли собрать заново, предмет в нём уже проснулся
	if Pieces.LIVE[item.kind] and item.d > s.d - 20 and not s.cue[item.id] then
		s.cue[item.id] = s.t
		table.insert(s.live, item)
	end
end

-- Гейзер и кристалл опасны половину времени.
function S.pulseOn(item: Track.Item, t: number): boolean
	return (t + (item.phase :: number)) % 2.4 < 1.2
end

-- С этого расстояния великан бьёт. Удар привязан к приближению саней: от предупреждения до него всегда Strike.WARN секунд.
function S.reach(s: State): number
	return math.max(s.v, s.stats.cruise * 0.9) * Strike.WARN
end

-- На время сцены препятствия закрывали бы хранителя: сани и звери их больше не видят. Монеты, яйца, трамплин и пропасть остаются, кроме спасения (road).
-- gifts: подарки и ускорители тоже остаются (под ударом великана их и так нет, а дальше их ещё подберут).
local STAYS = { coin = true, egg = true, ramp = true, gap = true }
local GIFTS = { power = true, boost = true }
function S.clear(s: State, room: { number }, how: string?)
	local from, to = s.d - room[1], s.d + room[2]
	for index = math.max(0, math.floor(from / Track.CHUNK)), math.floor(to / Track.CHUNK) do
		for _, item in S.chunk(s, index) do
			local which = if how == "road" then item.kind == "ramp" or item.kind == "gap" else not STAYS[item.kind] and not (how == "gifts" and GIFTS[item.kind])
			if which and item.d + (if item.kind == "thin" or item.kind == "cap" then item.move :: number else 0) > from and item.d - (if item.kind == "gap" then S.RAMP else 0) < to then
				s.taken[item.id] = true
			end
		end
	end
end

-- Уроки. Место следующего выбирается заранее, и соседние препятствия оттуда уходят. Первый показ прощает удар (S.hit), задел или проскочил неуязвимым: покажут ещё раз.
function S.school(s: State, events: { Event })
	if s.race or next(s.learn) == nil and not s.lesson then
		return
	end
	while s.scout * Track.CHUNK < s.d + Lesson.AHEAD do
		local last = s.plans[#s.plans]
		local plan = Lesson.find(s.seed, s.scout, s.stop, function(id)
			for _, one in s.plans do
				if one.id == id then
					return false
				end
			end
			return s.learn[id] ~= nil and not (s.lesson and s.lesson.id == id)
		end, math.max(s.d + 60, if last then last.to elseif s.lesson then s.lesson.to else 0))
		s.scout += 1
		if plan and not Foe.holds(s, plan) and not Egg3.over(s, Lesson.room(plan)) then
			table.insert(s.plans, plan)
			if plan.id ~= "hill" then
				local a, b = Lesson.room(plan)
				for index = math.max(0, a // Track.CHUNK), b // Track.CHUNK do
					for _, item in Track.chunk(s.seed, index, false, s.stop) do
						if item.d > a and item.d < b and (item.d < plan.from - 8 or item.d > plan.to + 8) and not STAYS[item.kind] and not GIFTS[item.kind] and not item.side then
							s.taken[item.id] = true
						end
					end
				end
			end
		end
	end
	local l = s.lesson
	local plan = s.plans[1]
	if not l and plan and s.d > plan.from - math.max(s.v, s.stats.cruise * 0.9) * Lesson.LEAD then
		table.remove(s.plans, 1)
		if not s.giant and not s.wild and not s.foe and not s.swap and not s.egg3 then
			S.teach(s, plan, events)
		end
	elseif l then
		l.void = l.void or l.id ~= "giant" and s.d > l.from - 6 and (s.nitro > 0 or s.ghost > 0 or s.dome > 0)
		if s.d > l.to + 14 and l.id ~= "giant" then
			S.taught(s, events)
		end
	end
end
function S.teach(s: State, plan: Lesson.Plan, events: { Event })
	local n = s.learn[plan.id]
	if n then
		s.learn[plan.id], s.learned[plan.id] = n + 1, n + 1
		s.lesson = { id = plan.id, from = plan.from, to = plan.to, first = n == 0, hit = false, void = false }
		table.insert(events, { kind = "lesson" })
	end
end
-- Руль перешёл к другому: уроки были для хозяина, в этом заезде их больше нет.
function S.dismiss(s: State)
	s.learn, s.lesson, s.plans = {}, nil, {}
end
function S.taught(s: State, events: { Event })
	local l = s.lesson :: Lesson.Lesson
	s.lesson = nil
	if l.void and not l.hit then
		s.learn[l.id] -= 1
		s.learned[l.id] = s.learn[l.id]
	elseif not l.hit or s.learn[l.id] >= Lesson.SHOWS then
		s.learn[l.id], s.learned[l.id] = nil, Lesson.SHOWS
		table.insert(events, { kind = "learned", value = if l.hit then 0 else 1 })
	end
end
-- Удар по препятствию урока. Возвращает, прощён ли он.
local function spare(s: State, d: number): boolean
	local l = s.lesson
	if l and d > l.from - 8 and d < l.to + 8 then
		l.hit = true
		return l.first
	end
	return false
end

-- Сколько пойманные сани ещё скользят, пока их хватают.
function S.skid(s: State): number
	return math.min(Balance.SKID, s.v * 0.3)
end

-- Спасение после поимки: Большой Бо отбил хранителя и толкнул сани. Толчок это рывок на 3 с, и пока он длится, сани неуязвимы.
function S.revive(s: State)
	s.caught = false
	s.d += S.skid(s)
	s.lead = Balance.LEAD_MAX
	s.held = Balance.HELD
	s.ghost = 3
	s.revives += 1
	s.slow, s.mud, s.vine, s.low, s.spry = 0, 0, 0, false, false
	s.nitro = math.max(s.nitro, 3)
	s.v = s.stats.cruise * 1.5
	s.y, s.vy, s.air, s.fly = 0, 0, false, false -- поймать могли в прыжке, а сцена поимки ставит сани на дорогу
	S.clear(s, S.ROOM.saved)
	S.clear(s, S.ROOM.road, "road")
	if s.lesson then
		s.lesson.void = true -- препятствие урока убрали
	end
end

-- Обычный ход без ускорений и столкновений.
local function cruiseOf(s: State): number
	return if s.intro then 62 else s.stats.cruise
end

local HILL = { "hill_up", "hill_fly", "hill_land" }
function S.step(s: State, dt: number, input: Input): { Event }
	local events: { Event } = {}
	if input.revive and s.caught then
		S.revive(s)
	end
	if input.gift then
		s.energy = 1
	end
	if s.caught or s.done or s.quit then
		return events
	end
	if input.quit and not s.race and not s.intro then
		s.quit = true
		table.insert(events, { kind = "quit" })
		return events
	end
	if input.help then
		S.help(s, input.help, events)
	end
	if input.swap == 1 and S.canSwap(s) then
		s.swap = (Hills.at(s.d) :: Hills.Hill).id
	elseif input.swap then
		s.swap, s.ghost = nil, math.max(s.ghost, S.SAFE)
		S.dismiss(s)
	end
	Egg3.tie(s, input)
	s.t += dt
	s.ghost = math.max(0, s.ghost - dt)
	s.held = math.max(0, s.held - dt)
	s.slow = math.max(0, s.slow - dt)
	s.boost = math.max(0, s.boost - dt)
	s.nitro = math.max(0, s.nitro - dt)
	s.mud = math.max(0, s.mud - dt)
	s.vine = math.max(0, s.vine - dt)
	s.magnet = math.max(0, s.magnet - dt)

	-- Скорость вперёд.
	local cruise = cruiseOf(s)
	local target = cruise
	local drag = s.ask and Ask.drag(s.ask, s.d, s.air)
	if drag then
		target *= drag
	elseif s.slow > 0 then
		target *= 0.42
	elseif s.nitro > 0 then
		target *= 1.5
	elseif s.boost > 0 then
		target *= 1.38
	elseif s.vine > 0 and not s.mild then
		target *= 0.6
	elseif s.mud > 0 then
		target *= 0.72
	end
	if not s.race then
		target *= Hills.pace(s.d)
	else
		target = s.race.speed(s)
	end
	local rate = if s.v > target then 3.2 else 1.9
	s.v += (target - s.v) * math.min(1, rate * dt)
	local before = s.d
	s.d += s.v * dt
	local won = math.min(s.owed, s.v * dt)
	s.owed -= won
	s.won += won

	local hill = if s.race then nil else Hills.at(s.d)
	if hill then
		for i, at in { hill.a, hill.lip, hill.land } do
			if before < at and s.d >= at then
				table.insert(events, { kind = HILL[i], value = hill.id })
				if at == hill.land and s.swap then -- коснулись земли: с этого шага рулит другой
					s.swap = nil
					s.hands += 1
					S.dismiss(s)
					table.insert(events, { kind = "hand" })
				end
			end
		end
	end

	S.fork(s, before, events)

	-- Полосы. Сани тянет к своей полосе пружиной без перелёта.
	if input.steer ~= 0 then
		S.turn(s, if input.steer > 0 then 1 else -1, events)
	end
	if Fork.SHARP then
		S.corner(s, input, events)
	end
	local turn = if s.race then S.RACE else S.TURN
	s.vx += (turn * turn * (S.goal(s) - s.x) - 2 * turn * s.vx) * dt
	local base = S.base(s)
	s.x = math.clamp(s.x + s.vx * dt, math.min(0, base) - HALF + SLED, math.max(0, base) + HALF - SLED)

	-- Пригнуться. В прыжке сани сначала падают на дорогу.
	s.duck = math.max(0, s.duck - dt)
	if input.duck then
		s.duck = S.DUCK
		if s.air and not s.fly then
			s.vy = math.min(s.vy, -70)
		end
		table.insert(events, { kind = "duck" })
	end

	-- Прыжок.
	local jumped = false
	if input.jump and not s.air and not s.swap and (s.race or not Hills.flying(s.d)) then
		s.air = true
		s.duck = 0
		s.vy, s.spry = S.LEAP, true
		table.insert(events, { kind = "jump" })
		jumped = true
	end
	if s.ask then
		local pulled = Ask.step(s, before, jumped, input.steer, events)
		if pulled then
			S.across(s, 2 * pulled, events)
		end
	end
	S.wake(s)
	local floor = S.floor(s, s.d, s.x, s.y)
	if not s.air and s.y > floor + 0.5 then
		s.air, s.vy = true, 0 -- съехал с верхней дороги
	elseif not s.air then
		s.y = floor
	end
	if s.air then
		s.vy -= (if s.low then Pieces.LOW elseif s.spry then S.FALL else 105) * dt
		s.y += s.vy * dt
		if s.y <= floor and s.vy <= 0 then
			s.y = floor
			s.low, s.spry = false, false
			s.vy = 0
			s.air, s.fly = false, false
			table.insert(events, { kind = "land" })
		end
	end

	-- Рывок тратит всё, что накоплено: неполная шкала даёт рывок короче.
	if input.nitro and s.energy >= S.MIN_ENERGY and s.nitro <= 0 then
		s.nitro = s.stats.nitro * s.energy
		s.energy = 0
		s.slow = 0
		table.insert(events, { kind = "nitro" })
	end

	-- Предметы на пройденном отрезке.
	for index = math.floor((before - 60) / Track.CHUNK), math.floor((s.d + 6) / Track.CHUNK) do
		if index >= 0 then
			for _, item in S.chunk(s, index) do
				if not s.taken[item.id] and not Pieces.LIVE[item.kind] then
					S.touch(s, item, before, events)
				end
			end
		end
	end

	S.school(s, events)
	S.beast(s, events)
	S.shelter(s, dt, events)
	S.pieces(s, dt, before, events)
	S.chase(s, dt, events)
	S.strike(s, dt, before, events)
	Foe.step(s, dt, before, events, S)

	-- Йети.
	-- Погоня меряется силой хода, а не studs: на экране и сани, и хранитель медленнее.
	local pace = if s.race then s.race.pace(s.t) else Balance.chasePace(s.d, s.t, s.from)
	if s.intro then
		-- В первой погоне йети то догоняет, то отстаёт, но не ловит.
		local want = if s.slow > 0 then 11 else 36 + 17 * math.cos(s.t * 0.6)
		s.lead += (want - s.lead) * math.min(1, 0.9 * dt)
		if s.d >= S.INTRO_END then
			s.done = true
			table.insert(events, { kind = "finish" })
		end
	else
		local shove = math.min(s.aid, S.SHOVE * dt)
		s.aid -= shove
		local gain = (s.v / s.stats.cruise * s.stats.force - pace) * (if s.race then 1 else Balance.PULL) * dt + shove
		s.lead = math.min(Balance.LEAD_MAX, s.lead + if s.held > 0 then math.max(0, gain) else gain) -- пока Бо держит хранителя, тот не приближается. На границе мира остаток не сгорает: новый выходит, но догонять начинает после
		if s.grace > 0 then
			s.grace -= dt
			s.lead = math.max(s.lead, S.GRACE.lead)
		end
		local kept = s.ask and Ask.lead(s.ask, s.d)
		if s.ask and kept then
			if s.held > 0 then
				Ask.spare(s.ask, s.d, s.lead) -- пока Бо держит хранителя, отрыв не тает и здесь
			else
				s.ask.lead += shove
				s.lead = kept
			end
		end
		if s.lead <= 0 and (hill and s.d > hill.a - 60 and s.d < hill.foot + 30 or Track.turnOver(s.seed, s.d - 60, s.d + 2 * s.v)) then
			s.lead = 0 -- на стене, в воздухе, на крутом повороте и за две секунды до него не ловит: дождётся ровной дороги
		elseif s.lead <= 0 and s.ghost <= 0 then
			s.lead = 0
			s.caught, s.swap = true, nil
			s.foe = nil
			S.fold(s, events) -- хранителя купол не держит: он его сминает
			S.clear(s, S.ROOM.caught)
			table.insert(events, { kind = "caught" })
			if s.giant then
				-- Поймали посреди удара: встреча окончена здесь же, после спасения её не доигрывают.
				table.insert(events, { kind = "giant_skip", value = s.giant.id })
				s.giant = nil
				if s.lesson and s.lesson.id == "giant" then
					s.lesson = nil
				end
			end
		end
	end

	if s.race then
		s.race.after(s, events)
		if s.t >= s.race.time and not s.caught then
			s.done = true
			table.insert(events, { kind = "finish" })
		end
		return events
	end
	if s.stop and s.d >= s.stop and not s.caught then
		s.done, s.ended = true, s.d
		table.insert(events, { kind = "gate", value = s.zone + 1 })
	end
	Egg3.step(s, dt, events, S.clear)
	local zone = Zones.indexAt(s.d)
	if zone ~= s.zone then
		s.zone = zone
		s.boost = math.max(s.boost, 1.2)
		s.ghost = math.max(s.ghost, S.SAFE)
		S.clear(s, S.room(s))
		table.insert(events, { kind = "zone", value = zone })
	end
	return events
end

-- Вынесло на одну полосу наружу.
local function across(s: State, side: number, events: { Event })
	local lane = math.clamp(s.lane + side, -1, 1) -- side 2: сразу к самому краю
	if s.lane ~= lane then
		s.left, s.leftAt, s.lane = S.goal(s), s.t, lane
		s.glide = true
		table.insert(events, { kind = "lane", value = math.sign(side) })
	end
end
S.across = across

-- Развилка: в точке выбора полоса саней становится полосой своей дороги, дальше их везёт за собой сама дорога.
function S.fork(s: State, before: number, events: { Event })
	local f = if s.race or s.intro then nil else Track.forkOver(s.seed, s.d, s.d)
	if not f or s.d < f.at then
		return
	end
	local side = s.way[f.id]
	if not side then
		side = Fork.side(f, s.lane)
		s.way[f.id] = side
		local lane = s.lane - side
		s.lane, s.left = math.clamp(lane, -1, 1), s.left - side * LANE
		for _, list in s.chunks do
			for i = #list, 1, -1 do
				if list[i].side and list[i].side ~= side and list[i].d > f.at and list[i].d < f.to then
					table.remove(list, i)
				end
			end
		end
		table.insert(events, { kind = "fork", value = side })
		if f.ask == side then
			s.ask = Ask.new(f, s.d, s.lead)
			table.insert(events, { kind = "ask" })
		end
		if lane ~= s.lane then -- ту сторону засыпало: сани уходят в объезд
			table.insert(events, { kind = "lane", value = side })
		end
	end
	s.x += side * (Fork.base(f, s.d) - (if before < f.at then LANE else Fork.base(f, before)))
end
-- Крутой поворот. Нажал в сторону дуги вовремя: сани идут юзом и на выходе ускоряются. Уже стоял на внутренней полосе: прошёл, но без награды.
-- Проспал: сани несёт наружу, они чиркают бортом о вал и теряют ход вдвое меньше, чем от удара.
S.DRIFT = { boost = 1, energy = 0.12, slow = 0.4, keep = 0.72 }
function S.corner(s: State, input: Input, events: { Event })
	local w = s.drift
	if w and s.d > w.stop then
		s.drift = nil
		if w.ok and not w.free then
			s.drifts += 1
			s.boost = math.max(s.boost, S.DRIFT.boost)
			s.energy = math.min(1, s.energy + S.DRIFT.energy)
			table.insert(events, { kind = "drift_out", value = w.side })
		end
		w = nil
	end
	local t = if w or s.race or s.intro then nil else Track.turnOver(s.seed, s.d, s.d + s.v * Fork.EARLY)
	for n = 1, if t then 2 else 0 do
		local at, side = Fork.corner(t :: Fork.Turn, n)
		local stop = at + (t :: Fork.Turn).arc * (if n == 1 then 0.72 else 0.85) -- дуга уже распрямляется, скоро окно следующей
		if s.d > at - s.v * Fork.EARLY and s.d < stop then
			w = { at = at, stop = stop, side = side, ok = false, free = false, out = false, hit = false }
			s.drift = w
			table.insert(events, { kind = "corner", value = side })
			break
		end
	end
	if not w or w.ok then
		return
	elseif not w.out and input.steer ~= 0 and math.sign(input.steer) == w.side and not s.air then
		w.ok = true
		table.insert(events, { kind = "drift", value = w.side })
	elseif not w.out and s.d > w.at + s.v * Fork.LATE then
		if s.lane == w.side or s.nitro > 0 or s.ghost > 0 or S.domed(s) then
			w.ok, w.free = true, true
		else
			w.out = true
			across(s, -w.side, events)
		end
	elseif w.out and not w.hit and s.d > (w.at + w.stop) / 2 then
		w.hit = true
		s.slow, s.boost, s.combo = S.DRIFT.slow, 0, 0
		s.v *= S.DRIFT.keep
		table.insert(events, { kind = "scrape", value = -w.side })
	end
end
-- На сколько середина своей дороги ещё отстоит от нуля: первые секунды после развилки.
function S.base(s: State): number
	local f = if s.race or s.intro then nil else Track.forkOver(s.seed, s.d, s.d)
	local side = f and s.way[f.id]
	return if f and side then side * Fork.base(f, s.d) else 0
end
-- Куда сани тянет.
S.GLIDE = 1.5 -- на крутом повороте полосу меняют плавно, за полторы секунды: рывок поверх дуги мотал и сани, и тех, кто на них
function S.goal(s: State): number
	local to = s.lane * LANE + S.base(s)
	if s.glide then
		local u = math.clamp((s.t - s.leftAt) / S.GLIDE, 0, 1)
		return s.left + (to - s.left) * u * u * (3 - 2 * u)
	end
	return to
end

-- Рывок на соседнюю полосу. blown: сдуло ветром, а не игрок.
function S.turn(s: State, way: number, events: { Event }, blown: boolean?)
	local lane = math.clamp(s.lane + way, -1, 1)
	if lane == s.lane then
		if not blown then
			s.vx += way * 40 -- дальше края нет: сани толкнулись и вернулись
		end
		return
	end
	if s.vine > 0 and not blown then
		s.vine -= Pieces.VINE * 0.5 -- каждый рывок отрывает лозу
		if s.vine <= 0 then
			table.insert(events, { kind = "free" })
		end
	end
	local quick = s.t - s.leftAt < S.SWERVE[1]
	s.left, s.leftAt, s.lane = S.goal(s), s.t, lane
	s.glide = Fork.SHARP and not s.race and not s.intro and not blown and Track.turnOver(s.seed, s.d, s.d + s.v * Fork.EARLY) ~= nil
	table.insert(events, { kind = "lane", value = way })
	if quick and s.t >= s.swerve and not s.air and not s.egg3 then
		s.swerve = s.t + S.SWERVE[2]
		table.insert(events, { kind = "swerve", value = -way })
	end
end

-- На сколько сани ещё сместятся вбок за wait секунд, если больше не нажимать.
function S.drift(s: State, wait: number): number
	local goal = S.goal(s)
	local off, turn = s.x - goal, if s.race then S.RACE else S.TURN
	return goal + (off + (s.vx + turn * off) * wait) * math.exp(-turn * wait) - s.x
end

-- Куда нажать, чтобы оказаться на полосе, ближайшей к x (уроки и проверки).
function S.toward(s: State, x: number): number
	return math.sign(math.clamp(math.round(x / LANE), -1, 1) - s.lane)
end

-- Снежок пассажира. Попадание в тело его почти не держит, в мишень отбрасывает, три мишени подряд сбивают с шага. Дикого зверя он путает: тот быстрее даётся в руки.
S.AID = { 0.9, 3.2, 0, 8 } -- на сколько отстанет: в тело, в мишень, от зверя ничего, от самого друга чуть меньше, чем от сбивающего снежка
S.AID[Foe.SIDE], S.AID[Foe.FACE] = 4, 10 -- от глыбы. За те же секунды меткий снежками отбросил бы его дальше, но дорога сейчас пустая, и вместе выходит поровну (cap.luau)
S.DAZE, S.STAGGER = 3, 9 -- сколько мишеней подряд сбивает и на сколько это
S.TOW, S.FUEL = 10, 0.2 -- третий на ватрушке: что пишет в ленту и какую долю рывка добавляет
S.TRIP = 14 -- он же подсёк хранителя верёвкой; 11–13 заняты исходом дороги с вопросом (Ask.MARK)
S.AID[S.TRIP] = 10
S.WON = { [S.TOW] = 0.5, [S.TRIP] = 2.5 } -- на столько секунд пути каждое из них продлевает заезд
-- Монеты за дорогу. Метры, отыгранные третьим, платятся по цене места старта: иначе втроём вышло бы выгоднее, чем вдвоём, из-за одной границы мира.
function S.road(s: State, far: number, most: number?): number
	return Balance.distanceCoins(far - s.won, s.from, most) + Balance.distanceCoins(s.from + s.won, s.from, most)
end
S.SHOVE = 18 -- отстаёт с такой скоростью, а не прыжком
S.TEASE = 0.22 -- на сколько полнее круг приручения
function S.help(s: State, kind: number, events: { Event })
	if kind == 3 then
		if s.wild then
			s.wild.meter = math.min(1, s.wild.meter + S.TEASE)
		end
	elseif kind > Ask.MARK and kind < S.TRIP then
		Ask.answer(s, kind - Ask.MARK, events)
		return
	elseif kind == S.TOW then
		s.energy = math.min(1, s.energy + S.FUEL)
		s.owed += s.v * S.WON[kind]
		table.insert(events, { kind = "tow" })
		return
	elseif kind == S.TRIP then
		s.aid += S.AID[kind]
		s.owed += s.v * S.WON[kind]
		s.grace = math.max(s.grace, S.GRACE.time) -- пока лежит, не поймает
		return
	elseif kind > 4 then
		if kind <= Egg3.DROP then
			Egg3.hand(s, kind, events)
		else
			if kind == Foe.ALONE then
				Egg3.hand(s, Egg3.DROP, events) -- держать яйцо тоже некому
			end
			Foe.answer(s, kind)
		end
		return
	elseif kind == 4 then
		Egg3.hand(s, Egg3.DROP, events)
		Foe.answer(s, Foe.ALONE)
		s.aid += S.AID[4]
		table.insert(events, { kind = "leap" })
		return
	else
		s.dazed += 1
		s.aid += S.AID[kind]
		s.streak = if kind == 2 then s.streak + 1 else 0
		if kind == 2 then
			Foe.mark(s)
		end
		if s.streak == S.DAZE then
			s.streak = 0
			s.aid += S.STAGGER
			table.insert(events, { kind = "reel" })
		end
	end
	table.insert(events, { kind = "hit", value = kind })
end

-- Дикий зверь: появляется впереди, петляет, приручается, если держаться за ним.
function S.chase(s: State, dt: number, events: { Event })
	if s.intro or s.race then
		return
	end
	local w = s.wild
	if not w then
		local spot = Track.wildOf(s.seed)[s.wildNext]
		if spot and s.d > spot.d - 90 then
			s.wildNext += 1
			if spot.pet ~= "" and not s.tamed[spot.zone] and s.d < spot.d + 200 then
				s.wild = { zone = spot.zone, pet = spot.pet, x = 0, gap = 90, meter = 0, t = 0, phase = spot.phase, rarity = PetData.pets[spot.pet].rarity }
				table.insert(events, { kind = "wild", value = spot.zone })
			end
		end
		return
	end
	w.t += dt
	w.x = S.weave(w, w.t)
	w.gap += (20 - w.gap) * math.min(1, 1.7 * dt)
	local close = w.gap < 34 and math.abs(w.x - s.x) < 9.5 and s.slow <= 0
	w.meter = math.clamp(w.meter + (if close then dt / S.TAME[w.rarity] else -dt * 0.18), 0, 1)
	if w.meter >= 1 then
		s.wild = nil
		s.tamed[w.zone] = true
		table.insert(s.got, w.zone)
		s.energy = 1
		s.boost = math.max(s.boost, 1.2)
		table.insert(events, { kind = "tamed", value = w.zone })
	elseif w.t > S.PATIENCE[w.rarity] then
		s.wild = nil
		s.lost = w.zone
		table.insert(events, { kind = "escaped", value = w.zone })
	end
end

-- Зверь скачет с полосы на полосу. Чем он реже, тем чаще.
function S.weave(w: Chase, t: number): number
	local each = 2.3 - 0.25 * w.rarity
	local n = math.floor(t / each)
	local function lane(i: number): number
		return math.clamp(math.round(1.35 * math.sin(i * 2.4 + w.phase)), -1, 1) * LANE
	end
	local u = math.min(1, (t - n * each) / 0.45)
	return lane(n - 1) + (lane(n) - lane(n - 1)) * u * u * (3 - 2 * u)
end

-- Удар или столкновение: сани теряют ход, серия близких проездов обрывается.
local function stumble(s: State)
	s.crashes += 1
	s.slow = 0.85
	s.boost = 0
	s.combo = 0
	s.v *= 0.5
end

-- Куда дует ветер великана: он сдувает на соседнюю полосу.
function S.wind(s: State): number
	local g = s.giant
	if g and g.shape == "wind" then
		for _, blow in g.blows do
			if blow.kind == "wind" and g.t > blow.at and g.t < blow.at + blow.hold then
				return math.sign(blow.x)
			end
		end
	end
	return 0
end

-- Сколько дороги позади и впереди саней занимает удар: то, что на ней стояло, с дороги уходит.
function S.giantRoom(s: State, g: Strike.Live): { number }
	local far = 0
	for _, blow in g.blows do
		far = math.max(far, if blow.b < g.d + 1e5 then blow.b else 0)
	end
	return { s.d - g.d + 40, far + 20 - s.d }
end

-- Награда за проезд рядом с ударом: серия, рывок и столько монеток.
S.DODGE = { near = 6, combo = 3, energy = 0.15, coins = 12 }

-- Великан: предупреждение, удар, разбор. За встречу задевает не больше одного раза, и хранитель после этого сразу не ловит.
function S.strike(s: State, dt: number, before: number, events: { Event })
	if s.race then -- в гонке вдвоём великаны спят
		return
	end
	local g = s.giant
	if not g then
		local spot = if s.giantNext > 0 then Track.giantsOf(s.seed)[s.giantNext] else nil
		if not spot or s.d + S.reach(s) < spot.d then
			return
		end
		s.giantNext += 1
		-- Проехали раньше, чем он успел, или сейчас не до него: сани неуязвимы после ворот или идут за диким зверем.
		if s.d > spot.d - 0.8 * S.reach(s) or s.ghost > 0 or s.wild or s.foe or s.stop and spot.d > s.stop - 60 then
			table.insert(events, { kind = "giant_skip", value = spot.id })
			return
		end
		local live = Strike.new(spot, math.max(s.v, s.stats.cruise * 0.9))
		s.giant = live
		-- Очень быстрым саням место удара длиннее расчищенного.
		S.clear(s, S.giantRoom(s, live), "gifts")
		table.insert(events, { kind = "giant", value = spot.id })
		if not s.lesson and not s.egg3 then
			S.teach(s, { id = "giant", from = -1, to = -1 }, events)
		end
		return
	end
	g.t += dt
	for _, blow in g.blows do
		local a, b = Strike.span(blow, g.t)
		local over = b + 3 > before and a - 3 < s.d
		local on = g.t >= blow.at - 0.02 and g.t < blow.at + blow.hold or blow.run > 0 and g.t > 0.6 and g.t < blow.at + blow.hold
		if blow.kind == "lift" then
			if on and over and not g.lifted and not s.air and math.abs(s.x - blow.x) < blow.r then
				g.lifted = true
				s.air = true
				s.vy, s.spry = 58, false
				table.insert(events, { kind = "giant_lift", value = g.id })
			end
		elseif blow.kind == "wind" and on then
			local blown = g.blown or 0
			if blown < math.abs(blow.x) and g.t > blow.at + blown * 0.55 then
				g.blown = blown + 1
				S.turn(s, math.sign(blow.x), events, true)
			end
		elseif blow.kind == "hit" and on and over then
			local gap = if blow.low and s.duck > 0 or s.y >= blow.h then 0.01 else Strike.miss(blow, s.d, s.x, g.t) -- перепрыгнул или проехал под ударом
			g.gap = math.min(g.gap, gap)
			if gap < 0 and not g.hit then
				g.hit = true
				if s.nitro > 0 or s.ghost > 0 or S.domed(s) then
					s.smashCount += 1
					table.insert(events, { kind = "giant_smash", value = g.id })
					if s.lesson and s.lesson.id == "giant" then
						s.lesson.void = true
					end
				elseif spare(s, -1) then
					table.insert(events, { kind = "giant_soft", value = g.id })
				elseif s.shields > 0 then
					s.shields -= 1
					table.insert(events, { kind = "giant_shield", value = g.id })
				else
					stumble(s)
					s.grace = S.GRACE.time
					table.insert(events, { kind = "giant_hit", value = g.id })
				end
			end
		end
	end
	-- Конец встречи: время вышло или всё опасное уже позади.
	local over = g.t >= g.last
	if not over then
		over = true
		for _, blow in g.blows do
			local _, b = Strike.span(blow, g.t)
			over = over and (blow.kind ~= "hit" or s.d > b + 6 or g.t > blow.at + blow.hold)
		end
	end
	if not over then
		return
	end
	-- Разошлись. value: 0 задел, 1 мимо, 2 мимо совсем рядом.
	s.giant = nil
	if s.lesson and s.lesson.id == "giant" then
		S.taught(s, events)
	end
	local near = not g.hit and g.gap < S.DODGE.near
	if near then
		s.nearCount += 1
		s.combo += S.DODGE.combo
		s.topCombo = math.max(s.topCombo, s.combo)
		s.energy = math.min(1, s.energy + S.DODGE.energy)
		s.coins += Zones.list[g.zone].coin * S.DODGE.coins
	end
	table.insert(events, { kind = "giant_end", value = if g.hit then 0 elseif near then 2 else 1 })
end

-- Стоит ли купол: пока встаёт, ещё не держит.
function S.domed(s: State): boolean
	return s.dome > 0 and s.dome <= S.DOME.time
end
-- Купол сложился раньше срока: сколько не достоял, на столько же раньше встанет следующий.
function S.fold(s: State, events: { Event })
	if s.dome > 0 then
		s.domeAt -= S.DOME.wait * math.min(1, s.dome / S.DOME.time)
		s.dome = 0
		table.insert(events, { kind = "dome_off", value = 1 })
	end
end
-- Препятствие рассыпалось о стенку купола.
local function crumble(s: State, item: Track.Item, events: { Event })
	s.taken[item.id] = true
	s.smashCount += 1
	s.coins += Zones.list[item.zone].coin * S.DOME.coins
	table.insert(events, { kind = "dome_hit", item = item })
end
-- Что рассыпается о стенку. Дыры в дороге (thin, pit), лоза и грязь под куполом просто не цепляют.
local SHELL = { block = true, log = true, bar = true, roller = true, swing = true, pulse = true, drop = true, ball = true, fall = true, column = true, wheel = true, flame = true }
-- Заденут ли сани это препятствие, если через wait секунд будут у него на полосе x.
local function lies(s: State, item: Track.Item, x: number, wait: number): boolean
	local t = s.t + wait
	if s.taken[item.id] or not SHELL[item.kind] or item.kind == "pulse" and not S.pulseOn(item, t) then
		return false
	end
	local live = Pieces.LIVE[item.kind] and item.cue ~= nil
	return math.abs(S.itemX(item, t) - x) < (if live then Pieces.size(item, t) else item.r) + SLED - 1
end
function S.shelter(s: State, dt: number, events: { Event })
	if not s.stats.dome or s.race or s.intro then
		return
	end
	if s.dome > 0 then
		s.dome -= dt
		if s.dome <= 0 then
			s.dome = 0
			table.insert(events, { kind = "dome_off", value = 0 })
		elseif s.fly or s.swap or Hills.flying(s.d) or s.ask and s.ask.what == Ask.WOE and s.d > s.ask.out then
			S.fold(s, events) -- на дороге с вопросом сани вязнут сами, купол там ни при чём; меняясь местами, люди перелетают друг через друга
		elseif S.domed(s) then
			local function wall(item: Track.Item)
				local d = Pieces.d(item, s.t)
				if d > s.d - 4 and d < s.d + S.DOME.reach and s.y < item.h + 2 and lies(s, item, s.x, 0) then
					crumble(s, item, events)
				end
			end
			for index = math.max(0, (s.d - 4) // Track.CHUNK), (s.d + S.DOME.reach) // Track.CHUNK do
				for _, item in S.chunk(s, index) do
					if not Pieces.LIVE[item.kind] then
						wall(item)
					end
				end
			end
			for _, item in s.live do
				wall(item)
			end
			local rock = s.foe and s.foe.rock
			if rock then
				wall(rock)
			end
		end
		return
	end
	-- Раскрывается, только когда есть от чего закрыть и ничто другое сани уже не несёт.
	local far = s.v * S.DOME.see[2]
	if s.t < s.domeAt or s.nitro > S.DOME.see[1] or s.ghost > S.DOME.see[1] or s.lesson or s.egg3 or s.swap or s.fly or s.stop and s.d > s.stop - 2 * far
		or Hills.at(s.d) or Hills.at(s.d + 2 * far) or s.ask and s.d > s.ask.veil then
		return
	end
	local plan = s.plans[1]
	local found: Track.Item? = nil
	for index = s.d // Track.CHUNK, (s.d + 2 * far) // Track.CHUNK do
		for _, item in S.chunk(s, index) do
			if item.kind == "ramp" and item.d > s.d and not s.taken[item.id] then
				if item.d < s.d + 2 * far then
					return -- сейчас взлетим: купол ставится на дороге
				end
			elseif not found and not (plan and item.d > plan.from - 8) then
				local wait = (Pieces.d(item, s.t) - s.d) / math.max(s.v, 20)
				if wait > S.DOME.see[1] and wait < S.DOME.see[2] and lies(s, item, S.goal(s), wait) then
					found = item
				end
			end
		end
	end
	if found then
		s.dome, s.domeAt = S.DOME.time + S.DOME.rise, s.t + S.DOME.wait
		s.boost = math.max(s.boost, S.DOME.boost)
		table.insert(events, { kind = "dome", item = found })
	end
end

-- Зверь из набора сносит препятствие впереди: для саней и счёта его больше нет, на экране оно разлетится, когда зверь до него добежит.
function S.beast(s: State, events: { Event })
	local stats = s.stats
	if s.race or s.intro or not (stats.ram or stats.hoop) then
		return
	end
	for id, item in s.doom do
		if s.d > item.d + 10 then
			s.doom[id] = nil
		end
	end
	if s.ram and s.d >= s.ram then
		s.boost, s.ram = math.max(s.boost, S.RAM.boost), nil
		table.insert(events, { kind = "ram_push" })
	end
	local roll = stats.hoop and s.nitro > 0
	local ready = stats.ram and s.t >= s.ramAt and s.dome <= 0 -- под куполом бык силы бережёт
	if s.lesson or s.caught or not (roll or ready) then
		return
	end
	local near, far = s.d + (if roll then 4 else S.RAM.room + s.v * S.RAM.see[1]), s.d + S.RAM.room + s.v * (if roll then 0.15 else S.RAM.see[2])
	local plan = s.plans[1]
	for index = math.floor(near / Track.CHUNK), math.floor(far / Track.CHUNK) do
		for _, item in S.chunk(s, index) do
			if S.SOLID[item.kind] and not s.taken[item.id] and item.d > near and item.d < far and not (plan and item.d > plan.from - 8)
				and math.abs(S.itemX(item, s.t) - S.goal(s)) < item.r + SLED - 1 then
				s.taken[item.id], s.doom[item.id] = true, item
				s.smashCount += 1
				if roll then
					s.coins += Zones.list[item.zone].coin * S.RAM.coins
					table.insert(events, { kind = "hoop", item = item })
				else
					s.ramAt, s.ram = s.t + S.RAM.wait, item.d - S.RAM.room
					table.insert(events, { kind = "ram", item = item })
					return
				end
			end
		end
	end
end

-- Сани влетели в препятствие.
function S.hit(s: State, item: Track.Item, events: { Event })
	s.taken[item.id] = true
	if s.nitro > 0 and not s.race or s.ghost > 0 then -- в гонке рывок это только скорость: насквозь он не проносит
		s.smashCount += 1
		if s.nitro > 0 and s.stats.hoop then
			s.coins += Zones.list[item.zone].coin * S.RAM.coins
		end
		table.insert(events, { kind = "smash", item = item })
	elseif S.domed(s) then
		crumble(s, item, events)
	elseif spare(s, item.d) then
		table.insert(events, { kind = "soft", item = item })
	elseif s.shields > 0 then
		s.shields -= 1
		table.insert(events, { kind = "shield", item = item })
	else
		stumble(s)
		table.insert(events, { kind = "crash", item = item })
	end
end
-- Прошли впритирку: увернулись в последний миг, перепрыгнули или проскочили под балкой.
function S.close(s: State, item: Track.Item, events: { Event })
	s.near[item.id] = true
	if s.race then
		return -- серию гонки считает Duel по рядам
	end
	s.nearCount += 1
	s.combo += 1
	s.topCombo = math.max(s.topCombo, s.combo)
	s.energy = math.min(1, s.energy + 0.05)
	table.insert(events, { kind = "near", item = item, value = s.combo })
end

-- Проснувшиеся препятствия миров.
function S.pieces(s: State, dt: number, before: number, events: { Event })
	for i = #s.live, 1, -1 do
		local item = s.live[i]
		local d, long = Pieces.d(item, s.t), if item.kind == "thin" or item.kind == "cap" then item.move :: number else 0
		if s.taken[item.id] or s.d > d + long + 30 then
			table.remove(s.live, i)
			continue
		end
		local over = d + 4 > before and d - 4 < s.d
		local dx = math.abs(Pieces.x(item, s.t) - s.x)
		if item.kind == "thin" then
			if s.d > d and s.d < d + long and dx < item.r and s.y <= 0 and s.nitro <= 0 and s.ghost <= 0 and not S.domed(s) then
				local on = item.on or 0
				item.on = on + dt
				if on < S.THIN[1] and on + dt >= S.THIN[1] then
					table.insert(events, { kind = "crack", item = item })
				elseif on + dt >= S.THIN[2] then
					S.hit(s, item, events)
				end
			end
		elseif item.kind == "pit" then
			-- Песок тянет к середине один раз, на подъезде. В самой воронке сани вязнут.
			if s.d > d - (item.move :: number) and s.d < d and not item.on and s.nitro <= 0 and s.ghost <= 0 and not S.domed(s) then
				if not s.air then
					item.on = 1
					if s.lane ~= 0 then
						S.turn(s, -math.sign(s.lane), events, true)
						table.insert(events, { kind = "pull", item = item })
					end
				end
			elseif d + 9 > before and d - 9 < s.d and dx < item.r and s.y < item.h then
				S.hit(s, item, events)
			end
		elseif item.kind == "wheel" then
			if over and dx < item.r + SLED - 1 then
				S.hit(s, item, events)
			elseif math.abs(s.d - d) < Pieces.ARM and s.y < item.h and Pieces.arm(item, s.t, s.x - item.x, s.d - d, 3) then
				S.hit(s, item, events)
			elseif not s.near[item.id] and s.d > d + 14 then
				S.close(s, item, events)
			end
		elseif item.kind == "cap" then
			if not item.on and s.y >= Pieces.DECK - 0.1 and Pieces.deck(item, s.d, s.x) > 0 then
				item.on = 1
				S.close(s, item, events)
			end
		elseif over then
			local ready = if item.kind == "flame" then Pieces.age(item, s.t) > (item.phase :: number) elseif item.kind == "fall" then Pieces.age(item, s.t) > Pieces.DOWN[2] else true
			local wide = Pieces.size(item, s.t) + SLED - 1
			if ready and dx < wide and s.y < Pieces.high(item, s.x) then
				S.hit(s, item, events)
			elseif ready and not s.near[item.id] and s.d > d and (dx < wide + 5 or s.t - s.leftAt < S.LATE and math.abs(item.x - s.left) < wide) then
				S.close(s, item, events)
			end
		end
	end
end

function S.touch(s: State, item: Track.Item, before: number, events: { Event })
	local x = S.itemX(item, s.t)
	local dx = math.abs(x - s.x)
	if item.kind == "coin" then
		local reach = s.stats.magnet + (if s.magnet > 0 then 16 else 0)
		if item.d > before - 6 and item.d < s.d + 5 + reach * 0.4 and dx < reach and math.abs(item.y - 2 - s.y) < 6 + reach * 0.4 then
			s.taken[item.id] = true
			s.coins += Zones.list[item.zone].coin * Balance.comboMult(s.combo)
			s.coinCount += 1
			s.energy = math.min(1, s.energy + (if s.race then 0.02 else 0.007)) -- в гонке монеты дают только силы на рывок
			table.insert(events, { kind = "coin", item = item })
		end
	elseif item.kind == "egg" then
		if item.d > before - 6 and item.d < s.d + 6 and dx < item.r + SLED + 1.5 then
			s.taken[item.id] = true
			table.insert(s.eggs, item.id)
			table.insert(events, { kind = "egg", item = item })
		end
	elseif item.kind == "power" or item.kind == "rage" then
		if item.d > before - 6 and item.d < s.d + 6 and dx < item.r + SLED + 1.5 then
			s.taken[item.id] = true
			local what = item.model or "rage"
			if what == "shield" then
				s.shields += 1
			elseif what == "magnet" then
				s.magnet = 7
			else
				-- Ярость: упряжка сносит всё на пути.
				s.nitro = math.max(s.nitro, if item.kind == "rage" then 5.2 else 3)
				s.slow = 0
			end
			table.insert(events, { kind = if what == "rage" then "rage" else what .. "_up", item = item })
		end
	elseif item.kind == "mud" then
		if item.d + 8 > before and item.d - 8 < s.d and dx < item.r and s.y < item.h and s.nitro <= 0 and not S.domed(s) then
			if s.mud <= 0 then
				table.insert(events, { kind = "mud", item = item })
			end
			s.mud = 0.25
		end
	elseif item.d + 4 > before and item.d - 4 < s.d then
		if item.kind == "boost" then
			if dx < item.r + SLED and s.y < item.h then
				s.taken[item.id] = true
				s.boost = 1.6
				s.energy = math.min(1, s.energy + 0.08)
				table.insert(events, { kind = "boost", item = item })
			end
		elseif item.kind == "ramp" then
			-- И того, кто прыгнул перед самым трамплином: иначе он сядет в пропасть.
			s.taken[item.id] = true
			s.air, s.fly, s.spry = true, true, false
			if item.model == "float" then
				-- Невесомость: летят столько, чтобы дотянуть до дальнего края.
				s.low = true
				s.vy = Pieces.LOW * math.clamp(((item.move :: number) + 34) / math.min(s.v, cruiseOf(s)), 1.2, 4) / 2
				table.insert(events, { kind = "float", item = item })
				return
			end
			s.vy = math.clamp(3500 / s.v, 56, 84) -- медленные сани летят выше, иначе не долетят до края пропасти
			table.insert(events, { kind = "ramp", item = item })
		elseif item.kind == "bounce" then
			if dx < item.r + SLED and s.y < 3 then
				s.taken[item.id] = true
				s.air = true
				s.vy, s.spry = 60, false
				table.insert(events, { kind = "bounce", item = item })
			end
		elseif item.kind == "bar" then
			-- Низкая балка: под ней проезжают пригнувшись.
			if dx < item.r + SLED - 1 then
				if s.duck <= 0 or s.race and s.y > 3 then -- в гонке в прыжке под балку не влетают
					S.hit(s, item, events)
				elseif not s.near[item.id] and s.d > item.d then
					S.close(s, item, events)
				end
			end
		elseif item.kind == "crack" then
			if dx < item.r + SLED then
				s.taken[item.id] = true
				s.energy = math.min(1, s.energy + 0.1)
				table.insert(events, { kind = "shatter", item = item })
			end
		elseif item.kind == "vine" then
			if dx < item.r and s.y < item.h and s.nitro <= 0 and s.ghost <= 0 and not S.domed(s) then
				s.taken[item.id] = true
				s.vine, s.mild = Pieces.VINE, spare(s, item.d)
				table.insert(events, { kind = "vine", item = item })
			end
		elseif item.kind == "portal" then
			if dx < item.r and s.y < item.h then
				-- Вышли на месте соседнего портала: он уже позади, второй раз не утащит.
				for _, other in S.chunk(s, math.floor(item.d / Track.CHUNK)) do
					if other.kind == "portal" and math.abs(other.d - item.d) < 8 then
						s.taken[other.id] = true
					end
				end
				local to = item.move :: number
				s.x += to - item.x
				s.lane, s.left, s.vx = math.round(to / LANE), to, 0
				table.insert(events, { kind = "portal", item = item, value = to - item.x })
			end
		elseif item.kind == "pulse" and not S.pulseOn(item, s.t) then
			return
		elseif item.kind == "block" or item.kind == "log" or item.kind == "roller" or item.kind == "swing" or item.kind == "pulse" or item.kind == "drop" then
			if dx < item.r + SLED - 1 and s.y < item.h then
				S.hit(s, item, events)
			elseif not s.near[item.id] and s.d > item.d and (dx < item.r + SLED + 4 or s.t - s.leftAt < S.LATE and math.abs(x - s.left) < item.r + SLED - 1) then
				S.close(s, item, events)
			end
		end
	end
end

return S
