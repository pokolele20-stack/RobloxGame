-- Прыжки зверей: сани мечутся по трассе на разной скорости. Высота меняется плавно, полёт не короче 0,45 с, перед ним присед.
-- Второе: тело не проходит сквозь препятствия. Середина туловища над верхом, рядом с высоким зверь стоит сбоку.
local Track, Sim, Balance, Leap, Pieces = require("Track"), require("Sim"), require("Balance"), require("Leap"), require("Pieces")
local worst, short, hops, quick, vaults = 0, 1e9, 0, 0, 0
local plain = 0
local kinds, towers2 = {}, {}
local deep, hits, passed, towers, tower = 0, 0, 0, 0, 0
local BODIES = { { half = 2.2, long = 8, tall = 6 }, { half = 3, long = 12, tall = 9 }, { half = 5, long = 20, tall = 16 }, { half = 7, long = 26, tall = 22 } }
for seed = 1, 32 do
	local rand = Track.rng(seed * 977)
	local v = 60 + (seed % 6) * 55
	local s = { vx = 0, v = v, t = 0, seed = seed * 31 + 7, taken = {}, intro = false, x = 0, lane = 0, done = {}, chunks = {}, way = {}, live = {}, cue = {}, stats = { cruise = v }, near = {} }
	local dt = 1 / (30 + (seed % 4) * 30)
	local x = 0
	local turned = -9 -- когда последний раз свернули
	local state = {}
	for i, body in BODIES do state[i] = { hop = Leap.new(), up = 0, air = 0, side = 0, tau = nil, ahead = 14 + i * 12, body = body, lane = (i % 2 * 2 - 1) * 4 } end
	local d, start = 0, ({ 1000, 10000, 20000, 31000, 43000, 56000, 70000, 85000 })[seed % 8 + 1]
	d = start
	while d < start + 6000 do
		s.t += dt
		if rand() < dt * 1.2 then s.lane = math.clamp(s.lane + (if rand() < 0.5 then 1 else -1), -1, 1) turned = s.t end
		s.vx += (Sim.TURN * Sim.TURN * (s.lane * 18 - s.x) - 2 * Sim.TURN * s.vx) * dt
		s.x += s.vx * dt
		x = s.x
		d += v * dt
		s.d = d
		Sim.wake(s)
		for i = #s.live, 1, -1 do if s.live[i].d + (s.live[i].move or 0) < d - 40 then table.remove(s.live, i) end end
		for _, st in state do
			local own, at = x + st.lane, d + st.ahead
			st.side += (Leap.aside(st.hop, s, at, own, st.body) - own - st.side) * (1 - math.exp(-dt * 16))
			local px = math.clamp(own + st.side, -32, 32)
			local up, deck = Leap.at(st.hop, s, at, px, st.body)
			up = if up > deck + 0.01 then up else 0
			worst = math.max(worst, math.abs(up - st.up) / dt)
			if up > 0 and st.up == 0 then
				hops += 1
				st.air = if deck > 0 then 9 else 0
				if st.hop.top then vaults += 1 end
				if not st.tau or st.tau > -0.1 and st.hop.load / v < 0.05 then quick += 1 end
			end
			if deck > 0 then st.air = 9 end -- прыжок с верхней дороги или на неё короче, его не считаем
			if up > 0 then st.air += dt elseif st.up > 0 then short = math.min(short, st.air) end
			st.up, st.tau = up, st.hop.tau
			for index = math.max(0, math.floor((at - 20) / Track.CHUNK)), math.floor((at + 20) / Track.CHUNK) do
				for _, item in Sim.chunk(s, index) do
					local high = Leap.height(item, st.body, s.t, px)
					local place = Pieces.d(item, s.t)
					if item.kind == "column" then place = if math.abs(place - at) < (v + 22) * dt * 0.5 + 0.01 then at else -1e9 end
					local dx = math.abs(Sim.itemX(item, s.t) - px)
					if high and math.abs(place - at) < v * dt * 0.5 + 0.01 and (item.kind == "wheel" or dx < item.r + st.body.half * 0.5) then
						passed += 1
						kinds[item.kind] = kinds[item.kind] or { 0, 0 } kinds[item.kind][1] += 1
						local miss = high - (up + st.body.tall * 0.09)
						if miss > 0.6 then kinds[item.kind][2] += 1 hits += 1 if s.t - turned > 0.45 then plain += 1 end deep = math.max(deep, miss) end
					elseif Leap.TOWER[item.kind] and not (item.kind == "flame" and item.phase > 90) and math.abs(item.d - at) < v * dt * 0.5 + 0.01 then
						towers += 1
						if dx < Leap.TOWER[item.kind] + st.body.half - 1.5 then tower += 1 towers2[item.kind] = (towers2[item.kind] or 0) + 1 end
					end
				end
			end
		end
	end
end
print(`прыжков {hops}, с опорой {vaults}, самый короткий полёт {string.format("%.2f", short)} с, наибольшая скорость подъёма {worst // 1} studs/с, без приседа {quick}`)
print(`над препятствием {passed} раз, задето {hits} (глубже всего {string.format("%.1f", deep)}); мимо высоких {towers}, задето {tower}`)
for k, n in kinds do print(k, n[1], n[2]) end for k, n in towers2 do print("высокое", k, n) end
assert(short > 0.45, "короткий полёт")
assert(quick < hops * 0.02, "прыжки без приседа")
-- Свернул прямо перед препятствием: сани пролетают полосу за 0,3 с, зверь не успевает ни прыгнуть, ни отойти.
assert(hits < passed * 0.045, "звери задевают препятствия")
assert(plain < passed * 0.02, "звери задевают препятствия без поворота")
assert(tower < towers * 0.06, "звери идут сквозь высокое")
