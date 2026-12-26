-- Правила гонки вдвоём: трасса проходима, одинакова в разных мирах, результат растёт с навыком, равные делят победы пополам, лента играется одинаково.
local Duel, Sim, Tape, Track, Balance = require("Duel"), require("Sim"), require("Tape"), require("Track"), require("Balance")
local Racer = require("Racer")(Sim)
local fails = 0
local function check(name, ok, extra) if not ok then fails += 1 end print((if ok then "ok   " else "FAIL ") .. name .. (if extra then " | " .. tostring(extra) else "")) end

-- Заезд ездока с данной реакцией. salt: другой человек с тем же умением. world: мир дорожки, reel: писать ленту с частотой fps.
local function drive(seed, react, err, salt, world, fps)
	local s, rand = Duel.new(seed, world or 1), Track.rng(seed * 13 + salt * 7919 + 5)
	rand()
	local bot, parts, reel = Racer.new(react, err, rand), {}, fps and Tape.new()
	while not s.caught and not s.done do
		local input = Racer.input(bot, s)
		if not reel then Sim.step(s, 1 / 60, input) continue end
		local dt, eaten = Tape.write(reel, 1 / fps, 1 / fps, input)
		Tape.ride(s, dt, eaten)
		if reel.age >= Duel.PIECE or s.caught or s.done then table.insert(parts, { Tape.cut(reel, s) }) end
	end
	return s, parts
end

-- Трасса. Безошибочный ездок на полной серии и с рывками проходит её без единого удара. Для катков у него три попытки: в проход между ними он целится на глаз.
local N = 200
do
	local stuck, close, fast, last, kinds = 0, 9, 0, 0, {}
	for n = 1, N do
		local clean = false
		for salt = 1, 3 do local s = drive(n * 77, 0, 0, salt) clean = clean or s.crashes == 0 last = math.max(last, s.d) if clean then break end end
		if not clean then stuck += 1 end
		local rows = Duel.course(n * 77).rows
		for i = 2, #rows do if rows[i].d < 7000 then close = math.min(close, (rows[i].d - rows[i - 1].d) / (78 * (1 + Duel.GAIN))) kinds[rows[i].kind] = true end end
	end
	check(`все {N} трасс проходимы без удара`, stuck == 0, stuck)
	check("между рядами всегда есть время на ответ", close >= 0.38, string.format("не меньше %.2f с на полной серии", close))
	check("трасса длиннее самой быстрой езды", last < Duel.END - 1500, `{math.floor(last)} из {Duel.END}`)
	check("есть повороты, прыжки, балки, катки и трамплины", kinds.turn and kinds.jump and kinds.duck and kinds.move and kinds.ramp)
	local a, b = Duel.course(5), Duel.course(6)
	local same = 0 for i = 1, 40 do if a.rows[i].kind == b.rows[i].kind then same += 1 end end
	check("другая гонка, другая трасса", same < 30, `{same} из 40 рядов совпали`)
	local x, y = Duel.chunk(5, 4), Duel.chunk(5, 4)
	check("вещи у каждого гонщика свои", x[1] ~= y[1] and x[1].d == y[1].d and x[1].id == y[1].id)
	local bad = 0
	for n = 1, N do local pits = {} for index = 0, 47 do for _, it in Duel.chunk(n, index) do
		if it.d < index * 200 or it.d >= index * 200 + 200 then bad += 1 end
		if it.kind == "gap" then if it.d + 40 > index * 200 + 200 or it.d % 20 ~= 0 then bad += 1 end table.insert(pits, it.d) elseif it.kind == "power" then bad += 1 end
	end end for _, row in Duel.course(n).rows do for _, d in pits do if row.kind ~= "ramp" and row.d > d - 10 and row.d < d + 100 then bad += 1 end end end end
	check("пропасти стоят по плитам, посадка свободна, щитов и подарков нет", bad == 0, bad)
end

