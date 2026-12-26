-- Уроки: дорожка на каждом виде препятствия проводит без удара, первый удар прощён, второй нет, соседей рядом нет, гость видит то же самое.
local Balance, Sim, Track, Zones, Lesson, Tape = require("Balance"), require("Sim"), require("Track"), require("Zones"), require("Lesson"), require("Tape")
local ALL = Lesson.left({}, {})
local BAD = { crash = true, soft = true, vine = true, giant_hit = true, giant_soft = true, shield = true }
local function stats(zone, k)
	local out = Balance.runStats(1, {}, Balance.sledList[1])
	out.cruise, out.shields, out.force = Balance.paceAt(Zones.list[zone].start + 3000) * (k or 1), 0, 1e4
	return out
end
local function items(s, l)
	return Lesson.items(l, function(i) return Sim.chunk(s, i) end)
end
-- Едет мир и слушается дорожки. obey: доля уроков, на которых слушается. Возвращает, сколько раз пройден и задет каждый урок.
local ran, hurt, where = {}, {}, {}
local function ride(zone, seed, k, obey, learn, side)
	local s = Sim.new(seed, stats(zone, k), false, { 1, 2, 3, 4, 5, 6, 7, 8 }, zone, nil, false, learn)
	local stop = if Zones.list[zone + 1] then Zones.list[zone + 1].start - 200 else Zones.list[zone].start + 14000
	local log, l, route = {}, nil, nil
	for tick = 1, 60 * 260 do
		s.lead = 90
		local input = { steer = 0, jump = false, duck = false, nitro = false }
		if s.lesson and s.lesson ~= l then
			l, route = s.lesson, nil
			table.insert(log, { l = l, d = s.d, v = s.v, items = items(s, l) })
		elseif not s.lesson then l, route = nil, nil
			if tick % 40 == 0 and side then input.steer = side(tick) end
		end
		if l and obey then
			-- Делает то, что показано: первый шаг, до которого доехал.
			route = route or Lesson.guide(l, log[#log].items, s, nil)
			local step = route.steps[1]
			if step and s.d + s.v / 60 >= step.d then
				if step.act == "jump" then input.jump = true elseif step.act == "duck" then input.duck = true elseif step.lane and step.act ~= "pull" and step.act ~= "warp" then input.steer = step.lane - s.lane end
			end
		end
		for _, e in Sim.step(s, 1 / 60, input) do
			if BAD[e.kind] and l and (not e.item or e.item.d > l.from - 8 and e.item.d < l.to + 8) then
				table.insert(log[#log], e.kind)
				if obey then print("ПЛОХО", l.id, e.kind, zone, seed, k, `d {math.floor(s.d)} x {math.floor(s.x)} y {math.floor(s.y)} v {math.floor(s.v)} воздух {s.air}`, s.giant and s.giant.shape, s.giant and s.giant.t) end
				hurt[l.id] = (hurt[l.id] or 0) + 1 where[l.id] = where[l.id] or `мир {zone} зерно {seed} ход {k} d {math.floor(s.d)} урок с {math.floor(l.from)} {e.kind}`
			end
		end
		if l and route and l == s.lesson then route = Lesson.guide(l, log[#log].items, s, route) end
		s.slow = 0
		if s.d > stop then break end
	end
	for _, one in log do ran[one.l.id] = (ran[one.l.id] or 0) + 1 end
	return s, log
end
local shows = 0
for zone = 1, #Zones.list do for seed = 1, 8 do for _, k in { 0.8, 1, 1.25 } do
	local rand = Track.rng(seed)
	local s, log = ride(zone, seed * 131 + zone, k, true, ALL, function() return math.floor(rand() * 3) - 1 end)
	shows += #log
	for _, one in log do
		if one.l.id ~= "giant" and one.l.from - one.d < 1.9 * one.v then local t = {} for _, o in log do table.insert(t, `{o.l.id} {math.floor(o.d)}: {math.floor(o.l.from)}..{math.floor(o.l.to)} ход {math.floor(o.v)}`) end print("поздно", one.l.id, zone, seed, k, table.concat(t, ", ")) end
		-- Урок стоит один.
		if one.l.id ~= "giant" and one.l.id ~= "hill" then
			local pace = Balance.paceAt(one.l.from)
			for i = math.max(0, (one.l.from - 500) // 200), (one.l.to + 200) // 200 do for _, it in Track.chunk(s.seed, i) do
				if it.d > one.l.from - pace * 2.7 and it.d < one.l.to + pace * 0.8 and (it.d < one.l.from - 8 or it.d > one.l.to + 8) then
					assert(s.taken[it.id] or it.kind == "coin" or it.kind == "egg" or it.kind == "power" or it.kind == "boost" or it.kind == "ramp" or it.kind == "gap", `рядом с {one.l.id} стоит {it.kind}`)
				end
			end end
		end
	end
	for id, n in s.learned do assert(n <= Lesson.SHOWS and (s.learn[id] == nil) == (n == Lesson.SHOWS), id) end
end end end
local fail = false
for _, id in Lesson.IDS do print(id, "показан", ran[id] or 0, "задет", hurt[id] or 0, where[id] or "") fail = fail or not ran[id] or hurt[id] ~= nil end
print("уроков", shows)
assert(not fail, "дорожка врёт или вид не встретился")

-- Не слушается и никуда не рулит: первый удар по виду прощён (щит, ход и серия целы), второй уже нет, после двух показов урока нет (проезд неуязвимым показом не считается).
local free, paid = 0, 0
for zone = 1, #Zones.list do for seed = 1, 8 do
	local st = stats(zone, 1) st.shields = 1e6
	local s = Sim.new(seed * 77 + zone, st, false, { 1, 2, 3, 4, 5, 6, 7, 8 }, zone, nil, false, ALL)
	local shown = {}
	for tick = 1, 60 * 130 do
		s.lead = 90
		local l, shields, slow, combo = s.lesson, s.shields, s.slow, s.combo
		for _, e in Sim.step(s, 1 / 60, { steer = 0, jump = false, duck = false, nitro = false }) do
			local mine = e.item and l and e.item.d > l.from - 8 and e.item.d < l.to + 8
			if e.kind == "lesson" then assert(not shown[s.lesson.id .. "?"], "выученное показали снова") end
			if e.kind == "learned" then shown[l.id .. "?"] = true end
			if e.kind == "soft" or e.kind == "giant_soft" then
				local key = l.id .. "!" assert(not shown[key] or shown[key] == l, `{l.id} прощён дважды`) shown[key] = l -- на одном показе ударов может быть несколько
				assert(l and l.first and s.shields == shields and s.slow <= slow and s.combo >= combo, `прощённый удар что-то отнял: {l and l.id}`) free += 1
			elseif e.kind == "shield" and mine then assert(not l.first, `первый удар {l.id} не прощён`) paid += 1
			elseif e.kind == "vine" and mine then assert(s.mild == l.first, "лоза") end
		end
		if s.done then break end
	end
end end
print("прощено", free, "не прощено на втором показе", paid) assert(free > 100 and paid > 50)

-- Каюр новичок. Лента и время те же, что без уроков: ни один кадр не растянут, у пассажира тот же заезд до бита.
local softs, frames = 0, 0
for n = 1, 24 do
	local rand = Track.rng(n * 919)
	local zone = 1 + n % 8
	local st = stats(zone, 0.8 + rand() * 0.4) st.shields = 2
	local function new(learn) return Sim.new(n * 91, st, false, {}, zone, nil, false, learn) end
	local a, plain, b = new(ALL), new(nil), new(ALL)
	local reel, plainReel, clock = Tape.new(), Tape.new(), 0
	while clock < 60 and not a.caught and not a.done and not plain.caught and not plain.done do
		clock += 1 / 60
		a.lead, plain.lead = 90, 90
		local function input() return { steer = 0, jump = false, nitro = false } end
		local turn = if rand() < 0.02 then math.floor(rand() * 3) - 1 else 0
		local ia, ip = input(), input() ia.steer, ip.steer = turn, turn
		local dt, eaten = Tape.write(reel, 1 / 60, 1 / 60, ia)
		local dt2, eaten2 = Tape.write(plainReel, 1 / 60, 1 / 60, ip)
		assert(dt == dt2, "урок растянул кадр")
		Tape.ride(a, dt, eaten, function(_, list) for _, e in list do if e.kind == "soft" then softs += 1 end end end)
		Tape.ride(plain, dt2, eaten2)
		assert(math.abs(a.t - plain.t) < 1e-9, "время заезда разошлось с заездом без уроков")
		frames += 1
		-- Сервер и пассажир проигрывают ту же ленту.
		if Tape.full(reel, true) or clock >= 60 or a.caught or a.done or plain.caught or plain.done then
			local _, buf = Tape.cut(reel, a)
			local _, other = Tape.cut(plainReel, plain)
			assert(Tape.frames(buf) == Tape.frames(other), "лента другой длины")
			for i = 0, Tape.frames(buf) - 1 do local d2, input2 = Tape.read(buf, i) b.lead = 90 Tape.ride(b, d2, input2) end
			assert(b.d == a.d and b.x == a.x and b.shields == a.shields and b.coins == a.coins, "пассажир видит другой заезд")
		end
	end
	for id, k in a.learned do assert(b.learned[id] == k) end
end
print("пара: кадров", frames, "прощённых ударов", softs) assert(softs > 5)
print("ГОТОВО")
