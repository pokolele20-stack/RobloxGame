--!strict
-- Игра на беговой дорожке: навстречу по ленте едут лапки, золотые лапки и снежные комья, игрок меняет ряд и прыгает.
-- Чистые правила. Клиент и сервер считают одно и то же по одному зерну: клиент сразу, сервер по присланным рядам и прыжкам.
-- Время в секундах от начала игры, ряды 1, 2, 3 слева направо.
local Track = require(script.Parent.Track)

local M = {}

M.PHASE = 30 -- столько секунд держится один темп и один мир за спиной
M.AIR = 0.6 -- сколько длится прыжок
M.LATE = 0.1 -- лапку ещё можно схватить, когда она уже под ногами
M.TURN = 0.12 -- быстрее ряды не меняют
M.BEAMS = 2 -- с этой полуминуты попадаются перекладины
M.FIRST = 3 -- первая вещь доезжает до игрока на этой секунде
-- Чего стоит вещь: секунды обычного прироста «Скорости». Стоящий на дорожке получает за секунду 2 (Balance.MILL_TRAIN).
-- Подобрано так, чтобы вместе с ними идеальная игра давала меньше трёх таких стояний, обычная около полутора-двух: tools/test/mill.luau.
M.PAW, M.GOLD = 0.4, 4
M.LADDER = { { 5, 1.5 }, { 15, 2 }, { 30, 3 } } -- лапок подряд без падения и во сколько раз дороже следующие

-- soon: вещи следующей полуминуты, экран показывает их заранее. high: висит над лентой, взять можно только в прыжке.
-- beam: не ком, а низкая перекладина на два ряда. Для правил это два кома рядом, рисуется один раз, там, где beam = 1 (левый ряд).
export type Item = { at: number, lane: number, kind: string, high: boolean, beam: number? }
export type Event = { kind: string, item: Item, gain: number, mult: number, up: boolean }
export type Play = { seed: number, t: number, lane: number, from: number, turned: number, jumped: number, streak: number, best: number, gain: number, phase: number, items: { Item }, soon: { Item }, next: number, late: { Item } }

-- Темп: длина доли и скорость ленты в studs/с. После шестой полуминуты не растёт.
function M.beat(phase: number): number
	return 0.66 - 0.035 * math.min(phase, 6)
end
function M.speed(phase: number): number
	return 25 + 2.5 * math.min(phase, 6)
end

-- Сколько ленты прошло к секунде t. Новый темп набирается за секунду, без рывка.
function M.way(t: number): number
	local out = 0
	for k = 0, math.floor(t / M.PHASE) do
		local v, was = M.speed(k), if k > 0 then M.speed(k - 1) else M.speed(k)
		local u = math.min(M.PHASE, t - k * M.PHASE)
		local r = math.min(1, u)
		out += was * r + (v - was) * r * r / 2 + v * (u - r)
	end
	return out
end

function M.mult(streak: number): number
	local out = 1
	for _, step in M.LADDER do
		if streak >= step[1] then
			out = step[2]
		end
	end
	return out
end

-- Вещи одной полуминуты. Дорога, по которой собирается всё, есть всегда: соседний ряд и один прыжок на такт.
function M.phase(seed: number, phase: number): { Item }
	local rand = Track.rng(seed * 61 + phase * 7919 + 13)
	for _ = 1, 3 do
		rand()
	end
	local out: { Item } = {}
	local beat = M.beat(phase)
	local t, stop = phase * M.PHASE + (if phase == 0 then M.FIRST else 1.4), (phase + 1) * M.PHASE - 0.5
	local golden = phase * M.PHASE + 12 + rand() * 8
	local lane, bar = 2, 0
	local function put(at: number, where: number, kind: string, high: boolean?, beam: number?)
		table.insert(out, { at = t + at * beat, lane = where, kind = kind, high = high == true, beam = beam })
	end
	while true do
		bar += 1
		local side = if lane == 1 then 2 elseif lane == 3 then 2 elseif rand() < 0.5 then 1 else 3
		local other = 6 - lane - side
		local pick = rand()
		local long = 3.5
		-- Первые такты учат: ряд, соседний ряд, прыжок.
		local what = if phase == 0 and bar == 1 then "line"
			elseif phase == 0 and bar == 2 then "snake"
			elseif phase == 0 and bar == 3 then "hop"
			elseif t >= golden then "gold"
			elseif pick < 0.16 then "line"
			elseif pick < 0.42 then "snake"
			elseif pick < 0.66 then "gate"
			elseif phase >= M.BEAMS and pick > 0.76 then "beam"
			elseif pick < 0.86 then "hop"
			else "wall"
		if what == "line" then
			for i = 0, 4 do
				put(i * 0.5, lane, "paw")
			end
			if bar > 1 then
				put(1 + rand(), side, "snow")
			end
			long = 3
		elseif what == "snake" then
			for i = 0, 2 do
				put(i * 0.5, lane, "paw")
			end
			local late = if phase == 0 and bar == 2 then 0.6 else 0 -- первый поворот в игре: подсказку надо успеть прочесть
			for i = 0, 2 do
				put(2 + late + i * 0.5, side, "paw")
			end
			if bar > 2 then
				put(2.5, lane, "snow")
			end
			lane, long = side, 4 + late
		elseif what == "gate" then
			put(0, lane, "paw")
			for i = 0, 3 do
				put(1 + i * 0.5, side, "paw")
			end
			put(1.75, lane, "snow")
			put(1.75, other, "snow")
			lane = side
		elseif what == "hop" or what == "wall" or what == "beam" then
			put(0, lane, "paw")
			put(0.5, lane, "paw")
			for i = -1, 1 do
				put(1.6 + i * 0.3, lane, "paw", true)
			end
			if what == "beam" then
				put(1.6, math.min(lane, side), "snow", false, 1)
				put(1.6, math.max(lane, side), "snow", false, 2)
			else
				put(1.6, lane, "snow")
			end
			if what == "wall" then
				put(1.6, side, "snow")
				put(1.6, other, "snow")
			end
			put(2.5, lane, "paw")
			put(3, lane, "paw")
			long = 4
		else -- золотая висит над комом в соседнем ряду: и ряд, и прыжок
			golden = math.huge
			put(0, lane, "paw")
			put(1.8, side, "gold", true)
			put(1.8, side, "snow")
			put(2.9, side, "paw")
			lane, long = side, 4
		end
		t += long * beat
		if t + 4 * beat > stop then
			break
		end
	end
	table.sort(out, function(a: Item, b: Item)
		return if a.at ~= b.at then a.at < b.at else a.lane * 2 + (if a.high then 1 else 0) < b.lane * 2 + (if b.high then 1 else 0)
	end)
	return out
