-- Дубли вертикальных роликов (tt.mjs). ARG: сцена, для великанов ещё мир и упряжка: bunny, big, meet1b, meet4g, end, saveA, saveB.
-- Зайчик и простые сани: первый день. Большая упряжка: звери всех редкостей из последних миров. Дорога у обоих одна и та же.
local BUNNY, BIG = { "frost_jerboa:normal:300" }, { "inferno_dragon:normal:3200", "celestial_qilin:normal:3200", "sun_lion:normal:3200" }
local StrikeT, TrackT, GiantsT = require(Shared.Strike), require(Shared.Track), mod("Giants")
local what, zone, crewKey = string.match(ARG, "^(%a-)(%d)(%a)$")
what, zone = what or ARG, tonumber(zone) or 1
SEEN.l_giant = true -- урок о великане замедлял бы встречу
local small = what == "bunny" or what == "end" or crewKey == "b" or string.find(what, "^save") ~= nil
if small then setup(BUNNY, "sled_start", 4000) else setup(BIG, "sled_drakkar", 1e13) end
-- Препятствие на обеих дорогах одно и то же: первый торос не дальше середины полосы.
local function block(from)
	for i = from // 200, from // 200 + 12 do for _, it in Sim.chunk(s, i) do if it.kind == "block" and math.abs(it.x) < 9 and it.d > from then return it end end end
end
if what == "bunny" or what == "big" then
	RunView.begin(false, 1, State.data.stats)
	roll(2.6)
	local item = block(520)
	print("препятствие", item.d, item.x)
	hold.x = item.x
	hold.lead, hold.v = if small then 17 else 30, if small then 62 else 72
	GuardT.ASIDE = 5
	place(1, item.d - 330)
	wipe(item.d - 420, item.d - 20) wipe(item.d + 20, item.d + 420)
	local jumped = false
	local from = if small then 215 else 150
	while s.d < item.d + (if small then 210 else 260) do
		steady() bare()
		if small and not jumped and s.d > item.d - 21 then jumped = true press.jump = true end
		if not small and s.d > item.d - 70 then
			if s.nitro <= 0 then s.energy = 1 press.nitro = true end
			hold.v = 72
		end
		step(1 / HZ, s.d > item.d - from)
	end
elseif what == "meet" then
	-- Встреча с великаном: удар на своём месте, сани уходят из-под него в последний миг.
	local seed, pick
	for n = 1, 60 do
		for _, spot in TrackT.giantsOf(n * 70 + 13) do if spot.zone == zone and spot.act == 1 and not pick and spot.dice[1] < 0.5 then seed, pick = n * 70 + 13, spot end end
		if pick then break end
	end
	RunView.begin(false, seed, State.data.stats, nil, nil, zone, zone)
	for _ = 1, 80 do frame(1 / 30, false) end
	local v = if small then 66 else 84
	s.stats.cruise = v
	hold.v, hold.lead = v, if small then 26 else 40
	GuardT.ASIDE = 8
	place(zone, pick.d - v * 4.6)
	if zone > 1 then GuardT.spawn(zone, 1) GuardT.side = -1 GuardT.chase(4, s, false) end
	hold.side = -1
	s.giantNext, s.wildNext = pick.id, 999
	Sim.clear(s, { 60, v * 8 }) TV.open(s.d - 60, s.d + v * 8)
	print("великан", pick.d, "зерно", seed)
	local x = 0
	for i = 1, math.floor(7.2 * HZ) do
		local g = s.giant
		if g then
			local to = if g.shape == "wind" then 4 else StrikeT.free(g, x, 2) or StrikeT.free(g, x, 0.6)
			if to and g.t > 0.7 then x += math.clamp(to - x, -26 / HZ, 26 / HZ) end
			press.jump = g.shape == "wave" and (StrikeT.span(g.blows[1], g.t) - s.d) / (s.v + g.blows[1].run) < 0.3
		end
		hold.x = x
		steady() bare()
		s.ghost = 0
		local G = GiantsT.now()
		step(1 / HZ, G and G.t > -1.9 and G.t < (if zone == 1 then 1.7 else 1.3))
		if G and G.t > 1.75 then break end
	end
elseif what == "end" then
	-- Бросок на зайчика: последние мгновения до лапы.
	RunView.begin(false, 1, State.data.stats)
	roll(2.6)
	hold.lead, hold.v = 22, 64
	GuardT.ASIDE = 5
	place(1, 2350)
	wipe(2200, 3000)
	run(1.6, 60, false, bare)
	run(0.8, HZ, true, bare)
	local n = 0
	while n < 1.7 * HZ do
		if not s.caught then s.lead, s.ghost, s.slow = 0.001, 0, 0.8 end
		bare()
		step(1 / HZ, true)
		if s.caught then n += 1 end
	end
else
	-- Поймали и спас Большой Бо: сцена игры целиком, двумя кусками. saveA до сцены, saveB сама сцена и рывок после неё.
	RunView.begin(false, 5, State.data.stats)
	roll(2.6)
	s.ghost, s.wild, s.wildNext, s.v = 0, nil, 1e9, 70
	place(1, 900) s.ghost = 0
	wipe(700, 1700)
	run(1.2, 60, false, bare)
	local RescueT, A = mod("Rescue"), what == "saveA"
	for _ = 1, 40 do if not s.caught then s.lead, s.slow, s.ghost = 0.001, 0.8, 0 bare() step(1 / HZ, A) end end
	print("поймали", s.d)
	for _ = 1, math.floor(2.4 * HZ) do step(1 / HZ, A) end
	for i = 1, math.floor(3.4 * HZ) do step(1 / HZ, A) RescueT.tease(1 / HZ, i / HZ) end
	if not A then
		RunView.revive()
		for _ = 1, math.floor(8.6 * HZ) do step(1 / HZ, true) end
	end
end
return tapeOut()
