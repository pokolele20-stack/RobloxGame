-- Честный заезд не должен упираться в серверный предел расстояния (Balance.maxDistance), а подделка должна.
local Balance = require("Balance")
local Sim = require("Sim")
local Track = require("Track")
local bad, runs, tight, late = 0, 0, 0, -99
local gain = {}
-- pal: пассажир попадает каждые столько секунд, через раз в морду.
local function ride(speed, seed, revives, reckless, home, pal)
	local stats = Balance.runStats(speed, { runners = 20, magnet = 5, nitro = 10 }, Balance.sleds.sled_drakkar)
	local s = Sim.new(seed, stats, false, nil, home)
	local left, next, hits, aid = revives, 0, 0, 0
	local leap = pal and reckless and 30 + seed -- друг и докидал, и сам прыгнул
	while s.t < 900 do
		if s.caught then
			if left == 0 then break end
			left -= 1
			Sim.revive(s)
		end
		if reckless then s.nitro, s.energy, s.slow = 9, 1, 0 end -- вечный рывок: быстрее в игре не бывает
		local help = nil
		if pal and s.t > next then next += pal hits += 1 help = 1 + hits % 2 aid += Sim.AID[help] + (if hits % Sim.DAZE == 0 then Sim.STAGGER else 0) end
		if leap and s.t > leap then leap, help = nil, 4 aid += Sim.AID[4] end
		Sim.step(s, 1 / 30, { steer = Sim.toward(s, 18 * math.sin(s.t * 1.7 + seed)), jump = s.t % 1.5 < 0.1, nitro = s.energy >= 1, help = help })
	end
	local far, last = Balance.maxDistance(stats, s.t, revives, s.from, aid)
	local _, full = Balance.maxDistance(stats, 900, revives, s.from, aid)
	runs += 1
	tight = math.max(tight, s.d / far)
	late = math.max(late, s.t - full)
	if s.d > far then bad += 1 print("срезан честный", speed, seed, revives, s.d, far) end
	return s.d, s.t
end
for _, speed in { 0, 400, 20000, 1e6, 1e9, 1e15 } do
	for seed = 1, 12 do
		for revives = 0, 3 do ride(speed, seed * 7 + 13, revives, false) ride(speed, seed * 7 + 13, revives, true) end
		for revives = 0, 2 do ride(speed, seed * 7 + 13, revives, seed % 2 == 0, 1 + seed % 8) end
	end
end
for _, home in { 1, 3, 6 } do
	for _, speed in { 400, 20000, 1e6, 1e9 } do
		local solo, two, best = 0, 0, 0
		for seed = 1, 20 do
			for _, reckless in { false, true } do ride(speed, seed, 1, reckless, home, 0.62) end
			local from = Balance.startAt(home)
			solo += ride(speed, seed, 0, false, home) - from
			two += ride(speed, seed, 0, false, home, 1.3) - from -- обычный друг: половина мимо
			best += ride(speed, seed, 0, false, home, 0.62) - from
		end
		print("мир", home, "скорость", speed, "один", solo // 20, "с другом", math.floor(two / solo * 100) .. "%", "с метким", math.floor(best / solo * 100) .. "%")
	end
end
print("заездов", runs, "срезано", bad, "ближе всего к пределу", math.floor(tight * 1000) / 10 .. "%", "дольше срока на", late, "с")
local new = Balance.runStats(0, {}, Balance.sleds.sled_start)
for _, t in { 30, 300, 900 } do print("новичок стоит", t, "с, засчитают не больше", (Balance.maxDistance(new, t, 0))) end
local clock = os.clock() for _ = 1, 100 do Balance.maxDistance(new, 900, 0) end print("цена вызова, мс", (os.clock() - clock) * 10)
assert(bad == 0, "предел режет честных")