end

function M.new(seed: number): Play
	return { seed = seed, t = 0, lane = 2, from = 2, turned = -9, jumped = -9, streak = 0, best = 0, gain = 0, phase = 0, items = M.phase(seed, 0), soon = M.phase(seed, 1), next = 1, late = {} }
end

function M.airborne(p: Play, t: number): boolean
	return t - p.jumped < M.AIR
end
-- Достаёт ли игрок до вещи прямо сейчас.
local function reach(p: Play, item: Item, t: number): boolean
	return p.lane == item.lane and (not item.high or M.airborne(p, t))
end

local function take(p: Play, item: Item, out: { Event })
	local before = M.mult(p.streak)
	p.streak += 1
	p.best = math.max(p.best, p.streak)
	local mult = M.mult(p.streak)
	local gain = (if item.kind == "gold" then M.GOLD else M.PAW) * mult
	p.gain += gain
	table.insert(out, { kind = item.kind, item = item, gain = gain, mult = mult, up = mult > before })
end

-- Время дошло до t: что собрано и обо что споткнулся.
function M.step(p: Play, t: number, out: { Event }): { Event }
	while true do
		local item = p.items[p.next]
		if not item then
			if t < (p.phase + 1) * M.PHASE then
				break
			end
			p.phase += 1
			p.items, p.soon, p.next = p.soon, M.phase(p.seed, p.phase + 1), 1
			continue
		end
		if item.at > t then
			break
		end
		p.next += 1
		if item.kind ~= "snow" then
			if reach(p, item, item.at) then
				take(p, item, out)
			else
				table.insert(p.late, item)
			end
		elseif p.lane == item.lane and not M.airborne(p, item.at) and item.at - p.turned > 0.08 then -- едва вбежал в ряд: ком ещё сбоку
			p.streak = 0
			table.insert(out, { kind = "hit", item = item, gain = 0, mult = 1, up = false })
		end
	end
	p.t = math.max(p.t, t)
	for i = #p.late, 1, -1 do
		if t - p.late[i].at > M.LATE then
			table.remove(p.late, i)
		end
	end
	return out
end

local function grab(p: Play, t: number, out: { Event })
	for i = #p.late, 1, -1 do
		if reach(p, p.late[i], t) then
			take(p, table.remove(p.late, i) :: Item, out)
		end
	end
end

-- Нажатие: -1 и 1 соседний ряд, 0 прыжок. false: сейчас нельзя.
function M.can(p: Play, t: number, move: number): boolean
	if move == 0 then
		return not M.airborne(p, t)
	end
	return t - p.turned >= M.TURN and p.lane + move >= 1 and p.lane + move <= 3
end
function M.move(p: Play, t: number, move: number, out: { Event }): boolean
	M.step(p, t, out)
	if not M.can(p, t, move) then
		return false
	end
	if move == 0 then
		p.jumped = t
	else
		p.from, p.lane, p.turned = p.lane, p.lane + move, t
	end
	grab(p, t, out)
	return true
end

---------------------------------------------------------------------------
-- Посылка серверу: до какой миллисекунды досчитано, потом нажатия по 5 байт: миллисекунда и само нажатие
---------------------------------------------------------------------------
M.MOST = 60 -- нажатий в одной посылке
M.EVERY = 1.5 -- раз в сколько секунд она уходит

function M.pack(upto: number, moves: { { number } }): buffer
	local b = buffer.create(4 + #moves * 5)
	buffer.writeu32(b, 0, upto)
	for i, m in moves do
		buffer.writeu32(b, i * 5 - 1, m[1])
		buffer.writei8(b, i * 5 + 3, m[2])
	end
	return b
end

function M.valid(b: any): boolean
	return type(b) == "buffer" and buffer.len(b) >= 4 and (buffer.len(b) - 4) % 5 == 0 and buffer.len(b) <= 4 + M.MOST * 5
end

-- Проигрывает посылку. limit: дальше этой секунды время уйти не могло. nil: посылка врёт. Иначе прибавка в секундах прироста.
function M.replay(p: Play, b: buffer, limit: number): number?
	local upto = buffer.readu32(b, 0) / 1000
	if upto > limit then
		return nil
	elseif upto <= p.t then
		return 0 -- та же посылка второй раз: ответ на первую не дошёл
	end
	local before, out = p.gain, {}
	for at = 4, buffer.len(b) - 5, 5 do
		local t, move = buffer.readu32(b, at) / 1000, buffer.readi8(b, at + 4)
		if t < p.t or t > upto or move < -1 or move > 1 then
			return nil
		end
		M.move(p, t, move, out)
	end
	M.step(p, upto, out)
	return p.gain - before
end

return M
