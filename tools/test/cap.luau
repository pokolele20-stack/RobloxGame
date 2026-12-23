-- Честный заезд не должен упираться в серверный предел расстояния (Balance.maxDistance), а подделка должна.
local Balance = require("Balance")
local Sim = require("Sim")
local Track = require("Track")
local bad, runs, tight, late = 0, 0, 0, -99
local function ride(speed, seed, revives, reckless, home)
	local stats = Balance.runStats(speed, { runners = 20, magnet = 5, nitro = 10 }, Balance.sleds.sled_drakkar)
	local s = Sim.new(seed, stats, false, nil, home)
	local left = revives
	while s.t < 900 do
		if s.caught then
			if left == 0 then break end
			left -= 1
			Sim.revive(s)
		end
		if reckless then s.nitro, s.energy, s.slow = 9, 1, 0 end -- вечный рывок: быстрее в игре не бывает
		Sim.step(s, 1 / 30, { steer = math.sin(s.t * 1.7 + seed), jump = s.t % 1.5 < 0.1, nitro = s.energy >= 1 })
	end
	local far, last = Balance.maxDistance(stats, s.t, revives, s.from)
	local _, full = Balance.maxDistance(stats, 900, revives, s.from)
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
print("заездов", runs, "срезано", bad, "ближе всего к пределу", math.floor(tight * 1000) / 10 .. "%", "дольше срока на", late, "с")
local new = Balance.runStats(0, {}, Balance.sleds.sled_start)
for _, t in { 30, 300, 900 } do print("новичок стоит", t, "с, засчитают не больше", (Balance.maxDistance(new, t, 0))) end
local clock = os.clock() for _ = 1, 100 do Balance.maxDistance(new, 900, 0) end print("цена вызова, мс", (os.clock() - clock) * 10)
assert(bad == 0, "предел режет честных")
