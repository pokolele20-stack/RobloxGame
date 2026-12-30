--!strict
-- Что хранитель затевает против двоих. Бросок (нечётные id): он кидается на сани, и остановить его может только друг, попав MARKS раз в мишень; дорога при этом обычная.
-- Глыба (чётные): хранитель кидает её в сани, друг отбивает сковородой. Здесь места, сроки и чем кончилось. Чистый Luau, шаг зовёт Sim. Картинка в client/Pan.
-- Друг видит заезд с опозданием, и его ответ идёт к каюру ещё столько же. Поэтому у друга глыба долетает в миг HIT, а у каюра летит на LATE дольше: ответ успевает.
local Balance = require(script.Parent.Balance)
local Fork = require(script.Parent.Fork)
local Hills = require(script.Parent.Hills)
local Lesson = require(script.Parent.Lesson)
local Strike = require(script.Parent.Strike)
local Track = require(script.Parent.Track)
local Zones = require(script.Parent.Zones)

-- rush: сколько раз попали в мишень, nil это глыба. t: секунд с начала замаха. back: чем ответил друг (SIDE, FACE), nil ещё не отбил. over: у каюра уже решено. rock: глыба, упавшая на дорогу.
export type Foe = { id: number, zone: number, t: number, d: number, back: number?, over: boolean, rock: Track.Item?, rush: number? }

local M = {}
M.EVERY = { 13, 21 } -- секунд езды от начала одной до начала другой. Помехи отодвигают место дальше, и выходит 25–40
M.WIND, M.FLY = 1.5, 0.85 -- замах и полёт на экране друга
M.HIT = M.WIND + M.FLY
M.LATE = 1.3 -- на столько дольше летит у каюра: запас ленты 0,3 с, кусок 0,12 с и дорога в обе стороны до 0,4 с
M.END = M.HIT + M.LATE
M.REST = 2.7 -- столько после этого дорога ещё пуста, если отбил: каюр оглядывается 1,6 с и ещё секунду смотрит вперёд
M.BACK = 1.6 -- из них столько каюр смотрит назад
M.SWING = 0.16 -- сковорода долетает до глыбы через столько после нажатия
M.OPEN, M.TRUE = 0.2, 0.08 -- на сколько можно ошибиться: отбить вообще и точно в морду
M.DROP, M.AHEAD, M.TEAM = 1, 1, 140 -- пропущенная падает через столько, и до неё тогда ещё столько секунд езды, но не ближе TEAM: там самая длинная упряжка
M.SIDE, M.FACE, M.ALONE = 7, 8, 9 -- Sim.Input.help: отбил вбок, точно в морду, друга в санях больше нет
M.TELL, M.STOP = 1.1, 5.6 -- бросок на экране друга: столько он вскидывается и рычит, и до этого мига его ещё можно остановить
M.DUE = M.STOP + M.LATE
M.MARKS, M.WIN, M.CUT = 3, 14, 0.6 -- сколько мишеней выбить, на сколько он тогда отстанет и какая доля отрыва останется, если не выбили
M.LEAST = 9 -- и всё же не чаще
M.PLAN = 1500 -- место выбирается за столько до него, пока дорогу там ещё не построили
M.R, M.H = 6.4, 7 -- лежащая глыба: полуширина и высота

-- Нажал в миг t: чем это кончится. nil: мимо.
function M.judge(t: number): number?
	local off = math.abs(t - (M.HIT - M.SWING))
	return if off <= M.TRUE then M.FACE elseif off <= M.OPEN then M.SIDE else nil
end
-- Может ли такой ответ прийти сейчас. Раньше срока друг ответить не мог, позже решено без него.
function M.open(f: Foe?): boolean
	return f ~= nil and f.rush == nil and f.back == nil and not f.over and f.t > M.HIT - M.SWING - M.OPEN - 0.05
end

local function room(s: any, id: number): number
	if id % 2 == 1 then
		return s.stats.cruise * 1.3 * (M.DUE + 1.2) + 60
	end
	return s.stats.cruise * 1.3 * (M.END + M.REST) + 90 -- на рывке сани быстрее, но один рывок в запас влезает, и препятствия на нём проходят насквозь
