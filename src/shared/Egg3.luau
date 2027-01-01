--!strict
-- Горячее яйцо: катится у дороги, друг подхватывает его на ходу и везёт в руках. От резких движений оно выскальзывает, друг ловит.
-- Довезли до места: вылупляется прямо в санях. Здесь только правила, картинка в client/Egg3. Чистый Luau, шаг зовёт Sim.
local Balance = require(script.Parent.Balance)
local Hills = require(script.Parent.Hills)
local Track = require(script.Parent.Track)
local Zones = require(script.Parent.Zones)

-- lane и side: у какой полосы и с какой её стороны катится, at: где появляется, goal: докуда везти, gate: это ворота мира. tow: везёт третий на ватрушке, а не друг в санях. pet решает и помнит только сервер.
export type Spec = { zone: number, lane: number, side: number, at: number, goal: number, gate: boolean, tow: boolean? }
-- mode: roll катится навстречу, hold в руках, air подлетело, hatch вылупляется. gap: сколько до яйца, shake: насколько выскользнуло,
-- safe: сколько ещё не выскользнет, outs: который раз подлетело, way: в какую сторону, up: подбросило прыжком или ударом, а не поворотом. late: ворота уже близко, а сани ещё в прыжке.
export type Egg = { spec: Spec, mode: string, t: number, gap: number, shake: number, safe: number, outs: number, way: number, up: boolean? }

local M = {}
M.SIDE = 5.7 -- на сколько яйцо в стороне от середины полосы: сани проходят впритык
M.ROLL, M.FAR = 4.4, 250 -- сколько секунд катится и на сколько впереди появляется
M.NEAR = 4.5 -- сани должны идти не дальше этого от середины нужной полосы
M.LANE, M.HARD, M.CALM = 0.62, 1, 0.34 -- на сколько яйцо выскальзывает от смены полосы, от прыжка и удара, и сколько друг поправляет за секунду
M.SAFE = 2 -- после подхвата и после ловли столько секунд держит мёртвой хваткой: сначала его надо втащить в сани
M.HUG = 2.2 -- и столько же перед самым концом пути: скорлупа уже трещит, друг прижал яйцо к себе
M.LIMIT = 3.2 -- за столько секунд каюр узнаёт, поймал друг или нет: лента идёт к нему и обратно
M.FILM = 5 -- вылупление
M.LONG = { 17, 46 } -- до ворот мира везут, если до них столько секунд. Иначе свой конец пути через M.TRIP
M.TRIP = { 28, 34 }
M.FIRST = { 15, 36 } -- на какой секунде заезда яйцо может появиться
M.GATE = 0.35 -- а с такой вероятностью ждёт перед воротами следующего мира, если они открыты
M.CATCH, M.DROP = 5, 6 -- виды Input.help: друг поймал яйцо, друг его упустил