-- Навык. Каждая сила едет одни и те же трассы двумя разными людьми.
local WHO = { { "0,60 с", 0.60, 0.25 }, { "0,45 с", 0.45, 0.10 }, { "0,30 с", 0.30, 0.05 }, { "0,20 с", 0.20, 0.025 }, { "0,12 с", 0.12, 0.012 } }
local all, mean, worst, half, hurt = {}, {}, {}, {}, {}
for i, w in WHO do
	local ways, sum, caught, hits, clean, near, low, middle = { {}, {} }, 0, 0, 0, 0, 0, 1e9, 0
	for copy = 1, 2 do for n = 1, N do
		local s = drive(n * 101, w[2], w[3], i * 10 + copy)
		ways[copy][n] = s.d
		sum += s.d caught += if s.caught then 1 else 0 hits += s.crashes clean += if s.crashes == 0 then 1 else 0 near += s.nearCount low = math.min(low, s.d) middle += if s.t >= Duel.TIME / 2 then 1 else 0
	end end
	all[i], mean[i], worst[i], half[i], hurt[i] = ways, sum / N / 2, low, middle / N / 2, hits / N / 2
	print(string.format("     реакция %s: в среднем %d, хуже всех %d | поймали %d%%, до середины доехали %d%% | аварий %.1f, без аварий %d%% | в последний миг %.1f", w[1], mean[i], low, caught * 50 / N, half[i] * 100, hurt[i], clean * 50 / N, near / N / 2))
end
local function beats(a, b) local w = 0 for n = 1, N do local o = Duel.outcome(a[n], b[n]) w += if o == 1 then 1 elseif o == 0 then 0.5 else 0 end return w / N end
for i = 2, #WHO do
	local up = (beats(all[i][1], all[i - 1][1]) + beats(all[i][2], all[i - 1][2])) / 2
	check(`{WHO[i][1]} обходит {WHO[i - 1][1]}`, up >= 0.8 and mean[i] > mean[i - 1] + 300, string.format("%d%% гонок", up * 100))
end
for i = 1, #WHO do local even = beats(all[i][1], all[i][2]) check(`равные по {WHO[i][1]} делят победы`, even > 0.38 and even < 0.62, string.format("%d%%", even * 100)) end
check("новичок доезжает до середины", half[2] >= 0.95, half[2])
check("и лучший едет не без ошибок", hurt[5] > 1, hurt[5])
local idle = 0
for n = 1, 60 do local s = Duel.new(n * 101, 1) while not s.caught and not s.done do Sim.step(s, 1 / 60, { steer = 0, jump = false, duck = false, nitro = false }) end idle = math.max(idle, s.d) end
do local paid, bold = 0, 0 for n = 1, N do if all[2][1][n] >= Duel.REAL then paid += 1 end if all[1][1][n] >= Duel.REAL then bold += 1 end end
	check("порог награды: новичок его проезжает, а кто не рулит, нет", paid >= N * 0.98 and bold >= N * 0.85 and idle < Duel.REAL * 0.8, `{paid} и {bold} из {N}, без руля не дальше {math.floor(idle)}`) end

-- Правила серии.
do
	local s = Duel.new(9, 1)
	local top = Duel.speed(s) s.combo = 1000 check("полная серия быстрее на GAIN", math.abs(Duel.speed(s) / top - 1 - Duel.GAIN) < 1e-6)
	-- Стена через всю дорогу: рывок сквозь неё не проносит, удар обнуляет серию.
	local crash, combo = false, nil
	s = Duel.new(9, 1)
	s.combo, s.nitro = 20, 60
	while not crash do for _, e in Sim.step(s, 1 / 60, { steer = 0, jump = false, duck = false, nitro = false }) do if e.kind == "crash" then crash, combo = true, s.combo end end s.nitro = 60 if s.t > 30 then break end end
	check("рывок сквозь стены не проносит, удар обнуляет серию", crash and combo == 0 and s.nitro >= 0)
	-- Один и тот же ряд рано и в последний миг.
	local got = {}
	for k, wait in { 0.9, 0.3 } do
		s = Duel.new(9, 1)
		local row = s.craft.rows[1]
		s.lane = 0
		while s.craft.at == 1 and s.t < 20 do
			local close = (row.d - s.d) / math.max(s.v, 1) < wait
			local steer = 0
			if row.kind == "turn" and close and s.lane == 0 then for _, side in { -1, 1 } do local open = true for _, it in row.items do if math.abs(it.x - side * 18) < 5 then open = false end end if open then steer = side end end end
			for _, e in Sim.step(s, 1 / 60, { steer = steer, jump = row.kind == "jump" and close, duck = row.kind == "duck" and close, nitro = false }) do if e.kind == "sharp" or e.kind == "clean" then got[k] = { e.kind, s.combo, s.energy } end end
		end
	end
	check("в последний миг выгоднее", got[1] and got[2] and got[1][1] == "clean" and got[1][2] == 1 and got[2][1] == "sharp" and got[2][2] == 3 and got[2][3] > got[1][3])
