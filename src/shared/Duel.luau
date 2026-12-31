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
	REAL = 2000, -- столько должен проехать победитель, чтобы гонку оплатили: новичок проезжает, а выйти сразу после старта не выйдет
	LONG = 32, -- или столько секунд она шла
	PASS = 60, -- на столько надо проехать дальше пойманного, чтобы гонка кончилась сразу: на экране это ровно мимо его саней
	HOUR = 3600,
	COOL = { 60, 180, 600 }, -- отказал или не ответил: через сколько его можно звать снова, с каждым разом дольше
	PAL = 10, -- друг промолчал на зов в сани: мог не заметить карточку, позвать снова можно почти сразу
	BACK = { 15, 60, 180 }, -- отозвал вызов сам: первый раз сразу, дальше через столько
	SLED = "sled_husky", -- сани обоих
	TEAM = "storm_wolf:normal:1,storm_wolf:normal:1", -- и упряжка обоих, в записи Party.parse: два невысоких волка, под балкой проходят не пригибаясь
}

-- Сани и звери у обоих одни и те же. Прокачка, свои питомцы и мир на езду не действуют.
D.STATS = { speed = 0, force = 122, cruise = 78, shields = 0, magnet = 6, nitro = 2.4, basket = 0, coins = 0 } :: Balance.RunStats

-- Скорость зарабатывается серией. Каждый чистый ряд это +1, ряд в последний миг +3. Полная серия даёт GAIN сверху, авария возвращает к нулю.
D.FULL, D.GAIN = 40, 0.45
D.SHARP = 0.38 -- последний миг: увернулся не раньше, чем за столько секунд до ряда
D.BURST = { nitro = 1.3, boost = 1.18, slow = 0.4 } -- во сколько раз быстрее рывок и коврик, и насколько медленнее после удара
D.CHARGE = { clean = 0.015, sharp = 0.11 } -- сколько рывка копит ряд
function D.speed(s: Sim.State): number
	local base = D.STATS.cruise * (1 + D.GAIN * math.min(1, s.combo / D.FULL))
	return base * (if s.slow > 0 then D.BURST.slow elseif s.nitro > 0 then D.BURST.nitro elseif s.boost > 0 then D.BURST.boost else 1)
end

-- Хранитель разгоняется вместе с гонкой. Чистая езда от него уходит, частые аварии он не прощает.
function D.pace(t: number): number
	return (90 + 23 * math.min(1, t / 45)) * math.min(1, t / 3)
end

-- Трасса гонки: шесть участков, каждый следующий труднее. Участок набран из связок в случайном порядке: наизусть трассу не выучить, а умение переносится.
-- from: откуда участок, gap: шаг между рядами в начале и в конце, studs. ramp: участок открывает трамплин.
type Leg = { id: string, from: number, gap: { number }, ramp: boolean? }
export type Row = { d: number, kind: string, items: { Track.Item } } -- kind: turn, jump, duck, move, ramp
export type Course = { rows: { Row }, chunks: { [number]: { Track.Item } } }
D.LEGS = {
	{ id = "start", from = 230, gap = { 116, 100 } },
	{ id = "slalom", from = 800, gap = { 90, 76 } },
	{ id = "gates", from = 1700, gap = { 80, 69 }, ramp = true },
	{ id = "combo", from = 2700, gap = { 73, 62 } },
	{ id = "moving", from = 3700, gap = { 71, 60 }, ramp = true },
	{ id = "last", from = 4700, gap = { 60, 48 }, ramp = true },
} :: { Leg }
D.END = 9600 -- дальше за минуту не уехать
-- Связки. Буква это ряд: L C R открытая полоса (остальные две закрыты), l c r закрытая полоса, a полоса, по которой ехали, b соседняя от неё, z дальняя,
-- J стена через всю дорогу (прыжок), D балка (пригнуться), M каток поперёк, W два катка навстречу, + коврик ускорения перед закрытой полосой.
local PLAY: { [string]: { string } } = {
	start = { "a", "ab", "J", "D", "a+" },
	slalom = { "LCRC", "RCLC", "CLCR", "CRCL", "LCRCL", "RCLCR" },
	gates = { "LRC", "RLC", "LR", "RL", "CLR+", "CRL+", "LCR+", "a+LR", "a+RL" },
	combo = { "JD", "DJ", "LDR", "RDL", "CJL", "CJR", "JLD", "JRD", "DCJ", "JDJ", "LJR", "RJL" },
	moving = { "MC", "ML", "MR", "WD", "WJ", "MMC", "WLR", "WRL", "MDM" },
	last = { "LRL", "RLR", "JDJ", "DJD", "MJ", "WDL", "WDR", "LRJ", "RLJ", "JDC", "CLRD", "CRLD", "LJDR", "RJDL", "a+LR", "a+RL" },
}
local HALF, LANE = Balance.TRACK_HALF, Balance.LANE
local SIDE: { [string]: number } = { L = -1, C = 0, R = 1 }