-- Для друга, на его экране: сколько летит яйцо, когда ещё не поздно нажать, и сколько рука занята после пустого хвата.
M.FLY, M.OPEN, M.MISS = 1.75, 0.85, 0.4
-- Ловят четырьмя способами: над головой, за спиной, на колено, кончиками пальцев за бортом. Порядок у каждого заезда свой, подряд одинаковых нет.
M.WAYS = 4
function M.how(egg: Egg): number
	return (egg.spec.at // 1 + egg.outs * (if egg.spec.at // 1 % 2 == 0 then 1 else 3)) % M.WAYS + 1
end

-- Чисто ли на отрезке: ни горки, ни великана, ни дикого зверя.
local function clean(seed: number, a: number, b: number): boolean
	if Hills.over(a, b) or Track.forkBusy(seed, a, b) or Track.giantAt(Track.giantsOf(seed), a, b) then
		return false
	end
	for _, w in Track.wildOf(seed) do
		if w.pet ~= "" and b > w.d - 100 and a < w.d + Balance.paceAt(w.d) * 8 then
			return false
		end
	end
	return true
end

-- Где на этой трассе покатится яйцо. home и open как у Sim.new, v: ход саней, rnd: случайные числа сервера. nil: места нет.
function M.place(seed: number, home: number, open: number?, v: number, rnd: () -> number): Spec?
	local from = Balance.startAt(home)
	home = math.floor(home)
	local film = v * (M.FILM + 1.4)
	local spread = M.FIRST[2] - M.FIRST[1]
	local first = rnd() * spread
	-- Кому следующий мир открыт, тому яйцо чаще попадается перед его воротами.
	local ahead = Zones.list[home + 1]
	local late = if ahead and (not open or open > home) and rnd() < M.GATE then ahead.start - film - v * (M.ROLL + M.TRIP[1] + 8 * rnd()) else 0
	for i = if late > from + v * M.FIRST[1] then -8 else 0, spread * 2 do
		local at = if i < 0 then late - v * (i + 8) else from + v * (M.FIRST[1] + (first + i / 2) % spread)
		local got = at + v * M.ROLL -- здесь яйцо уже в руках
		local gate = Zones.list[Zones.indexAt(at) + 1]
		local stop = if gate then gate.start else math.huge
		if open and gate and Zones.indexAt(at) >= open then
			stop -= 300 -- ворота закрыты, сани тормозят перед ними
		end
		local left = (stop - film - got) / v
		local goal = if left >= M.LONG[1] and left <= M.LONG[2] then stop - film else got + v * (M.TRIP[1] + (M.TRIP[2] - M.TRIP[1]) * rnd())
		if left >= M.LONG[1] and clean(seed, at - v, got + v) then
			-- Конец пути на горке или у великана: сдвигается ближе или дальше на несколько секунд.
			for _, shift in if goal == stop - film then { 0 } else { 0, 3, -3, 6, -6, 9 } do
				local to = goal + shift * v
				if to + film <= stop and clean(seed, to - v * 2, to + film) then
					return { zone = Zones.indexAt(at), lane = math.floor(rnd() * 3) - 1, side = if rnd() < 0.5 then -1 else 1, at = at, goal = to, gate = to + film == stop }
				end
			end
		end
	end
	return nil
end

type Clear = (any, { number }, string?) -> ()
-- Дорога там, где яйцо катится или вылупляется, пустая заранее: на глазах у игрока ничего не исчезает.
local function sweep(s: any, a: number, b: number, clear: Clear)
	local room = { s.d - a, b - s.d }
	clear(s, room)
	clear(s, room, "road")
end
-- Занят ли отрезок яйцом: урок там не ставится.
function M.over(s: any, a: number, b: number): boolean
	local spec: Spec? = s.egg3at or s.egg3 and s.egg3.spec
	return spec ~= nil and b > spec.at and a < spec.goal + s.stats.cruise * (M.FILM + 1.6)
end
function M.begin(s: any, spec: Spec, clear: Clear)
	s.egg3at = spec
	sweep(s, spec.at + 30, spec.at + s.stats.cruise * (M.ROLL * 1.4 + 1), clear)
end

-- Сколько осталось везти.
function M.left(s: any): number
	return math.max(0, s.egg3.spec.goal - s.d)
end
-- Насколько далеко яйцо впереди: сперва оно отстаёт быстро, у самых саней катится почти вровень с ними.
function M.gap(t: number): number
	local u = math.clamp(1 - t / M.ROLL, 0, 1)
	return M.FAR * (0.88 * u ^ 2.1 + 0.12 * u)
end

local function out(s: any, egg: Egg, events: { any }, way: number)
	egg.mode, egg.t, egg.shake = "air", 0, 0
	egg.outs += 1
	egg.way = way
	table.insert(events, { kind = "egg_out", value = way })
end
-- Друга в санях больше нет: держать яйцо некому. Если его везёт третий, ничего не меняется.
function M.alone(s: any, events: { any })
	local spec: Spec? = s.egg3at or s.egg3 and s.egg3.spec
	if not (spec and spec.tow) then
		M.hand(s, M.DROP, events)
	end
end
local function gone(s: any, events: { any }, kind: string)
	s.egg3 = nil
	table.insert(events, { kind = kind })
end

-- Друг нажал: поймал (CATCH) или упустил (DROP). Без яйца в воздухе это ничего не значит.
function M.hand(s: any, kind: number, events: { any })
	local egg: Egg? = s.egg3
	if kind == M.DROP then
		s.egg3at = nil
	end
	if not egg then
		return
	elseif kind == M.DROP then
		gone(s, events, if egg.mode == "air" then "egg_lost" else "egg_gone") -- не из полёта: друга в санях больше нет
	elseif egg.mode == "air" then
		egg.mode, egg.t, egg.safe = "hold", 0, M.SAFE
		table.insert(events, { kind = "egg_catch" })
	end
end

-- Во время вылупления сани едут сами: дорога пуста, и смотреть надо на яйцо.
function M.tie(s: any, input: any)
	if s.egg3 and s.egg3.mode == "hatch" then
		input.steer, input.jump, input.duck, input.nitro = 0, false, false, false
	end
end

-- Шаг правил после шага саней. events: что случилось с санями на этом шаге.
function M.step(s: any, dt: number, events: { any }, clear: Clear)
	local spec: Spec? = s.egg3at
	if spec and s.d >= spec.at then
		s.egg3at = nil
		-- Не до яйца: урок, великан, дикий зверь, глыба, смена мест. Тогда его просто нет.
		local plan = s.plans[1]
		local lesson = s.lesson or plan and plan.from < s.d + s.stats.cruise * (M.ROLL + 4)
		if not lesson and not s.giant and not s.wild and not s.foe and not s.swap and s.ghost <= 0 then
			s.egg3 = { spec = spec, mode = "roll", t = 0, gap = M.FAR, shake = 0, safe = 0, outs = 0, way = 0 }
			table.insert(events, { kind = "egg_roll" })
		end
	end
	local egg: Egg? = s.egg3
	if not egg then
		return
	end
	if s.caught then
		gone(s, events, "egg_gone")
		return
	end
	egg.t += dt
	egg.safe = math.max(0, egg.safe - dt)
	if egg.mode == "roll" then
		egg.gap = M.gap(egg.t)
		if egg.t < M.ROLL then
			return
		elseif math.abs(s.x - egg.spec.lane * Balance.LANE) < M.NEAR and s.y < 2.5 then
			egg.mode, egg.t, egg.safe = "hold", 0, M.SAFE
			sweep(s, egg.spec.goal - s.stats.cruise * 1.3, egg.spec.goal + s.stats.cruise * (M.FILM + 1.6), clear)
			table.insert(events, { kind = "egg_got" })
		else
			gone(s, events, "egg_by")
		end
	elseif egg.mode == "hold" then
		egg.shake = math.max(0, egg.shake - M.CALM * dt)
		local tight = egg.safe > 0 or M.left(s) < M.HUG * s.v
		if not tight then
			for _, e in events do
				local hard = if e.kind == "lane" then M.LANE elseif e.kind == "land" or e.kind == "crash" or e.kind == "giant_hit" or e.kind == "giant_lift" then M.HARD else 0
				egg.shake += hard
				if hard > 0 and egg.shake >= 1 then
					egg.up = e.kind ~= "lane"
					out(s, egg, events, if e.kind == "lane" then -e.value else if egg.outs % 2 == 0 then 1 else -1)
					return
				end
			end
		end
		if s.d >= egg.spec.goal and not s.air then
			egg.mode, egg.t = "hatch", 0
			s.hatched = egg.spec
			-- Рывок гаснет, чтобы не влететь в ворота посреди сцены. Несыгранное возвращается в шкалу.
			s.energy = math.min(1, s.energy + s.nitro / s.stats.nitro)
			s.nitro, s.boost = 0, 0
			s.held, s.ghost = math.max(s.held, M.FILM), math.max(s.ghost, M.FILM + 1)
			table.insert(events, { kind = "egg_hatch" })
		end
	elseif egg.mode == "air" then
		if egg.t >= M.LIMIT then
			gone(s, events, "egg_lost")
		end
	elseif egg.t >= M.FILM then
		gone(s, events, "egg_done")
	end
end

return M
