-- Крутые повороты: сколько их, ни с чем ли не сталкиваются, что даёт вовремя, поздно и уже на внутренней полосе, нет ли разрывов ломаной.
local Track, Sim, Balance, Fork, Hills, Zones = require("Track"), require("Sim"), require("Balance"), require("Fork"), require("Hills"), require("Zones")
Fork.SHARP = true
local bad, seen = 0, {}
local function check(ok, what) if not ok then bad += 1 if not seen[what:sub(1, 14)] then seen[what:sub(1, 14)] = true print("ПЛОХО", what) end end end
local all, per, long = {}, {}, 0
for k = 1, 30 do
	local seed = k * 7 + 13
	for _, t in Track.turnsOf(seed) do
		if t.from > 98000 then break end
		table.insert(all, { seed, t }) per[t.zone] = (per[t.zone] or 0) + 1
		local pace = Balance.paceAt(t.from)
		long = math.max(long, (t.to - t.from) / pace)
		check(not Hills.over(t.from - 100, t.to + 100), `горка {seed} {t.from}`)
		check(not Track.giantAt(Track.giantsOf(seed), t.from - 100, t.to + 100), `великан {seed} {t.from}`)
		check(not Track.forkOver(seed, t.from, t.to), `развилка {seed} {t.from}`)
		for i = 2, #t.way do
			local a, b = t.way[i - 1], t.way[i]
			local far = math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
			check(math.abs(far - (t.to - t.from) / (#t.way - 1)) < 0.2, `разрыв {seed} {t.from} {i} {far}`)
			check(math.abs(a.h - b.h) < 0.026, `излом {seed} {t.from} {i}`)
		end
		for c = t.from // 200 - 1, t.to // 200 do for _, it in Track.chunk(seed, c) do
			check(it.kind == "coin" or it.d < t.from or it.d > t.to, `предмет {it.kind} {seed} {it.d - t.from}`)
		end end
	end
end
-- Не раньше 40 с от любого старта и не чаще раза в 45 с.
for i, one in all do
	local t, pace = one[2], Balance.paceAt(one[2].from)
	for _, home in { 1, 1.5, 2, 3, 4, 5, 6, 7, 8 } do local far = t.from - Balance.startAt(home) check(far < 0 or far > 40 * pace * 0.9, `рано после старта {home}: {far / pace} с`) end
	local last = all[i - 1]
	if last and last[1] == one[1] then check((t.from - last[2].to) / pace > 45, `часто {one[1]} {t.from}: {(t.from - last[2].to) / pace} с`) end
end
print("поворотов", #all, "на 30 трасс, самый долгий", math.round(long * 100) / 100, "с")
local line = "" for z = 1, 8 do line ..= ` {math.round((per[z] or 0) / 30 * 100) / 100}` end print("на мир:", line)
-- how: ok вовремя, late никогда не нажимает, wrong не туда, inside заранее на внутренней полосе.
local function ride(seed, t, how)
	local pace = Balance.paceAt(t.from)
	local s = Sim.new(seed, { cruise = pace, force = pace * 2, nitro = 2, magnet = 4, shields = 0, train = 1 }, false, { 1, 2, 3, 4, 5, 6, 7, 8 }, t.zone, nil, true)
	s.d, s.v, s.lead, s.giantNext, s.wildNext, s.zone = t.from - pace * 1.4, pace, 60, 0, 99, t.zone
	if how == "inside" then s.lane, s.x = t.side, t.side * 18 s.left = s.x end
	local got, least, done, start, was = {}, 99, {}, s.t, s.x
	while s.d < t.to + 5 do
		local w = s.drift
		local input = { steer = 0, jump = false, nitro = false }
		if w and not done[w.at] and s.d > w.at - s.v * 0.2 then
			if how == "ok" then input.steer, done[w.at] = w.side, true elseif how == "wrong" then input.steer, done[w.at] = -w.side, true end
		end
		for _, e in Sim.step(s, 1 / 60, input) do got[e.kind] = (got[e.kind] or 0) + 1 end
		check(math.abs(s.x - was) < 2.6, `скачок {how} {seed} {s.d - t.from}`) was = s.x
		least = math.min(least, s.lead)
		check(not s.over, `конец заезда {how} {seed} {t.from}`)
		if s.over or s.t > start + 20 then break end
	end
	return got, least, s.t - start, s.coinCount
end
-- Хранитель вплотную всю дорогу: сани не останавливаются внутри дуги, даже с учётом того, сколько ещё проедут после хватки.
local close = { 1e9, 1e9 }
for i, one in all do
	if i % 3 ~= 0 then continue end
	local seed, t = one[1], one[2]
	for _, start in { t.from - 5 * Balance.paceAt(t.from), t.from - 1.9 * Balance.paceAt(t.from), t.from - 20, t.from + t.arc } do
		local pace = Balance.paceAt(t.from)
		local s = Sim.new(seed, { cruise = pace, force = pace * 2, nitro = 2, magnet = 4, shields = 0, train = 1 }, false, { 1, 2, 3, 4, 5, 6, 7, 8 }, t.zone, nil, true)
		s.d, s.v, s.giantNext, s.wildNext, s.zone, s.ghost, s.grace = start, pace, 0, 99, t.zone, 0, 0
		while s.d < t.to + 3 * pace and not s.caught do s.lead = -5 Sim.step(s, 1 / 60, { steer = 0, jump = false, nitro = false }) end
		if s.caught then
			local rest = s.d + Sim.skid(s)
			check(rest < t.from or s.d > t.to, `остановка в дуге {seed} {s.d - t.from}`)
			if rest < t.from then close[1] = math.min(close[1], (t.from - rest) / pace) else close[2] = math.min(close[2], s.d - t.to) end
		end
	end
end
print("остановка хранителем: до дуги не ближе", math.round(close[1] * 100) / 100, "с, после неё не ближе", math.round(close[2]), "studs")
local sum = {}
for i, one in all do
	if i % 3 ~= 0 then continue end
	for _, how in { "ok", "late", "wrong", "inside" } do
		local got, least, sec, coins = ride(one[1], one[2], how)
		local r = sum[how] or { n = 0, sec = 0, coins = 0, lead = 99, scrape = 0, drift = 0 }
		sum[how] = r
		r.n += 1 r.sec += sec r.coins += coins r.lead = math.min(r.lead, least) r.scrape += got.scrape or 0 r.drift += got.drift_out or 0
		if how == "ok" then check(got.drift_out == 2 and not got.scrape, `вовремя, а заноса нет {one[1]} {one[2].from}`) end
		if how == "late" then check((got.scrape or 0) == 1 and not got.drift_out or got.rage, `поздно: ждали один удар {one[1]} {one[2].from} {got.scrape or 0}`) end
		if how == "wrong" then check((got.scrape or 0) >= 1 or got.rage, `не туда без удара {one[1]} {one[2].from}`) end
	end
end
for how, r in sum do print(how, "проездов", r.n, "секунд", math.round(r.sec / r.n * 100) / 100, "монет", math.round(r.coins / r.n * 10) / 10, "ударов", math.round(r.scrape / r.n * 100) / 100, "заносов", math.round(r.drift / r.n * 100) / 100, "хранитель не ближе", math.round(r.lead)) end
print(if bad == 0 then "ВСЁ ПРОШЛО" else `плохо: {bad}`)
