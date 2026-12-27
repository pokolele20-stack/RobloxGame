-- Пассажир смотрит заезд каюра: куски приходят с дрожью сети, частоты экранов разные. Физика обязана совпасть до бита, а картинка ехать без рывков.
local Balance, Sim, Track, Tape, PT = require("Balance"), require("Sim"), require("Track"), require("Tape"), require("PairTape")
local Egg3 = require("Egg3")
local jumps = {}
local eggs, outs, hatched = 0, 0, 0 -- горячее яйцо: у пассажира оно обязано кончиться тем же
local stops, runs, late, quits = 0, 0, 0, 0
for n = 1, 60 do
	local rand = Track.rng(n * 733)
	local fps, his = ({ 30, 60, 144, 240 })[n % 4 + 1], ({ 60, 30, 75, 144 })[(n // 4) % 4 + 1]
	local stats = Balance.runStats(10 ^ (2 + rand() * 7), { runners = 10 }, Balance.sledList[1 + n % 8])
	local a, b = Sim.new(n * 91, stats, false), Sim.new(n * 91, stats, false)
	local hot = if n % 2 == 0 then Egg3.place(n * 91, 1, nil, stats.cruise, rand) else nil
	if hot then Egg3.begin(a, hot, Sim.clear) Egg3.begin(b, hot, Sim.clear) eggs += 1 end
	local reel, r, mail, ping = Tape.new(), PT.new(), {}, 0.04 + rand() * 0.12
	local clock, na, nb, last, lastV, saves, saved = 0, 0, 0, nil, nil, n % 3, false

	local function send(s) local part, buf = Tape.cut(reel, s) table.insert(mail, { clock + ping + rand() * 0.05, part, buf }) end
	local wait, calm, cut, was_ = 0, 0, false, false
	while clock < 134 and not (a.caught and saves == 0 and #mail == 0 and b.caught and b.revives == a.revives) do
		clock += 1 / 480
		if clock >= na and not a.done and not a.quit and clock < 124 then
			na += 1 / fps
			if a.caught and saves > 0 then
				wait += 1 / fps
				if wait > 3 then wait, saves, saved = 0, saves - 1, true end
			end
			if not a.caught or saved then
				local input = { steer = Sim.toward(a, if a.egg3 then a.egg3.spec.lane * 18 else 18 * math.sin(clock * 1.9 + n)), jump = rand() < (if a.egg3 then 0.12 else 0.5) / fps, nitro = a.energy > 0.8, revive = saved, help = if a.egg3 and a.egg3.mode == "air" and a.egg3.t > 1.4 then (if rand() < 0.8 then 5 else 6) elseif rand() < 1 / fps then 1 + n % 4 else nil, quit = n % 5 == 0 and clock > 60 }
				saved = false
				local short, eaten = Tape.write(reel, 1 / fps, 1 / fps, input)
				local was = a.caught
				if input.help and input.help > 4 then outs += 1 end
				Tape.ride(a, short, eaten)
				if Tape.full(reel, true) or a.caught or a.done or a.quit then send(a) end
			end
		end
		if clock >= 124 and not cut then cut = true if not a.caught and not a.done and not a.quit then send(a) end end
		for i = #mail, 1, -1 do if mail[i][1] <= clock then local m = table.remove(mail, i) PT.push(r, m[2], m[3]) end end
		if clock >= nb then
			nb += 1 / his
			local before = b.revives
			if b.caught or b.t < 2 then calm = clock + 2 end -- после поимки у пассажира идёт своя сцена, запас за неё копится снова
			PT.step(r, b, 1 / his, function() end)
			-- Рывок: насколько сдвиг за кадр не похож на скорость саней.
			if last and not b.caught and not b.quit and before == b.revives and clock > calm then
				local v = (b.d - last) * his
				if v < b.v * 0.25 and clock < 124 then stops += 1 end
				if lastV and b.slow <= 0 and math.abs(b.v - (lastV[2])) < 6 then table.insert(jumps, math.abs(v - lastV[1]) / math.max(b.v, 1)) end
				lastV = { v, b.v }
			else lastV = nil end
			last = b.d
			quits += if b.quit and not was_ then 1 else 0
			was_ = b.quit
			late = math.max(late, if a.caught or a.quit then 0 else a.t - b.t)
		end
	end
	if r.real then b.d, b.x, b.y = r.real.d, r.real.x, r.real.y end
	assert(b.caught == a.caught and b.quit == a.quit and (not a.caught or b.d == a.d and b.x == a.x and b.coins == a.coins and b.lead == a.lead and b.dazed == a.dazed), `заезд {n}: {a.d} и {b.d}`)
	assert((a.hatched ~= nil) == (b.hatched ~= nil) and (a.egg3 and a.egg3.mode) == (b.egg3 and b.egg3.mode) and (a.egg3at == nil) == (b.egg3at == nil), `заезд {n}: яйцо разошлось`)
	hatched += if b.hatched then 1 else 0
	if not a.caught then ended = nil end
	runs += 1
end
table.sort(jumps)
print("заездов", runs, "кадров, где сани почти встали", stops, "скачок скорости за кадр: 99% не больше", math.floor(jumps[#jumps * 99 // 100] * 1000) / 10 .. "%, 99,9%", math.floor(jumps[#jumps * 999 // 1000] * 1000) / 10 .. "%", "отставание до", math.floor(late * 100) / 100, "с")

assert(quits > 3, "каюр ни разу не спрыгнул")
print("горячих яиц", eggs, "ответов друга", outs, "вылупилось", hatched)
assert(hatched > 3, "яйца не доехали")