local function lay(seed: number): Course
	local rand = Track.rng(seed * 31 + 77)
	rand()
	local course: Course = { rows = {}, chunks = {} }
	local count: { [number]: number } = {}
	local function add(row: Row?, kind: string, d: number, x: number, r: number, h: number, y: number, model: string?): Track.Item
		local index = math.floor(d / Track.CHUNK)
		local n = (count[index] or 0) + 1
		count[index] = n
		local item: Track.Item = { kind = kind, d = d, x = x, r = r, h = h, y = y, model = model, zone = 1, id = index * 1000 + n }
		course.chunks[index] = course.chunks[index] or {}
		table.insert(course.chunks[index], item)
		if row then
			table.insert(row.items, item)
		end
		return item
	end
	local function row(d: number, kind: string): Row
		local new = { d = d, kind = kind, items = {} }
		table.insert(course.rows, new)
		return new
	end
	local jumped = false -- прошлый ряд прыжком: второй сразу за ним не ставим, между ними надо успеть сесть
	local d, open = D.LEGS[1].from, 0 -- open: полоса, по которой прошли прошлый ряд
	local function shut(now: Row, lane: number)
		add(now, "block", d, lane * LANE, Track.WIDE, 7, 0, if rand() < 0.5 then "o1" else "o2")
	end
	for number, leg in D.LEGS do
		local stop = if D.LEGS[number + 1] then D.LEGS[number + 1].from else D.END
		if leg.ramp then
			-- Трамплин через пропасть. Край пропасти совпадает со стыком плит, и вся она лежит в одном куске.
			d = math.ceil((d + 4) / 20) * 20 + 2
			while d % Track.CHUNK > 142 do
				d += 20
			end
			add(row(d, "ramp"), "ramp", d, 0, HALF, 99, 0)
			add(nil, "gap", d + 18, 0, HALF, 4, 0).move = 40
			d += 178
			jumped = true -- после посадки на прыжок тоже нужно место
		end
		local bag: { string } = {}
		while d < stop do
			if #bag == 0 then -- каждая связка участка выходит один раз, потом колода тасуется снова
				bag = table.clone(PLAY[leg.id])
				for i = #bag, 2, -1 do
					local j = 1 + math.floor(rand() * i)
					bag[i], bag[j] = bag[j], bag[i]
				end
			end
			local play = table.remove(bag) :: string
			local mirror = if rand() < 0.5 then -1 else 1
			for i = 1, #play do
				local sign = string.sub(play, i, i)
				if sign == "+" then
					continue
				end
				local u = math.clamp((d - leg.from) / (stop - leg.from), 0, 1)
				local gap = leg.gap[1] + (leg.gap[2] - leg.gap[1]) * u
				if sign == "J" and jumped then
					d += gap * 0.4
				end
				jumped = sign == "J"
				if sign == "J" then
					local now = row(d, "jump")
					for lane = -1, 1 do
						shut(now, lane)
					end
				elseif sign == "D" then
					add(row(d, "duck"), "bar", d, 0, HALF, 99, 0, "beam")
				elseif sign == "M" or sign == "W" then
					local now, phase = row(d, "move"), rand() * 6.28
					for k = 0, if sign == "W" then 1 else 0 do
						local item = add(now, "roller", d, 0, 5, 7, 0, "r")
						item.move, item.phase = HALF - 8, phase + k * math.pi
					end
				elseif sign == "a" then
					-- Одна полоса закрыта, и это та, по которой едут.
					shut(row(d, "turn"), open)
					if string.sub(play, i + 1, i + 1) == "+" then
						add(nil, "boost", d - 40, open * LANE, 6, 2, 0)
					end
					open = if open ~= 0 then 0 else mirror
				else
					local free = (if sign == "b" then -open else SIDE[sign]) * mirror
					local now = row(d, "turn")
					for lane = -1, 1 do
						if lane ~= free then
							shut(now, lane)
						end
					end
					if number < 3 then -- на первых участках проход показывают монеты
						for k = -1, 1 do
							add(nil, "coin", d + k * 11, free * LANE, 1.4, 99, 2.2)
						end
					end
					if string.sub(play, i + 1, i + 1) == "+" then
						add(nil, "boost", d - 40, open * LANE, 6, 2, 0) -- на коврик заезжают с прежней полосы и уходят с неё в последний миг
					end
					gap *= 1 + 0.12 * math.max(0, math.abs(free - open) - 1) -- через всю дорогу чуть дальше
					open = free
				end
				d += gap * (0.95 + rand() * 0.1)
			end
		end
	end
	return course
