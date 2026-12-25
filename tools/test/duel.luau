-- Правила гонки вдвоём: трасса проходима, одинакова в разных мирах, хороший ездок не попадается, плохой попадается не сразу, лента играется одинаково.
local Duel, Sim, Tape, Track, Zones, Balance = require("Duel"), require("Sim"), require("Tape"), require("Track"), require("Zones"), require("Balance")
local fails = 0
local function check(name, ok, extra) if not ok then fails += 1 end print((if ok then "ok   " else "FAIL ") .. name .. (if extra then " | " .. tostring(extra) else "")) end
local HARD = { block = true, roller = true }

-- Проходимость: от ряда к ряду можно доехать рулём, без прыжка.
local HALF, stuck, near, crowd = Balance.TRACK_HALF - 3.2, 0, 1e9, 0
for seed = 1, 80 do
	local hard, soft = {}, {}
	for index = 0, 32 do for _, it in Duel.chunk(seed * 77, index) do table.insert(if HARD[it.kind] then hard else soft, it) end end
	table.sort(hard, function(a, b) return a.d < b.d end)
	local reach, last, i = {}, 0, 1
	for x = -23, 23 do reach[x] = true end
	while i <= #hard do
		local d, row = hard[i].d, {}
		while hard[i] and hard[i].d - d < 7 do table.insert(row, hard[i]) i += 1 end
		local v = 78 * 1.38 -- на рывке и ускорении выручает прыжок
		local can, nxt, any = math.floor(18 * math.max(0, ((d - last) / v - 0.2) / 0.3)), {}, false
		near = if last > 0 then math.min(near, d - last) else near
		for x = -18, 18, 18 do
			local open = true
			for _, it in row do if it.kind == "block" and math.abs(it.x - x) < it.r + 2.2 then open = false end end
			for y = math.max(-23, x - can), math.min(23, x + can) do if open and reach[y] then nxt[x] = true any = true end end
		end
		if not any then stuck += 1 for x = -23, 23 do nxt[x] = true end end
		reach, last = nxt, d
	end
	for _, s in soft do for _, h in hard do
		if s.kind ~= "coin" and s.kind ~= "ramp" and s.kind ~= "gap" and math.abs(h.d - s.d) < 9 and h.kind == "block" and math.abs(h.x - s.x) < h.r + s.r then crowd += 1 end
		if s.kind == "gap" and h.d > s.d - 24 and h.d < s.d + 70 then crowd += 1 end
	end end
end
check("каждый ряд проходим одним рулём", stuck == 0, `{stuck}, ряды не ближе {math.floor(near)}`)
check("вещи не лежат в препятствиях и пропастях", crowd == 0, crowd)

-- Бот: видит на see секунд вперёд, передумывает раз в lag секунд, ошибается на miss.
local function drive(seed, world, o)
	local s, rand = Duel.new(seed, world), Track.rng(seed * 13 + (o.salt or 0))
	local reel, parts, want, think, hits = Tape.new(), {}, 0, 0, 0
	local fps = o.fps or 60
	while not s.caught and not s.done do
		if s.t >= think then
			think = s.t + o.lag * (0.6 + rand() * 0.8)
			local first
			for index = math.floor(s.d / 200), math.floor((s.d + s.v * o.see) / 200) do
				for _, it in Sim.chunk(s, index) do
					if HARD[it.kind] and it.d > s.d + 3 and it.d < s.d + s.v * o.see and (not first or it.d < first.d) then first = it end
				end
			end
			want = s.x
			if first then
				local top = -1e9
				for x = -18, 18, 18 do
					local free = 11
					for _, it in Sim.chunk(s, math.floor(first.d / 200)) do
						if HARD[it.kind] and math.abs(it.d - first.d) < 7 then free = math.min(free, math.abs(Sim.itemX(it, s.t + (it.d - s.d) / s.v) - x)) end
					end
					if free * 10 - math.abs(x - s.x) > top then want, top = x, free * 10 - math.abs(x - s.x) end
				end
				if rand() < o.miss then want = (math.floor(rand() * 3) - 1) * 18 end
			end
		end
		local input = { steer = if o.still then 0 else Sim.toward(s, want), jump = false, nitro = not o.still and s.energy > 0.7 }
		local dt, eaten = Tape.write(reel, 1 / fps, 1 / fps, input)
		Tape.ride(s, dt, eaten, function(_, events) for _, e in events do if e.kind == "crash" then hits += 1 end end end)
		if reel.age >= Duel.PIECE or s.caught or s.done then table.insert(parts, { Tape.cut(reel, s) }) end
	end
	return s, hits, parts
end
local function group(name, o)
	local caught, sum, hits, low, high = 0, 0, 0, 1e9, 0
	for i = 1, 60 do
		o.salt = i
		local s, h = drive(i * 101, 1, o)
		caught += if s.caught then 1 else 0
		sum += s.d hits += h low, high = math.min(low, s.d), math.max(high, s.d)
	end
	print(`     {name}: пойман {caught}/60, в среднем {math.floor(sum / 60)} м, от {math.floor(low)} до {math.floor(high)}, аварий {math.floor(hits / 6) / 10}`)
	return caught, sum / 60, low, high
end
local ace, far = group("мастер", { see = 1.3, lag = 0.1, miss = 0 })
local mid, middle = group("обычный", { see = 1, lag = 0.3, miss = 0.12 })
local new, short, worst = group("новичок", { see = 0.75, lag = 0.45, miss = 0.3 })
local afk, _, _, idle = group("не рулит", { see = 0, lag = 1, miss = 0, still = true })
check("мастера не ловят", ace == 0, ace)
check("обычного ловят редко", mid <= 12, mid)
check("новичка ловят, но не всегда", new >= 6 and new <= 48, new)
check("кто не рулит, того ловят", afk >= 55, afk)
check("порог награды: новичок его проезжает, а кто не рулит, нет", worst >= Duel.REAL and idle < Duel.REAL, `{math.floor(worst)} и {math.floor(idle)}`)
do local s, late = 0, 0 for _ = 1, 600 do for _, p in Duel.pieces(1 / 60, late + 1 / 60) do s += p end late = 0 end check("без замираний куски равны кадрам", math.abs(s - 10) < 1e-6, s) end
do local t, clock, top = 0, 0, 0 for i = 1, 60 * 20 do local real = if i % 600 == 100 then 3 elseif i % 120 == 0 then 0.7 else 1 / 60 clock += real local was = t for _, p in Duel.pieces(real, clock - t) do t += p assert(p < 0.1) end top = math.max(top, (t - was) / real) end
	check("после замираний время нагоняется не быстрее 1,3", clock - t < 0.25 and t <= clock + 1e-6 and top < 1.31, string.format("отстаёт %.2f, быстрее в %.2f", clock - t, top)) end
check("докуда ехать до победы", Duel.goal(3000) == 3000 + Duel.PASS and Duel.goal(500) == Duel.REAL)
check("езда решает", far > middle + 100 and middle > short + 100)

-- Мир не влияет на езду, лента играется одинаково на любой частоте экрана.
local a, _, parts = drive(777, 1, { see = 1.2, lag = 0.2, miss = 0.05, fps = 144 })
local b = drive(777, 8, { see = 1.2, lag = 0.2, miss = 0.05, fps = 144 })
check("мир на езду не влияет", a.d == b.d and a.x == b.x and b.zone == 8)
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