end
-- Урок препятствия и глыба на одной дороге не встречаются: кто выбрал место первым, тот и занял.
local function meets(plan: Lesson.Plan, a: number, b: number): number?
	local from, to = Lesson.room(plan)
	return if b > from - 60 and a < to then to + 1 else nil
end
function M.holds(s: any, plan: Lesson.Plan): boolean
	local f: Foe? = s.foe
	if f and meets(plan, f.d, f.d + room(s, f.id)) then
		return true
	end
	return s.foeSet == true and s.foeAt ~= nil and meets(plan, s.foeAt - 30, s.foeAt + room(s, s.foeId)) ~= nil
end
-- Свободна ли дорога от a до b. Отдаёт, где кончается помеха. rush: препятствия броску не мешают, каюр их объезжает.
local function busy(s: any, a: number, b: number, rush: boolean): number?
	if s.stop and b > s.stop - 80 then
		return math.huge
	end
	local lesson = s.lesson and meets(s.lesson, a, b)
	if lesson then
		return lesson
	end
	for _, plan in s.plans do
		local to = meets(plan, a, b)
		if to then
			return to
		end
	end
	local pace = Balance.paceAt(a)
	for _, z in Zones.list do
		if z.start > 0 and b > z.start - 80 and a < z.start + pace * 6 then
			return z.start + pace * 6
		end
	end
	local hill = Hills.over(a - 40, b)
	if hill then
		return hill.to + 41
	end
	local fork = Track.forkBusy(s.seed, a, b, true)
	if fork then
		return fork + 1
	end
	-- Крутой поворот: до него каюр уже смотрит вперёд и успевает нажать, а замах может начаться на его пологом конце, глыба полетит уже на прямой.
	-- Рывок в запас не нужен: на рывке поворот проходят и без нажатия.
	local turn = Track.turnOver(s.seed, a + 30 + (if rush then 0 else 0.4 * pace), a + 30 + s.stats.cruise * ((if rush then M.DUE + 0.6 else M.END + M.BACK) + Fork.EARLY))
	if turn then
		return turn.to + (if rush then 1 else 1 - 0.4 * pace)
	end
	-- Горячее яйцо выбрало дорогу первым: глыба ждёт, пока его довезут.
	local egg = s.egg3at or s.egg3 and s.egg3.spec
	if egg and b > egg.at - 60 then
		local stop = egg.goal + s.stats.cruise * 7
		if a < stop then
			return stop
		end
	end
	for _, w in Track.wildOf(s.seed) do
		local stop = w.d + Balance.paceAt(w.d) * 9
		if w.pet ~= "" and b > w.d - 120 and a < stop then
			return stop
		end
	end
	if s.giantNext > 0 then
		for _, spot in Track.giantsOf(s.seed) do
			local from, to = Strike.room(spot)
			if b > from and a < to then
				return to
			elseif from > b then
				break
			end
		end
	end
	if rush then
		return nil
	end
	for index = math.max(0, math.floor((a - 200) / Track.CHUNK)), math.floor((b + 60) / Track.CHUNK) do
		for _, item in Track.chunk(s.seed, index, false, s.stop) do
			-- Внутри всё уберётся целиком, а на краю трамплин остался бы без обрыва, и портал вёл бы в пустоту. После прыжка друг ещё секунду ловит равновесие.
			if item.kind == "gap" or item.kind == "ramp" or item.kind == "cap" or item.kind == "portal" then
				local from, to = item.d - 60, item.d + math.max(0, tonumber(item.move) or 0) + 60
				if from < a and to + 80 > a or from < b and to > b then
					return to + 81
				end
			end
		end
	end
	return nil
end

-- Едут вдвоём: глыбы полетят. Без этого вызова заезд такой же, как в одиночку.
function M.begin(s: any)
	M.next(s, 0.6)