end

-- Трасса по числу. Последние держатся готовыми: на сервере разом идёт несколько гонок.
local ready: { [number]: Course }, queue: { number } = {}, {}
function D.course(seed: number): Course
	local course = ready[seed]
	if not course then
		course = lay(seed)
		ready[seed] = course
		table.insert(queue, seed)
		if #queue > 12 then
			ready[table.remove(queue, 1) :: number] = nil
		end
	end
	return course
end
-- Вещи куска, каждый раз новые: у каждого гонщика свои.
function D.chunk(seed: number, index: number): { Track.Item }
	local items = {}
	for i, item in D.course(seed).chunks[index] or {} do
		items[i] = table.clone(item)
	end
	return items
end

-- Счёт серии: прошёл ряд чисто или увернулся в последний миг. Правило одно на поворот, прыжок и балку: чем позже, тем выгоднее.
local function after(s: Sim.State, events: { Sim.Event })
	local craft = s.craft
	for _, e in events do
		if e.kind == "jump" then
			craft.jump = s.t
		elseif e.kind == "duck" then
			craft.duck = s.t
		elseif e.kind == "crash" then
			craft.bad = craft.at
			local row = craft.rows[craft.at]
			if row then
				craft.hurt[row.kind] = (craft.hurt[row.kind] or 0) + 1
			end
		elseif e.kind == "nitro" and s.fly then
			s.nitro *= 1.5 -- рывок в полёте с трамплина длится дольше
		end
	end
	local now: Row? = craft.rows[craft.at]
	if not now or s.d < now.d + 4.5 then
		return
	end
	local at = s.t - (s.d - now.d) / math.max(s.v, 1) -- когда поравнялся с рядом
	craft.at += 1
	if craft.bad == craft.at - 1 then
		return
	end
	local late = false
	if now.kind == "duck" then
		late = at - craft.duck < D.SHARP
	elseif now.kind == "ramp" then
		late = at - craft.jump < D.SHARP
	else
		local function blocks(x: number): boolean
			for _, item in now.items do
				if math.abs(Sim.itemX(item, at) - x) < item.r + 2.2 then
					return true
				end
			end
			return false
		end
		late = s.y > 1 and at - craft.jump < D.SHARP and blocks(s.x) or at - s.leftAt < D.SHARP and blocks(s.left)
	end
	s.combo += if late then 3 else 1
	s.topCombo = math.max(s.topCombo, s.combo)
	s.energy = math.min(1, s.energy + (if late then D.CHARGE.sharp else D.CHARGE.clean))
	if late then
		s.nearCount += 1
	end
	table.insert(events, { kind = if late then "sharp" else "clean", value = s.combo })
end

function D.race(): Sim.Race
	return { time = D.TIME, chunk = D.chunk, pace = D.pace, speed = D.speed, after = after }
end

-- Для листа итога: сколько ударов, лучшая серия и на чём бился чаще всего.
function D.score(s: Sim.State): { hits: number, top: number, worst: string? }
	local worst: string?, most = nil, 1 -- один удар ещё не привычка
	for kind, n in s.craft.hurt do
		if n > most or n == most and worst and kind < worst then
			worst, most = kind, n
		end
	end
	return { hits = s.crashes, top = s.topCombo, worst = worst }
end

-- Состояние гонщика. world: мир его дорожки, на езду не влияет.
function D.new(seed: number, world: number): Sim.State
	local s = Sim.new(seed, D.STATS)
	s.race, s.home, s.zone, s.energy = D.race(), world, world, 0
	s.craft = { rows = D.course(seed).rows, at = 1, jump = -9, duck = -9, bad = 0, hurt = {} }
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
