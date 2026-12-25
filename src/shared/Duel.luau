--!strict
-- Гонка вдвоём: правила, общие для клиента, сервера и проверок. Едут рядом 60 секунд, кто дальше, тот и победил.
-- Сани, упряжка и препятствия у обоих одинаковые, решает только езда. Мир у каждого свой, но это лишь вид.
local Balance = require(script.Parent.Balance)
local Zones = require(script.Parent.Zones)
local Track = require(script.Parent.Track)
local Sim = require(script.Parent.Sim)

local D = {
	TIME = 60, -- сколько едут
	ANSWER = 15, -- сколько вызов ждёт ответа
	READY = 14, -- сколько ждём, пока оба построят трассу
	LEAD_IN = 6.4, -- от готовности обоих до «вперёд»: выезд к линии, переглядки, отсчёт
	COUNT = 3, -- отсчёт: 3, 2, 1
	GRACE = 6, -- столько после конца сервер ждёт опоздавшую ленту
	PIECE = 0.12, -- раз в сколько секунд кусок ленты уходит сопернику: он видит нас с этим опозданием и ещё с сетью
	PRIZE = 200, -- монет победителю, помноженных на монету его мира
	SHARE = 0.25, -- доля проигравшего
	PAID = 3, -- столько раз в час за одного и того же соперника платят
	PAID_ALL = 12, -- и столько за всех вместе
	REAL = 2500, -- столько должен проехать победитель, чтобы гонку оплатили: новичок проезжает, а выйти сразу после старта не выйдет
	LONG = 20, -- или столько секунд она шла
	PASS = 60, -- на столько надо проехать дальше пойманного, чтобы гонка кончилась сразу: на экране это ровно мимо его саней
	HOUR = 3600,
	COOL = { 60, 180, 600 }, -- отказал или не ответил: через сколько его можно звать снова, с каждым разом дольше
	BACK = { 15, 60, 180 }, -- отозвал вызов сам: первый раз сразу, дальше через столько
	SLED = "sled_husky",
}

-- Упряжка средней силы: сани новичка на ней летят, а у сильного игрока преимущества нет.
D.STATS = { speed = 0, force = 122, cruise = 78, shields = 0, magnet = 6, nitro = 2.2, basket = 0, coins = 0 } :: Balance.RunStats

-- Хранитель разгоняется вместе с гонкой. Чистая езда от него уходит, две аварии подряд он не прощает.
function D.pace(t: number): number
	return (96 + 14 * math.min(1, t / 45)) * math.min(1, t / 3)
end

