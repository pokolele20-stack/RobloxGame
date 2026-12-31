-- Дорога с вопросом: сколько времени, монет и отрыва даёт каждый исход, сходится ли повтор ленты и не выгодно ли скрыть ответ сервера.
local Track, Sim, Balance, Fork, Ask, Tape = require("Track"), require("Sim"), require("Balance"), require("Fork"), require("Ask"), require("Tape")
Fork.ASK, Fork.WORLDS = true, { true, true, true, true, true, true, true, true } -- лес готов, но для игроков выключен: здесь проверяются все
local bad = 0
local function check(ok, what) if not ok then bad += 1 if bad < 20 then print("ПЛОХО", what) end end end
local all, per = {}, {}
for try = 1, 30 do
	local seed = try * 7 + 13
	for _, f in Track.forksOf(seed) do
		if f.from > 98000 then break end
		if f.ask then table.insert(all, { seed, f }) per[f.zone] = (per[f.zone] or 0) + 1 end
	end
end
local line = "" for z = 1, 8 do line ..= string.format(" %.2f", (per[z] or 0) / 30) end
print("развилок с вопросом на мир:", line)
local function new(seed, f, lead, lane)
	local pace = Balance.paceAt(f.from)
	local s = Sim.new(seed, { cruise = pace, force = Balance.yetiPace(f.from), nitro = 2, magnet = 6, shields = 0, basket = 2, coins = 0 }, false, { 1, 2, 3, 4, 5, 6, 7, 8 }, f.zone, nil, true)
	s.d, s.v, s.lane, s.x, s.lead, s.giantNext, s.zone = f.from - 20, pace, lane, lane * 18, lead, 0, f.zone
	return s
end
-- what: исход, nil: ответ не пришёл. hop: жмёт прыжок, в лесу оттаскивает зверей, hop == "wrong": жмёт к ягодам. rec: лента.
local function ride(seed, f, what, hop, lead, fps, rec)
	local s = new(seed, f, lead, f.ask)
	local out = { hoard = 0, low = 1e9, events = {} }
	local told, wait, felt = false, 0, 0
	while s.d < f.to do
		local input = { steer = 0, jump = false, nitro = false }
		if s.ask and not told then
			wait += 1 / fps
			if what and wait > 0.25 then input.help, told = Ask.MARK + what, true end
		end
		if f.zone == 2 and s.ask and s.ask.pull then
			felt += 1 / fps
			if hop and felt > 0.4 then input.steer, felt = (if hop == "wrong" then 1 else -1) * s.ask.pull, 0 end
		elseif hop and s.ask and s.ask.what == Ask.WOE and s.d > s.ask.out + 6 and s.d < s.ask.bed and not s.air then input.jump = true end
		local dt = 1 / fps
		if rec then dt, input = Tape.write(rec, dt, dt, input) end
		Tape.ride(s, dt, input, function(_, ev)
			for _, e in ev do
				out.events[e.kind] = (out.events[e.kind] or 0) + 1
				if e.kind == "caught" then print("пойман", s.d) end if e.kind == "hoard" then out.hoard += e.value elseif e.kind == "ask_end" then out.lead, out.was = s.lead, out.was or 0 end if e.kind == "ask" then out.was = s.lead end
				check(e.kind ~= "caught" and e.kind ~= "crash", `{e.kind} на дороге с вопросом {f.zone}`)
			end
		end)
		if s.ask then out.low = math.min(out.low, s.lead) end
	end
	out.t, out.s = s.t, s
	return out
end
local function lucky(s) local n = 0 for _, id in s.eggs do if Ask.lucky(id) then n += 1 end end return n end
local sum = {}
for i, one in all do
	if i % 9 ~= 1 and one[2].zone ~= 2 then continue end
	local seed, f = one[1], one[2]
	local plain = ride(seed, f, Ask.EGG, false, 90, 60).t
	for _, case in if f.zone == 2 then { { "лес: гора", 1 }, { "лес: яйцо", 2 }, { "лес: ничего не жал", 3 }, { "лес: оттаскивал", 3, true }, { "лес: жал не туда", 3, "wrong" }, { "лес: ответа нет" } } else { { "гора", 1 }, { "яйцо", 2 }, { "неприятность", 3 }, { "неприятность, прыжки", 3, true }, { "ответа нет" } } do
		local name, what, hop = case[1], case[2], case[3]
		local r, r2 = ride(seed, f, what, hop, 90, 60), ride(seed, f, what, hop, 90, 30)
		check(math.abs(r.t - r2.t) < 0.2, `30 и 60 к/с {name} {r.t} {r2.t}`)
		local k = sum[name] or { n = 0, lost = 0, hoard = 0, lead = 0, eggs = 0, worst = 0 }
		sum[name] = k
		k.n += 1 k.lost += r.t - plain k.hoard += r.hoard k.lead += r.lead / r.was k.eggs += lucky(r.s) k.worst = math.max(k.worst, r.t - plain)
		check(lucky(r.s) == (if what == 2 then 1 else 0), "яйцо")
		if what == 3 then check(r.lead >= 14 and ride(seed, f, 3, hop, 8, 60).low >= 0, "отрыв") end
	end
	-- Повтор: те же кадры дают тот же заезд.
	local reel = Tape.new() reel.b = buffer.create(16000)
	local a = ride(seed, f, if i % 2 == 0 then 1 else 3, true, 70, 30, reel)
	local b = new(seed, f, 70, f.ask)
	for k = 0, reel.n - 1 do local dt, input = Tape.read(reel.b, k) check(dt, "кадр не читается") Tape.ride(b, dt, input) end
	check(math.abs(a.s.d - b.d) < 1e-6 and a.s.coins == b.coins and math.abs(a.s.lead - b.lead) < 1e-6, `повтор {a.s.d} {b.d}`)
	-- Середина и монеты: дороги не путаются.
	for lane = -1, 1 do local s = new(seed, f, 90, lane) while s.d < f.at + 30 do s.lead = 90 Sim.step(s, 1 / 60, { steer = 0, jump = false, nitro = false }) end check(s.way[f.id] == lane and (s.ask ~= nil) == (lane == f.ask) and s.lane == 0, `дорога {lane}`) end
end
for name, k in sum do print(string.format("%-22s потеряно %.1f с (до %.1f), монет %.1f, яиц %.1f, отрыв на выезде %.2f от прежнего, случаев %d", name, k.lost / k.n, k.worst, k.hoard / k.n, k.eggs / k.n, k.lead / k.n, k.n)) end
print(if bad == 0 then "ВСЁ ПРОШЛО" else `плохо {bad}`)
if bad > 0 then error("ask") end
