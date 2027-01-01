-- Развилки и дуги: сколько их, ни с чем ли не сталкиваются, честно ли едется по каждой из дорог и нет ли скачков при выборе.
local Z = require("Zones").list
local WORLDS, END, DONE = #Z, Z[#Z].start + 14000, {} for i = 1, #Z do DONE[i] = i end -- все миры и конец трассы: новый мир проверяется сам
local Track, Sim, Balance, Fork, Hills, Zones, Strike = require("Track"), require("Sim"), require("Balance"), require("Fork"), require("Hills"), require("Zones"), require("Strike")
local bad, seen = 0, {}
local function check(ok, what) if not ok then bad += 1 if not seen[what:sub(1, 14)] then seen[what:sub(1, 14)] = true print("ПЛОХО", what) end end end
local n, bends, kinds, per = 0, 0, {}, {}
local all = {}
for seed = 1, 40 do
	local forks, bs = Track.ways(seed * 7 + 13, Track.wildOf(seed * 7 + 13), Track.giantsOf(seed * 7 + 13))
	local list = {}
	for _, f in forks do if f.from < END then n += 1 kinds[f.kind] = (kinds[f.kind] or 0) + 1 per[f.zone] = (per[f.zone] or 0) + 1 table.insert(list, { f.from, f.to }) table.insert(all, { seed * 7 + 13, f }) end end
	for _, b in bs do if b.from < END then bends += 1 table.insert(list, { b.from, b.to }) end end
	table.sort(list, function(a, b) return a[1] < b[1] end)
	for i = 2, #list do check(list[i][1] > list[i - 1][2], `внахлёст {seed} {list[i][1]}`) end
	for _, f in forks do
		if f.from > END then break end
		check(not Hills.over(f.from, f.to), `горка {seed} {f.from}`)
		check(not Track.giantAt(Track.giantsOf(seed * 7 + 13), f.from, f.to), `великан {seed} {f.from}`)
		for k = f.from // 200 - 2, f.to // 200 do local p = Track.piece(seed * 7 + 13, k) check(not p or p.to < f.from or p.from > f.to, `препятствие мира {seed} {f.from}`) end
		for k = f.from // 200 - 1, f.to // 200 do for _, it in Track.chunk(seed * 7 + 13, k) do
			check(it.side or it.kind == "coin" and it.d < f.at or it.d < f.from + 1 or it.d > f.to - 1, `чужой предмет {it.kind} {seed} {it.d} {f.from}`)
			if it.side then check(it.d > f.at + f.split and it.d < f.back + 1, `своё не на месте {it.kind} {f.kind} {seed} {it.d - f.from} {f.back - f.from}`) end
		end end
	end
end
print("развилок", n, "дуг", bends, "на 40 трасс", kinds.heap, kinds.rich, kinds.shut)
local line = "" for z = 1, WORLDS do line ..= ` {(per[z] or 0) / 40}` end print("развилок на мир:", line)
-- Проезд: сани с каждой полосы. На каждой дороге прыгают через завал и держатся свободной полосы.
local dt = 1 / 60
local jumpOver, crashed, runs, worst = 0, 0, 0, 0
for i, one in all do
	if i % 7 ~= 0 then continue end
	local seed, f = one[1], one[2]
	for lane = -1, 1 do
		local pace = Balance.paceAt(f.from)
		local stats = { cruise = pace, force = pace * 2, nitro = 2, magnet = 4, shields = 0, train = 1 }
		local s = Sim.new(seed, stats, false, table.clone(DONE), f.zone, nil, true)
		s.d, s.v, s.lane, s.x, s.lead, s.giantNext = f.from - 20, pace, lane, lane * 18, 90, 0
		s.zone = f.zone
		runs += 1
		local was, wasRoad = nil, nil
		while s.d < f.to + 10 do
			s.lead = 90
			local input = { steer = 0, jump = false, nitro = false }
			if s.way[f.id] and s.d > f.at + f.split * 0.6 then
				-- Ближайший ряд.
				local row, at = {}, 1e9
				for k = s.d // 200, s.d // 200 + 1 do for _, it in Sim.chunk(s, k) do if it.kind == "block" and it.d > s.d and it.d < s.d + pace * 1.1 then if it.d < at - 3 then row, at = {}, it.d end if math.abs(it.d - at) < 3 then table.insert(row, it) end end end end
				if #row > 0 then
					if row[1].model == "heap" then if at - s.d < pace * 0.42 and not s.air then input.jump = true end
					else
						local best = nil
						for l = -1, 1 do local ok = true for _, it in row do if math.abs(it.x - l * 18 - Sim.base(s)) < it.r + 3 then ok = false end end if ok and (not best or math.abs(l - s.lane) < math.abs(best - s.lane)) then best = l end end
						if best and best ~= s.lane and s.t - s.leftAt > 0.25 then input.steer = math.sign(best - s.lane) end
					end
				end
			end
			local before = s.d
			local ev = Sim.step(s, dt, input)
			for _, e in ev do if e.kind == "crash" then crashed += 1 check(false, `врезались {f.kind} {f.zone} {lane} {seed} {s.d - f.from}`) elseif e.kind == "fork" then
				local want = if f.kind == "shut" or lane == 0 then f.open else lane
				check(e.value == want, `не туда {f.kind} {lane}`) end end
			-- Место в мире: дорога + x.
			local side = s.way[f.id] or 0
			local world = side * (Fork.apart(f, s.d) - Fork.base(f, s.d)) + s.x
			if s.d < f.at then world = s.x end
			if was then worst = math.max(worst, math.abs(world - was) / (s.d - before)) check(math.abs(world - was) < 3.2, `скачок {f.kind} {lane} {s.d - f.at} {world - was}`) end
			was = world
			check(math.abs(s.x) < 45, "x уехал")
		end
		check(s.t - s.leftAt < 0.3 or math.abs(s.x - s.lane * 18) < 19, `не на полосе {s.x} {s.lane}`)
	end
end
print("проездов", runs, "врезались", crashed, "круче всего вбок на stud", worst)
print(if bad == 0 then "ВСЁ ПРОШЛО" else `плохо {bad}`)
if bad > 0 then error("fork") end