local HALF, LANE = Balance.TRACK_HALF, Balance.LANE
-- Трасса гонки. Ряды идут ровнее, чем в заезде, и к концу чаще. zone у всех вещей первая: вид выбирает тот, кто рисует.
function D.chunk(seed: number, index: number): { Track.Item }
	local items: { Track.Item } = {}
	if index < 1 then
		return items -- разгон: пусто, сани ещё не набрали скорость
	end
	local from = index * Track.CHUNK
	local rand = Track.rng(seed * 31 + index * 7919)
	rand()
	local n = 0
	local function add(kind: string, d: number, x: number, r: number, h: number, y: number, model: string?): Track.Item
		n += 1
		local item: Track.Item = { kind = kind, d = d, x = x, r = r, h = h, y = y, model = model, zone = 1, id = index * 1000 + n }
		table.insert(items, item)
		return item
	end
	local function coins(d: number, x: number, count: number, x2: number?, arc: number?)
		for i = 0, count - 1 do
			local t = if count > 1 then i / (count - 1) else 0
			if d + i * 11 < from + Track.CHUNK then
				add("coin", d + i * 11, x + ((x2 or x) - x) * t, 1.4, 99, 2.2 + (if arc then math.sin(t * math.pi) * arc else 0))
			end
		end
	end
	local function look(): string
		return if rand() < 0.5 then "o1" else "o2"
	end
	if index % 5 == 4 then
		-- Трамплин через пропасть, перед ним и после чисто.
		local d = from + 62
		add("ramp", d, 0, HALF, 99, 0)
		add("gap", d + 18, 0, HALF, 4, 0).move = 40
		coins(d + 12, 0, 5, 0, 14)
		return items
	end
	-- Два ряда в куске. Гонка длится около двадцати пяти кусков.
	local late = math.min(1, index / 24)
	local gift = if index % 4 == 2 then (if index % 8 == 2 then "rage" else "shield") else nil
	local way: number? = nil
	for row = 0, 1 do
		local d = from + 34 + row * (104 - 8 * late) + rand() * 10
		local roll = rand()
		if gift and row == 1 then
			-- Подарок сбоку от одиночного препятствия: за ним надо свернуть.
			local side = if rand() < 0.5 then -1 else 1
			add("block", d, 0, Track.WIDE, 7, 0, look())
			add("power", d + 6, side * LANE, 3.4, 99, 3, gift)
		elseif roll < 0.3 then
			local lane = math.floor(rand() * 3) - 1
			add("block", d, lane * LANE, Track.WIDE, 7, 0, look())
			coins(d - 22, (if lane == 0 then (if rand() < 0.5 then -1 else 1) else 0) * LANE, 4)
		elseif roll < 0.62 then
			-- Стена с проходом. В одном куске проходы на соседних полосах.
			local free = math.floor(rand() * 3) - 1
			free = if way then math.clamp(free, way - 1, way + 1) else free
			way = free
			for lane = -1, 1 do
				if lane ~= free then
					add("block", d, lane * LANE, Track.WIDE, 7, 0, look())
				end
			end
			coins(d - 11, free * LANE, 3)
		elseif roll < 0.78 then
			local item = add("roller", d, 0, 5, 7, 0, "r")
			item.move, item.phase = HALF - 8, rand() * 6.28
		else
			-- Коврик ускорения рядом с препятствием: быстрее, но впритирку.
			local side = if rand() < 0.5 then -1 else 1
			add("block", d + 10, 0, Track.WIDE, 7, 0, look())
			add("boost", d - 14, side * LANE, 6, 2, 0)
		end
	end
	return items
end

function D.race(): Sim.Race
	return { time = D.TIME, chunk = D.chunk, pace = D.pace }
end

-- Состояние гонщика. world: мир его дорожки, на езду не влияет.
function D.new(seed: number, world: number): Sim.State
	local s = Sim.new(seed, D.STATS)
	s.race, s.home, s.zone = D.race(), world, world
	return s
end

-- Кто дальше, считая целыми метрами: 1 первый, 2 второй, 0 ничья.
function D.outcome(a: number, b: number): number
	local x, y = math.floor(a), math.floor(b)
	return if x > y then 1 elseif y > x then 2 else 0
end

-- Кадр длился real секунд, а сани отстали от часов гонки на late: какими кусками проехать. Замерший телефон времени гонки не отнимает:
-- до секунды проезжается сразу, остальное нагоняется, но не быстрее чем в 1,3 раза.
function D.pieces(real: number, late: number): { number }
	local step = math.min(real, 1)
	local behind = late - step - 0.05
	if behind > 0 then
		step += math.min(behind, step * math.min(0.3, behind))
	end
	local out = {}
	while step > 1e-6 do
		local long = math.min(step, 0.0999)
		table.insert(out, long)
		step -= long
	end
	return out
end

-- Соперник пойман на месте d: докуда доехать второму, чтобы гонка кончилась победой. Меньше REAL не бывает: за неё ещё и платят.
function D.goal(d: number): number
	return math.max(d + D.PASS, D.REAL)
end

-- Монеты за гонку: свой мир решает и за победу, и за поражение. При ничьей оба получают половину награды победителя.
function D.prize(world: number, result: "won" | "lost" | "draw"): number
	local full = D.PRIZE * Zones.list[world].coin
	return math.floor(if result == "won" then full elseif result == "draw" then full / 2 else full * D.SHARE)
end

-- Сколько платных гонок было за последний час: с этим соперником и со всеми. Старые записи убирает.
function D.recent(log: { [string]: { number } }, rival: string, now: number): (number, number)
	local all = 0
	for id, list in log do
		for i = #list, 1, -1 do
			if now - list[i] >= D.HOUR or list[i] > now + 60 then
				table.remove(list, i)
			end
		end
		all += #list
		if #list == 0 then
			log[id] = nil
		end
	end
	return if log[rival] then #log[rival] else 0, all
end

return D