end
function M.next(s: any, k: number?)
	s.foeId += 1
	local roll = Track.rng(s.seed * 41 + s.foeId * 977)
	roll()
	local wait = s.stats.cruise * (M.EVERY[1] + (M.EVERY[2] - M.EVERY[1]) * roll()) * (k or 1)
	s.foeAt = s.d + math.max(math.min(wait, s.stats.cruise * M.LEAST), wait - s.foeDebt)
	s.foeDebt = 0
	s.foeSet = false
end

function M.answer(s: any, kind: number)
	if kind == M.ALONE then
		s.foeAt = nil
		if s.foe and s.foe.rush then
			s.foe = nil
		end
	elseif M.open(s.foe) then
		s.foe.back = kind
	end
end

-- Снежок попал в мишень.
function M.mark(s: any)
	local f: Foe? = s.foe
	if f and f.rush and not f.over then
		f.rush += 1
	end
end

-- clear, touch, aid: Sim.clear, Sim.touch и Sim.AID, своих ссылок на Sim здесь быть не может.
function M.step(s: any, dt: number, before: number, events: { any }, sim: any)
	local f: Foe? = s.foe
	if f then
		f.t += dt
		local rock = f.rock
		if f.rush then
			if not f.over and (f.rush >= M.MARKS or f.t >= M.DUE) then
				f.over = true
				if f.rush >= M.MARKS then
					s.aid += M.WIN
					s.energy = 1
				else
					s.lead = math.min(s.lead, math.max(10, s.lead * M.CUT))
				end
				table.insert(events, { kind = if f.rush >= M.MARKS then "rush_win" else "rush_lost" })
			elseif f.over then
				s.foe = nil
			end
		elseif not f.over and f.t >= M.END then
			f.over = true
			if f.back then
				s.aid += sim.AID[f.back]
				table.insert(events, { kind = "foe_back", value = f.back })
			else
				local v = math.max(s.v, s.stats.cruise * 0.8)
				local d = s.d + v * M.DROP + math.max(v * M.AHEAD, M.TEAM)
				f.rock = { kind = "block", model = "foe", d = d, x = s.lane * Balance.LANE, y = 0, r = M.R, h = M.H, zone = f.zone, id = 9e8 + f.id } :: any
				table.insert(events, { kind = "foe_miss", item = f.rock })
			end
		elseif rock then
			if not s.taken[rock.id] and f.t > M.END + M.DROP then
				sim.touch(s, rock, before, events)
			end
			if s.d > rock.d + 40 then
				s.foe = nil
			end
		elseif f.t >= M.END + M.REST then
			s.foe = nil
		end
		return
	end
	local at = s.foeAt
	if not at or s.race or s.intro then
		return
	end
	if not s.foeSet and s.d > at - M.PLAN then
		local plan = at
		for _ = 1, 80 do
			local to = busy(s, at - 30, at + room(s, s.foeId), s.foeId % 2 == 1)
			if not to then
				break
			end
			at = to + 32
		end
		s.foeAt, s.foeSet = at, true
		-- Поворот отодвинул эту: следующая придёт раньше на столько же.
		s.foeDebt = if at < math.huge and Track.turnOver(s.seed, plan - 60, at) then at - plan else 0
		if at < math.huge and s.foeId % 2 == 0 then
			local part = { s.d - at + 30, at + room(s, s.foeId) - s.d }
			sim.clear(s, part, "gifts")
			sim.clear(s, part, "road")
		end
	end
	if s.d < at then
		return
	elseif s.wild or s.giant or s.lesson or s.air or s.ghost > 0 or s.egg3 or s.swap or s.t < s.swerve - sim.SWERVE[2] + 1.9 or s.d > at + 120 then
		if s.d > at + 60 then
			M.next(s, 0.3) -- момент ушёл (летят, или друга сорвало с саней): ждём другого
		end
		return
	end
	s.foe = { id = s.foeId, zone = s.zone, t = 0, d = s.d, back = nil, over = false, rock = nil, rush = if s.foeId % 2 == 1 then 0 else nil }
	table.insert(events, { kind = if s.foeId % 2 == 1 then "rush" else "foe" })
	M.next(s)
end

return M