end
do local s, late = 0, 0 for _ = 1, 600 do for _, p in Duel.pieces(1 / 60, late + 1 / 60) do s += p end late = 0 end check("без замираний куски равны кадрам", math.abs(s - 10) < 1e-6, s) end
do local t, clock, top = 0, 0, 0 for i = 1, 60 * 20 do local real = if i % 600 == 100 then 3 elseif i % 120 == 0 then 0.7 else 1 / 60 clock += real local was = t for _, p in Duel.pieces(real, clock - t) do t += p assert(p < 0.1) end top = math.max(top, (t - was) / real) end
	check("после замираний время нагоняется не быстрее 1,3", clock - t < 0.25 and t <= clock + 1e-6 and top < 1.31, string.format("отстаёт %.2f, быстрее в %.2f", clock - t, top)) end
check("докуда ехать до победы", Duel.goal(3000) == 3000 + Duel.PASS and Duel.goal(500) == Duel.REAL)

-- Мир не влияет на езду, лента играется одинаково на любой частоте экрана.
local a, parts = drive(777, 0.2, 0.02, 1, 1, 144)
do local off = 0 for world = 2, 8 do local b = drive(777, 0.2, 0.02, 1, world, 144) if a.d ~= b.d or a.x ~= b.x or b.zone ~= world then off += 1 end end check("мир на езду не влияет", off == 0) end
do local s = Duel.new(3, 1) check("прокачки и питомцев в гонке нет: у всех одни числа", s.stats == Duel.STATS and s.shields == 0 and s.energy == 0) end
local copy = Duel.new(777, 8)
for _, p in parts do for i = 0, Tape.frames(p[2]) - 1 do local dt, input = Tape.read(p[2], i) Tape.ride(copy, dt, input) end end
check("сервер и соперник видят тот же заезд", copy.d == a.d and copy.x == a.x and copy.done == a.done, `{#parts} кусков`)
check("гонка длится 60 с", math.abs(a.t - Duel.TIME) < 0.05, a.t)
check("зверей, яиц и миров в гонке нет", #a.eggs == 0 and #a.got == 0 and a.zone == 1)

check("исход", Duel.outcome(100.9, 100.1) == 0 and Duel.outcome(101, 100.9) == 1 and Duel.outcome(5, 9) == 2)
check("награда", Duel.prize(1, "won") == 200 and Duel.prize(1, "lost") == 50 and Duel.prize(3, "won") == 5000 and Duel.prize(2, "draw") == 500)
local log = { ["7"] = { 100, 200, 3650 }, ["8"] = { 10 } }
check("час прошёл, запись ушла", (Duel.recent(log, "7", 3750)) == 2 and log["8"] == nil, #log["7"])
check("часы из будущего не держат", (Duel.recent({ ["7"] = { 1e9 } }, "7", 3750)) == 0)
do local same, all = Duel.recent({ ["1"] = { 5, 6 }, ["2"] = { 7 } }, "1", 10) check("за час со всеми вместе", same == 2 and all == 3) end
if fails > 0 then error(`провалов: {fails}`) end
print("всё хорошо")
